import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../core/network/host_discovery.dart';
import '../../core/network/telemetry_client.dart';
import '../../core/settings/settings_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_header_title.dart';

class ConnectionScreen extends StatefulWidget {
  final TelemetryClientService telemetryClient;
  final VoidCallback onConnected;
  final VoidCallback onPreviewDemo;
  final List<String> log;
  final ValueChanged<String> onLog;
  final Stream<List<TelemetryHost>>? hostsStream;

  const ConnectionScreen({
    super.key,
    required this.telemetryClient,
    required this.onConnected,
    required this.onPreviewDemo,
    required this.log,
    required this.onLog,
    @visibleForTesting this.hostsStream,
  });

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  final _discoveryService = HostDiscoveryService();
  final _settings = SettingsService();
  final _ipController = TextEditingController();
  final _portController = TextEditingController(
    text: HostDiscoveryService.defaultTelemetryPort.toString(),
  );
  final _passphraseController = TextEditingController();
  final _logScrollController = ScrollController();

  bool _isConnecting = false;
  bool _settingsLoading = true;
  bool _obscurePassphrase = true;

  @override
  void initState() {
    super.initState();
    unawaited(_startDiscovery());
    _loadSettings();
    _scrollLogToEnd();
  }

  @override
  void didUpdateWidget(ConnectionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scrollLogToEnd();
  }

  void _scrollLogToEnd() {
    if (widget.log.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _logScrollController.hasClients) {
        _logScrollController.jumpTo(
          _logScrollController.position.maxScrollExtent,
        );
      }
    });
  }

  Future<void> _startDiscovery() async {
    try {
      await _discoveryService.startDiscovery();
    } catch (error) {
      if (mounted) widget.onLog('Network discovery failed: $error');
    }
  }

  Future<void> _disposeDiscovery() async {
    try {
      await _discoveryService.dispose();
    } catch (error) {
      widget.onLog('Could not stop network discovery: $error');
    }
  }

  Future<void> _loadSettings() async {
    try {
      final ip = await _settings.get('Connection', 'ManualHostIp');
      final port = await _settings.get('Connection', 'ManualHostPort');
      final passphrase = await _settings.get('Authentication', 'Passphrase');

      if (!mounted) return;
      setState(() {
        if (ip != null && ip.isNotEmpty) _ipController.text = ip;
        if (port != null && port.isNotEmpty) _portController.text = port;
        if (passphrase != null && _passphraseController.text.isEmpty) {
          _passphraseController.text = passphrase;
        }
      });
    } catch (error) {
      if (mounted) {
        widget.onLog('Could not load settings: $error');
      }
    } finally {
      if (mounted) setState(() => _settingsLoading = false);
    }
  }

  Future<void> _saveConnectionSettings(TelemetryHost host) async {
    await _settings.set(
      'Authentication',
      'Passphrase',
      _passphraseController.text.trim(),
    );
    await _settings.set('Connection', 'ManualHostIp', host.ip);
    await _settings.set('Connection', 'ManualHostPort', host.port.toString());
  }

  @override
  void dispose() {
    unawaited(_disposeDiscovery());
    _ipController.dispose();
    _portController.dispose();
    _passphraseController.dispose();
    _logScrollController.dispose();
    super.dispose();
  }

  Future<void> _connectToHost(TelemetryHost host) async {
    if (_settingsLoading || _isConnecting) return;
    setState(() {
      _isConnecting = true;
    });

    try {
      if (_passphraseController.text.trim().isEmpty) {
        throw ArgumentError(
          'Enter the passphrase shown in Star Citizen Comms settings.',
        );
      }
      await widget.telemetryClient.connect(
        host.ip,
        host.port,
        passphrase: _passphraseController.text.trim(),
      );
      await _saveConnectionSettings(host);
      await _discoveryService.saveLastHost(host);
      if (mounted) {
        widget.onConnected();
      }
    } catch (error) {
      if (mounted) {
        final reason = describeTelemetryError(
          error,
          passphrase: _passphraseController.text.trim(),
        );
        widget.onLog('Failed to connect to ${host.address}: $reason');
      }
    } finally {
      if (mounted) {
        setState(() => _isConnecting = false);
      }
    }
  }

  void _connectManual() {
    if (_settingsLoading || _isConnecting) return;
    final ip = _ipController.text.trim();
    final port =
        int.tryParse(_portController.text.trim()) ??
        HostDiscoveryService.defaultTelemetryPort;

    if (ip.isEmpty) {
      widget.onLog('Please enter a valid IP address.');
      return;
    }

    _connectToHost(TelemetryHost(name: 'Manual Host', ip: ip, port: port));
  }

  @override
  Widget build(BuildContext context) {
    final isWindows = Platform.isWindows;
    final isAndroid = Platform.isAndroid;
    final narrow = MediaQuery.sizeOf(context).width < 700;

    return Scaffold(
      appBar: AppBar(
        title: const AppHeaderTitle(section: 'LINK'),
        actions: [
          if (narrow)
            IconButton(
              tooltip: 'Dashboard preview',
              onPressed: widget.onPreviewDemo,
              icon: const Icon(Icons.preview),
            )
          else
            TextButton.icon(
              onPressed: widget.onPreviewDemo,
              icon: const Icon(Icons.preview),
              label: const Text('Dashboard preview'),
            ),
          IconButton(
            tooltip: 'Rescan Network',
            icon: const Icon(Icons.refresh),
            onPressed: _isConnecting ? null : _startDiscovery,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 40).clamp(0, double.infinity),
            ),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Status Header
                  Row(
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isWindows
                              ? 'Ready for local telemetry link (127.0.0.1)'
                              : isAndroid
                              ? 'Scanning local network for a Windows telemetry host...'
                              : 'Scanning local network for Star Citizen relay...',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Discovered Hosts List
                  Expanded(
                    // Retain a usable minimum when the whole screen scrolls.
                    child: SizedBox(
                      key: const ValueKey('discovered-hosts'),
                      height: 120,
                      child: StreamBuilder<List<TelemetryHost>>(
                        stream:
                            widget.hostsStream ?? _discoveryService.hostsStream,
                        initialData: const [],
                        builder: (context, snapshot) {
                          final hosts = snapshot.data ?? [];

                          if (hosts.isEmpty) {
                            return Center(
                              child: Text(
                                isWindows ? 'Initializing local endpoint...' : 'No telemetry relays detected yet.\nEnsure your PC relay is running or enter IP below.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: CockpitPalette.of(context)
                                          .mutedColor(Colors.grey),
                                    ),
                              ),
                            );
                          }

                          return ListView.separated(
                            itemCount: hosts.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final host = hosts[index];
                              return Card(
                                child: ListTile(
                                  leading: Icon(
                                    host.isLocalhost
                                        ? Icons.computer
                                        : Icons.wifi_tethering,
                                  ),
                                  title: Text(host.name),
                                  subtitle: Text(host.address),
                                  trailing: FilledButton(
                                    onPressed: _isConnecting || _settingsLoading
                                        ? null
                                        : () => _connectToHost(host),
                                    child: Text(
                                      host.isSaved && !host.isLocalhost
                                          ? 'Reconnect'
                                          : 'Connect',
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  const Divider(
                    key: ValueKey('connection-controls-divider'),
                    height: 32,
                  ),

                  TextField(
                    controller: _passphraseController,
                    obscureText: _obscurePassphrase,
                    decoration: InputDecoration(
                      labelText: 'Telemetry passphrase',
                      hintText: 'Star Citizen Comms settings',
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: IconButton(
                        tooltip: _obscurePassphrase
                            ? 'Show passphrase'
                            : 'Hide passphrase',
                        icon: Icon(
                          _obscurePassphrase
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassphrase = !_obscurePassphrase,
                        ),
                      ),
                    ),
                    onSubmitted: (_) => _connectManual(),
                  ),
                  const SizedBox(height: 12),

                  // Manual IP Fallback
                  Text(
                    'Manual Direct Connection',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 10),
                  Builder(
                    builder: (context) {
                      final ipField = TextField(
                        controller: _ipController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Host IP (e.g. 192.168.1.42)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      );
                      final portField = TextField(
                        controller: _portController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Port',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      );
                      final linkButton = FilledButton.tonal(
                        onPressed: _isConnecting || _settingsLoading
                            ? null
                            : _connectManual,
                        child: const Text('Link'),
                      );

                      if (constraints.maxWidth - 40 < 600) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ipField,
                            const SizedBox(height: 10),
                            portField,
                            const SizedBox(height: 10),
                            linkButton,
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(flex: 3, child: ipField),
                          const SizedBox(width: 10),
                          Expanded(flex: 1, child: portField),
                          const SizedBox(width: 10),
                          linkButton,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  ExpansionTile(
                    title: Text(
                      'Connection log',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    tilePadding: EdgeInsets.zero,
                    maintainState: true,
                    onExpansionChanged: (expanded) {
                      if (expanded) _scrollLogToEnd();
                    },
                    children: [
                      Container(
                        key: const ValueKey('connection-log-panel'),
                        width: double.infinity,
                        height: 110,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Scrollbar(
                          controller: _logScrollController,
                          thumbVisibility: true,
                          child: SingleChildScrollView(
                            key: const ValueKey('connection-log'),
                            controller: _logScrollController,
                            child: SelectableText(
                              widget.log.isEmpty
                                  ? 'No connection errors.'
                                  : widget.log.join('\n'),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
