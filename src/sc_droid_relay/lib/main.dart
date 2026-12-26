import 'dart:async';
import 'dart:io';

import 'package:bonsoir/bonsoir.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'relay_tray.dart';
import 'telemetry_relay.dart';

const _telemetryServiceType = '_sc-telemetry._tcp';

void main() {
  runApp(const RelayApp());
}

class RelayApp extends StatelessWidget {
  const RelayApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SC_DROID Relay',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF00A7A7),
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    ),
    home: const RelayScreen(),
  );
}

class RelayScreen extends StatefulWidget {
  const RelayScreen({super.key, @visibleForTesting this.relay});

  final TelemetryRelay? relay;

  @override
  State<RelayScreen> createState() => _RelayScreenState();
}

class _RelayScreenState extends State<RelayScreen> {
  late final TelemetryRelay _relay =
      widget.relay ?? TelemetryRelay(onError: _showError);
  BonsoirBroadcast? _broadcast;
  StreamSubscription<BonsoirBroadcastEvent>? _broadcastEvents;
  String _status = 'Starting relay...';
  String _discovery = 'Starting network discovery...';
  String? _error;
  List<String> _addresses = [];
  bool _running = false;
  bool _busy = false;
  bool _exiting = false;
  bool _trayAvailable = false;
  Future<void>? _operation;
  RelayTray? _tray;

  @override
  void initState() {
    super.initState();
    _runOperation(_start);
    if (defaultTargetPlatform == TargetPlatform.windows) {
      _tray = RelayTray(onExitRequested: _exit, onError: _onTrayError);
      unawaited(_initializeTray());
    }
  }

  Future<void> _initializeTray() async {
    try {
      await _tray!.initialize();
      if (mounted) setState(() => _trayAvailable = true);
    } catch (error) {
      _onTrayError('System tray unavailable: $error');
    }
  }

  void _onTrayError(String message) {
    if (mounted) {
      setState(() {
        _trayAvailable = false;
        _error = message;
      });
    }
  }

  void _showError(String message) {
    if (mounted) setState(() => _error = message);
  }

  Future<void> _minimizeToTray() async {
    try {
      await _tray!.minimize();
    } catch (error) {
      _showError('Could not minimize to tray: $error');
    }
  }

  void _runOperation(Future<void> Function() action) {
    if (_busy || _exiting) return;
    final operation = action();
    _operation = operation;
    unawaited(_observeOperation(operation));
  }

  Future<void> _observeOperation(Future<void> operation) async {
    try {
      await operation;
    } catch (error) {
      _showError('Could not stop relay: $error');
    } finally {
      if (identical(_operation, operation)) _operation = null;
    }
  }

  Future<void> _exit() async {
    if (_exiting) return;
    setState(() => _exiting = true);
    try {
      await _operation;
      await _stop();
      await _tray!.quit();
    } catch (error, stackTrace) {
      _showError('Could not exit relay: $error');
      try {
        await _tray!.show();
      } catch (showError, showStack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: showError,
            stack: showStack,
            context: ErrorDescription('while showing the relay window'),
          ),
        );
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stackTrace),
        );
      }
      if (mounted) setState(() => _exiting = false);
    }
  }

  Future<void> _start() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _status = 'Starting relay...';
      _discovery = 'Starting network discovery...';
    });

    try {
      await _relay.start();
      if (!mounted) {
        await _relay.stop();
        return;
      }
      setState(() {
        _running = true;
        _status = 'Listening on TCP ${_relay.port}; game: 127.0.0.1:2942';
      });
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      if (!mounted) {
        await _relay.stop();
        return;
      }
      setState(() {
        _addresses = [
          for (final interface in interfaces)
            for (final address in interface.addresses)
              '${interface.name}: ${address.address}:${_relay.port}',
        ];
      });

      final broadcast = BonsoirBroadcast(
        service: BonsoirService(
          name: 'SC_DROID ${Platform.localHostname}',
          type: _telemetryServiceType,
          port: _relay.port!,
          attributes: {'pc_name': Platform.localHostname},
        ),
      );
      _broadcast = broadcast;
      await broadcast.initialize();
      if (!mounted) {
        await broadcast.stop();
        return;
      }
      _broadcastEvents = broadcast.eventStream?.listen(
        (event) {
          if (!mounted) return;
          if (event is BonsoirBroadcastStartedEvent) {
            setState(() => _discovery = 'Network discovery is available.');
          } else if (event is BonsoirBroadcastStoppedEvent) {
            setState(() => _discovery = 'Network discovery stopped.');
          }
        },
        onError: (Object error) {
          if (mounted) {
            setState(() {
              _discovery = 'Discovery failed. Use the manual address below.';
              _error = 'Discovery error: $error';
            });
          }
        },
      );
      await broadcast.start();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (_running) {
          _discovery = 'Discovery failed. Use the manual address below.';
        } else {
          _status = 'Relay could not start.';
          _discovery = 'Discovery is not running.';
        }
        _error = '$error';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _broadcastEvents?.cancel();
      _broadcastEvents = null;
      await _broadcast?.stop();
      _broadcast = null;
    } finally {
      await _relay.stop();
      if (mounted) {
        setState(() {
          _running = false;
          _status = 'Relay stopped.';
          _discovery = 'Discovery is not running.';
          _addresses = [];
          _busy = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _tray?.dispose();
    unawaited(_broadcastEvents?.cancel());
    unawaited(_broadcast?.stop());
    unawaited(_relay.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('SC_DROID Relay')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_status, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Text(_discovery),
          const SizedBox(height: 12),
          const Text(
            'Trusted networks only: the passphrase, telemetry, and game '
            'controls are sent unencrypted. Do not expose this port to the '
            'internet or use it on a public network.',
          ),
          const SizedBox(height: 12),
          Text(
            '${_trayAvailable ? 'Minimize this window to keep the relay '
                      'running in the system tray. Closing it stops the '
                      'relay.' : 'Keep this window open while using the relay.'} '
            'On the tablet, select the discovered PC '
            'and enter the game passphrase. If discovery fails, use the PC '
            'address below and allow TCP 2943 through Windows Firewall.',
          ),
          if (_addresses.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Manual connection addresses:'),
            for (final address in _addresses) SelectableText(address),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton(
                onPressed: _busy || _exiting
                    ? null
                    : () => _runOperation(_running ? _stop : _start),
                child: Text(_running ? 'Stop relay' : 'Start relay'),
              ),
              if (defaultTargetPlatform == TargetPlatform.windows)
                OutlinedButton(
                  onPressed: _trayAvailable && !_exiting
                      ? _minimizeToTray
                      : null,
                  child: const Text('Minimize to Tray'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
