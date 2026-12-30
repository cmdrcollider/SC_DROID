import 'dart:async';
import 'dart:io';

import 'package:bonsoir/bonsoir.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'relay_configuration.dart';
import 'relay_settings.dart';
import 'relay_tray.dart';
import 'telemetry_relay.dart';

const _telemetryServiceType = '_sc-telemetry._tcp';

void main() {
  runApp(const RelayApp());
}

class RelayApp extends StatelessWidget {
  const RelayApp({super.key});

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(3),
    );
    final buttons = ButtonStyle(shape: WidgetStatePropertyAll(shape));
    return MaterialApp(
      title: 'SC_DROID Relay',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00A7A7),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(shape: shape),
        filledButtonTheme: FilledButtonThemeData(style: buttons),
        outlinedButtonTheme: OutlinedButtonThemeData(style: buttons),
        textButtonTheme: TextButtonThemeData(style: buttons),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(3)),
        ),
      ),
      home: const RelayScreen(),
    );
  }
}

class RelayScreen extends StatefulWidget {
  const RelayScreen({
    super.key,
    @visibleForTesting this.relay,
    @visibleForTesting this.settingsFile,
  });

  final TelemetryRelay? relay;
  final RelaySettingsFile? settingsFile;

  @override
  State<RelayScreen> createState() => _RelayScreenState();
}

class _RelayScreenState extends State<RelayScreen> {
  late final TelemetryRelay _relay =
      widget.relay ??
      TelemetryRelay(onError: _showError, onConnectionError: _connectionError);
  late final RelaySettingsFile _settingsFile =
      widget.settingsFile ?? RelaySettingsFile();
  final _statusScroll = ScrollController();
  final _infoScroll = ScrollController();
  final _connectionScroll = ScrollController();
  final _clientsScroll = ScrollController();
  final _dashboardScroll = ScrollController();
  final _logScroll = ScrollController();
  final _log = <String>[];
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
  bool _connected = false;
  bool _settingsLoaded = false;
  bool _logExpanded = false;
  List<RelayClient> _clients = const [];
  Future<void>? _operation;
  RelayTray? _tray;

  @override
  void initState() {
    super.initState();
    _relay.onConnectionChanged = _onConnectionChanged;
    _relay.onClientsChanged = _onClientsChanged;
    _clients = _relay.connectedClients;
    _runOperation(_start);
    if (defaultTargetPlatform == TargetPlatform.windows) {
      _tray = RelayTray(onExitRequested: _exit, onError: _onTrayError);
      unawaited(_initializeTray());
    }
  }

  Future<void> _initializeTray() async {
    try {
      await _tray!.initialize();
      if (mounted) {
        setState(() => _trayAvailable = true);
        _syncTrayIcon();
        _syncTrayClients();
      }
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
      _logMessage(message);
    }
  }

  void _showError(String message) {
    if (mounted) {
      setState(() => _error = message);
      _logMessage(message);
      _syncTrayIcon();
    }
  }

  void _onConnectionChanged(bool connected) {
    if (!mounted) return;
    _connected = connected;
    _syncTrayIcon();
  }

  void _onClientsChanged(List<RelayClient> clients) {
    if (!mounted) return;
    setState(() => _clients = clients);
    _logMessage('Active relay connections: ${clients.length}.');
    _syncTrayClients();
  }

  void _connectionError(String message) {
    debugPrint(message);
    _logMessage(message);
  }

  void _logMessage(String message) {
    if (!mounted) return;
    final now = DateTime.now();
    final time = [
      now.hour,
      now.minute,
      now.second,
    ].map((part) => part.toString().padLeft(2, '0')).join(':');
    setState(() {
      _log.add('[$time] $message');
      if (_log.length > 100) _log.removeAt(0);
    });
    if (_logExpanded) _scrollLogToEnd();
  }

  void _scrollLogToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _logScroll.hasClients) {
        _logScroll.jumpTo(_logScroll.position.maxScrollExtent);
      }
    });
  }

  RelaySettings get _currentSettings => RelaySettings(
    listenAddress: _relay.listenAddress.address,
    listenPort: _relay.listenPort,
    gameAddress: _relay.targetAddress.address,
    gamePort: _relay.targetPort,
  );

  void _applySettings(RelaySettings settings) {
    _relay.configure(
      listenAddress: InternetAddress(settings.listenAddress),
      listenPort: settings.listenPort,
      targetAddress: InternetAddress(settings.gameAddress),
      targetPort: settings.gamePort,
    );
  }

  Future<void> _validateSettings(RelaySettings settings) async {
    if (settings.listenPort != settings.gamePort) return;
    final game = InternetAddress(settings.gameAddress);
    var connectsToListener = settings.listenAddress == settings.gameAddress;
    if (settings.listenAddress == '0.0.0.0') {
      if (game.isLoopback) {
        connectsToListener = true;
      } else {
        final interfaces = await NetworkInterface.list(
          type: InternetAddressType.IPv4,
          includeLoopback: true,
          includeLinkLocal: true,
        );
        connectsToListener = interfaces.any(
          (interface) => interface.addresses.any(
            (address) => address.address == settings.gameAddress,
          ),
        );
      }
    }
    if (connectsToListener) {
      throw const FormatException(
        'The game endpoint points back to the relay listener.',
      );
    }
  }

  Future<void> _configure() async {
    if (_running || _busy || _exiting) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RelayConfigurationScreen(
          settings: _currentSettings,
          onSave: _saveSettings,
        ),
      ),
    );
  }

  Future<void> _saveSettings(RelaySettings settings) async {
    if (_running || _busy || _exiting) {
      throw StateError('Stop the relay before changing its configuration.');
    }
    setState(() => _busy = true);
    try {
      await _validateSettings(settings);
      await _settingsFile.save(settings);
      if (!mounted || _exiting) {
        throw StateError(
          'Settings were saved; restart the relay to apply them.',
        );
      }
      _applySettings(settings);
      _settingsLoaded = true;
      _logMessage('Configuration saved. Start the relay to apply it.');
    } catch (error) {
      _logMessage('Could not save settings: $error');
      rethrow;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _syncTrayIcon() {
    if (!_trayAvailable) return;
    final state = _error != null
        ? RelayTrayIconState.error
        : _connected
        ? RelayTrayIconState.connected
        : RelayTrayIconState.normal;
    unawaited(_updateTrayIcon(state));
  }

  Future<void> _updateTrayIcon(RelayTrayIconState state) async {
    try {
      await _tray!.setIconState(state);
    } catch (error) {
      _onTrayError('Could not update the system tray icon: $error');
    }
  }

  void _syncTrayClients() {
    if (!_trayAvailable) return;
    final addresses = _clients.map((client) => client.address).toSet().toList();
    unawaited(_updateTrayClients(addresses));
  }

  Future<void> _updateTrayClients(List<String> addresses) async {
    try {
      await _tray!.setClientAddresses(addresses);
    } catch (error) {
      _onTrayError('Could not update the system tray clients: $error');
    }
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
    _syncTrayIcon();
    _logMessage('Starting relay.');

    try {
      if (!_settingsLoaded) {
        final settings = await _settingsFile.load();
        if (settings != null) {
          await _validateSettings(settings);
          _applySettings(settings);
        }
        _settingsLoaded = true;
      }
      await _relay.start();
      if (!mounted) {
        await _relay.stop();
        return;
      }
      setState(() {
        _running = true;
        _status = 'Relay is listening.';
      });
      _logMessage(
        'Listening on ${_relay.listenAddress.address}:${_relay.port}; '
        'game ${_relay.targetAddress.address}:${_relay.targetPort}.',
      );
      if (_relay.listenAddress.address == '0.0.0.0') {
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
      } else {
        setState(() {
          _addresses = ['${_relay.listenAddress.address}:${_relay.port}'];
          _discovery =
              'Discovery is disabled for a specific listen IP. '
              'Use the manual address.';
        });
        _logMessage(_discovery);
        return;
      }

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
            _logMessage(_discovery);
          } else if (event is BonsoirBroadcastStoppedEvent) {
            setState(() => _discovery = 'Network discovery stopped.');
            _logMessage(_discovery);
          }
        },
        onError: (Object error) {
          if (mounted) {
            setState(() {
              _discovery = 'Discovery failed. Use the manual address below.';
              _error = 'Discovery error: $error';
            });
            _logMessage('Discovery error: $error');
            _syncTrayIcon();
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
      _logMessage('Relay startup error: $error');
      _syncTrayIcon();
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
        _logMessage('Relay stopped.');
      }
    }
  }

  @override
  void dispose() {
    _relay.onConnectionChanged = null;
    _relay.onClientsChanged = null;
    _statusScroll.dispose();
    _infoScroll.dispose();
    _connectionScroll.dispose();
    _clientsScroll.dispose();
    _dashboardScroll.dispose();
    _logScroll.dispose();
    _tray?.dispose();
    unawaited(_broadcastEvents?.cancel());
    unawaited(_broadcast?.stop());
    unawaited(_relay.stop());
    super.dispose();
  }

  Widget _section(
    String title,
    ScrollController controller,
    List<Widget> children,
  ) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Expanded(
            child: Scrollbar(
              controller: controller,
              thumbVisibility: true,
              child: SingleChildScrollView(
                key: ValueKey('relay-panel-$title'),
                controller: controller,
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: children,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final status = _section('Status', _statusScroll, [
      Text(_status, style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 8),
      Text(_discovery),
      if (_error != null) ...[
        const SizedBox(height: 12),
        Text(
          _error!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ],
      const SizedBox(height: 16),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          FilledButton(
            onPressed: _busy || _exiting
                ? null
                : () => _runOperation(_running ? _stop : _start),
            child: Text(_running ? 'Stop relay' : 'Start relay'),
          ),
          if (defaultTargetPlatform == TargetPlatform.windows)
            OutlinedButton(
              onPressed: _trayAvailable && !_exiting ? _minimizeToTray : null,
              child: const Text('Minimize to Tray'),
            ),
        ],
      ),
    ]);
    final information = _section('General information', _infoScroll, [
      const Text(
        'Trusted networks only: the passphrase, telemetry, and game '
        'controls are sent unencrypted. Do not expose this port to the '
        'internet or use it on a public network.',
      ),
      const SizedBox(height: 12),
      Text(
        '${_trayAvailable ? 'Use Minimize to Tray to hide the window in '
                  'the system tray. Normal minimization keeps it on the '
                  'taskbar. Closing it stops the relay.' : 'Minimize the '
                  'window to keep the relay running on the taskbar. '
                  'Closing it stops the relay.'} '
        'On the tablet, select the discovered PC and enter the game '
        'passphrase. If discovery fails, use a manual connection address '
        'and allow TCP ${_relay.port ?? _relay.listenPort} through Windows Firewall.',
      ),
    ]);
    final connection = _section('Configured connection', _connectionScroll, [
      OutlinedButton.icon(
        onPressed: _running || _busy || _exiting ? null : _configure,
        icon: const Icon(Icons.settings),
        label: const Text('Configure'),
      ),
      const SizedBox(height: 12),
      SelectableText(
        'Listen: ${_relay.listenAddress.address}:${_relay.port ?? _relay.listenPort}',
      ),
      SelectableText(
        'Game: ${_relay.targetAddress.address}:${_relay.targetPort}',
      ),
      const SizedBox(height: 12),
      const Text('Manual connection addresses:'),
      if (_addresses.isEmpty)
        Text(
          !_running
              ? 'Available when the relay is running.'
              : _busy
              ? 'Loading addresses...'
              : 'No IPv4 addresses found.',
        )
      else
        for (final address in _addresses) SelectableText(address),
    ]);
    final clients = _section('Connected clients', _clientsScroll, [
      if (_clients.isEmpty)
        const Text('No connected clients.')
      else ...[
        Text(
          '${_clients.length} active ${_clients.length == 1 ? 'connection' : 'connections'}',
        ),
        const SizedBox(height: 8),
        for (final client in _clients)
          SelectableText('${client.address}:${client.port}'),
      ],
      const SizedBox(height: 8),
      Text(
        'Each entry is a TCP connection through the relay to the game; '
        'a device may have more than one connection.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ]);

    return Scaffold(
      appBar: AppBar(title: const Text('SC_DROID Relay')),
      body: LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, available) {
                  if (available.maxWidth >= 620 && available.maxHeight >= 280) {
                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: status),
                                const SizedBox(height: 12),
                                Expanded(child: information),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: connection),
                                const SizedBox(height: 12),
                                Expanded(child: clients),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  final height = ((available.maxHeight - 68) / 4).clamp(
                    180.0,
                    double.infinity,
                  );
                  return Scrollbar(
                    controller: _dashboardScroll,
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      key: const ValueKey('relay-dashboard-scroll'),
                      controller: _dashboardScroll,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: height, child: status),
                          const SizedBox(height: 12),
                          SizedBox(height: height, child: information),
                          const SizedBox(height: 12),
                          SizedBox(height: height, child: connection),
                          const SizedBox(height: 12),
                          SizedBox(height: height, child: clients),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Card(
                margin: EdgeInsets.zero,
                child: ExpansionTile(
                  title: Text(
                    'Relay log',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  maintainState: true,
                  onExpansionChanged: (expanded) {
                    _logExpanded = expanded;
                    if (expanded) _scrollLogToEnd();
                  },
                  children: [
                    SizedBox(
                      height: (constraints.maxHeight * 0.25).clamp(40.0, 140.0),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Scrollbar(
                          controller: _logScroll,
                          thumbVisibility: true,
                          child: SingleChildScrollView(
                            key: const ValueKey('relay-log'),
                            controller: _logScroll,
                            child: SelectableText(
                              _log.isEmpty
                                  ? 'No log entries.'
                                  : _log.join('\n'),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
