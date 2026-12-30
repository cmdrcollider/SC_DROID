import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'dart:async';

import '../../core/network/telemetry_client.dart';
import '../../core/widgets/app_header_title.dart';
import '../../features/connection/connection_screen.dart';
import '../../generated/sc/game/telemetry/v1/api.pb.dart';
import 'telemetry_dashboard.dart';
import 'telemetry_demo.dart';
import 'widgets/dashboard_mode_switch.dart';

class TelemetryApp extends StatefulWidget {
  const TelemetryApp({super.key, @visibleForTesting this.telemetryClient});

  final TelemetryClientService? telemetryClient;

  @override
  State<TelemetryApp> createState() => _TelemetryAppState();
}

class _TelemetryAppState extends State<TelemetryApp>
    with WidgetsBindingObserver {
  static Future<void>? _wakeLockOperation;
  static const _windowsWakeChannel = MethodChannel('sc_droid/screen_wake');
  late final _telemetryClient =
      widget.telemetryClient ?? TelemetryClientService();
  final _connectionLog = <String>[];
  StreamSubscription<TelemetryStreamResponse>? _throttleSubscription;
  StreamController<TelemetryStreamResponse>? _throttleController;
  Timer? _throttleTimer;
  bool _connected = false;
  Stream<TelemetryStreamResponse>? _telemetryStream;
  bool _demoMode = false;
  DashboardMode _dashboardMode = DashboardMode.auto;
  int _streamGeneration = 0;

  void _logConnectionMessage(String message) {
    if (!mounted) return;
    final now = DateTime.now();
    final time = [
      now.hour,
      now.minute,
      now.second,
    ].map((part) => part.toString().padLeft(2, '0')).join(':');
    setState(() {
      _connectionLog.add('[$time] $message');
      if (_connectionLog.length > 100) _connectionLog.removeAt(0);
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _updateWakeLock(bool enable) {
    final operation = (_wakeLockOperation ?? Future<void>.value()).then((
      _,
    ) async {
      try {
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
          await _windowsWakeChannel.invokeMethod<void>('toggle', enable);
        } else {
          await WakelockPlus.toggle(enable: enable);
          if (await WakelockPlus.enabled != enable) {
            throw StateError('The screen wake request was not applied');
          }
        }
      } catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'telemetry dashboard',
            context: ErrorDescription(
              'while ${enable ? 'enabling' : 'disabling'} screen wake',
            ),
          ),
        );
      }
    });
    _wakeLockOperation = operation;
    unawaited(
      operation.then((_) {
        if (identical(_wakeLockOperation, operation)) _wakeLockOperation = null;
      }),
    );
  }

  bool get _inForeground {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_connected) {
      _updateWakeLock(state == AppLifecycleState.resumed);
    }
  }

  void _onConnected() {
    _cancelThrottle();
    setState(() {
      _connected = true;
      _dashboardMode = DashboardMode.auto;
      _telemetryStream = _throttleStream(_telemetryClient.subscribeTelemetry());
    });
    if (_inForeground) _updateWakeLock(true);
  }

  void _onPreviewDemo() {
    _cancelThrottle();
    setState(() {
      _connected = true;
      _demoMode = true;
      _dashboardMode = DashboardMode.auto;
      _telemetryStream = Stream<TelemetryStreamResponse>.fromIterable([
        TelemetryDemoFrame.create(),
      ]);
    });
    if (_inForeground) _updateWakeLock(true);
  }

  Stream<TelemetryStreamResponse> _throttleStream(
    Stream<TelemetryStreamResponse> source,
  ) {
    final controller = StreamController<TelemetryStreamResponse>();
    _throttleController = controller;
    final generation = ++_streamGeneration;
    TelemetryStreamResponse? latest;
    TelemetryStreamResponse? lastEmitted;
    bool hasLatest = false;

    final subscription = source.listen(
      (value) {
        if (generation != _streamGeneration || !_connected) return;
        latest = value;
        hasLatest = true;
        if (lastEmitted == null) {
          lastEmitted = value;
          controller.add(value);
        }
        _throttleTimer ??= Timer(const Duration(milliseconds: 100), () {
          _throttleTimer = null;
          if (!hasLatest || latest == lastEmitted) return;
          lastEmitted = latest;
          if (!controller.isClosed) controller.add(latest!);
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        if (generation != _streamGeneration || !_connected) return;
        final reason = _telemetryClient.describeError(error);
        unawaited(_disconnect(reason: 'Telemetry connection error: $reason'));
      },
      onDone: () {
        if (generation != _streamGeneration || !_connected) return;
        unawaited(
          _disconnect(reason: 'Telemetry connection closed by the host.'),
        );
      },
      cancelOnError: true,
    );
    _throttleSubscription = subscription;

    controller.onCancel = () {
      if (generation == _streamGeneration) {
        _throttleTimer?.cancel();
        _throttleTimer = null;
      }
      return subscription.cancel();
    };
    return controller.stream;
  }

  void _cancelThrottle() {
    _streamGeneration++;
    _throttleTimer?.cancel();
    _throttleTimer = null;
    _throttleSubscription?.cancel();
    _throttleSubscription = null;
    if (!(_throttleController?.isClosed ?? true)) {
      _throttleController?.close();
    }
    _throttleController = null;
  }

  Future<void> _disconnect({String? reason}) async {
    if (!_connected) return;
    _cancelThrottle();
    if (mounted) {
      _updateWakeLock(false);
      setState(() {
        _connected = false;
        _telemetryStream = null;
        _demoMode = false;
      });
      if (reason != null) _logConnectionMessage(reason);
    }
    try {
      await _telemetryClient.disconnect();
    } catch (error) {
      _logConnectionMessage('Could not close telemetry connection: $error');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_connected) _updateWakeLock(false);
    _cancelThrottle();
    _telemetryClient.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_connected) {
      return ConnectionScreen(
        telemetryClient: _telemetryClient,
        onConnected: _onConnected,
        onPreviewDemo: _onPreviewDemo,
        log: _connectionLog,
        onLog: _logConnectionMessage,
      );
    }

    final narrow = MediaQuery.sizeOf(context).width < 700;
    final denseNavigation = MediaQuery.sizeOf(context).width < 500;
    final compactNavigation = MediaQuery.sizeOf(context).width < 1100;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: narrow ? 8 : null,
        title: const AppHeaderTitle(),
        actions: [
          SizedBox(
            width: compactNavigation ? (denseNavigation ? 128 : 176) : 560,
            child: DashboardModeSwitch(
              selected: _dashboardMode,
              onChanged: (mode) => setState(() => _dashboardMode = mode),
              compact: compactNavigation,
              dense: denseNavigation,
              showDesigner: true,
            ),
          ),
          IconButton(
            tooltip: 'Disconnect',
            onPressed: _disconnect,
            constraints: narrow
                ? const BoxConstraints.tightFor(width: 40)
                : null,
            icon: const Icon(Icons.link_off),
          ),
        ],
      ),
      body: StreamBuilder<TelemetryStreamResponse>(
        stream: _telemetryStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Telemetry stream error:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Waiting for the first telemetry frame'),
                ],
              ),
            );
          }

          return TelemetryDashboard(
            frame: snapshot.data!,
            telemetryClient: _telemetryClient,
            demoMode: _demoMode,
            mode: _dashboardMode,
          );
        },
      ),
    );
  }
}
