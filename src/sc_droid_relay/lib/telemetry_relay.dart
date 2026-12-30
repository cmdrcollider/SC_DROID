import 'dart:async';
import 'dart:io';

class RelayClient {
  const RelayClient({required this.address, required this.port});

  final String address;
  final int port;
}

class TelemetryRelay {
  TelemetryRelay({
    required this.onError,
    required this.onConnectionError,
    int targetPort = 2942,
    int listenPort = 2943,
    InternetAddress? listenAddress,
    InternetAddress? targetAddress,
  }) : // Keep configuration fields private so changes go through configure().
       // ignore: prefer_initializing_formals
       _targetPort = targetPort,
       // ignore: prefer_initializing_formals
       _listenPort = listenPort,
       _listenAddress = listenAddress ?? InternetAddress.anyIPv4,
       _targetAddress = targetAddress ?? InternetAddress.loopbackIPv4;

  final void Function(String message) onError;
  final void Function(String message) onConnectionError;
  int _targetPort;
  int _listenPort;
  InternetAddress _listenAddress;
  InternetAddress _targetAddress;
  int get targetPort => _targetPort;
  int get listenPort => _listenPort;
  InternetAddress get listenAddress => _listenAddress;
  InternetAddress get targetAddress => _targetAddress;
  void Function(bool connected)? onConnectionChanged;
  void Function(List<RelayClient> clients)? onClientsChanged;
  final Set<Socket> _sockets = {};
  final Map<Socket, RelayClient> _connectedClients = {};
  ServerSocket? _server;
  bool _starting = false;
  int _generation = 0;

  int? get port => _server?.port;
  List<RelayClient> get connectedClients =>
      List.unmodifiable(_connectedClients.values);

  void configure({
    required InternetAddress listenAddress,
    required int listenPort,
    required InternetAddress targetAddress,
    required int targetPort,
  }) {
    if (_server != null || _starting) {
      throw StateError('Stop the relay before changing its configuration.');
    }
    _listenAddress = listenAddress;
    _listenPort = listenPort;
    _targetAddress = targetAddress;
    _targetPort = targetPort;
  }

  Future<void> start() async {
    if (_server != null || _starting) {
      throw StateError('Relay is already running');
    }
    _starting = true;
    final generation = ++_generation;
    try {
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
    } finally {
      _starting = false;
    }
  }

  Future<void> _forward(Socket client, int generation) async {
    _sockets.add(client);
    Socket? game;
    try {
      game = await Socket.connect(
        targetAddress,
        targetPort,
        timeout: const Duration(seconds: 3),
      );
      if (generation != _generation) {
        game.destroy();
        return;
      }
      _sockets.add(game);
      _connectedClients[client] = RelayClient(
        address: client.remoteAddress.address,
        port: client.remotePort,
      );
      if (_connectedClients.length == 1) onConnectionChanged?.call(true);
      onClientsChanged?.call(connectedClients);
      await Future.wait([
        _copy(client, game).whenComplete(() => _disconnectClient(client)),
        _copy(game, client).whenComplete(() => _disconnectClient(client)),
      ], eagerError: true);
    } on IOException catch (error) {
      if (generation == _generation) {
        onConnectionError('Relay connection failed: $error');
      }
    } on TimeoutException catch (error) {
      if (generation == _generation) {
        onConnectionError('Relay connection failed: $error');
      }
    } catch (error) {
      if (generation == _generation) {
        onError('Relay connection failed: $error');
      }
    } finally {
      _disconnectClient(client);
      _sockets.remove(client);
      client.destroy();
      if (game != null) {
        _sockets.remove(game);
        game.destroy();
      }
    }
  }

  void _disconnectClient(Socket client) {
    if (_connectedClients.remove(client) == null) return;
    if (_connectedClients.isEmpty) {
      onConnectionChanged?.call(false);
    }
    onClientsChanged?.call(connectedClients);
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
    if (_connectedClients.isNotEmpty) {
      _connectedClients.clear();
      onConnectionChanged?.call(false);
      onClientsChanged?.call(connectedClients);
    }
    for (final socket in _sockets.toList()) {
      socket.destroy();
    }
    _sockets.clear();
  }
}
