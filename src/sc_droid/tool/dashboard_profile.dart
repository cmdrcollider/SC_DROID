import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:sc_droid/core/network/telemetry_client.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout.dart';
import 'package:sc_droid/features/telemetry/telemetry_dashboard.dart';
import 'package:sc_droid/features/telemetry/telemetry_demo.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_mode_switch.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/api.pb.dart';

class DemoClient extends TelemetryClientService {
  @override
  Future<ListTriggerableActionsResponse> listTriggerableActions() async =>
      ListTriggerableActionsResponse();
}

class EmptyLayout extends DashboardLayoutFile {
  @override
  Future<DashboardLayout?> load() async => null;
}

void main() => runApp(const MaterialApp(home: ProfileDashboard()));

class ProfileDashboard extends StatefulWidget {
  const ProfileDashboard({super.key});
  @override
  State<ProfileDashboard> createState() => _ProfileDashboardState();
}

class _ProfileDashboardState extends State<ProfileDashboard> {
  static const mode = String.fromEnvironment(
    'DASHBOARD_PROFILE_MODE',
    defaultValue: 'designer',
  );
  final client = DemoClient();
  final layout = EmptyLayout();
  final samples = <FrameTiming>[];
  final started = DateTime.now();
  var frame = TelemetryDemoFrame.create();
  Timer? timer;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(record);
    timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final elapsed = DateTime.now().difference(started);
      if (elapsed >= const Duration(seconds: 16)) {
        report();
        return;
      }
      setState(() {
        frame = frame.deepCopy();
        frame.game.debug.fps += 0.1;
      });
    });
  }

  void record(List<FrameTiming> timings) {
    if (DateTime.now().difference(started) >= const Duration(seconds: 3)) {
      samples.addAll(timings);
    }
  }

  void report() {
    timer?.cancel();
    if (samples.isEmpty) {
      stderr.writeln('No frame timing samples received');
      exit(1);
    }
    final builds = samples.map((e) => e.buildDuration.inMicroseconds).toList()
      ..sort();
    final rasters = samples.map((e) => e.rasterDuration.inMicroseconds).toList()
      ..sort();
    int percentile(List<int> values, double p) =>
        values[((values.length - 1) * p).round()];
    stdout.writeln(
      'PROFILE mode=$mode samples=${samples.length} '
      'build_us_p50=${percentile(builds, 0.50)} '
      'build_us_p95=${percentile(builds, 0.95)} '
      'build_us_max=${builds.last} '
      'raster_us_p50=${percentile(rasters, 0.50)} '
      'raster_us_p95=${percentile(rasters, 0.95)} '
      'raster_us_max=${rasters.last}',
    );
    exit(0);
  }

  @override
  void dispose() {
    timer?.cancel();
    SchedulerBinding.instance.removeTimingsCallback(record);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TelemetryDashboard(
      frame: frame,
      telemetryClient: client,
      layoutFile: layout,
      demoMode: true,
      mode: mode == 'auto' ? DashboardMode.auto : DashboardMode.designer,
    ),
  );
}
