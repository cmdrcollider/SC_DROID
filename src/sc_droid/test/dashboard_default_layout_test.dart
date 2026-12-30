import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid/core/network/telemetry_client.dart';
import 'package:sc_droid/core/settings/settings_service.dart';
import 'package:sc_droid/features/telemetry/dashboard_default_layout.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout_transfer.dart';
import 'package:sc_droid/features/telemetry/dashboard_widget_sizing.dart';
import 'package:sc_droid/features/telemetry/dashboard_weapon_settings.dart';
import 'package:sc_droid/features/telemetry/telemetry_dashboard.dart';
import 'package:sc_droid/features/telemetry/telemetry_demo.dart';
import 'package:sc_droid/features/telemetry/widgets/auto_dashboard_panels.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_catalog.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_frame_card.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_mode_switch.dart';
import 'package:sc_droid/features/telemetry/widgets/first_person_dashboard.dart';
import 'package:sc_droid/features/telemetry/widgets/vehicle_controls.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/api.pb.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/types.pb.dart';

import 'shown_layout.dart';

Future<void> _tapRenameFrame(WidgetTester tester) async {
  // The canvas scrolls sideways while the sidebar is expanded.
  await tester.ensureVisible(find.byTooltip('Rename frame'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Rename frame'));
}

class _Client extends TelemetryClientService {
  @override
  Future<ListTriggerableActionsResponse> listTriggerableActions() async =>
      ListTriggerableActionsResponse();
}

class _ActionClient extends _Client {
  final sent = <String>[];

  @override
  Future<ListTriggerableActionsResponse> listTriggerableActions() async =>
      ListTriggerableActionsResponse(
        actions: [
          TriggerableAction(actionName: 'v_weapon_gimbals_state_set_locked'),
          TriggerableAction(actionName: 'v_weapon_gimbals_state_set_unlocked'),
          TriggerableAction(actionName: 'v_weapon_staggered_fire_on'),
          TriggerableAction(actionName: 'v_power_toggle_thrusters'),
          TriggerableAction(actionName: 'v_power_set_off'),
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
    );
  }
}

class _LayoutFile extends DashboardLayoutFile {
  _LayoutFile(this.xml);
  String xml;

  @override
  Future<DashboardLayout?> load() async => DashboardLayout.fromXml(xml);

  @override
  Future<void> save(DashboardLayout layout) async => xml = layout.toXml();
}

class _DelayedLayoutFile extends DashboardLayoutFile {
  final completer = Completer<DashboardLayout?>();

  @override
  Future<DashboardLayout?> load() => completer.future;
}

class _ReloadableLayoutFile extends DashboardLayoutFile {
  _ReloadableLayoutFile(this.xml);
  String? xml;
  Object? loadError;
  Object? saveError;
  Object? deleteError;
  Completer<DashboardLayout?>? pendingLoad;
  Completer<void>? pendingSave;

  @override
  Future<DashboardLayout?> load() async {
    if (pendingLoad != null) return pendingLoad!.future;
    if (loadError != null) throw loadError!;
    return xml == null ? null : DashboardLayout.fromXml(xml!);
  }

  @override
  Future<void> save(DashboardLayout layout) async {
    if (pendingSave != null) await pendingSave!.future;
    if (saveError != null) throw saveError!;
    xml = layout.toXml();
  }

  @override
  Future<void> delete() async {
    if (deleteError != null) throw deleteError!;
    xml = null;
  }
}

class _LayoutTransfer extends DashboardLayoutTransfer {
  String? pickedXml;
  String? exportedXml;
  Object? pickError;
  Object? exportError;
  bool exportResult = true;
  Completer<String?>? pendingPick;

  @override
  Future<String?> pickLayout() async {
    if (pendingPick != null) return pendingPick!.future;
    if (pickError != null) throw pickError!;
    return pickedXml;
  }

  @override
  Future<bool> exportLayout(String xml) async {
    if (exportError != null) throw exportError!;
    exportedXml = xml;
    return exportResult;
  }
}

Widget _dashboard(
  DashboardLayoutFile file, {
  DashboardLayoutTransfer? transfer,
}) => MaterialApp(
  home: Scaffold(
    body: TelemetryDashboard(
      frame: TelemetryDemoFrame.create(),
      telemetryClient: _Client(),
      layoutFile: file,
      layoutTransfer: transfer,
      demoMode: true,
      mode: DashboardMode.designer,
    ),
  ),
);

Future<void> _waitForLayoutAssets(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('dashboard layouts use separate files in the settings folder', () async {
    final directory = await Directory.systemTemp.createTemp('sc-droid-layout-');
    final previous = SettingsService.debugSettingsFile;
    SettingsService.debugSettingsFile = File(
      '${directory.path}${Platform.pathSeparator}settings.ini',
    );
    final designer = DashboardLayoutFile();
    final person = DashboardLayoutFile(DashboardLayoutSlot.person);
    final pilot = DashboardLayoutFile(DashboardLayoutSlot.pilot);
    final designerFile = designer.file;
    final personFile = person.file;
    final pilotFile = pilot.file;
    addTearDown(() async {
      SettingsService.debugSettingsFile = previous;
      if (await designerFile.exists()) await designerFile.delete();
      if (await personFile.exists()) await personFile.delete();
      if (await pilotFile.exists()) await pilotFile.delete();
      await directory.delete();
    });

    expect(designer.file.parent.path, directory.path);
    expect(designer.file.uri.pathSegments.last, 'dashboard_layout.xml');
    expect(person.file.parent.path, directory.path);
    expect(person.file.uri.pathSegments.last, 'dashboard_person_layout.xml');
    expect(pilot.file.uri.pathSegments.last, 'dashboard_pilot_layout.xml');
    final first = DashboardLayout([DashboardPanel(id: 'a', title: 'Person')]);
    final second = DashboardLayout([DashboardPanel(id: 'b', title: 'Pilot')]);
    await designer.save(first);
    await person.save(first);
    await pilot.save(second);
    await person.save(second);
    expect((await person.load())!.frames.single.title, 'Pilot');
    await person.delete();
    expect(await person.load(), isNull);
    expect((await designer.load())!.toXml(), first.toXml());
    expect((await pilot.load())!.toXml(), second.toXml());
  });

  test('designer ignores the layout in the deprecated folder', () async {
    final root = await Directory.systemTemp.createTemp('sc-droid-layout-path-');
    final oldDirectory = Directory(
      '${root.path}${Platform.pathSeparator}scdroid',
    );
    final newDirectory = Directory(
      '${root.path}${Platform.pathSeparator}sc_droid',
    );
    await oldDirectory.create();
    final oldFile = File(
      '${oldDirectory.path}${Platform.pathSeparator}dashboard_layout.xml',
    );
    final oldLayout = DashboardLayout([
      DashboardPanel(id: 'old', title: 'Old'),
    ]);
    final oldXml = oldLayout.toXml();
    await oldFile.writeAsString(oldXml);
    final previous = SettingsService.debugSettingsFile;
    SettingsService.debugSettingsFile = File(
      '${newDirectory.path}${Platform.pathSeparator}settings.ini',
    );
    final designer = DashboardLayoutFile();
    final newFile = designer.file;
    addTearDown(() async {
      SettingsService.debugSettingsFile = previous;
      if (await newFile.exists()) await newFile.delete();
      if (await newDirectory.exists()) await newDirectory.delete();
      await oldFile.delete();
      await oldDirectory.delete();
      await root.delete();
    });

    expect(await designer.load(), isNull);
    final newLayout = DashboardLayout([
      DashboardPanel(id: 'new', title: 'New'),
    ]);
    await designer.save(newLayout);
    expect(newFile.parent.path, newDirectory.path);
    expect((await designer.load())!.toXml(), newLayout.toXml());
    expect(await oldFile.readAsString(), oldXml);
  });

  test('default pilot layout has independent non-overlapping controls', () {
    final layout = createDefaultPilotDashboardLayout();
    expect(layout.frames.map((frame) => frame.id), [
      'player-identity',
      'bio-env',
      'actor-location',
      'quantum-travel',
      'vehicle-instruments',
      'flight-commands',
      'mission',
      'vehicle-systems',
      'subsystems',
      'power',
      'weapons',
    ]);
    expect(layout.header.controlIds, [
      'game-state',
      'game-mode',
      'debug-fps',
      'debug-server-fps',
      'debug-ping',
    ]);
    for (final panel in [layout.header, layout.canvas]) {
      final area = panel == layout.header
          ? DashboardGridArea.header
          : DashboardGridArea.canvas;
      final placements = panel.resolveControlPlacements(4, area: area);
      expect(placements.length, panel.controlIds.length, reason: panel.id);
      for (final entry in placements.entries) {
        final type = panel.controlTypeFor(entry.key);
        expect(findDashboardControlSpec(type), isNotNull, reason: entry.key);
        expect(entry.value.fits(type, area), isTrue, reason: entry.key);
        for (final other in placements.entries.where(
          (other) => other.key != entry.key,
        )) {
          expect(
            entry.value.overlaps(other.value),
            isFalse,
            reason: '${panel.id}: ${entry.key} overlaps ${other.key}',
          );
        }
      }
    }
    expect(
      findDashboardControlSpec('speed')!.group,
      'VehicleFlightInstruments',
    );
    expect(
      findDashboardControlSpec('altitude')!.group,
      'VehicleFlightInstruments',
    );
    expect(
      findDashboardControlSpec('contract-progress')!.group,
      'ActorContract',
    );
    final restored = DashboardLayout.fromXml(layout.toXml());
    expect(restored.toXml(), layout.toXml());
    expect(
      parseImportedDashboardLayout(layout.toXml()).toXml(),
      layout.toXml(),
    );
    expect(
      restored.frames.map((frame) => frame.id),
      layout.frames.map((frame) => frame.id),
    );
    expect(restored.header.controlIds, layout.header.controlIds);
    expect(restored.canvas.controlIds, layout.canvas.controlIds);
  });

  test('all built-in layouts load their respective bundled exports', () async {
    for (final (slot, asset) in [
      (DashboardLayoutSlot.designer, 'assets/layouts/dashboard_layout.xml'),
      (
        DashboardLayoutSlot.person,
        'assets/layouts/dashboard_person_layout.xml',
      ),
      (DashboardLayoutSlot.pilot, 'assets/layouts/dashboard_pilot_layout.xml'),
    ]) {
      final layout = await loadDefaultDashboardLayout(slot);
      final expected = DashboardLayout.fromXml(
        await rootBundle.loadString(asset),
      );
      expect(layout.toXml(), expected.toXml(), reason: slot.name);
      for (final panel in [layout.header, layout.canvas]) {
        for (final controlId in panel.controlIds) {
          expect(
            findDashboardControlSpec(panel.controlTypeFor(controlId)),
            isNotNull,
            reason: '${panel.id}: $controlId',
          );
        }
      }
    }
  });

  test('weapon setting definitions match the palette', () {
    for (final entry in dashboardWeaponSettings.entries) {
      final spec = findDashboardControlSpec(entry.key);
      expect(spec?.group, 'WeaponsSettings', reason: entry.key);
      expect(spec?.label, entry.value.paletteLabel, reason: entry.key);
      expect(spec?.icon, entry.value.icon, reason: entry.key);
    }
  });

  testWidgets(
    'assignments replace Person and Pilot in manual and Adapt modes',
    (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final original = DashboardLayout([
        DashboardPanel(
          id: 'custom',
          title: 'Saved',
          controlIds: ['actor-player-name'],
        ),
      ]).toXml();
      final designer = _ReloadableLayoutFile(original);
      final person = _ReloadableLayoutFile(null);
      final pilot = _ReloadableLayoutFile(null);
      final expectedPerson = await tester.runAsync(
        () => loadDefaultDashboardLayout(DashboardLayoutSlot.person),
      );
      final expectedPilot = await tester.runAsync(
        () => loadDefaultDashboardLayout(DashboardLayoutSlot.pilot),
      );
      var mode = DashboardMode.designer;
      var frame = TelemetryDemoFrame.create();
      late StateSetter update;

      Widget app() => MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return TelemetryDashboard(
                frame: frame,
                telemetryClient: _Client(),
                demoMode: true,
                mode: mode,
                layoutFile: designer,
                personLayoutFile: person,
                pilotLayoutFile: pilot,
              );
            },
          ),
        ),
      );

      Future<void> rename(String title) async {
        await _tapRenameFrame(tester);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), title);
        await tester.tap(find.text('Rename'));
        await tester.pumpAndSettle();
      }

      Future<void> choose(String entry, String action) async {
        await tester.tap(find.byTooltip('Person and Pilot layouts'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(entry));
        await tester.pumpAndSettle();
        final label = entry.endsWith('Person') ? 'Person' : 'Pilot';
        final title = action == 'Restore'
            ? 'Restore built-in $label?'
            : 'Replace $label layout?';
        expect(find.text(title), findsOneWidget);
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
        if (action == 'Restore') await _waitForLayoutAssets(tester);
      }

      await tester.pumpWidget(app());
      await _waitForLayoutAssets(tester);
      update(() => mode = DashboardMode.person);
      await tester.pumpAndSettle();
      expect(shownLayout(tester).toXml(), expectedPerson!.toXml());
      update(() => mode = DashboardMode.flight);
      await tester.pumpAndSettle();
      expect(shownLayout(tester).toXml(), expectedPilot!.toXml());
      update(() => mode = DashboardMode.auto);
      await tester.pumpAndSettle();
      expect(shownLayout(tester).toXml(), expectedPilot.toXml());
      update(() {
        frame = TelemetryDemoFrame.create();
        frame.actor.state.locomotion =
            ActorLocomotionState.ACTOR_LOCOMOTION_STATE_ON_FOOT;
      });
      await tester.pumpAndSettle();
      expect(shownLayout(tester).toXml(), expectedPerson.toXml());
      update(() {
        frame = TelemetryDemoFrame.create();
        mode = DashboardMode.designer;
      });
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit dashboard'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Expand controls'));
      await tester.pumpAndSettle();
      await rename('Custom Person');
      await choose('Use current layout for Person', 'Cancel');
      expect(person.xml, isNull);
      await choose('Use current layout for Person', 'Replace');
      expect(
        DashboardLayout.fromXml(person.xml!).frames.single.title,
        'Custom Person',
      );
      expect(designer.xml, original);
      await rename('Custom Pilot');
      await choose('Use current layout for Pilot', 'Replace');
      expect(
        DashboardLayout.fromXml(pilot.xml!).frames.single.title,
        'Custom Pilot',
      );
      expect(
        DashboardLayout.fromXml(person.xml!).frames.single.title,
        'Custom Person',
      );

      update(() => mode = DashboardMode.person);
      await tester.pumpAndSettle();
      expect(find.text('Custom Person'), findsOneWidget);
      expect(find.byTooltip('Rename frame'), findsNothing);
      expect(find.text('Vega-19'), findsWidgets);
      update(() {
        frame = TelemetryDemoFrame.create();
        frame.actor.state.playerName = 'Updated player';
      });
      await tester.pumpAndSettle();
      expect(find.text('Updated player'), findsWidgets);

      update(() => mode = DashboardMode.flight);
      await tester.pumpAndSettle();
      expect(find.text('Custom Pilot'), findsOneWidget);
      update(() => mode = DashboardMode.auto);
      await tester.pumpAndSettle();
      expect(find.text('Custom Pilot'), findsOneWidget);
      update(() {
        frame = TelemetryDemoFrame.create();
        frame.actor.state.locomotion =
            ActorLocomotionState.ACTOR_LOCOMOTION_STATE_ON_FOOT;
      });
      await tester.pumpAndSettle();
      expect(find.text('Custom Person'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      mode = DashboardMode.person;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('Custom Person'), findsOneWidget);
      update(() => mode = DashboardMode.designer);
      await _waitForLayoutAssets(tester);
      await tester.tap(find.byTooltip('Expand controls'));
      await tester.pumpAndSettle();
      await choose('Restore built-in Person', 'Restore');
      expect(person.xml, isNull);
      expect(pilot.xml, isNotNull);
      await choose('Restore built-in Pilot', 'Restore');
      expect(pilot.xml, isNull);
      update(() => mode = DashboardMode.person);
      await tester.pumpAndSettle();
      expect(shownLayout(tester).toXml(), expectedPerson.toXml());
      update(() => mode = DashboardMode.flight);
      await tester.pumpAndSettle();
      expect(shownLayout(tester).toXml(), expectedPilot.toXml());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('assignment failures leave the existing layout available', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final designer = _ReloadableLayoutFile(
      DashboardLayout([DashboardPanel(id: 'new', title: 'New')]).toXml(),
    );
    final previous = DashboardLayout([
      DashboardPanel(id: 'old', title: 'Old Person'),
    ]).toXml();
    final person = _ReloadableLayoutFile(previous)
      ..saveError = StateError('disk full');
    final pilot = _ReloadableLayoutFile(null);
    var mode = DashboardMode.designer;
    late StateSetter update;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return TelemetryDashboard(
                frame: TelemetryDemoFrame.create(),
                telemetryClient: _Client(),
                demoMode: true,
                mode: mode,
                layoutFile: designer,
                personLayoutFile: person,
                pilotLayoutFile: pilot,
              );
            },
          ),
        ),
      ),
    );
    await _waitForLayoutAssets(tester);
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Person and Pilot layouts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use current layout for Person'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace'));
    await tester.pump();
    expect(
      find.textContaining('Could not update Person dashboard layout'),
      findsOneWidget,
    );
    expect(person.xml, previous);
    update(() => mode = DashboardMode.person);
    await tester.pumpAndSettle();
    expect(find.text('Old Person'), findsOneWidget);
    update(() => mode = DashboardMode.designer);
    await tester.pumpAndSettle();
    person.deleteError = StateError('access denied');
    await tester.tap(find.byTooltip('Person and Pilot layouts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore built-in Person'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore'));
    await tester.pump();
    expect(
      find.textContaining('Could not update Person dashboard layout'),
      findsOneWidget,
    );
    expect(person.xml, previous);
    update(() => mode = DashboardMode.person);
    await tester.pumpAndSettle();
    expect(find.text('Old Person'), findsOneWidget);
  });

  testWidgets('assigned Pilot controls use live actions and demo safeguards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = _ActionClient();
    final layout = _ReloadableLayoutFile(
      DashboardLayout([
        DashboardPanel(
          id: 'power',
          title: 'Custom Power',
          controlIds: ['engines'],
        ),
      ]).toXml(),
    );
    final person = _ReloadableLayoutFile(null);
    final frame = TelemetryDemoFrame.create();
    Future<void> show({
      bool demo = false,
      DashboardMode mode = DashboardMode.flight,
    }) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: frame.deepCopy(),
            telemetryClient: client,
            layoutFile: _ReloadableLayoutFile(null),
            personLayoutFile: person,
            pilotLayoutFile: layout,
            mode: mode,
            demoMode: demo,
          ),
        ),
      ),
    );
    final button = find.descendant(
      of: find.byWidgetPredicate(
        (widget) =>
            widget is VehicleControlCard && widget.controlId == 'engines',
      ),
      matching: find.byType(InkWell),
    );
    bool enabled() => tester.widget<InkWell>(button).onTap != null;

    await show();
    await tester.pumpAndSettle();
    expect(find.text('Custom Power'), findsOneWidget);
    expect(enabled(), isTrue);
    await tester.tap(button);
    await tester.pump();
    expect(client.sent, ['v_power_toggle_thrusters']);
    expect(enabled(), isFalse);
    await show(mode: DashboardMode.auto);
    await tester.pump();
    expect(find.text('Custom Power'), findsOneWidget);
    expect(enabled(), isFalse);
    frame.vehicle.state.power.engines = !frame.vehicle.state.power.engines;
    await show();
    await tester.pump();
    expect(enabled(), isTrue);
    await show(demo: true);
    expect(enabled(), isFalse);
  });

  testWidgets('assigned layout collapses an empty header', (tester) async {
    final layout = DashboardLayout([
      DashboardPanel(id: 'body', title: 'Body'),
    ], header: DashboardPanel(id: dashboardHeaderId, title: 'Header'));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: TelemetryDemoFrame.create(),
            telemetryClient: _Client(),
            demoMode: true,
            mode: DashboardMode.person,
            layoutFile: _ReloadableLayoutFile(null),
            personLayoutFile: _LayoutFile(layout.toXml()),
            pilotLayoutFile: _ReloadableLayoutFile(null),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('control-grid-dashboard-header')),
      findsNothing,
    );
    expect(tester.getTopLeft(canvasGridFinder).dy, 8);
    expect(tester.takeException(), isNull);
  });

  testWidgets('delayed assigned layout replaces the built-in dashboard', (
    tester,
  ) async {
    final person = _DelayedLayoutFile();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: TelemetryDemoFrame.create(),
            telemetryClient: _Client(),
            demoMode: true,
            mode: DashboardMode.person,
            layoutFile: _ReloadableLayoutFile(null),
            personLayoutFile: person,
            pilotLayoutFile: _ReloadableLayoutFile(null),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(FirstPersonTelemetryDashboard), findsOneWidget);
    person.completer.complete(
      DashboardLayout([DashboardPanel(id: 'loaded', title: 'Loaded Person')]),
    );
    await tester.pumpAndSettle();
    expect(find.text('Loaded Person'), findsOneWidget);
  });

  testWidgets(
    'unreadable assigned layouts report an error and use the built-in',
    (tester) async {
      final expected = await tester.runAsync(
        () => loadDefaultDashboardLayout(DashboardLayoutSlot.person),
      );
      final person = _ReloadableLayoutFile(null)
        ..loadError = const FormatException('invalid XML');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelemetryDashboard(
              frame: TelemetryDemoFrame.create(),
              telemetryClient: _Client(),
              demoMode: true,
              mode: DashboardMode.person,
              layoutFile: _ReloadableLayoutFile(null),
              personLayoutFile: person,
              pilotLayoutFile: _ReloadableLayoutFile(null),
            ),
          ),
        ),
      );
      await _waitForLayoutAssets(tester);
      expect(shownLayout(tester).toXml(), expected!.toXml());
      expect(
        find.textContaining('Could not load person dashboard layout'),
        findsOneWidget,
      );
    },
  );

  testWidgets('assigned trigger actions are disabled in demo mode', (
    tester,
  ) async {
    final pilot = _ReloadableLayoutFile(
      DashboardLayout([
        DashboardPanel(
          id: 'commands',
          title: 'Commands',
          controlIds: ['actions'],
        ),
      ]).toXml(),
    );
    final person = _ReloadableLayoutFile(null);
    final client = _ActionClient();
    Future<void> show(bool demo) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: TelemetryDemoFrame.create(),
            telemetryClient: client,
            demoMode: demo,
            mode: DashboardMode.flight,
            layoutFile: _ReloadableLayoutFile(null),
            personLayoutFile: person,
            pilotLayoutFile: pilot,
          ),
        ),
      ),
    );
    final action = find.widgetWithText(
      OutlinedButton,
      'v_power_toggle_thrusters',
    );
    await show(true);
    await tester.pumpAndSettle();
    expect(tester.widget<OutlinedButton>(action).onPressed, isNull);
    await show(false);
    await tester.pump();
    expect(tester.widget<OutlinedButton>(action).onPressed, isNotNull);
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pump();
    expect(client.sent, ['v_power_toggle_thrusters']);
  });

  testWidgets('Designer uses its bundled default without a saved layout', (
    tester,
  ) async {
    final expected = await tester.runAsync(
      () => loadDefaultDashboardLayout(DashboardLayoutSlot.designer),
    );
    final file = _ReloadableLayoutFile(null);
    await tester.pumpWidget(_dashboard(file));
    await _waitForLayoutAssets(tester);
    expect(shownLayout(tester).toXml(), expected!.toXml());
    expect(file.xml, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bundled dashboards reflow on a narrow device', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final designer = await tester.runAsync(
      () => loadDefaultDashboardLayout(DashboardLayoutSlot.designer),
    );
    for (final mode in [
      DashboardMode.designer,
      DashboardMode.person,
      DashboardMode.flight,
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelemetryDashboard(
              key: UniqueKey(),
              frame: TelemetryDemoFrame.create(),
              telemetryClient: _Client(),
              demoMode: true,
              mode: mode,
              layoutFile: _LayoutFile(designer!.toXml()),
              personLayoutFile: _ReloadableLayoutFile(null),
              pilotLayoutFile: _ReloadableLayoutFile(null),
            ),
          ),
        ),
      );
      await _waitForLayoutAssets(tester);
      for (final size in [
        const Size(320, 700),
        const Size(320, 400),
        const Size(400, 800),
        const Size(700, 320),
        const Size(900, 700),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final layout = shownLayout(tester);
        for (final panel in [layout.header, layout.canvas]) {
          final grid = find.byKey(ValueKey('control-grid-${panel.id}'));
          expect(grid, findsOneWidget, reason: '$mode $size ${panel.id}');
          final gridRect = tester.getRect(grid);
          final horizontalOverflow = tester
              .stateList<ScrollableState>(
                find.descendant(of: grid, matching: find.byType(Scrollable)),
              )
              .where(
                (state) =>
                    state.position.axis == Axis.horizontal &&
                    state.position.maxScrollExtent > 0.01,
              );
          expect(
            horizontalOverflow,
            isEmpty,
            reason: '$mode $size ${panel.id}',
          );
          for (final id in panel.controlIds) {
            final rect = tester.getRect(
              find.byKey(ValueKey('grid-control-${panel.id}-$id')),
            );
            expect(rect.left, greaterThanOrEqualTo(gridRect.left - 0.01));
            expect(rect.right, lessThanOrEqualTo(gridRect.right + 0.01));
            final frame = panel == layout.canvas
                ? layout.frameForControl(id)
                : null;
            if (frame != null) {
              final frameRect = tester.getRect(
                find.byKey(ValueKey('grid-frame-${frame.id}')),
              );
              expect(rect.left, greaterThanOrEqualTo(frameRect.left));
              expect(rect.right, lessThanOrEqualTo(frameRect.right));
              expect(rect.top, greaterThanOrEqualTo(frameRect.top));
              expect(rect.bottom, lessThanOrEqualTo(frameRect.bottom + 0.01));
            }
          }
        }
        expect(
          find.byKey(
            const ValueKey('dashboard-horizontal-scrollbar-dashboard-canvas'),
          ),
          findsNothing,
        );
        expect(tester.takeException(), isNull, reason: '$mode $size');
      }
    }
  });

  testWidgets('a tall responsive header leaves room for the canvas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final header = DashboardPanel(id: dashboardHeaderId, title: 'Header');
    for (var column = 0; column < 24; column++) {
      header.addControlInstance(
        'debug-ping',
        placement: DashboardGridPlacement(
          column: column,
          row: 0,
          columnSpan: 1,
          rowSpan: 1,
        ),
      );
    }
    final layout = DashboardLayout.grid(header: header, fillVertical: true);
    await tester.pumpWidget(_dashboard(_LayoutFile(layout.toXml())));
    await _waitForLayoutAssets(tester);
    final headerGrid = find.byKey(
      const ValueKey('control-grid-dashboard-header'),
    );
    final scroll = tester
        .stateList<ScrollableState>(
          find.ancestor(of: headerGrid, matching: find.byType(Scrollable)),
        )
        .firstWhere((state) => state.position.axis == Axis.vertical);
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    expect(tester.getSize(canvasGridFinder).height, greaterThan(0));
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Designer falls back to its bundled default on load error', (
    tester,
  ) async {
    final expected = await tester.runAsync(
      () => loadDefaultDashboardLayout(DashboardLayoutSlot.designer),
    );
    final file = _ReloadableLayoutFile(null)
      ..loadError = StateError('unreadable');
    await tester.pumpWidget(_dashboard(file));
    await _waitForLayoutAssets(tester);
    expect(shownLayout(tester).toXml(), expected!.toXml());
    expect(
      find.textContaining('Could not load dashboard layout'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reset is confirmed and saved only on request', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = DashboardLayout([
      DashboardPanel(id: 'saved', title: 'Saved'),
    ]).toXml();
    final expected = await tester.runAsync(
      () => loadDefaultDashboardLayout(DashboardLayoutSlot.designer),
    );
    final file = _LayoutFile(original);
    await tester.pumpWidget(_dashboard(file));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reset to default'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(shownLayout(tester).frames.single.id, 'saved');
    await tester.tap(find.byTooltip('Reset to default'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await _waitForLayoutAssets(tester);
    expect(file.xml, original);
    expect(shownLayout(tester).toXml(), expected!.toXml());
    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    expect(DashboardLayout.fromXml(file.xml).toXml(), expected.toXml());
    expect(tester.takeException(), isNull);
  });

  testWidgets('a pending load cannot overwrite a confirmed reset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final file = _DelayedLayoutFile();
    final expected = await tester.runAsync(
      () => loadDefaultDashboardLayout(DashboardLayoutSlot.designer),
    );
    await tester.pumpWidget(_dashboard(file));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reset to default'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await _waitForLayoutAssets(tester);
    file.completer.complete(
      DashboardLayout([DashboardPanel(id: 'late', title: 'Late')]),
    );
    await tester.pumpAndSettle();
    expect(shownLayout(tester).toXml(), expected!.toXml());
    expect(tester.takeException(), isNull);
  });

  testWidgets('reload discards unsaved edits only after confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = DashboardLayout([
      DashboardPanel(
        id: 'saved',
        title: 'Saved',
        controlIds: ['oxygen'],
        controlPlacements: {
          'oxygen': const DashboardGridPlacement(
            column: 4,
            row: 3,
            columnSpan: 3,
            rowSpan: 2,
          ),
        },
      ),
    ]).toXml();
    final file = _ReloadableLayoutFile(original);
    await tester.pumpWidget(_dashboard(file));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();

    DashboardFrame panel() => shownLayout(tester).frames.single;
    List<String> controls() => shownLayout(tester).canvas.controlIds;
    Future<void> rename(String name) async {
      await _tapRenameFrame(tester);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        name,
      );
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
    }

    Future<void> reload(String action) async {
      await tester.tap(find.byTooltip('Reload saved layout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }

    await rename('Draft');
    await tester.tap(
      find.byKey(const ValueKey('remove-control-dashboard-canvas-oxygen')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('remove-control-dashboard-header-game-state')),
    );
    await tester.pumpAndSettle();
    await reload('Cancel');
    expect(panel().title, 'Draft');
    expect(controls(), isEmpty);
    expect(
      find.byKey(const ValueKey('grid-control-dashboard-header-game-state')),
      findsNothing,
    );
    await reload('Reload');
    expect(panel().title, 'Saved');
    expect(controls(), ['oxygen']);
    final saved = DashboardLayout.fromXml(original)
        .canvas
        .controlPlacements['oxygen']!;
    final shown = shownLayout(tester).canvas.controlPlacements['oxygen']!;
    expect(shown.column, saved.column);
    expect(shown.row, saved.row);
    expect(
      find.byKey(const ValueKey('grid-control-dashboard-header-game-state')),
      findsOneWidget,
    );
    expect(file.xml, original);
    expect(find.byTooltip('Finish editing'), findsOneWidget);

    await rename('Saved again');
    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    await rename('New draft');
    await reload('Reload');
    expect(panel().title, 'Saved again');
    expect(controls(), ['oxygen']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reload preserves current layout if missing or unreadable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final file = _ReloadableLayoutFile(
      DashboardLayout([DashboardPanel(id: 'saved', title: 'Saved')]).toXml(),
    );
    await tester.pumpWidget(_dashboard(file));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();

    Future<void> reload() async {
      await tester.tap(find.byTooltip('Reload saved layout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reload'));
      await tester.pumpAndSettle();
    }

    file.xml = null;
    await reload();
    expect(find.text('No saved dashboard layout found.'), findsOneWidget);
    expect(shownLayout(tester).frames.single.title, 'Saved');
    await tester.pump(const Duration(seconds: 5));
    file.loadError = StateError('unreadable');
    await reload();
    expect(
      find.textContaining('Could not reload dashboard layout:'),
      findsOneWidget,
    );
    expect(find.text('Saved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an in-progress reload cannot overwrite a newer edit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final file = _ReloadableLayoutFile(
      DashboardLayout([DashboardPanel(id: 'saved', title: 'Saved')]).toXml(),
    );
    await tester.pumpWidget(_dashboard(file));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
    file.pendingLoad = Completer<DashboardLayout?>();
    await tester.tap(find.byTooltip('Reload saved layout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reload'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is IconButton && widget.tooltip == 'Save layout',
            ),
          )
          .onPressed,
      isNull,
    );
    await _tapRenameFrame(tester);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Newer edit',
    );
    file.pendingLoad!.complete(
      DashboardLayout([DashboardPanel(id: 'older', title: 'Old')]),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    expect(find.text('Newer edit'), findsOneWidget);
    expect(
      find.text('Reload cancelled to protect current layout changes.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('save snapshots the layout while newer edits remain unsaved', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final file = _ReloadableLayoutFile(
      DashboardLayout([DashboardPanel(id: 'saved', title: 'Saved')]).toXml(),
    );
    await tester.pumpWidget(_dashboard(file));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
    file.pendingSave = Completer<void>();
    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is IconButton &&
                  widget.tooltip == 'Reload saved layout',
            ),
          )
          .onPressed,
      isNull,
    );
    await _tapRenameFrame(tester);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Newer edit',
    );
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    file.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(DashboardLayout.fromXml(file.xml!).frames.single.title, 'Saved');
    expect(find.text('Newer edit'), findsOneWidget);
    expect(
      find.text('Layout saved; newer changes are unsaved.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('export includes edits without changing the saved layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = DashboardLayout([
      DashboardPanel(id: 'saved', title: 'Saved'),
    ]).toXml();
    final file = _ReloadableLayoutFile(original);
    final transfer = _LayoutTransfer();
    await tester.pumpWidget(_dashboard(file, transfer: transfer));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
    await _tapRenameFrame(tester);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Draft',
    );
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Export layout'));
    await tester.pumpAndSettle();
    expect(
      DashboardLayout.fromXml(transfer.exportedXml!).frames.single.title,
      'Draft',
    );
    expect(file.xml, original);
    expect(find.text('Dashboard layout exported.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    transfer.exportResult = false;
    await tester.tap(find.byTooltip('Export layout'));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard layout exported.'), findsNothing);
    transfer.exportError = StateError('export failed');
    await tester.tap(find.byTooltip('Export layout'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Could not export dashboard layout:'),
      findsOneWidget,
    );
    expect(file.xml, original);
    expect(tester.takeException(), isNull);
  });

  testWidgets('import confirms before replacing and saving the layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = DashboardLayout([
      DashboardPanel(id: 'saved', title: 'Saved'),
    ]).toXml();
    final imported = DashboardLayout([
      DashboardPanel(
        id: 'imported',
        title: 'Imported',
        controlIds: ['oxygen', 'oxygen#2'],
        controlTypes: {'oxygen#2': 'oxygen'},
      ),
    ]).toXml();
    final file = _ReloadableLayoutFile(original);
    final transfer = _LayoutTransfer()..pickedXml = imported;
    await tester.pumpWidget(_dashboard(file, transfer: transfer));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Import layout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(file.xml, original);
    expect(find.text('Saved'), findsOneWidget);

    await tester.tap(find.byTooltip('Import layout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import').last);
    await tester.pumpAndSettle();
    expect(file.xml, imported);
    final panel = shownLayout(tester).frames.single;
    expect(panel.id, 'imported');
    final canvas = shownLayout(tester).canvas;
    expect(canvas.controlIds, ['oxygen', 'oxygen#2']);
    expect(canvas.controlTypeFor('oxygen#2'), 'oxygen');
    expect(find.text('Dashboard layout imported and saved.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('import cancellation and failures preserve the current layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = DashboardLayout([
      DashboardPanel(id: 'saved', title: 'Saved'),
    ]).toXml();
    final file = _ReloadableLayoutFile(original);
    final transfer = _LayoutTransfer();
    await tester.pumpWidget(_dashboard(file, transfer: transfer));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Import layout'));
    await tester.pumpAndSettle();
    expect(find.text('Import dashboard layout?'), findsNothing);
    transfer.pickedXml = '<not-a-dashboard/>';
    await tester.tap(find.byTooltip('Import layout'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Could not import dashboard layout:'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    transfer.pickError = StateError('read failed');
    await tester.tap(find.byTooltip('Import layout'));
    await tester.pumpAndSettle();
    expect(find.textContaining('read failed'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    transfer.pickError = null;
    transfer.pickedXml = DashboardLayout([
      DashboardPanel(id: 'imported', title: 'Imported'),
    ]).toXml();
    file.saveError = StateError('save failed');
    await tester.tap(find.byTooltip('Import layout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('save failed'), findsOneWidget);
    expect(file.xml, original);
    expect(find.text('Saved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('import protects edits during selection and saving', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = DashboardLayout([
      DashboardPanel(id: 'saved', title: 'Saved'),
    ]).toXml();
    final imported = DashboardLayout([
      DashboardPanel(id: 'imported', title: 'Imported'),
    ]).toXml();
    final file = _ReloadableLayoutFile(original);
    final transfer = _LayoutTransfer()..pendingPick = Completer<String?>();
    await tester.pumpWidget(_dashboard(file, transfer: transfer));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Import layout'));
    await tester.pumpAndSettle();
    await _tapRenameFrame(tester);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Draft',
    );
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    transfer.pendingPick!.complete(imported);
    await tester.pumpAndSettle();
    expect(
      find.text('Import cancelled to protect current layout changes.'),
      findsOneWidget,
    );
    expect(file.xml, original);
    expect(find.text('Draft'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    transfer.pendingPick = null;
    transfer.pickedXml = imported;
    file.pendingSave = Completer<void>();
    await tester.tap(find.byTooltip('Import layout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import').last);
    await tester.pumpAndSettle();
    await _tapRenameFrame(tester);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Newer draft',
    );
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    file.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(file.xml, imported);
    expect(find.text('Newer draft'), findsOneWidget);
    expect(
      find.text('Layout imported and saved; newer changes are unsaved.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('default panels fit a desktop dashboard viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1317, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(toolbarHeight: 70),
          body: TelemetryDashboard(
            frame: TelemetryDemoFrame.create(),
            telemetryClient: _Client(),
            layoutFile: _DelayedLayoutFile(),
            demoMode: true,
            mode: DashboardMode.designer,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bioShell = tester.widget<DashboardFrameCard>(
      find.byKey(const ValueKey('designer-frame-bio-env')),
    );
    final locationShell = tester.widget<DashboardFrameCard>(
      find.byKey(const ValueKey('designer-frame-actor-location')),
    );
    expect(bioShell.cockpitStyle, isTrue);
    expect(bioShell.icon, Icons.favorite);
    expect(locationShell.cockpitStyle, isFalse);
    expect(locationShell.icon, Icons.place);
    final bounds = tester.getRect(canvasGridFinder);
    for (final frame in createDefaultPilotDashboardLayout().frames) {
      final card = find.byKey(ValueKey('designer-frame-${frame.id}'));
      expect(card, findsOneWidget, reason: frame.id);
      final rect = tester.getRect(card);
      expect(rect.left, greaterThanOrEqualTo(bounds.left), reason: frame.id);
      expect(rect.right, lessThanOrEqualTo(bounds.right), reason: frame.id);
      expect(rect.top, greaterThanOrEqualTo(bounds.top), reason: frame.id);
      expect(rect.bottom, lessThanOrEqualTo(bounds.bottom), reason: frame.id);
    }
    final canvas = createDefaultPilotDashboardLayout().canvas;
    final overflowingControls = <String>[];
    for (final id in canvas.controlIds) {
      final control = find.byKey(ValueKey('grid-control-${canvas.id}-$id'));
      expect(control, findsOneWidget, reason: id);
      final scrollables = find.descendant(
        of: control,
        matching: find.byType(Scrollable),
      );
      for (final element in scrollables.evaluate()) {
        final state = (element as StatefulElement).state as ScrollableState;
        if (state.position.maxScrollExtent > 0) {
          overflowingControls.add('$id (${state.position.maxScrollExtent})');
        }
      }
    }
    expect(overflowingControls, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('countermeasure readings sum matching pods and update', (
    tester,
  ) async {
    final weapons = WeaponsFrame(
      countermeasures: [
        Countermeasures(
          type: Countermeasures_CountermeasureType.COUNTERMEASURE_TYPE_DECOY,
          amount: 10,
        ),
        Countermeasures(
          type: Countermeasures_CountermeasureType.COUNTERMEASURE_TYPE_DECOY,
          amount: 4,
        ),
        Countermeasures(
          type: Countermeasures_CountermeasureType.COUNTERMEASURE_TYPE_NOISE,
          amount: 3,
        ),
      ],
    );
    Widget content(WeaponsFrame? frame) => MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            for (final id in ['countermeasure-decoy', 'countermeasure-noise'])
              AutoWeaponSummaryControl(controlId: id, weapons: frame),
          ],
        ),
      ),
    );
    await tester.pumpWidget(content(weapons));
    expect(find.text('14'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await tester.pumpWidget(content(null));
    expect(find.text('--'), findsNWidgets(2));
  });

  testWidgets('default panels remain reachable on a narrow viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_dashboard(_DelayedLayoutFile()));
    await tester.pumpAndSettle();
    final weapons = find.byKey(const ValueKey('designer-frame-weapons'));
    await tester.ensureVisible(weapons);
    await tester.pumpAndSettle();
    final bounds = tester.getRect(canvasGridFinder);
    expect(bounds.overlaps(tester.getRect(weapons)), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Designer weapon controls share action and telemetry state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = _ActionClient();
    final file = _LayoutFile(
      DashboardLayout([
        DashboardPanel(
          id: 'weapon-controls',
          title: 'Weapon controls',
          controlIds: ['weapon-gimbals', 'weapon-staggered'],
        ),
      ]).toXml(),
    );
    final frame = TelemetryDemoFrame.create();
    frame.weapons.settings = WeaponsSettings();
    frame.actor.state
      ..locomotion = ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED
      ..crewRole = ActorCrewRole.ACTOR_CREW_ROLE_PILOT;
    Future<void> show({
      bool demo = false,
      DashboardMode mode = DashboardMode.designer,
    }) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: frame.deepCopy(),
            telemetryClient: client,
            layoutFile: file,
            mode: mode,
            demoMode: demo,
          ),
        ),
      ),
    );
    Finder toggle(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );
    bool enabled(String label) =>
        tester.widget<Semantics>(toggle(label)).properties.onTap != null;

    await show();
    await tester.pumpAndSettle();
    expect(enabled('GIMBALS LOCKED'), isTrue);
    expect(enabled('STAGGERED FIRE'), isTrue);
    await tester.tap(toggle('GIMBALS LOCKED'));
    await tester.pump();
    expect(client.sent, ['v_weapon_gimbals_state_set_locked']);
    expect(enabled('GIMBALS LOCKED'), isFalse);
    expect(enabled('STAGGERED FIRE'), isFalse);
    await show(mode: DashboardMode.auto);
    await tester.pump();
    expect(enabled('GIMBALS LOCKED'), isFalse);
    await show();
    await tester.pump();
    expect(enabled('GIMBALS LOCKED'), isFalse);
    frame.weapons.settings.gimbalsLocked = true;
    await show();
    await tester.pump();
    expect(enabled('GIMBALS LOCKED'), isTrue);
    expect(enabled('STAGGERED FIRE'), isTrue);
    expect(
      tester.widget<Semantics>(toggle('GIMBALS LOCKED')).properties.toggled,
      isTrue,
    );

    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
    expect(enabled('GIMBALS LOCKED'), isFalse);
    await tester.tap(find.byTooltip('Finish editing'));
    await tester.pumpAndSettle();
    await show(demo: true);
    expect(enabled('GIMBALS LOCKED'), isFalse);
    frame.actor.state.crewRole = ActorCrewRole.ACTOR_CREW_ROLE_CREW;
    await show();
    expect(enabled('GIMBALS LOCKED'), isFalse);
    frame.actor.state.crewRole = ActorCrewRole.ACTOR_CREW_ROLE_PILOT;
    frame.weapons.clearSettings();
    await show();
    expect(enabled('GIMBALS LOCKED'), isFalse);
    expect(
      tester.widget<Semantics>(toggle('GIMBALS LOCKED')).properties.toggled,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Designer power actions retain thruster lock across modes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = _ActionClient();
    final file = _LayoutFile(
      DashboardLayout([
        DashboardPanel(
          id: 'power-controls',
          title: 'Power',
          controlIds: ['engines', 'powerplants'],
        ),
      ]).toXml(),
    );
    final frame = TelemetryDemoFrame.create();
    frame.actor.state
      ..locomotion = ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED
      ..crewRole = ActorCrewRole.ACTOR_CREW_ROLE_PILOT;
    Future<void> show({
      bool demo = false,
      DashboardMode mode = DashboardMode.designer,
    }) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: frame.deepCopy(),
            telemetryClient: client,
            layoutFile: file,
            mode: mode,
            demoMode: demo,
          ),
        ),
      ),
    );
    Finder button(String id) => find.descendant(
      of: find.byWidgetPredicate(
        (widget) => widget is VehicleControlCard && widget.controlId == id,
      ),
      matching: find.byType(InkWell),
    );
    bool enabled(String id) => tester.widget<InkWell>(button(id)).onTap != null;

    await show();
    await tester.pumpAndSettle();
    expect(enabled('engines'), isTrue);
    expect(enabled('powerplants'), isTrue);
    final initial = frame.vehicle.state.power.engines;
    await tester.tap(button('engines'));
    await tester.pump();
    expect(client.sent, ['v_power_toggle_thrusters']);
    expect(enabled('engines'), isFalse);
    await show(mode: DashboardMode.auto);
    await tester.pump();
    expect(enabled('engines'), isFalse);
    await show();
    await tester.pump();
    expect(enabled('engines'), isFalse);
    frame.vehicle.state.power.engines = !initial;
    await show();
    await tester.pump();
    expect(enabled('engines'), isTrue);

    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
    expect(enabled('engines'), isFalse);
    await tester.tap(find.byTooltip('Finish editing'));
    await tester.pumpAndSettle();
    await show(demo: true);
    expect(enabled('engines'), isFalse);
    frame.actor.state.crewRole = ActorCrewRole.ACTOR_CREW_ROLE_CREW;
    await show();
    expect(enabled('engines'), isFalse);
    expect(tester.takeException(), isNull);
  });
}
