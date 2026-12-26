import 'package:flutter/services.dart';

class RelayTray {
  RelayTray({required this.onExitRequested, required this.onError});

  static const _channel = MethodChannel('sc_droid/relay_tray');

  final Future<void> Function() onExitRequested;
  final void Function(String message) onError;

  Future<void> initialize() async {
    _channel.setMethodCallHandler(_handleCall);
    try {
      await _channel.invokeMethod<void>('initialize');
    } catch (_) {
      _channel.setMethodCallHandler(null);
      rethrow;
    }
  }

  Future<void> _handleCall(MethodCall call) async {
    switch (call.method) {
      case 'exitRequested':
        await onExitRequested();
      case 'trayError':
        final message = call.arguments;
        if (message is! String) {
          throw PlatformException(
            code: 'invalid_arguments',
            message: 'Expected a tray error message',
          );
        }
        onError(message);
      default:
        throw MissingPluginException('Unknown tray event: ${call.method}');
    }
  }

  Future<void> show() => _channel.invokeMethod<void>('show');

  Future<void> minimize() => _channel.invokeMethod<void>('minimize');

  Future<void> quit() => _channel.invokeMethod<void>('quit');

  void dispose() => _channel.setMethodCallHandler(null);
}
