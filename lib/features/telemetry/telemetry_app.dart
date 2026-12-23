import 'package:material_ui/material_ui.dart';

import 'dart:async';

import '../../core/network/telemetry_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_version_title.dart';
import '../../features/connection/connection_screen.dart';
import '../../generated/sc/game/telemetry/v1/api.pb.dart';
import 'telemetry_dashboard.dart';
import 'telemetry_demo.dart';

class TelemetryApp extends StatefulWidget {
  const TelemetryApp({super.key});

  @override
  State<TelemetryApp> createState() => _TelemetryAppState();
}

class _TelemetryAppState extends State<TelemetryApp> {
  final _telemetryClient = TelemetryClientService();
  StreamSubscription<TelemetryStreamResponse>? _throttleSubscription;
  StreamController<TelemetryStreamResponse>? _throttleController;
  Timer? _throttleTimer;
  bool _connected = false;
  Stream<TelemetryStreamResponse>? _telemetryStream;
  bool _demoMode = false;

  void _onConnected() {
    _cancelThrottle();
    setState(() {
      _connected = true;
      _telemetryStream = _throttleStream(_telemetryClient.subscribeTelemetry());
    });
  }

  void _onPreviewDemo() {
    _cancelThrottle();
    setState(() {
      _connected = true;
      _demoMode = true;
      _telemetryStream = Stream<TelemetryStreamResponse>.fromIterable([
        TelemetryDemoFrame.create(),
      ]);
    });
  }

  Stream<TelemetryStreamResponse> _throttleStream(
    Stream<TelemetryStreamResponse> source,
  ) {
    final controller = StreamController<TelemetryStreamResponse>();
    _throttleController = controller;
    TelemetryStreamResponse? latest;
    TelemetryStreamResponse? lastEmitted;
    bool hasLatest = false;

    _throttleSubscription = source.listen(
      (value) {
        latest = value;
        hasLatest = true;
        if (lastEmitted == null) {
          lastEmitted = value;
          controller.add(value);
        }
        _throttleTimer ??= Timer.periodic(const Duration(milliseconds: 100), (
          _,
        ) {
          if (!hasLatest || latest == lastEmitted) return;
          lastEmitted = latest;
          if (!controller.isClosed) controller.add(latest!);
        });
      },
      onError: controller.addError,
      onDone: () {
        _throttleTimer?.cancel();
        _throttleTimer = null;
        if (hasLatest && latest != lastEmitted) {
          if (!controller.isClosed) controller.add(latest!);
        }
        controller.close();
      },
    );

    controller.onCancel = () {
      _throttleTimer?.cancel();
      _throttleTimer = null;
      return _throttleSubscription?.cancel();
    };
    return controller.stream;
  }

  void _cancelThrottle() {
    _throttleTimer?.cancel();
    _throttleTimer = null;
    _throttleSubscription?.cancel();
    _throttleSubscription = null;
    if (!(_throttleController?.isClosed ?? true)) {
      _throttleController?.close();
    }
    _throttleController = null;
  }

  Future<void> _disconnect() async {
    _cancelThrottle();
    await _telemetryClient.disconnect();
    if (mounted) {
      setState(() {
        _connected = false;
        _telemetryStream = null;
        _demoMode = false;
      });
    }
  }

  @override
  void dispose() {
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
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: AppVersionTitle(title: 'SC_DROID // TELEMETRY')),
            ThemeSelector(),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Disconnect',
            onPressed: _disconnect,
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
          );
        },
      ),
    );
  }
}
