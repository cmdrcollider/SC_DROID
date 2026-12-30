import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid/core/network/telemetry_client.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout.dart';
import 'package:sc_droid/features/telemetry/dashboard_widget_sizing.dart';
import 'package:sc_droid/features/telemetry/telemetry_demo.dart';
import 'package:sc_droid/features/telemetry/widgets/auto_dashboard_panels.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_card.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_catalog.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_grid.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_metadata.dart';
import 'package:sc_droid/features/telemetry/widgets/systems_dashboard_panel.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/api.pb.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/types.pb.dart';

void main() {
  testWidgets('one-row frame controls fit without clipping and remain usable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1152, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = WeaponSettingsController();
    addTearDown(controller.dispose);
    final telemetry = TelemetryDemoFrame.create();
    telemetry.weapons.settings = WeaponsSettings();
    telemetry.actor.state
      ..locomotion = ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED
      ..crewRole = ActorCrewRole.ACTOR_CREW_ROLE_PILOT;
    controller.updateWeapons(telemetry.weapons);
    final sent = <String>[];
    final layout = DashboardLayout.grid(
      framePadding: 2,
      frameMargin: 2,
      canvas: DashboardPanel(
        id: dashboardCanvasId,
        title: 'Canvas',
        controlIds: [
          'system-face-1',
          'weapon-gimbals',
          'annunciator-pwr',
          'annunciator-cool',
          'countermeasure-decoy',
          'system-face-2',
          'powerplants',
        ],
        controlPlacements: const {
          'system-face-1': DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 4,
            rowSpan: 1,
          ),
          'weapon-gimbals': DashboardGridPlacement(
            column: 4,
            row: 0,
            columnSpan: 8,
            rowSpan: 1,
          ),
          'annunciator-pwr': DashboardGridPlacement(
            column: 12,
            row: 0,
            columnSpan: 3,
            rowSpan: 1,
          ),
          'annunciator-cool': DashboardGridPlacement(
            column: 0,
            row: 1,
            columnSpan: 1,
            rowSpan: 1,
          ),
          'countermeasure-decoy': DashboardGridPlacement(
            column: 1,
            row: 1,
            columnSpan: 8,
            rowSpan: 1,
          ),
          'system-face-2': DashboardGridPlacement(
            column: 0,
            row: 2,
            columnSpan: 2,
            rowSpan: 2,
          ),
          'powerplants': DashboardGridPlacement(
            column: 2,
            row: 2,
            columnSpan: 3,
            rowSpan: 1,
          ),
        },
      ),
      frames: [
        DashboardFrame(
          id: 'frame',
          title: 'Frame',
          bounds: const DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 16,
            rowSpan: 5,
          ),
        ),
      ],
    );
    final saved = layout.toXml();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardControlGrid(
            panel: layout.canvas,
            layout: layout,
            area: DashboardGridArea.canvas,
            editing: false,
            frameBuilder: (_, _) => const ColoredBox(color: Colors.black),
            controlBuilder: (id) => DashboardControlCard(
              controlId: id,
              frame: telemetry,
              actions: [
                TriggerableAction(
                  actionName: 'v_weapon_gimbals_state_set_locked',
                ),
              ],
              loadingActions: false,
              actionError: null,
              onRefreshActions: () async {},
              telemetryClient: TelemetryClientService(),
              weaponSettingsController: controller,
              onTriggerFlightCommand: (action, _) async {
                sent.add(action.actionName);
                return TriggerGameActionResponse(
                  status: TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK,
                );
              },
            ),
            onChanged: (_, _) {},
          ),
        ),
      ),
    );
    Finder tile(String id) =>
        find.byKey(ValueKey('grid-control-dashboard-canvas-$id'));
    void expectInside(Finder child, Finder parent) {
      final outer = tester.getRect(parent);
      final inner = tester.getRect(child);
      expect(inner.left, greaterThanOrEqualTo(outer.left - 0.01));
      expect(inner.top, greaterThanOrEqualTo(outer.top - 0.01));
      expect(inner.right, lessThanOrEqualTo(outer.right + 0.01));
      expect(inner.bottom, lessThanOrEqualTo(outer.bottom + 0.01));
    }

    final face = tile('system-face-1');
    final weapon = tile('weapon-gimbals');
    expectInside(find.descendant(of: face, matching: find.text('82%')), face);
    expectInside(
      find.descendant(of: weapon, matching: find.text('GIMBALS LOCKED')),
      weapon,
    );
    final toggle = find.descendant(
      of: weapon,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.constraints?.maxWidth == 38 &&
            widget.constraints?.maxHeight == 20,
      ),
    );
    expect(toggle, findsOneWidget);
    expectInside(toggle, weapon);
    for (final id in [
      'system-face-1',
      'weapon-gimbals',
      'annunciator-pwr',
      'annunciator-cool',
      'countermeasure-decoy',
      'system-face-2',
      'powerplants',
    ]) {
      expect(
        find.descendant(of: tile(id), matching: find.byType(Scrollable)),
        findsNothing,
        reason: id,
      );
    }
    expectInside(
      find.descendant(
        of: tile('annunciator-cool'),
        matching: find.text('COOL'),
      ),
      tile('annunciator-cool'),
    );
    expectInside(
      find.descendant(of: tile('system-face-2'), matching: find.text('72%')),
      tile('system-face-2'),
    );
    expect(
      tester.getSize(weapon).width + 6,
      closeTo((tester.getSize(face).width + 6) * 2, 0.01),
    );
    final frame = tester.getRect(
      find.byKey(const ValueKey('grid-frame-frame')),
    );
    final annunciator = tester.getRect(tile('annunciator-pwr'));
    final contentWidth = frame.width - 10;
    expect(
      frame.right - annunciator.right,
      closeTo(5 + contentWidth / 16 + 3, 0.01),
    );
    final contentHeight = frame.height - 34;
    expect(
      frame.bottom - tester.getRect(tile('countermeasure-decoy')).bottom,
      closeTo(7 + contentHeight * 3 / 5, 0.01),
    );
    expect(
      frame.bottom,
      lessThan(tester.getRect(find.byType(DashboardControlGrid)).bottom - 100),
    );
    await tester.tap(toggle);
    await tester.pump();
    expect(sent, ['v_weapon_gimbals_state_set_locked']);
    expect(layout.toXml(), saved);
    expect(tester.takeException(), isNull);
  });

  test('factory placements, source categories and XML survive round trip', () {
    final panel = createSystemsDashboardPanel(id: 'my-systems');
    final placements = panel.resolveControlPlacements(3);
    expect(placements.keys.toSet(), systemsDashboardControls.keys.toSet());
    for (final entry in placements.entries) {
      expect(entry.value.fits(entry.key, DashboardGridArea.body), isTrue);
      expect(
        findDashboardControlSpec(entry.key)?.group,
        systemsDashboardControls[entry.key]!.group,
      );
      expect(metadataFor(entry.key).name, isNotEmpty);
      for (final other in placements.entries.where((e) => e.key != entry.key)) {
        expect(entry.value.overlaps(other.value), isFalse);
      }
    }
    final layout = DashboardLayout([panel]);
    final restored = DashboardLayout.fromXml(layout.toXml());
    expect(restored.frames.single.id, 'my-systems');
    expect(restored.canvas.controlIds, panel.controlIds);
    for (final id in panel.controlIds) {
      final a = layout.canvas.controlPlacements[id]!;
      final b = restored.canvas.controlPlacements[id]!;
      expect(
        [b.column, b.row, b.columnSpan, b.rowSpan],
        [a.column, a.row, a.columnSpan, a.rowSpan],
      );
    }
  });

  testWidgets('factory renders independently routed compact demo readings', (
    tester,
  ) async {
    final frame = TelemetryDemoFrame.create();
    final panel = createSystemsDashboardPanel();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 420,
            height: 300,
            child: DashboardControlGrid(
              panel: panel,
              editing: false,
              controlBuilder: (id) => DashboardControlCard(
                controlId: id,
                frame: frame,
                actions: const [],
                loadingActions: false,
                actionError: null,
                onRefreshActions: () async {},
                telemetryClient: TelemetryClientService(),
              ),
              onChanged: (_, _) {},
            ),
          ),
        ),
      ),
    );
    for (final text in [
      'SHLD',
      '76%',
      'FWD',
      '82%',
      'STBD',
      '72%',
      'AFT',
      '71%',
      'PORT',
      '79%',
      'HULL',
      '91%',
      'H2',
      '73%',
      'QT',
      '58%',
      'BOOST',
      '64%',
      'MASTER',
      'SCM',
      'SPOOL',
      '100%',
      'CAL',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.byKey(const ValueKey('shield-visualization')), findsOneWidget);
    for (final label in [
      'Forward shield: 82%',
      'Starboard shield: 72%',
      'Aft shield: 71%',
      'Port shield: 79%',
      'Quantum spool: 100%',
      'Quantum calibration: 82%',
    ]) {
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.label == label,
        ),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('face configurations and absent telemetry remain explicit', (
    tester,
  ) async {
    Future<void> render(VehicleState? vehicle) async {
      final frame = vehicle == null
          ? TelemetryStreamResponse()
          : TelemetryStreamResponse(vehicle: VehicleFrame(state: vehicle));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                for (final id in [
                  'system-face-1',
                  'system-face-2',
                  'system-face-3',
                  'system-face-4',
                  'system-shield',
                  'system-hydrogen',
                  'system-master',
                  'system-shield-graphic',
                ])
                  SizedBox(
                    width: 180,
                    height: id == 'system-shield-graphic' ? 110 : 34,
                    child: DashboardControlCard(
                      controlId: id,
                      frame: frame,
                      actions: const [],
                      loadingActions: false,
                      actionError: null,
                      onRefreshActions: () async {},
                      telemetryClient: TelemetryClientService(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    await render(null);
    expect(find.text('FWD'), findsOneWidget);
    expect(find.text('--'), findsNWidgets(6));
    expect(find.text('UNAVAILABLE'), findsOneWidget);
    await render(VehicleState(shields: VehicleShields(faces: [0.6])));
    expect(find.text('BUBBLE'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('FACE 2'), findsOneWidget);
    await render(VehicleState(shields: VehicleShields(faces: [0.3, 0.8])));
    expect(find.text('FWD'), findsOneWidget);
    expect(find.text('AFT'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
    await render(VehicleState(shields: VehicleShields(faces: [0.1, 0.2, 0.3])));
    expect(find.text('FACE 3'), findsOneWidget);
    expect(find.text('30%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact controls can be moved and resized on the grid', (
    tester,
  ) async {
    final panel = createSystemsDashboardPanel();
    Map<String, DashboardGridPlacement>? changed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 480,
            height: 500,
            child: DashboardControlGrid(
              panel: panel,
              editing: true,
              controlBuilder: (id) => Text(id),
              onChanged: (_, placements) => changed = placements,
            ),
          ),
        ),
      ),
    );
    final control = find.byKey(
      const ValueKey('grid-control-systems-system-shield'),
    );
    final gesture = await tester.startGesture(
      tester.getTopLeft(control) + const Offset(10, 2),
    );
    await gesture.moveBy(const Offset(25, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(125, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(changed, isNotNull);
    expect(changed!['system-shield']!.column, greaterThan(0));
    changed = null;
    final handle = find.byKey(
      const ValueKey('resize-control-systems-system-hull'),
    );
    await tester.drag(handle, const Offset(0, 45));
    await tester.pumpAndSettle();
    expect(changed, isNotNull);
    expect(changed!['system-hull']!.rowSpan, greaterThan(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'one-row location and quantum controls retain at least 24 pixels',
    (tester) async {
      final panel = DashboardPanel(
        id: 'locations',
        title: 'Locations',
        controlIds: [
          'location',
          'jurisdiction',
          'armistice_zone',
          'quantum-destination',
          'quantum-eta',
          'quantum-distance',
        ],
        controlPlacements: {
          for (final (index, id) in [
            'location',
            'jurisdiction',
            'armistice_zone',
            'quantum-destination',
            'quantum-eta',
            'quantum-distance',
          ].indexed)
            id: DashboardGridPlacement(
              column: 0,
              row: index,
              columnSpan: 8,
              rowSpan: 1,
            ),
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardControlGrid(
              panel: panel,
              editing: false,
              controlBuilder: (id) => SizedBox(height: 24, child: Text(id)),
              onChanged: (_, _) {},
            ),
          ),
        ),
      );
      for (final id in panel.controlIds) {
        expect(
          panel.controlPlacements[id]!.fits(id, DashboardGridArea.body),
          isTrue,
        );
        expect(
          tester
              .getSize(find.byKey(ValueKey('grid-control-locations-$id')))
              .height,
          greaterThanOrEqualTo(24),
        );
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('command rows are compact without changing legacy minimums', (
    tester,
  ) async {
    final panel = DashboardPanel(
      id: 'command-test',
      title: 'Commands',
      controlIds: ['command-ping', 'speed'],
      controlPlacements: const {
        'command-ping': DashboardGridPlacement(
          column: 0,
          row: 0,
          columnSpan: 8,
          rowSpan: 2,
        ),
        'speed': DashboardGridPlacement(
          column: 0,
          row: 2,
          columnSpan: 8,
          rowSpan: 4,
        ),
      },
    );
    final frame = TelemetryDemoFrame.create();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 320,
              height: 200,
              child: DashboardControlGrid(
                panel: panel,
                editing: false,
                controlBuilder: (id) => DashboardControlCard(
                  controlId: id,
                  frame: frame,
                  actions: const [],
                  loadingActions: false,
                  actionError: null,
                  onRefreshActions: () async {},
                  telemetryClient: TelemetryClientService(),
                ),
                onChanged: (_, _) {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      tester
          .getSize(
            find.byKey(
              const ValueKey('grid-control-command-test-command-ping'),
            ),
          )
          .height,
      42,
    );
    expect(
      tester
          .getSize(
            find.byKey(const ValueKey('grid-control-command-test-speed')),
          )
          .height,
      84,
    );
    expect(tester.takeException(), isNull);
  });
}
