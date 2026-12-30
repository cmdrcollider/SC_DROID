import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid/core/network/telemetry_client.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout.dart';
import 'package:sc_droid/features/telemetry/telemetry_dashboard.dart';
import 'package:sc_droid/features/telemetry/telemetry_demo.dart';
import 'package:sc_droid/features/telemetry/widgets/actor_controls.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_mode_switch.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/api.pb.dart';

import 'shown_layout.dart';

class _Client extends TelemetryClientService {
  @override
  Future<ListTriggerableActionsResponse> listTriggerableActions() async =>
      ListTriggerableActionsResponse();
}

class _LayoutFile extends DashboardLayoutFile {
  _LayoutFile(this.layout);

  final DashboardLayout? layout;

  @override
  Future<DashboardLayout?> load() async => layout;
}

void main() {
  testWidgets('location controls show individual live label and value rows', (
    tester,
  ) async {
    final frame = TelemetryDemoFrame.create();
    Widget showFrame({double width = 350}) => MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            for (final id in ['location', 'jurisdiction', 'armistice_zone'])
              SizedBox(
                width: width,
                child: ActorControlCard(controlId: id, frame: frame),
              ),
          ],
        ),
      ),
    );

    await tester.pumpWidget(showFrame());
    for (final (label, value) in [
      ('LOCATION', 'Stanton / MicroTech / New Babbage'),
      ('JURISDICTION', 'microTech Security'),
      ('ARMISTICE', 'ACTIVE'),
    ]) {
      expect(find.text(label), findsOneWidget);
      expect(find.text(value), findsOneWidget);
      final labelRect = tester.getRect(find.text(label));
      final valueRect = tester.getRect(find.text(value));
      expect(valueRect.left, greaterThan(labelRect.left));
      expect(valueRect.center.dy, closeTo(labelRect.center.dy, 1));
    }

    frame.actor.state.location.armisticeZone = false;
    await tester.pumpWidget(showFrame());
    expect(find.text('INACTIVE'), findsOneWidget);
    await tester.pumpWidget(showFrame(width: 60));
    expect(tester.takeException(), isNull);
    frame.actor.state.clearLocation();
    await tester.pumpWidget(showFrame());
    expect(find.text('--'), findsNWidgets(3));
    frame.clearActor();
    await tester.pumpWidget(showFrame());
    expect(find.text('--'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('new layout includes independently placed location rows', (
    tester,
  ) async {
    final client = _Client();
    Future<void> showLayout(DashboardLayout? saved) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelemetryDashboard(
              key: UniqueKey(),
              frame: TelemetryDemoFrame.create(),
              telemetryClient: client,
              layoutFile: _LayoutFile(saved),
              mode: DashboardMode.designer,
              demoMode: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await showLayout(null);
    final layout = shownLayout(tester);
    List<DashboardGridPlacement> within(String frameId, List<String> ids) {
      final bounds = layout.frames
          .singleWhere((frame) => frame.id == frameId)
          .bounds;
      final placements = [
        for (final id in ids) layout.canvas.controlPlacements[id]!,
      ];
      expect(placements.every(bounds.contains), isTrue, reason: frameId);
      return placements;
    }

    void expectStacked(List<DashboardGridPlacement> placements) {
      placements.sort((a, b) => a.row.compareTo(b.row));
      for (var index = 1; index < placements.length; index++) {
        final above = placements[index - 1];
        expect(placements[index].column, above.column);
        expect(placements[index].columnSpan, above.columnSpan);
        expect(placements[index].row, above.row + above.rowSpan);
      }
    }

    expect(
      layout.frames.singleWhere((frame) => frame.id == 'actor-location').title,
      'Location',
    );
    expectStacked(
      within('actor-location', ['location', 'jurisdiction', 'armistice_zone']),
    );
    expectStacked(
      within('quantum-travel', [
        'quantum-destination',
        'quantum-eta',
        'quantum-distance',
      ]),
    );
    final commandsFrame = layout.frames
        .singleWhere((frame) => frame.id == 'flight-commands')
        .bounds;
    final commands = layout.canvas.controlPlacements.entries
        .where((entry) => commandsFrame.contains(entry.value))
        .toList();
    expect(commands.length, 16);
    expect(
      commands.map((entry) => entry.key),
      containsAll(['command-lights', 'command-gear', 'command-eject']),
    );
    expect(commands.map((entry) => entry.value.column).toSet(), hasLength(4));
    expect(commands.map((entry) => entry.value.row).toSet(), hasLength(4));

    final saved = DashboardLayout([
      DashboardPanel(id: 'saved', title: 'Saved'),
    ]);
    await showLayout(saved);
    expect(shownLayout(tester).frames.map((frame) => frame.id), ['saved']);
    expect(tester.takeException(), isNull);
  });
}
