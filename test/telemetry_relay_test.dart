import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sc_droid/core/network/telemetry_relay.dart';

void main() {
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
        onError: (message) {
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
    },
  );
}
