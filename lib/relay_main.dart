import 'dart:async';
import 'dart:io';

import 'package:bonsoir/bonsoir.dart';
import 'package:material_ui/material_ui.dart';

import 'core/network/host_discovery.dart';
import 'core/network/telemetry_relay.dart';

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
  const RelayScreen({super.key});

  @override
  State<RelayScreen> createState() => _RelayScreenState();
}

class _RelayScreenState extends State<RelayScreen> {
  late final TelemetryRelay _relay = TelemetryRelay(onError: _showError);
  BonsoirBroadcast? _broadcast;
  StreamSubscription<BonsoirBroadcastEvent>? _broadcastEvents;
  String _status = 'Starting relay...';
  String _discovery = 'Starting network discovery...';
  String? _error;
  List<String> _addresses = [];
  bool _running = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  void _showError(String message) {
    if (mounted) setState(() => _error = message);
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
          type: HostDiscoveryService.serviceType,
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
    } catch (error) {
      _showError('Could not stop discovery: $error');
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
          const Text(
            'Keep this window open. On the tablet, select the discovered PC '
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
          FilledButton(
            onPressed: _busy ? null : (_running ? _stop : _start),
            child: Text(_running ? 'Stop relay' : 'Start relay'),
          ),
        ],
      ),
    ),
  );
}
