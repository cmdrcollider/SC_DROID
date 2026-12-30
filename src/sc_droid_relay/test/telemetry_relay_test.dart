import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sc_droid_relay/telemetry_relay.dart';

void main() {
  test('configured game address is used and cannot change while running', () async {
    final game = await ServerSocket.bind(InternetAddress('127.0.0.2'), 0);
    addTearDown(game.close);
    final accepted = Completer<Socket>();
    game.listen(accepted.complete);
    final relay = TelemetryRelay(
      onError: (message) => fail(message),
      onConnectionError: (message) => fail(message),
      listenPort: 0,
      listenAddress: InternetAddress.loopbackIPv4,
      targetAddress: InternetAddress('127.0.0.2'),
      targetPort: game.port,
    );
    addTearDown(relay.stop);
    await relay.start();
    expect(
      () => relay.configure(
        listenAddress: InternetAddress.loopbackIPv4,
        listenPort: 0,
        targetAddress: InternetAddress.loopbackIPv4,
        targetPort: game.port,
      ),
      throwsStateError,
    );
    final client = await Socket.connect(InternetAddress.loopbackIPv4, relay.port!);
    addTearDown(client.destroy);
    final upstream = await accepted.future.timeout(const Duration(seconds: 5));
    addTearDown(upstream.destroy);
  });

  test(
    'client list tracks individual connections and clears on stop',
    () async {
      final game = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(game.close);
      final upstreams = <Socket>[];
      game.listen(upstreams.add);
      final one = Completer<void>();
      final two = Completer<void>();
      final removed = Completer<void>();
      final stopped = Completer<void>();
      final snapshots = <List<RelayClient>>[];
      final relay =
          TelemetryRelay(
              onError: (message) => fail(message),
              onConnectionError: (message) => fail(message),
              targetPort: game.port,
              listenPort: 0,
              listenAddress: InternetAddress.loopbackIPv4,
            )
            ..onClientsChanged = (clients) {
              snapshots.add(clients);
              if (clients.length == 1 && !one.isCompleted) {
                one.complete();
              } else if (clients.length == 2 && !two.isCompleted) {
                two.complete();
              } else if (clients.length == 1 &&
                  two.isCompleted &&
                  !removed.isCompleted) {
                removed.complete();
              } else if (clients.isEmpty && !stopped.isCompleted) {
                stopped.complete();
              }
            };
      addTearDown(relay.stop);
      await relay.start();
      final first = await Socket.connect(
        InternetAddress.loopbackIPv4,
        relay.port!,
      );
      addTearDown(first.destroy);
      await one.future.timeout(const Duration(seconds: 5));
      final second = await Socket.connect(
        InternetAddress.loopbackIPv4,
        relay.port!,
      );
      addTearDown(second.destroy);
      await two.future.timeout(const Duration(seconds: 5));
      expect(snapshots[0].single.address, '127.0.0.1');
      expect(snapshots[0].single.port, first.port);
      expect(snapshots[1].map((client) => client.port), [
        first.port,
        second.port,
      ]);
      expect(() => snapshots[0].clear(), throwsUnsupportedError);

      first.destroy();
      await removed.future.timeout(const Duration(seconds: 5));
      expect(relay.connectedClients.single.port, second.port);
      await relay.stop();
      await stopped.future.timeout(const Duration(seconds: 5));
      expect(relay.connectedClients, isEmpty);
      expect(snapshots.map((clients) => clients.length), [1, 2, 1, 0]);
      for (final socket in upstreams) {
        socket.destroy();
      }
    },
  );

  test('connection state clears when the client disconnects', () async {
    final game = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(game.close);
    final accepted = Completer<Socket>();
    game.listen(accepted.complete);
    final connected = Completer<void>();
    final disconnected = Completer<void>();
    final relay =
        TelemetryRelay(
            onError: (message) => fail(message),
            onConnectionError: (message) => fail(message),
            targetPort: game.port,
            listenPort: 0,
            listenAddress: InternetAddress.loopbackIPv4,
          )
          ..onConnectionChanged = (value) {
            if (value) {
              connected.complete();
            } else {
              disconnected.complete();
            }
          };
    addTearDown(relay.stop);
    await relay.start();
    final client = await Socket.connect(
      InternetAddress.loopbackIPv4,
      relay.port!,
    );
    final upstream = await accepted.future.timeout(const Duration(seconds: 5));
    addTearDown(upstream.destroy);
    await connected.future.timeout(const Duration(seconds: 5));
    client.destroy();
    await disconnected.future.timeout(const Duration(seconds: 5));
  });

  test(
    'connection state stays connected until the last client disconnects',
    () async {
      final game = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(game.close);
      final upstreams = <Socket>[];
      game.listen(upstreams.add);
      final changes = <bool>[];
      final relay = TelemetryRelay(
        onError: (message) => fail(message),
        onConnectionError: (message) => fail(message),
        targetPort: game.port,
        listenPort: 0,
        listenAddress: InternetAddress.loopbackIPv4,
      )..onConnectionChanged = changes.add;
      addTearDown(relay.stop);
      await relay.start();
      final first = await Socket.connect(
        InternetAddress.loopbackIPv4,
        relay.port!,
      );
      final second = await Socket.connect(
        InternetAddress.loopbackIPv4,
        relay.port!,
      );
      addTearDown(first.destroy);
      addTearDown(second.destroy);
      while (upstreams.length < 2) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(changes, [true]);
      first.destroy();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(changes, [true]);
      await relay.stop();
      expect(changes, [true, false]);
      for (final socket in upstreams) {
        socket.destroy();
      }
    },
    timeout: const Timeout(Duration(seconds: 5)),
  );

  test(
    'forwards traffic in both directions and closes clients on stop',
    () async {
      final game = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(game.close);
      final accepted = Completer<Socket>();
      game.listen((socket) {
        accepted.complete(socket);
        socket.listen((data) => socket.add(data));
      });

      final errors = <String>[];
      final relay = TelemetryRelay(
        onError: errors.add,
        onConnectionError: errors.add,
        targetPort: game.port,
        listenPort: 0,
        listenAddress: InternetAddress.loopbackIPv4,
      );
      addTearDown(relay.stop);
      await relay.start();
      final client = await Socket.connect(
        InternetAddress.loopbackIPv4,
        relay.port!,
      );
      addTearDown(client.destroy);
      final response = client.first;
      client.add(utf8.encode('telemetry request'));
      expect(
        utf8.decode(await response.timeout(const Duration(seconds: 5))),
        'telemetry request',
      );
      final upstream = await accepted.future.timeout(
        const Duration(seconds: 5),
      );
      addTearDown(upstream.destroy);

      final port = relay.port!;
      await relay.stop();
      expect(relay.port, isNull);
      await expectLater(
        Socket.connect(InternetAddress.loopbackIPv4, port),
        throwsA(isA<SocketException>()),
      );
      expect(errors, isEmpty);
    },
  );

  test(
    'reports an unavailable game rather than silently dropping a client',
    () async {
      final unused = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final gamePort = unused.port;
      await unused.close();
      final error = Completer<String>();
      final relay = TelemetryRelay(
        onError: (message) => fail(message),
        onConnectionError: (message) {
          if (!error.isCompleted) error.complete(message);
        },
        targetPort: gamePort,
        listenPort: 0,
        listenAddress: InternetAddress.loopbackIPv4,
      );
      addTearDown(relay.stop);
      await relay.start();
      final client = await Socket.connect(
        InternetAddress.loopbackIPv4,
        relay.port!,
      );
      addTearDown(client.destroy);
      expect(
        await error.future.timeout(const Duration(seconds: 5)),
        contains('Relay connection failed'),
      );
      expect(relay.connectedClients, isEmpty);
    },
  );

  test(
    'reconnects after the game stops without restarting the relay',
    () async {
      final game = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final gamePort = game.port;
      final firstUpstream = Completer<Socket>();
      game.listen(firstUpstream.complete);
      final changes = <bool>[];
      final connected = Completer<void>();
      final disconnected = Completer<void>();
      final reconnected = Completer<void>();
      final connectionError = Completer<String>();
      final relayErrors = <String>[];
      final relay =
          TelemetryRelay(
              onError: relayErrors.add,
              onConnectionError: (message) {
                if (!connectionError.isCompleted) {
                  connectionError.complete(message);
                }
              },
              targetPort: gamePort,
              listenPort: 0,
              listenAddress: InternetAddress.loopbackIPv4,
            )
            ..onConnectionChanged = (value) {
              changes.add(value);
              if (changes.length == 1) connected.complete();
              if (changes.length == 2) disconnected.complete();
              if (changes.length == 3) reconnected.complete();
            };
      addTearDown(relay.stop);
      await relay.start();
      final relayPort = relay.port!;
      final firstClient = await Socket.connect(
        InternetAddress.loopbackIPv4,
        relayPort,
      );
      addTearDown(firstClient.destroy);
      final upstream = await firstUpstream.future.timeout(
        const Duration(seconds: 5),
      );
      await connected.future.timeout(const Duration(seconds: 5));
      await game.close();
      upstream.destroy();
      await disconnected.future.timeout(const Duration(seconds: 5));

      final failedClient = await Socket.connect(
        InternetAddress.loopbackIPv4,
        relayPort,
      );
      addTearDown(failedClient.destroy);
      expect(
        await connectionError.future.timeout(const Duration(seconds: 5)),
        contains('Relay connection failed'),
      );
      expect(changes, [true, false]);
      expect(relayErrors, isEmpty);

      final restartedGame = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        gamePort,
      );
      addTearDown(restartedGame.close);
      final secondUpstream = Completer<Socket>();
      restartedGame.listen(secondUpstream.complete);
      final secondClient = await Socket.connect(
        InternetAddress.loopbackIPv4,
        relayPort,
      );
      addTearDown(secondClient.destroy);
      final newUpstream = await secondUpstream.future.timeout(
        const Duration(seconds: 5),
      );
      addTearDown(newUpstream.destroy);
      await reconnected.future.timeout(const Duration(seconds: 5));
      expect(relay.port, relayPort);
      expect(changes, [true, false, true]);
      expect(relayErrors, isEmpty);
    },
  );
}
