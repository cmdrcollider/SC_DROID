import 'dart:async';
import 'dart:io';

class TelemetryRelay {
  TelemetryRelay({
    required this.onError,
    this.targetPort = 2942,
    this.listenPort = 2943,
    InternetAddress? listenAddress,
  }) : listenAddress = listenAddress ?? InternetAddress.anyIPv4;

  final void Function(String message) onError;
  final int targetPort;
  final int listenPort;
  final InternetAddress listenAddress;
  final Set<Socket> _sockets = {};
  ServerSocket? _server;
  int _generation = 0;

  int? get port => _server?.port;

  Future<void> start() async {
    if (_server != null) {
      throw StateError('Relay is already running');
    }
    final generation = ++_generation;
    final server = await ServerSocket.bind(listenAddress, listenPort);
    if (generation != _generation) {
      await server.close();
      return;
    }
    _server = server;
    server.listen(
      (client) => unawaited(_forward(client, generation)),
      onError: (Object error) => onError('Relay listener error: $error'),
    );
  }

  Future<void> _forward(Socket client, int generation) async {
    _sockets.add(client);
    Socket? game;
    try {
      game = await Socket.connect(
        InternetAddress.loopbackIPv4,
        targetPort,
        timeout: const Duration(seconds: 3),
      );
      if (generation != _generation) {
        game.destroy();
        return;
      }
      _sockets.add(game);
      await Future.wait([
        _copy(client, game),
        _copy(game, client),
      ], eagerError: true);
    } catch (error) {
      if (generation == _generation) {
        onError('Relay connection failed: $error');
      }
    } finally {
      _sockets.remove(client);
      client.destroy();
      if (game != null) {
        _sockets.remove(game);
        game.destroy();
      }
    }
  }

  Future<void> _copy(Socket source, Socket destination) async {
    await destination.addStream(source);
    await destination.close();
  }

  Future<void> stop() async {
    _generation++;
    final server = _server;
    _server = null;
    await server?.close();
    for (final socket in _sockets.toList()) {
      socket.destroy();
    }
    _sockets.clear();
  }
}
