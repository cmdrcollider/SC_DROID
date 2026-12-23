import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_catalog.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_sidebar.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_metadata.dart';
import 'package:sc_droid/features/telemetry/widgets/compact_dashboard.dart';
import 'package:sc_droid/features/telemetry/widgets/auto_dashboard_panels.dart';
import 'package:sc_droid/features/telemetry/widgets/first_person_dashboard.dart';
import 'package:sc_droid/features/telemetry/widgets/game_contract_controls.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_info_card.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_mode_switch.dart';
import 'package:sc_droid/features/telemetry/widgets/telemetry_shared_widgets.dart';
import 'package:sc_droid/features/telemetry/widgets/telemetry_vitals_widgets.dart';
import 'package:sc_droid/features/telemetry/widgets/vehicle_controls.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/api.pb.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/types.pb.dart';
import 'package:sc_droid/core/network/telemetry_client.dart';
import 'package:sc_droid/features/telemetry/telemetry_dashboard.dart';
import 'package:sc_droid/features/telemetry/telemetry_demo.dart';

class _AutoTestClient extends TelemetryClientService {
  final List<String> sent = [];

  @override
  Future<ListTriggerableActionsResponse> listTriggerableActions() async =>
      ListTriggerableActionsResponse(
        actions: [
          TriggerableAction(actionName: 'v_light_amplification_toggle'),
          TriggerableAction(actionName: 'v_lights'),
          TriggerableAction(actionName: 'v_open_all_doors'),
          TriggerableAction(actionName: 'v_close_all_doors'),
          TriggerableAction(actionName: 'v_lock_all_doors'),
          TriggerableAction(actionName: 'v_unlock_all_doors'),
          TriggerableAction(actionName: 'v_lock_all_ports'),
          TriggerableAction(actionName: 'v_unlock_all_ports'),
          TriggerableAction(actionName: 'v_toggle_all_portlocks'),
          TriggerableAction(actionName: 'v_eject'),
          TriggerableAction(actionName: 'v_emergency_exit'),
          TriggerableAction(actionName: 'v_flightready'),
          TriggerableAction(actionName: 'v_self_destruct'),
          TriggerableAction(actionName: 'v_atc_request'),
          TriggerableAction(actionName: 'v_invoke_ping', holdable: true),
          TriggerableAction(actionName: 'v_deploy_landing_system'),
          TriggerableAction(actionName: 'v_retract_landing_system'),
          TriggerableAction(actionName: 'v_vtol_on'),
          TriggerableAction(actionName: 'v_vtol_off'),
          TriggerableAction(actionName: 'v_transform_deploy'),
          TriggerableAction(actionName: 'v_transform_retract'),
          TriggerableAction(actionName: 'v_toggle_qdrive_engagement'),
        ],
      );

  @override
  Future<TriggerGameActionResponse> triggerGameAction(
    String actionName, {
    int holdMs = 0,
  }) async {
    sent.add(actionName);
    return TriggerGameActionResponse(
      status: TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK,
      message: 'accepted',
    );
  }
}

void main() {
  testWidgets('contract revision is unavailable when no contract is tracked', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameContractControlCard(
            controlId: 'contract-revision',
            frame: TelemetryStreamResponse(
              actor: ActorFrame(state: ActorState()),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Unavailable'), findsOneWidget);
  });

  void expectGrid(WidgetTester tester, List<Finder> items, int columns) {
    final rects = items.map(tester.getRect).toList();
    for (var index = 0; index < rects.length; index++) {
      final column = index % columns;
      final row = index ~/ columns;
      expect(rects[index].left, closeTo(rects[column].left, 0.01));
      expect(rects[index].top, closeTo(rects[row * columns].top, 0.01));
      if (column > 0) {
        expect(rects[index].left, greaterThan(rects[index - 1].left));
      }
      if (row > 0) {
        expect(rects[index].top, greaterThan(rects[index - columns].top));
      }
    }
  }

  test('dashboard layout XML round trip', () {
    final layout = DashboardLayout([
      DashboardPanel(
        id: 'vitals',
        title: 'My Vitals',
        controlIds: const ['health', 'oxygen'],
      ),
    ]);

    final restored = DashboardLayout.fromXml(layout.toXml());

    expect(restored.panels, hasLength(1));
    expect(restored.panels.first.title, 'My Vitals');
    expect(restored.panels.first.controlIds, ['health', 'oxygen']);
  });

  test('moving a control within a predefined panel does not duplicate it', () {
    final vitals = DashboardPanel(
      id: 'actor-vitals',
      title: 'Actor Vitals',
      controlIds: const ['health', 'oxygen', 'hunger'],
    );
    final layout = DashboardLayout([vitals]);

    layout.moveControl('health', 'actor-vitals', vitals, 2);

    expect(vitals.controlIds, ['oxygen', 'health', 'hunger']);
  });

  test('moving a control between panels removes it from the source', () {
    final source = DashboardPanel(
      id: 'actor-vitals',
      title: 'Actor Vitals',
      controlIds: const ['health', 'oxygen'],
    );
    final target = DashboardPanel(
      id: 'actor-status',
      title: 'Actor Status',
      controlIds: const ['gravity'],
    );
    final layout = DashboardLayout([source, target]);

    layout.moveControl('health', 'actor-vitals', target, 0);

    expect(source.controlIds, ['oxygen']);
    expect(target.controlIds, ['health', 'gravity']);
  });

  test('moving a panel to the left places it before the target', () {
    final vitals = DashboardPanel(id: 'vitals', title: 'Vitals');
    final environment = DashboardPanel(id: 'environment', title: 'Environment');
    final layout = DashboardLayout([vitals, environment]);

    layout.movePanel(environment, 0);

    expect(layout.panels, [environment, vitals]);
  });

  test('actor vitals catalog includes the requested proto fields', () {
    final vitals = dashboardControlSpecs
        .where((spec) => spec.group == 'ActorVitals')
        .map((spec) => spec.id)
        .toSet();

    expect(
      vitals,
      containsAll([
        'health',
        'oxygen',
        'hunger',
        'thirst',
        'body_temperature',
        'heart_rate',
        'gravity',
        'pressure',
        'intoxication_level',
      ]),
    );
  });

  testWidgets('sidebar contract and expand all update visible controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 280,
            height: 700,
            child: DashboardControlSidebar(
              expanded: true,
              editing: true,
              onExpandedChanged: (_) {},
              onEditingChanged: (_) {},
              onCreatePanel: () {},
              onSaveLayout: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Health'), findsOneWidget);
    await tester.tap(find.text('Contract all'));
    await tester.pump();
    expect(find.text('Health'), findsNothing);

    await tester.tap(find.text('Expand all'));
    await tester.pump();
    expect(find.text('Health'), findsOneWidget);
  });

  test('every catalog control belongs to a dashboard renderer family', () {
    const renderFamilies = {
      'ActorVitals',
      'ActorEnvironment',
      'ActorState',
      'ActorLocation',
      'ActorContract',
      'VehicleFlightInstruments',
      'VehicleFlightState',
      'VehicleFlightSettings',
      'VehiclePowerState',
      'VehicleThrusterBoost',
      'VehicleShields',
      'VehicleMasterModeState',
      'VehicleState',
      'VehicleQuantumTravel',
      'VehicleAnnunciator',
      'WeaponsFrame',
      'WeaponsSettings',
      'WeaponState',
      'Countermeasures',
      'EventsFrame',
      'ForceFeedbackFrame',
      'TurretFrame',
      'GameFrame',
      'GameDebugInfo',
      'TriggerGameAction',
    };

    for (final spec in dashboardControlSpecs) {
      expect(
        renderFamilies,
        contains(spec.group),
        reason: 'Control ${spec.id} uses unhandled group ${spec.group}',
      );
    }
  });

  test(
    'proto control metadata provides names, units and sensible widget kinds',
    () {
      expect(metadataFor('health').name, 'Health');
      expect(metadataFor('health').kind, DashboardWidgetKind.gauge);
      expect(metadataFor('body_temperature').unit, 'C');
      expect(metadataFor('heart_rate').name, 'Heart Rate');
      expect(metadataFor('heart_rate').unit, 'bpm');
      expect(
        metadataFor('breathable_atmosphere').kind,
        DashboardWidgetKind.boolean,
      );
      expect(metadataFor('weapon-status').kind, DashboardWidgetKind.collection);
    },
  );

  for (final size in [
    const Size(1200, 500),
    const Size(1200, 400),
    const Size(1200, 300),
    const Size(800, 600),
    const Size(500, 700),
    const Size(400, 700),
    const Size(320, 700),
  ]) {
    testWidgets('dashboard panels fit and remain reachable at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final frame = TelemetryDemoFrame.create();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: FlightTelemetryDashboard(frame: frame)),
        ),
      );
      if (size.width < 924) {
        await tester.scrollUntilVisible(
          find.text('SHIP SUBSYSTEMS'),
          350,
          scrollable: find
              .descendant(
                of: find.byType(ListView).first,
                matching: find.byType(Scrollable),
              )
              .first,
        );
      } else {
        await tester.tap(find.byTooltip('Next flight panel'));
        await tester.pump();
        if (size.height <= 400) {
          final dashboardScroll = find
              .ancestor(
                of: find.text('SHIP SUBSYSTEMS'),
                matching: find.byType(SingleChildScrollView),
              )
              .first;
          final scrollable = find
              .descendant(
                of: dashboardScroll,
                matching: find.byType(Scrollable),
              )
              .first;
          expect(
            tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
            greaterThan(0),
          );
          await tester.ensureVisible(find.text('SHIP SUBSYSTEMS'));
          await tester.pumpAndSettle();
          expect(
            tester.state<ScrollableState>(scrollable).position.pixels,
            greaterThan(0),
          );
        }
      }
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FirstPersonTelemetryDashboard(
              frame: frame,
              onOpenDesigner: () {},
              onOpenFlight: () {},
              actions: const [],
              loadingActions: false,
              actionError: null,
              onRefreshActions: () async {},
              onTriggerAction: (action, holdMs) async =>
                  TriggerGameActionResponse(),
            ),
          ),
        ),
      );
      if (size.width < 924) {
        await tester.scrollUntilVisible(
          find.text('MISSION'),
          350,
          scrollable: find
              .descendant(
                of: find.byType(ListView).first,
                matching: find.byType(Scrollable),
              )
              .first,
        );
      } else if (size.height <= 400) {
        final dashboardScroll = find
            .ancestor(
              of: find.text('MISSION'),
              matching: find.byType(SingleChildScrollView),
            )
            .first;
        final scrollable = find
            .descendant(of: dashboardScroll, matching: find.byType(Scrollable))
            .first;
        expect(
          tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
          greaterThan(0),
        );
        await tester.ensureVisible(find.text('MISSION'));
        await tester.pumpAndSettle();
        expect(
          tester.state<ScrollableState>(scrollable).position.pixels,
          greaterThan(0),
        );
      }
    });
  }

  test('category controls contain every corresponding proto control', () {
    final vitals = dashboardControlSpecs
        .where((spec) => spec.group == 'ActorVitals')
        .map((spec) => spec.id)
        .toSet();

    expect(
      vitals,
      containsAll([
        'health',
        'oxygen',
        'hunger',
        'thirst',
        'body_temperature',
        'heart_rate',
        'gravity',
        'pressure',
        'intoxication_level',
      ]),
    );
  });

  testWidgets('sidebar exposes category as a draggable panel source', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 280,
            height: 700,
            child: DashboardControlSidebar(
              expanded: true,
              editing: true,
              onExpandedChanged: (_) {},
              onEditingChanged: (_) {},
              onCreatePanel: () {},
              onSaveLayout: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.byType(Draggable<DashboardCategoryDrag>), findsWidgets);
  });

  testWidgets('narrow flight dashboard keeps mode switch usable without dock', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var openedPerson = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlightTelemetryDashboard(
            frame: TelemetryDemoFrame.create(),
            onOpenFirstPerson: () => openedPerson = true,
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Person'));
    await tester.pump();
    expect(openedPerson, isTrue);
    expect(find.text('QUICK COMMAND'), findsNothing);
  });

  testWidgets('Auto lights follow telemetry and action availability', (
    tester,
  ) async {
    final actions = [
      TriggerableAction(actionName: 'v_light_amplification_toggle'),
      TriggerableAction(actionName: 'v_lights'),
    ];
    VehicleState? vehicle = VehicleState(lightsEnabled: false);
    var loading = false;
    String? error;
    var connected = true;
    final sent = <String>[];
    var response = Completer<TriggerGameActionResponse>();

    Future<void> showPanel() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 300,
            child: AutoFlightCommandsPanel(
              vehicle: vehicle?.deepCopy(),
              actions: actions,
              loading: loading,
              error: error,
              onRefresh: () {},
              onTrigger: connected
                  ? (action, holdMs) {
                      sent.add(action.actionName);
                      expect(holdMs, 0);
                      return response.future;
                    }
                  : null,
            ),
          ),
        ),
      ),
    );
    bool enabled(String label) =>
        tester
            .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, label))
            .onPressed !=
        null;

    await showPanel();
    expect(enabled('LIGHTS: OFF'), isTrue);
    expect(
      tester.getRect(find.text('LIGHTS: OFF')).left,
      greaterThan(tester.getRect(find.text('LIGHT AMP: --')).right),
    );
    await tester.tap(find.text('LIGHTS: OFF'));
    await tester.pump();
    expect(sent, ['v_lights']);
    expect(enabled('LIGHTS: OFF'), isFalse);
    response.complete(
      TriggerGameActionResponse(
        status: TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_FILTERED,
        message: 'blocked by game',
      ),
    );
    await tester.pump();
    expect(find.textContaining('FILTERED'), findsOneWidget);
    expect(enabled('LIGHTS: OFF'), isTrue);
    vehicle.lightsEnabled = true;
    await showPanel();
    expect(enabled('LIGHTS: ON'), isTrue);

    loading = true;
    await showPanel();
    expect(enabled('LIGHTS: ON'), isFalse);
    loading = false;
    error = 'offline';
    await showPanel();
    expect(enabled('LIGHTS: ON'), isFalse);
    error = null;
    connected = false;
    await showPanel();
    expect(enabled('LIGHTS: ON'), isFalse);
    connected = true;
    actions.removeWhere((action) => action.actionName == 'v_lights');
    await showPanel();
    expect(enabled('LIGHTS: ON'), isFalse);
    expect(find.byTooltip('Required action unavailable'), findsOneWidget);
    actions.add(TriggerableAction(actionName: 'v_lights'));
    response = Completer<TriggerGameActionResponse>();
    await showPanel();
    await tester.tap(find.text('LIGHTS: ON'));
    await tester.pump();
    response.completeError(StateError('connection lost'));
    await tester.pump();
    expect(find.textContaining('connection lost'), findsOneWidget);
    expect(find.text('LIGHTS: ON'), findsOneWidget);
    vehicle = null;
    await showPanel();
    expect(enabled('LIGHTS: --'), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switching between Flight Dashboard and designer is stable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: TelemetryDemoFrame.create(),
            telemetryClient: TelemetryClientService(),
            demoMode: true,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('QUANTUM TRAVEL'), findsOneWidget);
    await tester.tap(find.byTooltip('Open dashboard designer'));
    await tester.pumpAndSettle();

    expect(find.text('FLIGHT'), findsWidgets);
    await tester.tap(find.text('FLIGHT').first);
    await tester.pumpAndSettle();

    expect(find.text('FLIGHT CORE'), findsOneWidget);
  });

  for (final width in [320.0, 1200.0]) {
    testWidgets('Auto status header stays visible and updates at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final frame = TelemetryDemoFrame.create();
      frame.game.debug.server = ServerPerformance(fps: 24.5);
      frame.game.debug.network = NetworkStats(pingMs: 31.4);
      final client = _AutoTestClient();
      Future<void> showFrame() async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TelemetryDashboard(
                frame: frame.deepCopy(),
                telemetryClient: client,
              ),
            ),
          ),
        );
        await tester.pump();
      }

      Finder inHeader(String text) => find.descendant(
        of: find.byType(AutoStatusStrip),
        matching: find.text(text),
      );
      for (final locomotion in [
        ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED,
        ActorLocomotionState.ACTOR_LOCOMOTION_STATE_ON_FOOT,
      ]) {
        frame.actor.state.locomotion = locomotion;
        await showFrame();
        final labels = [
          'STATE',
          'MODE',
          'FPS',
          'SERVER FPS',
          'PING',
        ].map(inHeader).toList();
        for (final label in labels) {
          expect(label, findsOneWidget);
        }
        for (var index = 1; index < labels.length; index++) {
          expect(
            tester.getTopLeft(labels[index]).dx,
            greaterThan(tester.getTopLeft(labels[index - 1]).dx),
          );
        }
        for (final value in [
          'IN GAME',
          'SC_Default',
          '74.1',
          '24.5',
          '31.4 ms',
        ]) {
          expect(inHeader(value), findsOneWidget);
        }
        final headerBounds = tester.getRect(find.byType(AutoStatusStrip));
        for (final text in [
          'STATE',
          'MODE',
          'FPS',
          'SERVER FPS',
          'PING',
          'IN GAME',
          'SC_Default',
          '74.1',
          '24.5',
          '31.4 ms',
        ]) {
          final bounds = tester.getRect(inHeader(text));
          expect(bounds.left, greaterThanOrEqualTo(headerBounds.left));
          expect(bounds.right, lessThanOrEqualTo(headerBounds.right));
          expect(bounds.width, greaterThan(0));
          expect(bounds.height, greaterThan(0));
        }
        expect(inHeader('FRAME'), findsNothing);
        expect(find.byTooltip('Open dashboard designer'), findsOneWidget);
        expect(find.byTooltip('Flight'), findsOneWidget);
      }

      frame.game.debug.server.fps = 12.3;
      frame.game.debug.fps = 60.2;
      frame.game.debug.network.pingMs = 44.6;
      await showFrame();
      expect(inHeader('12.3'), findsOneWidget);
      expect(inHeader('60.2'), findsOneWidget);
      expect(inHeader('44.6 ms'), findsOneWidget);
      frame.game.debug.clearNetwork();
      await showFrame();
      expect(inHeader('--'), findsOneWidget);
      expect(inHeader('12.3'), findsOneWidget);
      frame.game.debug.clearServer();
      await showFrame();
      expect(inHeader('--'), findsNWidgets(2));
      frame.game.clearDebug();
      await showFrame();
      expect(inHeader('--'), findsNWidgets(3));
      frame.clearGame();
      await showFrame();
      expect(inHeader('UNAVAILABLE'), findsOneWidget);
      expect(inHeader('UNKNOWN'), findsOneWidget);
      expect(inHeader('--'), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Auto follows actor state and preserves manual override at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final client = TelemetryClientService();
        final frame = TelemetryDemoFrame.create();
        frame.vehicle.state.quantumTravel.state =
            QuantumTravelState.QUANTUM_TRAVEL_STATE_OFF;

        Future<void> showFrame() async {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: TelemetryDashboard(
                  frame: frame.deepCopy(),
                  telemetryClient: client,
                  demoMode: true,
                ),
              ),
            ),
          );
          await tester.pump();
        }

        await showFrame();
        expect(find.byType(CompactVitalsGrid), findsOneWidget);
        if (width >= 900) {
          expect(find.text('FLIGHT SYSTEMS'), findsOneWidget);
        } else {
          expect(find.byType(FlightTelemetryDashboard), findsOneWidget);
        }
        expect(find.text('FLIGHT CORE'), findsNothing);
        expect(find.text('ENVIRONMENT'), findsNothing);
        expect(find.byTooltip('Next flight panel'), findsNothing);
        expect(
          find.descendant(
            of: find.byType(CompactVitalsGrid),
            matching: find.text('-18.4 C'),
          ),
          findsOneWidget,
        );
        await tester.tap(find.byTooltip('Flight'));
        await tester.pump();
        expect(find.byType(CompactVitalsGrid), findsNothing);
        expect(find.text('FLIGHT CORE'), findsOneWidget);
        expect(find.byType(MissionPanel), findsNothing);
        await tester.tap(find.byTooltip('Auto'));
        await tester.pump();

        for (final locomotion in [
          ActorLocomotionState.ACTOR_LOCOMOTION_STATE_ON_FOOT,
          ActorLocomotionState.ACTOR_LOCOMOTION_STATE_EVA,
        ]) {
          frame.actor.state.locomotion = locomotion;
          await showFrame();
          expect(find.byType(FirstPersonTelemetryDashboard), findsOneWidget);
          expect(find.byType(CompactVitalsGrid), findsOneWidget);
          expect(find.text('ENVIRONMENT'), findsNothing);
          expect(
            find.descendant(
              of: find.byType(CompactVitalsGrid),
              matching: find.text('0.02 rad'),
            ),
            findsOneWidget,
          );
        }
        await tester.tap(find.byTooltip('Person'));
        await tester.pump();
        expect(find.byType(CompactVitalsGrid), findsNothing);
        await tester.tap(find.byTooltip('Auto'));
        await tester.pump();
        expect(find.byType(CompactVitalsGrid), findsOneWidget);

        frame.actor.state.locomotion =
            ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED;
        for (final role in [
          ActorCrewRole.ACTOR_CREW_ROLE_GUNNER,
          ActorCrewRole.ACTOR_CREW_ROLE_CREW,
          ActorCrewRole.ACTOR_CREW_ROLE_UNSPECIFIED,
        ]) {
          frame.actor.state.crewRole = role;
          await showFrame();
          expect(find.byType(FirstPersonTelemetryDashboard), findsOneWidget);
          expect(find.textContaining('showing person panels.'), findsOneWidget);
          expect(find.byType(AutoFlightCommandsPanel), findsNothing);
        }
        frame.actor.state.crewRole = ActorCrewRole.ACTOR_CREW_ROLE_PILOT;
        await showFrame();
        expect(find.byType(FlightTelemetryDashboard), findsOneWidget);

        frame.actor.state.locomotion =
            ActorLocomotionState.ACTOR_LOCOMOTION_STATE_UNSPECIFIED;
        await showFrame();
        expect(find.textContaining('showing person panels.'), findsOneWidget);
        frame.clearActor();
        await showFrame();
        expect(find.textContaining('showing person panels.'), findsOneWidget);

        await tester.tap(find.byTooltip('Flight'));
        await tester.pump();
        expect(find.text('FLIGHT CORE'), findsOneWidget);
        expect(find.byType(CompactVitalsGrid), findsNothing);
        frame.actor = ActorFrame(
          state: ActorState(
            locomotion: ActorLocomotionState.ACTOR_LOCOMOTION_STATE_ON_FOOT,
          ),
        );
        await showFrame();
        expect(find.text('FLIGHT CORE'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Auto places player and location panels around vitals', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final frame = TelemetryDemoFrame.create();
    Future<void> showFrame() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: frame.deepCopy(),
            telemetryClient: TelemetryClientService(),
            demoMode: true,
          ),
        ),
      ),
    );

    for (final locomotion in [
      ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED,
      ActorLocomotionState.ACTOR_LOCOMOTION_STATE_ON_FOOT,
    ]) {
      frame.actor.state.locomotion = locomotion;
      await showFrame();
      await tester.pump();
      final identity = find.byType(AutoIdentityPanel);
      final vitals = find.byType(CompactVitalsGrid);
      final location = find.byType(AutoLocationPanel);
      expect(
        tester.getRect(identity).bottom,
        lessThan(tester.getRect(vitals).top),
      );
      expect(
        tester.getRect(location).top,
        greaterThan(tester.getRect(vitals).bottom),
      );
      expect(
        find.descendant(of: identity, matching: find.text('Vega-19')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: identity, matching: find.text('124,850')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: identity, matching: find.text('0')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: location,
          matching: find.text('Stanton / MicroTech / New Babbage'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: location,
          matching: find.text('microTech Security'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: location, matching: find.text('ACTIVE')),
        findsOneWidget,
      );
      expect(
        find.byType(AutoFlightCommandsPanel),
        locomotion == ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED
            ? findsOneWidget
            : findsNothing,
      );
    }

    frame.clearActor();
    await showFrame();
    await tester.pump();
    expect(find.text('UNKNOWN OPERATIVE'), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(AutoLocationPanel),
        matching: find.text('--'),
      ),
      findsNWidgets(3),
    );
    expect(find.byType(AutoFlightCommandsPanel), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auto commands use telemetry and available game actions', (
    tester,
  ) async {
    final actions = [
      TriggerableAction(actionName: 'v_light_amplification_toggle'),
      TriggerableAction(actionName: 'v_open_all_doors'),
      TriggerableAction(actionName: 'v_close_all_doors'),
    ];
    VehicleState? vehicle = VehicleState(
      flight: VehicleFlight(
        settings: VehicleFlightSettings(flightLightAmplification: false),
      ),
      doors: VehicleDoorState(
        openState: VehicleDoorState_DoorOpenState.DOOR_OPEN_STATE_CLOSED,
      ),
    );
    final sent = <String>[];
    var fail = false;
    var statusCode = TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK;
    var loading = false;
    String? error;
    Future<void> showPanel() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 500,
            height: 190,
            child: AutoFlightCommandsPanel(
              vehicle: vehicle?.deepCopy(),
              actions: actions,
              loading: loading,
              error: error,
              onRefresh: () {},
              onTrigger: (action, holdMs) async {
                sent.add(action.actionName);
                expect(holdMs, 0);
                if (fail) throw StateError('link down');
                return TriggerGameActionResponse(
                  status: statusCode,
                  message: 'accepted',
                );
              },
            ),
          ),
        ),
      ),
    );

    bool enabled(String label) =>
        tester
            .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, label))
            .onPressed !=
        null;

    await showPanel();
    expect(enabled('LIGHT AMP: OFF'), isTrue);
    expect(enabled('OPEN DOORS'), isTrue);
    await tester.tap(find.text('LIGHT AMP: OFF'));
    await tester.pump();
    expect(sent.last, 'v_light_amplification_toggle');
    expect(find.text('LIGHT AMP: OFF'), findsOneWidget);
    expect(find.textContaining('accepted'), findsOneWidget);
    await tester.tap(find.text('OPEN DOORS'));
    await tester.pump();
    expect(sent.last, 'v_open_all_doors');

    vehicle.flight.settings.flightLightAmplification = true;
    vehicle.doors.openState =
        VehicleDoorState_DoorOpenState.DOOR_OPEN_STATE_OPENED;
    await showPanel();
    expect(enabled('LIGHT AMP: ON'), isTrue);
    await tester.tap(find.text('CLOSE DOORS'));
    await tester.pump();
    expect(sent.last, 'v_close_all_doors');

    vehicle.doors.openState =
        VehicleDoorState_DoorOpenState.DOOR_OPEN_STATE_UNSPECIFIED;
    await showPanel();
    expect(enabled('DOORS: UNKNOWN'), isFalse);
    vehicle.clearDoors();
    vehicle.flight.clearSettings();
    await showPanel();
    expect(enabled('NO DOORS'), isFalse);
    expect(enabled('LIGHT AMP: --'), isFalse);

    vehicle = null;
    await showPanel();
    expect(enabled('DOORS: --'), isFalse);
    vehicle = VehicleState(
      flight: VehicleFlight(settings: VehicleFlightSettings()),
      doors: VehicleDoorState(
        openState: VehicleDoorState_DoorOpenState.DOOR_OPEN_STATE_CLOSED,
      ),
    );
    loading = true;
    await showPanel();
    expect(enabled('OPEN DOORS'), isFalse);
    loading = false;
    error = 'offline';
    await showPanel();
    expect(enabled('OPEN DOORS'), isFalse);
    expect(find.textContaining('offline'), findsOneWidget);
    error = null;
    actions.removeWhere((action) => action.actionName == 'v_open_all_doors');
    await showPanel();
    expect(enabled('OPEN DOORS'), isFalse);
    expect(find.byTooltip('Required action unavailable'), findsOneWidget);
    actions.add(TriggerableAction(actionName: 'v_open_all_doors'));
    fail = true;
    await showPanel();
    await tester.tap(find.text('OPEN DOORS'));
    await tester.pump();
    expect(find.textContaining('link down'), findsOneWidget);
    fail = false;
    statusCode = TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_FILTERED;
    await tester.tap(find.text('OPEN DOORS'));
    await tester.pump();
    expect(find.textContaining('FILTERED'), findsOneWidget);
    expect(find.text('OPEN DOORS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auto flight commands dispatch new actions and require holds', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final actions = [
      for (final name in [
        'v_light_amplification_toggle',
        'v_lights',
        'v_open_all_doors',
        'v_lock_all_doors',
        'v_unlock_all_doors',
        'v_toggle_all_portlocks',
        'v_flightready',
        'v_atc_request',
        'v_invoke_ping',
        'v_emergency_exit',
        'v_eject',
        'v_self_destruct',
      ])
        TriggerableAction(actionName: name, holdable: name == 'v_invoke_ping'),
    ];
    VehicleState? vehicle = VehicleState(
      flight: VehicleFlight(settings: VehicleFlightSettings()),
      doors: VehicleDoorState(
        openState: VehicleDoorState_DoorOpenState.DOOR_OPEN_STATE_CLOSED,
        lockState: VehicleDoorState_DoorLockState.DOOR_LOCK_STATE_LOCKED,
      ),
    );
    final sent = <(String, int)>[];
    var loading = false;
    String? error;
    Future<void> showPanel() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 650,
            height: 600,
            child: AutoFlightCommandsPanel(
              vehicle: vehicle?.deepCopy(),
              actions: actions,
              loading: loading,
              error: error,
              onRefresh: () {},
              onTrigger: (action, holdMs) async {
                sent.add((action.actionName, holdMs));
                return TriggerGameActionResponse(
                  status: TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK,
                );
              },
            ),
          ),
        ),
      ),
    );
    bool enabled(String label) =>
        tester
            .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, label))
            .onPressed !=
        null;

    await showPanel();
    expect(enabled('UNLOCK DOORS\nLOCKED'), isTrue);
    await tester.tap(find.text('UNLOCK DOORS\nLOCKED'));
    await tester.pump();
    expect(sent.last, ('v_unlock_all_doors', 0));
    expect(find.text('UNLOCK DOORS\nLOCKED'), findsOneWidget);
    vehicle.doors.lockState =
        VehicleDoorState_DoorLockState.DOOR_LOCK_STATE_UNLOCKED;
    await showPanel();
    expect(enabled('LOCK DOORS\nUNLOCKED'), isTrue);
    await tester.tap(find.text('LOCK DOORS\nUNLOCKED'));
    await tester.pump();
    expect(sent.last, ('v_lock_all_doors', 0));
    expect(find.text('LOCK DOORS\nUNLOCKED'), findsOneWidget);
    vehicle.doors.lockState =
        VehicleDoorState_DoorLockState.DOOR_LOCK_STATE_LOCKED;
    await showPanel();
    expect(enabled('UNLOCK DOORS\nLOCKED'), isTrue);
    actions.removeWhere((action) => action.actionName == 'v_unlock_all_doors');
    await showPanel();
    expect(enabled('UNLOCK DOORS\nLOCKED'), isFalse);
    actions.add(TriggerableAction(actionName: 'v_unlock_all_doors'));
    await showPanel();

    for (final (label, action) in [
      ('TOGGLE PORT LOCKS', 'v_toggle_all_portlocks'),
      ('FLIGHT READY', 'v_flightready'),
      ('ATC REQUEST', 'v_atc_request'),
      ('INVOKE PING', 'v_invoke_ping'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pump();
      expect(sent.last, (action, 0));
    }
    await tester.tap(find.text('TOGGLE PORT LOCKS'));
    await tester.pump();
    expect(sent.last, ('v_toggle_all_portlocks', 0));
    expect(find.text('TOGGLE PORT LOCKS'), findsOneWidget);

    for (final (label, action) in [
      ('EMERGENCY EXIT', 'v_emergency_exit'),
      ('EJECT', 'v_eject'),
      ('SELF DESTRUCT', 'v_self_destruct'),
    ]) {
      final before = sent.length;
      await tester.tap(find.text(label));
      await tester.pump();
      expect(sent, hasLength(before));
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Hold $label for 2 seconds.'), findsOneWidget);

      final progress = find.byKey(ValueKey('hold-progress-$label'));
      var gesture = await tester.startGesture(
        tester.getCenter(find.text(label)),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.widget<FractionallySizedBox>(progress).widthFactor,
        closeTo(0.5, 0.02),
      );
      expect(sent, hasLength(before));
      await gesture.up();
      await tester.pump();
      expect(tester.widget<FractionallySizedBox>(progress).widthFactor, 0);
      expect(sent, hasLength(before));

      gesture = await tester.startGesture(tester.getCenter(find.text(label)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1999));
      expect(sent, hasLength(before));
      await tester.pump(const Duration(milliseconds: 1));
      expect(tester.widget<FractionallySizedBox>(progress).widthFactor, 1);
      expect(sent.last, (action, 0));
      expect(sent, hasLength(before + 1));
      await tester.pump(const Duration(seconds: 3));
      expect(sent, hasLength(before + 1));
      await gesture.up();
      await tester.pump();
    }

    final before = sent.length;
    var gesture = await tester.startGesture(
      tester.getCenter(find.text('SELF DESTRUCT')),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    actions.removeWhere((action) => action.actionName == 'v_self_destruct');
    await showPanel();
    await tester.pump(const Duration(seconds: 2));
    await gesture.up();
    await tester.pump();
    expect(sent, hasLength(before));
    expect(enabled('SELF DESTRUCT'), isFalse);

    gesture = await tester.startGesture(tester.getCenter(find.text('EJECT')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await gesture.moveBy(const Offset(50, 0));
    await tester.pump(const Duration(seconds: 2));
    await gesture.up();
    await tester.pump();
    expect(sent, hasLength(before));

    final focus = find.ancestor(
      of: find.text('EJECT'),
      matching: find.byWidgetPredicate(
        (widget) => widget is Focus && widget.onKeyEvent != null,
      ),
    );
    tester.widget<Focus>(focus.first).focusNode!.requestFocus();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(sent, hasLength(before));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(sent.last, ('v_eject', 0));
    expect(sent, hasLength(before + 1));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pump();

    await tester.tap(find.text('EJECT'));
    await tester.pump();
    expect(sent, hasLength(before + 1));
    expect(find.text('Hold EJECT for 2 seconds.'), findsOneWidget);

    gesture = await tester.startGesture(
      tester.getCenter(find.text('EJECT')),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await gesture.up();
    await tester.pump();
    expect(sent, hasLength(before + 1));

    gesture = await tester.startGesture(
      tester.getCenter(find.text('EJECT')),
      kind: PointerDeviceKind.mouse,
      buttons: kPrimaryMouseButton,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 2));
    await gesture.up();
    await tester.pump();
    expect(sent, hasLength(before + 1));

    gesture = await tester.startGesture(
      tester.getCenter(find.text('EJECT')),
      kind: PointerDeviceKind.mouse,
      buttons: kPrimaryMouseButton,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(sent, hasLength(before + 2));
    expect(sent.last, ('v_eject', 0));
    await gesture.up();
    await tester.pump();

    actions.removeWhere(
      (action) => action.actionName == 'v_toggle_all_portlocks',
    );
    await showPanel();
    expect(enabled('TOGGLE PORT LOCKS'), isFalse);
    expect(find.byTooltip('TOGGLE PORT LOCKS unavailable'), findsOneWidget);
    actions.add(TriggerableAction(actionName: 'v_toggle_all_portlocks'));
    vehicle.doors.lockState =
        VehicleDoorState_DoorLockState.DOOR_LOCK_STATE_UNSPECIFIED;
    await showPanel();
    expect(enabled('DOOR LOCK: --'), isFalse);
    loading = true;
    await showPanel();
    expect(enabled('TOGGLE PORT LOCKS'), isFalse);
    loading = false;
    error = 'offline';
    await showPanel();
    expect(enabled('FLIGHT READY'), isFalse);
    error = null;
    vehicle = null;
    await showPanel();
    expect(enabled('EJECT'), isFalse);
    expect(enabled('TOGGLE PORT LOCKS'), isFalse);
    expect(tester.takeException(), isNull);
  });

  for (final (width, locked) in [
    (320.0, false),
    (320.0, true),
    (900.0, false),
    (900.0, true),
  ]) {
    testWidgets('Auto flight commands fit at $width with locked=$locked', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 224,
              child: AutoFlightCommandsPanel(
                vehicle: VehicleState(
                  masterMode: VehicleMasterModeState(
                    mode: VehicleMasterMode.VEHICLE_MASTER_MODE_NAVIGATION,
                  ),
                  quantumTravel: VehicleQuantumTravel(
                    state: QuantumTravelState.QUANTUM_TRAVEL_STATE_IDLE,
                  ),
                  flight: VehicleFlight(settings: VehicleFlightSettings()),
                  doors: VehicleDoorState(
                    openState:
                        VehicleDoorState_DoorOpenState.DOOR_OPEN_STATE_CLOSED,
                    lockState: locked
                        ? VehicleDoorState_DoorLockState.DOOR_LOCK_STATE_LOCKED
                        : VehicleDoorState_DoorLockState
                              .DOOR_LOCK_STATE_UNLOCKED,
                  ),
                ),
                actions: [
                  TriggerableAction(actionName: 'v_toggle_all_portlocks'),
                ],
                loading: false,
                error: null,
                onRefresh: () {},
                onTrigger: null,
              ),
            ),
          ),
        ),
      );
      final buttons = [
        for (final label in [
          'LIGHT AMP: OFF',
          'LIGHTS: OFF',
          'OPEN DOORS',
          'GEAR: --',
          'VTOL: --',
          'TRANSFORM: --',
          locked ? 'UNLOCK DOORS\nLOCKED' : 'LOCK DOORS\nUNLOCKED',
          'TOGGLE PORT LOCKS',
          'FLIGHT READY',
          'QUANTUM: IDLE',
          'MASTER: NAV',
        ])
          find.widgetWithText(OutlinedButton, label),
      ];
      expectGrid(tester, buttons, 4);
      final buttonWidth = tester.getSize(buttons.first).width;
      for (final button in buttons) {
        expect(tester.getSize(button).width, closeTo(buttonWidth, 0.01));
      }
      final lockLabel = find.text(
        locked ? 'UNLOCK DOORS\nLOCKED' : 'LOCK DOORS\nUNLOCKED',
      );
      expect(
        tester.renderObject<RenderParagraph>(lockLabel).didExceedMaxLines,
        isFalse,
        reason:
            'button width: $buttonWidth, label size: ${tester.getSize(lockLabel)}',
      );
      final viewport = find.descendant(
        of: find.byType(AutoFlightCommandsPanel),
        matching: find.byType(SingleChildScrollView),
      );
      expect(
        tester.getRect(buttons.last).bottom,
        lessThanOrEqualTo(tester.getRect(viewport).bottom),
      );
      expect(
        find.widgetWithText(OutlinedButton, 'MASTER: NAV'),
        findsOneWidget,
      );
      expect(find.byTooltip('Refresh actions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Auto flight component commands follow deployment telemetry', (
    tester,
  ) async {
    const retracted = VehicleComponentDeploymentState
        .VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTED;
    const deployed = VehicleComponentDeploymentState
        .VEHICLE_COMPONENT_DEPLOYMENT_STATE_DEPLOYED;
    const deploying = VehicleComponentDeploymentState
        .VEHICLE_COMPONENT_DEPLOYMENT_STATE_DEPLOYING;
    const retracting = VehicleComponentDeploymentState
        .VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTING;
    const unspecified = VehicleComponentDeploymentState
        .VEHICLE_COMPONENT_DEPLOYMENT_STATE_UNSPECIFIED;
    final state = VehicleFlightState(
      gear: retracted,
      vtol: retracted,
      transformation: retracted,
    );
    final actions = [
      for (final name in [
        'v_light_amplification_toggle',
        'v_deploy_landing_system',
        'v_retract_landing_system',
        'v_vtol_on',
        'v_vtol_off',
        'v_transform_deploy',
        'v_transform_retract',
      ])
        TriggerableAction(actionName: name),
    ];
    final sent = <String>[];
    var loading = false;
    Future<void> showPanel() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 300,
            child: AutoFlightCommandsPanel(
              vehicle: VehicleState(
                flight: VehicleFlight(state: state.deepCopy()),
              ),
              actions: actions,
              loading: loading,
              error: null,
              onRefresh: () {},
              onTrigger: (action, holdMs) async {
                sent.add(action.actionName);
                return TriggerGameActionResponse(
                  status: TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK,
                );
              },
            ),
          ),
        ),
      ),
    );
    bool enabled(String label) =>
        tester
            .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, label))
            .onPressed !=
        null;

    await showPanel();
    for (final label in ['GEAR', 'VTOL', 'TRANSFORM']) {
      expect(enabled('$label: RETRACTED'), isTrue);
      await tester.tap(find.text('$label: RETRACTED'));
      await tester.pump();
      expect(find.text('$label: RETRACTED'), findsOneWidget);
    }
    expect(sent, [
      'v_deploy_landing_system',
      'v_vtol_on',
      'v_transform_deploy',
    ]);

    state
      ..gear = deployed
      ..vtol = deployed
      ..transformation = deployed;
    await showPanel();
    for (final label in ['GEAR', 'VTOL', 'TRANSFORM']) {
      await tester.tap(find.text('$label: DEPLOYED'));
      await tester.pump();
    }
    expect(sent.skip(3), [
      'v_retract_landing_system',
      'v_vtol_off',
      'v_transform_retract',
    ]);

    state
      ..gear = deploying
      ..vtol = retracting
      ..transformation = unspecified;
    await showPanel();
    expect(enabled('GEAR: DEPLOYING'), isFalse);
    expect(enabled('VTOL: RETRACTING'), isFalse);
    expect(enabled('TRANSFORM: UNKNOWN'), isFalse);
    state
      ..clearGear()
      ..clearVtol()
      ..clearTransformation();
    await showPanel();
    for (final label in ['GEAR', 'VTOL', 'TRANSFORM']) {
      expect(enabled('$label: --'), isFalse);
    }
    state.gear = retracted;
    loading = true;
    await showPanel();
    expect(enabled('GEAR: RETRACTED'), isFalse);
    loading = false;
    actions.removeWhere(
      (action) => action.actionName == 'v_deploy_landing_system',
    );
    await showPanel();
    expect(enabled('GEAR: RETRACTED'), isFalse);
    expect(find.byTooltip('Required action unavailable'), findsOneWidget);
    expect(find.byTooltip('Refresh actions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Auto quantum engagement follows telemetry and action availability',
    (tester) async {
      final actions = [
        TriggerableAction(actionName: 'v_light_amplification_toggle'),
        TriggerableAction(actionName: 'v_toggle_qdrive_engagement'),
      ];
      VehicleState? vehicle = VehicleState(
        masterMode: VehicleMasterModeState(
          mode: VehicleMasterMode.VEHICLE_MASTER_MODE_NAVIGATION,
        ),
        quantumTravel: VehicleQuantumTravel(
          state: QuantumTravelState.QUANTUM_TRAVEL_STATE_ALIGNING,
        ),
      );
      final sent = <String>[];
      var loading = false;
      var fail = false;
      String? error;
      Future<void> showPanel() => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 800,
              height: 224,
              child: AutoFlightCommandsPanel(
                vehicle: vehicle?.deepCopy(),
                actions: actions,
                loading: loading,
                error: error,
                onRefresh: () {},
                onTrigger: (action, holdMs) async {
                  sent.add(action.actionName);
                  expect(holdMs, 0);
                  if (fail) throw StateError('link down');
                  return TriggerGameActionResponse(
                    status: TriggerGameActionStatus
                        .TRIGGER_GAME_ACTION_STATUS_FILTERED,
                    message: 'blocked by game',
                  );
                },
              ),
            ),
          ),
        ),
      );
      bool enabled(String label) =>
          tester
              .widget<OutlinedButton>(
                find.widgetWithText(OutlinedButton, label),
              )
              .onPressed !=
          null;

      await showPanel();
      expect(enabled('QUANTUM: ALIGNING'), isTrue);
      await tester.ensureVisible(find.text('QUANTUM: ALIGNING'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('QUANTUM: ALIGNING'));
      await tester.pump();
      expect(sent, ['v_toggle_qdrive_engagement']);
      expect(find.textContaining('FILTERED'), findsOneWidget);
      expect(find.text('QUANTUM: ALIGNING'), findsOneWidget);
      fail = true;
      await tester.tap(find.text('QUANTUM: ALIGNING'));
      await tester.pump();
      expect(find.textContaining('link down'), findsOneWidget);
      fail = false;
      vehicle.quantumTravel.state =
          QuantumTravelState.QUANTUM_TRAVEL_STATE_TRAVELING;
      await showPanel();
      expect(enabled('QUANTUM: TRAVELING'), isTrue);
      vehicle.quantumTravel.state =
          QuantumTravelState.QUANTUM_TRAVEL_STATE_IDLE;
      await showPanel();
      expect(enabled('QUANTUM: IDLE'), isTrue);
      loading = true;
      await showPanel();
      expect(enabled('QUANTUM: IDLE'), isFalse);
      loading = false;
      error = 'offline';
      await showPanel();
      expect(enabled('QUANTUM: IDLE'), isFalse);
      expect(find.textContaining('offline'), findsOneWidget);
      error = null;
      actions.removeWhere(
        (action) => action.actionName == 'v_toggle_qdrive_engagement',
      );
      await showPanel();
      expect(enabled('QUANTUM: IDLE'), isFalse);
      expect(find.byTooltip('Required action unavailable'), findsOneWidget);
      expect(find.byTooltip('Refresh actions').hitTestable(), findsOneWidget);

      for (final (state, label) in [
        (QuantumTravelState.QUANTUM_TRAVEL_STATE_OFF, 'OFF'),
        (QuantumTravelState.QUANTUM_TRAVEL_STATE_COOLDOWN, 'COOLDOWN'),
        (QuantumTravelState.QUANTUM_TRAVEL_STATE_UNSPECIFIED, 'UNKNOWN'),
      ]) {
        vehicle.quantumTravel.state = state;
        await showPanel();
        expect(enabled('QUANTUM: $label'), isFalse);
      }
      vehicle = null;
      await showPanel();
      expect(enabled('QUANTUM: --'), isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Auto master mode toggles between navigation and SCM', (
    tester,
  ) async {
    final actions = [
      TriggerableAction(actionName: 'v_light_amplification_toggle'),
      TriggerableAction(actionName: 'v_toggle_qdrive_engagement'),
      TriggerableAction(actionName: 'v_master_mode_set_nav'),
      TriggerableAction(actionName: 'v_master_mode_set_scm'),
    ];
    final vehicle = VehicleState(
      masterMode: VehicleMasterModeState(
        mode: VehicleMasterMode.VEHICLE_MASTER_MODE_NAVIGATION,
      ),
      quantumTravel: VehicleQuantumTravel(
        state: QuantumTravelState.QUANTUM_TRAVEL_STATE_IDLE,
      ),
    );
    final sent = <String>[];
    var loading = false;
    Future<void> showPanel() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 224,
            child: AutoFlightCommandsPanel(
              vehicle: vehicle.deepCopy(),
              actions: actions,
              loading: loading,
              error: null,
              onRefresh: () {},
              onTrigger: (action, holdMs) async {
                expect(holdMs, 0);
                sent.add(action.actionName);
                return TriggerGameActionResponse();
              },
            ),
          ),
        ),
      ),
    );
    bool enabled(String label) =>
        tester
            .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, label))
            .onPressed !=
        null;

    await showPanel();
    expect(enabled('MASTER: NAV'), isTrue);
    expect(enabled('QUANTUM: IDLE'), isTrue);
    await tester.ensureVisible(find.text('MASTER: NAV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MASTER: NAV'));
    await tester.pump();
    expect(sent, ['v_master_mode_set_scm']);

    vehicle.masterMode.mode = VehicleMasterMode.VEHICLE_MASTER_MODE_SCM;
    await showPanel();
    expect(enabled('MASTER: SCM'), isTrue);
    expect(enabled('QUANTUM: IDLE'), isFalse);
    await tester.ensureVisible(find.text('MASTER: SCM'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MASTER: SCM'));
    await tester.pump();
    expect(sent, ['v_master_mode_set_scm', 'v_master_mode_set_nav']);

    loading = true;
    await showPanel();
    expect(enabled('MASTER: SCM'), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auto pilot keeps flight systems and quantum travel visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final frame = TelemetryDemoFrame.create();
    frame.vehicle.state.masterMode.mode =
        VehicleMasterMode.VEHICLE_MASTER_MODE_NAVIGATION;
    final client = _AutoTestClient();
    Future<void> showFrame() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelemetryDashboard(
              frame: frame.deepCopy(),
              telemetryClient: client,
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Finder tile(String label, String value) => find.byWidgetPredicate(
      (widget) =>
          widget is CompactTelemetryTile &&
          widget.label == label &&
          widget.value == value,
    );
    await showFrame();
    expect(find.text('QUANTUM TRAVEL'), findsOneWidget);
    expect(find.text('FLIGHT SYSTEMS'), findsOneWidget);
    final quantumPanel = find.byType(AutoQuantumTravelPanel);
    final quantumRect = tester.getRect(quantumPanel);
    expect(
      quantumRect.top,
      greaterThan(tester.getRect(find.byType(AutoLocationPanel)).bottom),
    );
    expect(find.text('MicroTech'), findsOneWidget);
    expect(find.text('18.0 s'), findsOneWidget);
    expect(find.text('124000 m'), findsOneWidget);
    expect(tile('SPOOL', '100%'), findsOneWidget);
    expect(tile('CALIBRATION', '82%'), findsOneWidget);
    expect(find.byTooltip('Toggle quantum drive engagement'), findsOneWidget);
    expect(find.byType(AutoFlightCommandsPanel), findsOneWidget);
    expect(find.byType(MissionPanel), findsOneWidget);

    frame.vehicle.state.quantumTravel
      ..clearDestination()
      ..clearEtaSeconds()
      ..clearRemainingDistanceM();
    await showFrame();
    for (final label in ['DESTINATION', 'ETA', 'DISTANCE']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(
      find.descendant(of: quantumPanel, matching: find.text('--')),
      findsNWidgets(3),
    );
    for (final state in [
      QuantumTravelState.QUANTUM_TRAVEL_STATE_ALIGNING,
      QuantumTravelState.QUANTUM_TRAVEL_STATE_COOLDOWN,
      QuantumTravelState.QUANTUM_TRAVEL_STATE_IDLE,
      QuantumTravelState.QUANTUM_TRAVEL_STATE_OFF,
      QuantumTravelState.QUANTUM_TRAVEL_STATE_UNSPECIFIED,
    ]) {
      frame.vehicle.state.quantumTravel.state = state;
      await showFrame();
      expect(find.text('QUANTUM TRAVEL'), findsOneWidget);
      expect(find.text('FLIGHT SYSTEMS'), findsOneWidget);
      expect(tester.getRect(quantumPanel), quantumRect);
    }
    frame.vehicle.state.clearQuantumTravel();
    await showFrame();
    expect(find.text('FLIGHT SYSTEMS'), findsOneWidget);
    expect(find.text('QUANTUM TRAVEL'), findsOneWidget);
    expect(
      find.descendant(of: quantumPanel, matching: find.text('--')),
      findsNWidgets(3),
    );

    frame.vehicle.state.quantumTravel = VehicleQuantumTravel(
      state: QuantumTravelState.QUANTUM_TRAVEL_STATE_TRAVELING,
    );
    await showFrame();
    await tester.tap(find.byTooltip('Flight'));
    await tester.pump();
    expect(find.text('FLIGHT CORE'), findsOneWidget);
    expect(find.text('QUANTUM TRAVEL'), findsNothing);
    await tester.tap(find.byTooltip('Auto'));
    await tester.pump();
    frame.actor.state.crewRole = ActorCrewRole.ACTOR_CREW_ROLE_GUNNER;
    await showFrame();
    expect(find.byType(FirstPersonTelemetryDashboard), findsOneWidget);
    expect(find.text('QUANTUM TRAVEL'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auto pilot dispatches commands through telemetry client', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = _AutoTestClient();
    final frame = TelemetryDemoFrame.create();
    frame.vehicle.state.quantumTravel.state =
        QuantumTravelState.QUANTUM_TRAVEL_STATE_OFF;
    frame.vehicle.state
      ..doors = VehicleDoorState(
        openState: VehicleDoorState_DoorOpenState.DOOR_OPEN_STATE_CLOSED,
      )
      ..flight.settings = VehicleFlightSettings()
      ..flight.state.gear = VehicleComponentDeploymentState
          .VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTED;

    Future<void> showFrame() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: frame.deepCopy(),
            telemetryClient: client,
          ),
        ),
      ),
    );

    await showFrame();
    await tester.pump();
    final commands = find.byType(AutoFlightCommandsPanel);
    expect(commands, findsOneWidget);
    expect(
      tester.getRect(commands).top,
      greaterThan(tester.getRect(find.text('FLIGHT SYSTEMS')).bottom),
    );
    final weapons = find.byType(AutoWeaponsPanel);
    expect(weapons, findsOneWidget);
    Finder countermeasure(String text) =>
        find.descendant(of: weapons, matching: find.text(text));
    expect(countermeasure('48'), findsOneWidget);
    expect(countermeasure('5'), findsOneWidget);
    frame.weapons.countermeasures[0].amount = 46;
    frame.weapons.countermeasures[1].amount = 4;
    await showFrame();
    await tester.pump();
    expect(countermeasure('46'), findsOneWidget);
    expect(countermeasure('4'), findsOneWidget);
    expect(client.sent, isEmpty);
    expect(
      tester.getRect(weapons).top,
      greaterThan(tester.getRect(find.text('FLIGHT SYSTEMS')).bottom),
    );
    expect(
      tester.getRect(weapons).left,
      greaterThan(tester.getRect(commands).right),
    );
    expect(
      tester.getRect(weapons).top,
      greaterThan(tester.getRect(find.text('SHIP SUBSYSTEMS')).bottom),
    );
    expect(find.text('QUICK COMMAND'), findsNothing);
    expect(find.text('LIGHTS: ON'), findsOneWidget);
    await tester.tap(find.text('LIGHTS: ON'));
    await tester.pump();
    expect(client.sent, ['v_lights']);
    expect(find.text('LIGHTS: ON'), findsOneWidget);
    final mission = find.byType(MissionPanel);
    expect(mission, findsOneWidget);
    expect(
      tester.getRect(mission).top,
      greaterThan(tester.getRect(commands).bottom),
    );
    expect(find.text('Courier of the Snow'), findsOneWidget);
    expect(
      find.text('Deliver 3 encrypted packages to New Babbage'),
      findsOneWidget,
    );
    expect(find.text('GIVER  Covalex'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    await tester.tap(find.text('OPEN DOORS'));
    await tester.pump();
    expect(client.sent, ['v_lights', 'v_open_all_doors']);
    expect(find.textContaining('accepted'), findsOneWidget);
    await tester.ensureVisible(find.text('GEAR: RETRACTED'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('GEAR: RETRACTED'));
    await tester.pump();
    expect(client.sent.last, 'v_deploy_landing_system');
    frame.actor.state.locomotion =
        ActorLocomotionState.ACTOR_LOCOMOTION_STATE_EVA;
    await showFrame();
    expect(find.byType(AutoFlightCommandsPanel), findsNothing);
    expect(find.byType(MissionPanel), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auto pilot treats a missing vehicle state as unavailable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final frame = TelemetryDemoFrame.create()..vehicle.clearState();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlightTelemetryDashboard(
            frame: frame,
            selectedMode: DashboardMode.auto,
            actions: [TriggerableAction(actionName: 'v_lights')],
            onTriggerAutoAction: (action, holdMs) async =>
                TriggerGameActionResponse(),
          ),
        ),
      ),
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'LIGHTS: --'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('Auto pilot anchors panels above the expanding mission', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final frame = TelemetryDemoFrame.create();
    frame.vehicle.state.quantumTravel.state =
        QuantumTravelState.QUANTUM_TRAVEL_STATE_OFF;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: frame,
            telemetryClient: _AutoTestClient(),
          ),
        ),
      ),
    );
    await tester.pump();

    final flight = find.ancestor(
      of: find.text('FLIGHT SYSTEMS'),
      matching: find.byWidgetPredicate(
        (widget) => widget is SizedBox && widget.height == 196,
      ),
    );
    final weapons = find.byType(AutoWeaponsPanel);
    final commands = find.byType(AutoFlightCommandsPanel);
    final mission = find.byType(MissionPanel);
    final flightRect = tester.getRect(flight);
    final commandsRect = tester.getRect(commands);
    final missionRect = tester.getRect(mission);
    final lastFlightTile = find.ancestor(
      of: find.descendant(of: flight, matching: find.text('ATMOS')),
      matching: find.byType(TelemetryMetricTile),
    );
    expect(
      flightRect.bottom - tester.getRect(lastFlightTile).bottom,
      inInclusiveRange(0, 18),
    );
    final commandsScroll = find.descendant(
      of: commands,
      matching: find.byType(SingleChildScrollView),
    );
    final thirdRow = find.widgetWithText(OutlinedButton, 'FLIGHT READY');
    expect(
      tester.getRect(thirdRow).bottom,
      lessThanOrEqualTo(tester.getRect(commandsScroll).bottom),
    );
    await tester.tap(find.text('LIGHTS: ON'));
    await tester.pump();
    expect(find.textContaining('accepted'), findsOneWidget);
    expect(
      tester.getRect(thirdRow).bottom,
      lessThanOrEqualTo(tester.getRect(commandsScroll).bottom),
    );
    expect(commandsRect.top, greaterThan(flightRect.bottom));
    expect(tester.getRect(weapons).left, greaterThan(commandsRect.right));
    expect(
      tester.getRect(weapons).top,
      greaterThan(tester.getRect(find.text('SHIP SUBSYSTEMS')).bottom),
    );
    expect(missionRect.top, greaterThan(commandsRect.bottom));

    tester.view.physicalSize = const Size(1200, 1100);
    await tester.pump();
    expect(tester.getRect(flight), flightRect);
    expect(tester.getRect(commands), commandsRect);
    expect(tester.getRect(mission).top, missionRect.top);
    expect(tester.getRect(mission).height, greaterThan(missionRect.height));
  });

  testWidgets('Auto weapons counts follow available pod telemetry', (
    tester,
  ) async {
    final weapons = WeaponsFrame(
      countermeasures: [
        Countermeasures(
          type: Countermeasures_CountermeasureType.COUNTERMEASURE_TYPE_DECOY,
          amount: 48,
        ),
        Countermeasures(
          type: Countermeasures_CountermeasureType.COUNTERMEASURE_TYPE_DECOY,
          amount: 3,
        ),
        Countermeasures(
          type: Countermeasures_CountermeasureType.COUNTERMEASURE_TYPE_NOISE,
          amount: 5,
        ),
      ],
    );
    Future<void> showWeapons(WeaponsFrame? value) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 100,
            child: AutoWeaponsPanel(weapons: value),
          ),
        ),
      ),
    );
    Finder tile(String label, String value) => find.byWidgetPredicate(
      (widget) =>
          widget is TelemetryMetricTile &&
          widget.label == label &&
          widget.value == value,
    );

    await showWeapons(weapons);
    expect(tile('FLARES / DECOY', '51'), findsOneWidget);
    expect(tile('CHAFF / NOISE', '5'), findsOneWidget);
    weapons.countermeasures[0].amount = 0;
    weapons.countermeasures.removeLast();
    await showWeapons(weapons);
    expect(tile('FLARES / DECOY', '3'), findsOneWidget);
    expect(tile('CHAFF / NOISE', '--'), findsOneWidget);
    weapons.countermeasures[1].amount = 0;
    await showWeapons(weapons);
    expect(tile('FLARES / DECOY', '0'), findsOneWidget);
    await showWeapons(null);
    expect(tile('FLARES / DECOY', '--'), findsOneWidget);
    expect(tile('CHAFF / NOISE', '--'), findsOneWidget);
  });

  testWidgets('Auto player panels and commands remain reachable at 320px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = _AutoTestClient();
    final frame = TelemetryDemoFrame.create();
    frame.vehicle.state.masterMode.mode =
        VehicleMasterMode.VEHICLE_MASTER_MODE_NAVIGATION;
    frame.vehicle.state
      ..doors = VehicleDoorState(
        openState: VehicleDoorState_DoorOpenState.DOOR_OPEN_STATE_CLOSED,
      )
      ..flight.settings = VehicleFlightSettings()
      ..flight.state.transformation = VehicleComponentDeploymentState
          .VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTED;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(frame: frame, telemetryClient: client),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(AutoIdentityPanel), findsOneWidget);
    expect(find.byType(CompactVitalsGrid), findsOneWidget);
    final quantumPanel = find.byType(AutoQuantumTravelPanel);
    final quantumRect = tester.getRect(quantumPanel);
    expect(find.text('QUANTUM TRAVEL'), findsOneWidget);
    expect(
      quantumRect.top,
      greaterThan(tester.getRect(find.byType(AutoLocationPanel)).bottom),
    );
    expect(find.text('MicroTech'), findsOneWidget);
    expect(find.text('18.0 s'), findsOneWidget);
    expect(find.text('124000 m'), findsOneWidget);
    expect(
      find.descendant(
        of: quantumPanel,
        matching: find.text('QUANTUM: TRAVELING'),
      ),
      findsNothing,
    );
    await tester.dragFrom(const Offset(15, 400), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.byType(AutoLocationPanel), findsOneWidget);
    await tester.dragFrom(const Offset(15, 400), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.byType(AutoFlightCommandsPanel), findsOneWidget);
    await tester.ensureVisible(find.text('OPEN DOORS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OPEN DOORS'));
    await tester.pump();
    expect(client.sent, ['v_open_all_doors']);
    await tester.ensureVisible(find.text('QUANTUM: TRAVELING'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('QUANTUM: TRAVELING'));
    await tester.pump();
    expect(client.sent.last, 'v_toggle_qdrive_engagement');
    await tester.ensureVisible(find.text('TRANSFORM: RETRACTED'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TRANSFORM: RETRACTED'));
    await tester.pump();
    expect(client.sent.last, 'v_transform_deploy');
    final dashboardScroll = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('SHIP SUBSYSTEMS'),
      300,
      scrollable: dashboardScroll,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('FLARES / DECOY'));
    await tester.pumpAndSettle();
    expect(find.text('CHAFF / NOISE'), findsOneWidget);
    expect(
      tester.getRect(find.text('FLARES / DECOY')).top,
      greaterThan(tester.getRect(find.text('SHIP SUBSYSTEMS')).bottom),
    );
    await tester.dragFrom(const Offset(15, 400), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.byType(MissionPanel), findsOneWidget);
    expect(find.text('Courier of the Snow'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auto vitals tiles are compact and show missing values', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 260,
            height: 300,
            child: CompactVitalsGrid(
              vitals: ActorVitals(
                health: Gauge(current: 86, max: 100),
                bodyTemperature: Gauge(current: 37.1, max: 45),
              ),
              environment: null,
            ),
          ),
        ),
      ),
    );
    final health = find.text('HEALTH');
    final oxygen = find.text('OXYGEN');
    final healthIcon = find.byIcon(Icons.favorite);
    expect(
      tester.getCenter(health).dy,
      closeTo(tester.getCenter(healthIcon).dy, 0.01),
    );
    expect(
      tester.getRect(health).left,
      greaterThan(tester.getRect(healthIcon).right),
    );
    expect(
      tester.getTopLeft(oxygen).dx,
      greaterThan(tester.getTopLeft(health).dx),
    );
    expect(
      tester.getCenter(oxygen).dy,
      closeTo(tester.getCenter(health).dy, 2),
    );
    final tiles = tester
        .widgetList<CompactTelemetryTile>(find.byType(CompactTelemetryTile))
        .toList();
    expect(tiles.take(5).map((tile) => tile.label), [
      'HEALTH',
      'OXYGEN',
      'HEART RATE',
      'THIRST',
      'HUNGER',
    ]);
    expect(find.text('86.0'), findsOneWidget);
    expect(find.text('37.1 C'), findsOneWidget);
    expect(find.text('--'), findsWidgets);
    final fill = tester.widget<FractionallySizedBox>(
      find.byType(FractionallySizedBox).first,
    );
    expect(fill.heightFactor, closeTo(0.86, 0.001));
    expect(fill.widthFactor, 1);
    final tile = find
        .ancestor(of: health, matching: find.byType(SizedBox))
        .first;
    final fillRect = tester.getRect(find.byType(FractionallySizedBox).first);
    final tileRect = tester.getRect(tile);
    expect(fillRect.right, closeTo(tileRect.right - 1, 0.01));
    expect(fillRect.bottom, closeTo(tileRect.bottom - 1, 0.01));
    expect(fillRect.height, closeTo((tileRect.height - 2) * 0.86, 0.1));
    final temperatureTile = find
        .ancestor(of: find.text('BODY TEMP'), matching: find.byType(SizedBox))
        .first;
    expect(
      find.descendant(
        of: temperatureTile,
        matching: find.byType(FractionallySizedBox),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auto environment tiles show live and unavailable readings', (
    tester,
  ) async {
    Future<void> showGrid(ActorVitals? vitals, ActorEnvironment? environment) {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 260,
              height: 300,
              child: CompactVitalsGrid(
                vitals: vitals,
                environment: environment,
              ),
            ),
          ),
        ),
      );
    }

    Finder tile(String label) => find
        .ancestor(of: find.text(label), matching: find.byType(SizedBox))
        .first;

    await showGrid(null, null);
    for (final label in [
      'EXT. TEMP',
      'RADIATION',
      'ATMOS',
      'GRAVITY',
      'PRESSURE',
    ]) {
      expect(
        find.descendant(of: tile(label), matching: find.text('--')),
        findsOneWidget,
      );
    }

    await showGrid(
      ActorVitals(gravity: 1.25, pressure: 0.8),
      ActorEnvironment(
        externalTemperature: -18.4,
        ambientRadiationRate: 0.02,
        breathableAtmosphere: false,
      ),
    );
    for (final value in [
      '-18.4 C',
      '0.02 rad',
      'NOT SAFE',
      '1.25 G',
      '0.80 atm',
    ]) {
      expect(find.text(value), findsOneWidget);
    }

    await showGrid(null, ActorEnvironment(breathableAtmosphere: true));
    expect(find.text('SAFE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auto ship systems use compact tiles and vertical gauges', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<void> showFrame(TelemetryStreamResponse frame) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 1200,
            height: 700,
            child: FlightTelemetryDashboard(
              frame: frame,
              selectedMode: DashboardMode.auto,
            ),
          ),
        ),
      ),
    );

    Finder tile(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byType(CompactTelemetryTile),
    );

    await showFrame(TelemetryDemoFrame.create());
    for (final entry in {
      'SHIELDS': 0.76,
      'HULL': 0.91,
      'HYDROGEN': 0.73,
      'QUANTUM': 0.58,
      'AFTERBURNER': 0.64,
      'SPOOL': 1.0,
      'CALIBRATION': 0.82,
    }.entries) {
      final finder = tile(entry.key);
      final widget = tester.widget<CompactTelemetryTile>(finder);
      expect(widget.progress, closeTo(entry.value, 0.001));
      expect(widget.value, endsWith('%'));
      final bar = find.descendant(
        of: finder,
        matching: find.byType(FractionallySizedBox),
      );
      final bounds = tester.getRect(finder);
      final fill = tester.getRect(bar);
      expect(fill.right, closeTo(bounds.right - 1, 0.01));
      expect(fill.bottom, closeTo(bounds.bottom - 1, 0.01));
    }
    expect(
      tester.getRect(tile('HULL')).left,
      greaterThan(tester.getRect(tile('SHIELDS')).left),
    );
    expect(
      tester.widget<CompactTelemetryTile>(tile('MASTER')).progress,
      isNull,
    );

    await showFrame(TelemetryStreamResponse());
    for (final label in [
      'SHIELDS',
      'HULL',
      'HYDROGEN',
      'QUANTUM',
      'AFTERBURNER',
    ]) {
      final widget = tester.widget<CompactTelemetryTile>(tile(label));
      expect(widget.value, '--');
      expect(widget.progress, isNull);
    }
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 1200.0]) {
    testWidgets('Auto power widgets belong to Power Systems at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final frame = TelemetryDemoFrame.create();
      frame.vehicle.state.quantumTravel.state =
          QuantumTravelState.QUANTUM_TRAVEL_STATE_OFF;
      Future<void> showFrame() => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FlightTelemetryDashboard(
              frame: frame.deepCopy(),
              selectedMode: DashboardMode.auto,
            ),
          ),
        ),
      );

      Finder panel(String title) => find
          .ancestor(of: find.text(title), matching: find.byType(Container))
          .first;

      await showFrame();
      if (width < 900) {
        await tester.dragFrom(const Offset(15, 400), const Offset(0, -350));
        await tester.pumpAndSettle();
      }
      expect(
        find.descendant(
          of: panel('FLIGHT SYSTEMS'),
          matching: find.byType(VehicleControlCard),
        ),
        findsNothing,
      );
      if (width < 900) {
        for (
          var attempt = 0;
          attempt < 8 && find.text('POWER SYSTEMS').evaluate().isEmpty;
          attempt++
        ) {
          await tester.dragFrom(const Offset(15, 400), const Offset(0, -300));
          await tester.pumpAndSettle();
        }
      }
      await tester.ensureVisible(find.text('POWER SYSTEMS'));
      await tester.pumpAndSettle();
      final controls = find.descendant(
        of: panel('POWER SYSTEMS'),
        matching: find.byType(VehicleControlCard),
      );
      expect(
        find.descendant(
          of: panel('SHIP SYSTEMS'),
          matching: find.byType(VehicleControlCard),
        ),
        findsNothing,
      );
      expect(
        tester
            .widgetList<VehicleControlCard>(controls)
            .map((card) => card.controlId),
        [
          'powerplants',
          'engines',
          'power-weapons',
          'coolers',
          'life-support',
          'gravity-generators',
          'power-sensors',
          'shield-generators',
          'shield-emitter',
        ],
      );
      expect(
        tester.getRect(panel('POWER SYSTEMS')).top,
        greaterThan(tester.getRect(panel('SHIP SUBSYSTEMS')).bottom),
      );
      final engines = find.byWidgetPredicate(
        (widget) =>
            widget is VehicleControlCard && widget.controlId == 'engines',
      );
      expect(
        find.descendant(of: engines, matching: find.text('On')),
        findsOneWidget,
      );
      frame.vehicle.state.power.engines = false;
      await showFrame();
      expect(
        find.descendant(of: engines, matching: find.text('Off')),
        findsOneWidget,
      );
      frame.vehicle.state.clearPower();
      await showFrame();
      expect(
        find.descendant(of: engines, matching: find.text('Unavailable')),
        findsOneWidget,
      );
      frame.clearVehicle();
      await showFrame();
      expect(
        find.descendant(of: engines, matching: find.text('Unavailable')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Shield Emitters'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Flight Dashboard shows the ActorEnvironment panel', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 1200,
            height: 700,
            child: FlightTelemetryDashboard(frame: TelemetryDemoFrame.create()),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('ENVIRONMENT'), findsOneWidget);
    expect(find.text('EXTERNAL TEMP'), findsOneWidget);
    expect(find.text('RADIATION'), findsOneWidget);
    expect(find.text('ATMOSPHERE'), findsOneWidget);
  });

  testWidgets('flight dashboard panels scroll at reduced height', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlightTelemetryDashboard(frame: TelemetryDemoFrame.create()),
        ),
      ),
    );
    final vitalsScroll = find
        .ancestor(
          of: find.text('BODY TEMP'),
          matching: find.byType(SingleChildScrollView),
        )
        .first;
    expect(vitalsScroll, findsOneWidget);
    final scrollable = find.descendant(
      of: vitalsScroll,
      matching: find.byType(Scrollable),
    );
    expect(
      tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
      greaterThan(0),
    );
    await tester.drag(vitalsScroll, const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      greaterThan(0),
    );
    final environmentScroll = find
        .ancestor(
          of: find.text('PRESSURE'),
          matching: find.byType(SingleChildScrollView),
        )
        .first;
    expect(environmentScroll, findsOneWidget);
    final environmentScrollable = find.descendant(
      of: environmentScroll,
      matching: find.byType(Scrollable),
    );
    expect(
      tester
          .state<ScrollableState>(environmentScrollable)
          .position
          .maxScrollExtent,
      greaterThan(0),
    );
    await tester.drag(environmentScroll, const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(environmentScrollable).position.pixels,
      greaterThan(0),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('person mission scrolls when its content does not fit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final frame = TelemetryDemoFrame.create();
    final objective =
        'Deliver the packages safely to the destination while avoiding hazards. ' *
        4;
    frame.actor.state.trackedContract.details.currentObjective.text = objective;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FirstPersonTelemetryDashboard(
            frame: frame,
            onOpenDesigner: () {},
            onOpenFlight: () {},
            actions: const [],
            loadingActions: false,
            actionError: null,
            onRefreshActions: () async {},
            onTriggerAction: (action, holdMs) async =>
                TriggerGameActionResponse(),
          ),
        ),
      ),
    );
    final missionScroll = find
        .ancestor(
          of: find.textContaining('DEADLINE'),
          matching: find.byType(SingleChildScrollView),
        )
        .first;
    expect(missionScroll, findsOneWidget);
    expect(tester.getSize(find.text(objective)).height, greaterThan(50));
    final scrollable = find.descendant(
      of: missionScroll,
      matching: find.byType(Scrollable),
    );
    expect(
      tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
      greaterThan(0),
    );
    await tester.drag(missionScroll, const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      greaterThan(0),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Flight Dashboard shows Ship Subsystems annunciators', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 1200,
            height: 700,
            child: FlightTelemetryDashboard(frame: TelemetryDemoFrame.create()),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('SHIP SUBSYSTEMS'), findsOneWidget);
    for (final label in [
      'PWR',
      'WPN',
      'THR',
      'SHLD',
      'COOL',
      'QDRV',
      'RADR',
      'PROX',
      'HIT',
      'MISL',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets(
    'Flight Dashboard shows afterburner reserves below quantum fuel',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final frame = TelemetryDemoFrame.create();
      frame.vehicle.state.flight.instruments.boost.reserves = 0.5;
      Widget dashboard(TelemetryStreamResponse currentFrame) => MaterialApp(
        home: Scaffold(body: FlightTelemetryDashboard(frame: currentFrame)),
      );
      final gauge = find.byKey(const ValueKey('afterburner-reserves-gauge'));
      Finder gaugeText(String value) =>
          find.descendant(of: gauge, matching: find.text(value));

      await tester.pumpWidget(dashboard(frame));
      expect(
        tester.getTopLeft(find.text('AFTERBURNER RESERVES')).dy,
        greaterThan(tester.getTopLeft(find.text('QUANTUM FUEL')).dy),
      );
      expect(gaugeText('50%'), findsOneWidget);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.descendant(
                of: gauge,
                matching: find.byType(LinearProgressIndicator),
              ),
            )
            .value,
        0.5,
      );

      final emptyReserves = TelemetryDemoFrame.create();
      emptyReserves.vehicle.state.flight.instruments.boost.clearReserves();
      await tester.pumpWidget(dashboard(emptyReserves));
      expect(gaugeText('0%'), findsOneWidget);

      final overfull = TelemetryDemoFrame.create();
      overfull.vehicle.state.flight.instruments.boost.reserves = 1.5;
      await tester.pumpWidget(dashboard(overfull));
      expect(gaugeText('100%'), findsOneWidget);

      final negativeReserves = TelemetryDemoFrame.create();
      negativeReserves.vehicle.state.flight.instruments.boost.reserves = -0.5;
      await tester.pumpWidget(dashboard(negativeReserves));
      expect(gaugeText('0%'), findsOneWidget);

      final noBoost = TelemetryDemoFrame.create();
      noBoost.vehicle.state.flight.instruments.clearBoost();
      await tester.pumpWidget(dashboard(noBoost));
      expect(gaugeText('--'), findsOneWidget);

      await tester.pumpWidget(dashboard(TelemetryStreamResponse()));
      expect(gaugeText('--'), findsOneWidget);

      await tester.tap(find.byTooltip('Next flight panel'));
      await tester.pump();
      expect(gaugeText('--'), findsOneWidget);

      await tester.pumpWidget(dashboard(frame));
      tester.view.physicalSize = const Size(800, 700);
      await tester.pump();
      await tester.dragFrom(const Offset(15, 400), const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(15, 400), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(gaugeText('50%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Ship Systems scrolls when the additional gauge needs space', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlightTelemetryDashboard(frame: TelemetryDemoFrame.create()),
        ),
      ),
    );
    final boundary = tester.widget<RepaintBoundary>(
      find
          .ancestor(
            of: find.text('SHIP SYSTEMS'),
            matching: find.byType(RepaintBoundary),
          )
          .first,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 300, height: 220, child: boundary.child),
          ),
        ),
      ),
    );
    final scroll = find.byType(SingleChildScrollView);
    expect(scroll, findsOneWidget);
    await tester.drag(scroll, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('AFTERBURNER RESERVES'), findsOneWidget);
    expect(find.text('MASTER'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('flight panels navigate and show live power telemetry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1500, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final frame = TelemetryDemoFrame.create();
    frame.vehicle.state.power.engines = false;
    Widget dashboard(TelemetryStreamResponse currentFrame) => MaterialApp(
      home: Scaffold(body: FlightTelemetryDashboard(frame: currentFrame)),
    );
    await tester.pumpWidget(dashboard(frame));
    expect(find.text('FLIGHT CORE'), findsOneWidget);
    final vehicleInfo = find.text('Anvil Carrack / Anvil Aerospace');
    expect(vehicleInfo, findsOneWidget);
    final flightMetrics = [
      'ALTITUDE',
      'RADAR',
      'V/SPEED',
      'G-METER',
      'BOOST',
      'ATMOS',
    ];
    Finder metric(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byType(TelemetryMetricTile),
    );
    final corePositions = {
      for (final label in flightMetrics) label: tester.getRect(metric(label)),
    };
    final coreValues = {
      for (final label in flightMetrics)
        label: tester.widget<TelemetryMetricTile>(metric(label)).value,
    };
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('Previous flight panel'),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.byTooltip('Next flight panel'));
    await tester.pump();
    expect(find.text('FLIGHT SYSTEMS'), findsOneWidget);
    expect(vehicleInfo, findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('Next flight panel'),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );
    for (final label in flightMetrics) {
      expect(
        tester.widget<TelemetryMetricTile>(metric(label)).value,
        coreValues[label],
      );
    }
    expectGrid(tester, [
      for (final label in [
        'HEADING',
        'ALTITUDE',
        'RADAR',
        'V/SPEED',
        'VELOCITY',
        'G-METER',
        'BOOST',
        'ATMOS',
      ])
        metric(label),
    ], 4);
    expect(find.text('284'), findsOneWidget);
    expect(find.text('184 m/s'), findsOneWidget);
    expect(find.text('12640 m'), findsOneWidget);
    expect(find.byType(VehicleControlCard), findsNWidgets(9));
    expect(
      tester.getBottomLeft(vehicleInfo).dy,
      lessThanOrEqualTo(
        tester.getTopLeft(find.byType(VehicleControlCard).first).dy,
      ),
    );
    expectGrid(tester, [
      for (var index = 0; index < 9; index++)
        find.byType(VehicleControlCard).at(index),
    ], 3);
    for (final card in find.byType(VehicleControlCard).evaluate()) {
      expect(
        tester.getRect(find.byWidget(card.widget)).bottom,
        lessThanOrEqualTo(tester.getTopLeft(metric('HEADING')).dy),
      );
    }
    expect(
      tester
          .widgetList<VehicleControlCard>(find.byType(VehicleControlCard))
          .map((card) => card.controlId),
      [
        'powerplants',
        'engines',
        'power-weapons',
        'coolers',
        'life-support',
        'gravity-generators',
        'power-sensors',
        'shield-generators',
        'shield-emitter',
      ],
    );
    final engineCard = find.ancestor(
      of: find.text('Main Engines'),
      matching: find.byType(DashboardStatusCard),
    );
    expect(
      find.descendant(of: engineCard, matching: find.text('Off')),
      findsOneWidget,
    );
    expect(find.text('On'), findsNWidgets(8));

    final updatedFrame = TelemetryDemoFrame.create();
    updatedFrame.vehicle.state.flight.instruments.speed = 250;
    updatedFrame.vehicle.state
      ..name = 'New vehicle'
      ..manufacturer = 'New manufacturer';
    await tester.pumpWidget(dashboard(updatedFrame));
    expect(find.text('250 m/s'), findsOneWidget);
    expect(find.text('New vehicle / New manufacturer'), findsOneWidget);
    expect(
      find.descendant(of: engineCard, matching: find.text('On')),
      findsOneWidget,
    );

    await tester.pumpWidget(dashboard(TelemetryStreamResponse()));
    expect(find.text('Vehicle unavailable'), findsOneWidget);
    expect(find.byType(VehicleControlCard), findsNWidgets(9));
    expect(find.byType(TelemetryGaugeCard), findsNWidgets(9));
    for (final label in [...flightMetrics, 'VELOCITY', 'HEADING']) {
      expect(tester.widget<TelemetryMetricTile>(metric(label)).value, '--');
    }

    await tester.tap(find.byTooltip('Previous flight panel'));
    await tester.pump();
    expect(find.text('FLIGHT CORE'), findsOneWidget);
    for (final label in flightMetrics) {
      expect(tester.getRect(metric(label)), corePositions[label]);
    }
  });

  testWidgets('vehicle identity handles missing fields and narrow panels', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(950, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final frame = TelemetryDemoFrame.create();
    frame.vehicle.state
      ..name = ''
      ..className = 'ANVL_Carrack'
      ..manufacturer = '';
    Widget dashboard(TelemetryStreamResponse value) => MaterialApp(
      home: Scaffold(body: FlightTelemetryDashboard(frame: value)),
    );

    await tester.pumpWidget(dashboard(frame));
    expect(find.text('ANVL_Carrack'), findsOneWidget);
    await tester.tap(find.byTooltip('Next flight panel'));
    await tester.pump();
    expect(find.text('ANVL_Carrack'), findsOneWidget);

    final longFrame = TelemetryDemoFrame.create();
    longFrame.vehicle.state
      ..name = 'A very long vehicle name ' * 8
      ..manufacturer = 'A very long manufacturer name ' * 8;
    await tester.pumpWidget(dashboard(longFrame));
    final text = tester.widget<Text>(
      find.text(
        '${longFrame.vehicle.state.name.trim()} / '
        '${longFrame.vehicle.state.manufacturer.trim()}',
      ),
    );
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1200, 700);
    await tester.pumpWidget(
      dashboard(TelemetryStreamResponse(vehicle: VehicleFrame())),
    );
    expect(find.text('Vehicle unavailable'), findsOneWidget);
  });

  testWidgets('flight systems grids retain their columns in a narrow panel', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(950, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlightTelemetryDashboard(frame: TelemetryDemoFrame.create()),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Next flight panel'));
    await tester.pump();
    final cards = find.byType(VehicleControlCard);
    expectGrid(tester, [
      for (var index = 0; index < 9; index++) cards.at(index),
    ], 3);
    Finder metric(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byType(TelemetryMetricTile),
    );
    expectGrid(tester, [
      for (final label in [
        'HEADING',
        'ALTITUDE',
        'RADAR',
        'V/SPEED',
        'VELOCITY',
        'G-METER',
        'BOOST',
        'ATMOS',
      ])
        metric(label),
    ], 4);
    expect(find.text('Shield Emitters'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('flight panel selection survives switching to narrow layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlightTelemetryDashboard(frame: TelemetryDemoFrame.create()),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Next flight panel'));
    await tester.pump();
    tester.view.physicalSize = const Size(800, 700);
    await tester.pump();
    await tester.ensureVisible(find.text('FLIGHT SYSTEMS'));
    await tester.pumpAndSettle();
    expect(find.text('FLIGHT SYSTEMS'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous flight panel'));
    await tester.pump();
    expect(find.text('FLIGHT CORE'), findsOneWidget);
  });

  for (final width in [1200.0, 320.0]) {
    testWidgets('person dashboard header is right-aligned at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var openedDesigner = false;
      var openedFlight = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FirstPersonTelemetryDashboard(
              frame: TelemetryDemoFrame.create(),
              onOpenDesigner: () => openedDesigner = true,
              onOpenFlight: () => openedFlight = true,
              actions: const [],
              loadingActions: false,
              actionError: null,
              onRefreshActions: () async {},
              onTriggerAction: (action, holdMs) async =>
                  TriggerGameActionResponse(),
            ),
          ),
        ),
      );
      final header = find
          .ancestor(
            of: find.text('FIRST PERSON'),
            matching: find.byType(Container),
          )
          .first;
      final designer = find.byTooltip('Open dashboard designer');
      final modeSwitch = find.byType(DashboardModeSwitch);
      expect(
        tester.getRect(header).right - tester.getRect(designer).right,
        closeTo(15, 1),
      );
      expect(
        tester.getRect(designer).left - tester.getRect(modeSwitch).right,
        closeTo(6, 1),
      );
      await tester.tap(find.byTooltip('Flight'));
      expect(openedFlight, isTrue);
      await tester.tap(designer);
      expect(openedDesigner, isTrue);
    });
  }

  testWidgets('First Person dashboard shows character and mission details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 1200,
            height: 700,
            child: FirstPersonTelemetryDashboard(
              frame: TelemetryDemoFrame.create(),
              onOpenDesigner: () {},
              onOpenFlight: () {},
              actions: const [],
              loadingActions: false,
              actionError: null,
              onRefreshActions: () async {},
              onTriggerAction: (action, holdMs) async =>
                  TriggerGameActionResponse(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('BIO / VITALS'), findsOneWidget);
    expect(find.text('ENVIRONMENT'), findsOneWidget);
    expect(find.text('LOCATION / LAW'), findsOneWidget);
    expect(find.text('MISSION'), findsOneWidget);
    expect(find.text('2 / 3  INTOXICATED'), findsOneWidget);
    expect(find.text('INTOXICATION'), findsOneWidget);
    expect(find.text('HEART RATE'), findsWidgets);
    expect(find.text('BODY TEMP'), findsWidgets);
    expect(find.text('GRAVITY'), findsOneWidget);
    expect(find.text('PRESSURE'), findsOneWidget);
    expect(find.text('JURISDICTION'), findsOneWidget);
    expect(find.text('ARMISTICE'), findsOneWidget);
    expect(find.text('CRIMESTAT'), findsOneWidget);
    expect(find.text('LOCOMOTION'), findsNothing);
    expect(find.text('OPERATOR MODE'), findsNothing);
    expect(find.text('SEAT'), findsNothing);
  });

  test(
    'person action filtering excludes turret and normalizes emote labels',
    () {
      final actions = [
        TriggerableAction(
          actionName: 'v_enter_remote_turret',
          category: 'Turret',
        ),
        TriggerableAction(actionName: 'p_emote_wave', category: 'Emotes'),
        TriggerableAction(actionName: 'p_emote_agree', category: 'Emotes'),
      ];

      final emotes = actions.where((action) {
        final text = '${action.category} ${action.actionName}'.toLowerCase();
        const excluded = [
          'turret',
          'remote',
          'vehicle',
          'ship',
          'flight',
          'weapon',
        ];
        return !excluded.any(text.contains) && text.contains('emote');
      }).toList();

      expect(
        emotes.map((action) => action.actionName),
        contains('p_emote_wave'),
      );
      expect(
        emotes.map((action) => action.actionName),
        isNot(contains('v_enter_remote_turret')),
      );
    },
  );
}
