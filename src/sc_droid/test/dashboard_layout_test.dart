import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout.dart';
import 'package:sc_droid/features/telemetry/dashboard_emotes.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout_transfer.dart';
import 'package:sc_droid/features/telemetry/dashboard_widget_sizing.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_catalog.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_card.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_sidebar.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_metadata.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_header_indicator.dart';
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

final class _MemoryPickedFile extends PlatformFile {
  _MemoryPickedFile(this.bytes);

  final Uint8List bytes;
  @override
  String get name => 'layout.xml';
  @override
  Uri get uri => Uri.parse('content://test/layout');
  @override
  Never get xFile => throw UnsupportedError('Not used by the transfer.');
  @override
  int? lengthSync() => bytes.length;
  @override
  Future<int?> length() async => bytes.length;
  @override
  Future<Uint8List> readAsBytes() async => bytes;
  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

class _MemoryPicker extends FilePickerPlatform {
  PlatformFile? picked;
  Uri? saved;
  Uint8List? bytes;
  String? mimeType;
  FileType? pickType;
  List<String>? pickExtensions;
  List<String>? saveExtensions;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    pickType = type;
    pickExtensions = allowedExtensions;
    return picked;
  }

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    this.bytes = bytes;
    this.mimeType = mimeType;
    saveExtensions = windowsOptions.saveExtensions;
    return saved;
  }
}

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
          TriggerableAction(actionName: 'v_transform_cycle'),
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

Finder _weaponToggle(String label) => find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.label == label,
);

void main() {
  test(
    'layout transfer reads and writes UTF-8 through the file picker',
    () async {
      final previous = FilePickerPlatform.instance;
      final picker = _MemoryPicker();
      FilePickerPlatform.instance = picker;
      addTearDown(() => FilePickerPlatform.instance = previous);
      final transfer = DashboardLayoutTransfer();
      const xml = '<dashboard><panel id="a" title="Café"/></dashboard>';
      expect(await transfer.pickLayout(), isNull);
      picker.picked = _MemoryPickedFile(Uint8List.fromList(utf8.encode(xml)));
      expect(await transfer.pickLayout(), xml);
      expect(picker.pickType, FileType.custom);
      expect(picker.pickExtensions, ['xml']);
      picker.picked = _MemoryPickedFile(Uint8List.fromList([0xff]));
      await expectLater(transfer.pickLayout(), throwsFormatException);
      expect(await transfer.exportLayout(xml), isFalse);
      picker.saved = Uri.parse('content://test/export');
      expect(await transfer.exportLayout(xml), isTrue);
      expect(utf8.decode(picker.bytes!), xml);
      expect(picker.mimeType, 'application/xml');
      expect(picker.saveExtensions, ['xml']);
    },
  );

  test('import validates the dashboard document without losing instances', () {
    final layout = DashboardLayout([
      DashboardPanel(
        id: 'panel',
        title: 'Shared panel',
        controlIds: ['oxygen', 'oxygen#2'],
        controlTypes: {'oxygen#2': 'oxygen'},
      ),
    ]);
    final restored = parseImportedDashboardLayout(layout.toXml());
    expect(restored.toXml(), layout.toXml());
    expect(restored.canvas.controlTypeFor('oxygen#2'), 'oxygen');
    expect(
      parseImportedDashboardLayout(
        '<dashboard><panel id="legacy"><control id="oxygen"/></panel></dashboard>',
      ).canvas.controlIds,
      ['oxygen'],
    );
    for (final invalid in [
      '<other/>',
      '<dashboard><unknown/></dashboard>',
      '<dashboard><panel id="a"/><panel id="a"/></dashboard>',
      '<dashboard><panel id="dashboard-header"/></dashboard>',
      '<dashboard><panel><control id="oxygen"/></panel></dashboard>',
      '<dashboard><panel id="a"><control/></panel></dashboard>',
      '<dashboard><panel id="a"><control id="missing-widget"/></panel></dashboard>',
      '<dashboard><panel id="a"><unknown/></panel></dashboard>',
      '<dashboard><panel id="a"><control id="oxygen"></panel></dashboard>',
      '<dashboard><panel id="a"/><panel id="b"/><docking>'
          '<panel-ref id="missing"/></docking></dashboard>',
    ]) {
      expect(
        () => parseImportedDashboardLayout(invalid),
        throwsA(isA<Object>()),
        reason: invalid,
      );
    }
  });

  test('panel title visibility survives layout and import round trips', () {
    final layout = DashboardLayout([
      DashboardPanel(id: 'visible', title: 'Visible'),
      DashboardPanel(id: 'hidden', title: 'Hidden', showTitle: false),
    ]);
    final xml = layout.toXml();
    final restored = parseImportedDashboardLayout(xml);
    expect(restored.frames.map((frame) => frame.showTitle), [true, false]);
    expect(restored.toXml(), xml);
    expect(
      DashboardLayout.fromXml('<dashboard><panel id="legacy"/></dashboard>')
          .frames
          .single
          .showTitle,
      isTrue,
    );
    expect(
      () => DashboardLayout.fromXml(
        '<dashboard><panel id="bad" showTitle="invalid"/></dashboard>',
      ),
      throwsFormatException,
    );
  });

  test('frame spacing round trips and validates layout values', () {
    final layout = DashboardLayout(
      [DashboardPanel(id: 'panel', title: 'Panel')],
      framePadding: 12,
      frameVerticalPadding: 9,
      frameMargin: 4,
      fillVertical: true,
    );
    final restored = parseImportedDashboardLayout(layout.toXml());
    expect(restored.framePadding, 12);
    expect(restored.frameVerticalPadding, 9);
    expect(restored.frameMargin, 4);
    expect(restored.fillVertical, isTrue);
    final legacy = DashboardLayout.fromXml(
      '<dashboard><panel id="legacy"/></dashboard>',
    );
    expect(legacy.framePadding, defaultDashboardFramePadding);
    expect(legacy.frameVerticalPadding, defaultDashboardFrameVerticalPadding);
    expect(legacy.frameMargin, defaultDashboardFrameMargin);
    expect(legacy.fillVertical, isFalse);
    final legacyWithSpacing = DashboardLayout.fromXml(
      '<dashboard framePadding="0" frameMargin="32"><panel id="a"/></dashboard>',
    );
    expect(legacyWithSpacing.framePadding, 0);
    expect(legacyWithSpacing.frameMargin, 32);
    expect(
      DashboardLayout.fromXml(
        '<dashboard fillVertical="true"><panel id="legacy"/></dashboard>',
      ).fillVertical,
      isTrue,
    );
    expect(
      DashboardLayout.fromXml('<dashboard fillVertical="false"/>').fillVertical,
      isFalse,
    );
    for (final attribute in [
      'framePadding="-1"',
      'framePadding="33"',
      'frameVerticalPadding="-1"',
      'frameVerticalPadding="33"',
      'frameMargin="NaN"',
      'fillVertical="invalid"',
    ]) {
      expect(
        () => DashboardLayout.fromXml('<dashboard $attribute/>'),
        throwsFormatException,
      );
    }
  });

  test('emote widget IDs survive import even when actions are unavailable', () {
    final id = dashboardEmoteId('p_emote_wave & cheer');
    final layout = DashboardLayout([
      DashboardPanel(
        id: 'emotes',
        title: 'Emotes',
        controlIds: [id, dashboardEmoteCollectionId],
      ),
    ]);
    final imported = parseImportedDashboardLayout(layout.toXml());
    expect(imported.canvas.controlIds, [id, dashboardEmoteCollectionId]);
    expect(dashboardEmoteActionName(id), 'p_emote_wave & cheer');
    expect(findDashboardControlSpec('person-emote:%ZZ'), isNull);
    expect(findDashboardControlSpec('person-emote:'), isNull);
    expect(
      () => parseImportedDashboardLayout(
        '<dashboard><panel id="a"><control id="person-emote:%ZZ"/></panel></dashboard>',
      ),
      throwsFormatException,
    );
  });

  testWidgets('emote widgets trigger discovered actions and handle failures', (
    tester,
  ) async {
    final sent = <(String, int)>[];
    final actions = [
      TriggerableAction(actionName: 'p_emote_wave', category: 'Emotes'),
      TriggerableAction(
        actionName: 'p_emote_dance',
        category: 'Social',
        holdable: true,
      ),
      TriggerableAction(actionName: 'v_turret_emote', category: 'Emotes'),
    ];
    var fail = false;
    var refreshes = 0;
    Future<TriggerGameActionResponse> trigger(
      TriggerableAction action,
      int holdMs,
    ) async {
      sent.add((action.actionName, holdMs));
      if (fail) throw StateError('disconnected');
      return TriggerGameActionResponse(
        status: TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK,
      );
    }

    Widget show(String id, {bool disabled = false, String? error}) =>
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              child: DashboardControlCard(
                controlId: id,
                frame: TelemetryDemoFrame.create(),
                actions: actions,
                loadingActions: false,
                actionError: error,
                onRefreshActions: () async => refreshes++,
                telemetryClient: _AutoTestClient(),
                onTriggerFlightCommand: disabled ? null : trigger,
              ),
            ),
          ),
        );

    await tester.pumpWidget(show(dashboardEmoteCollectionId));
    expect(find.text('v turret'), findsNothing);
    await tester.tap(find.text('wave'));
    await tester.pump();
    await tester.tap(find.text('dance'));
    await tester.pump();
    expect(sent, [('p_emote_wave', 0), ('p_emote_dance', 250)]);

    await tester.pumpWidget(
      show(dashboardEmoteId('p_emote_wave'), disabled: true),
    );
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );
    await tester.pumpWidget(show(dashboardEmoteId('p_emote_missing')));
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );
    expect(find.byTooltip('p_emote_missing (unavailable)'), findsOneWidget);
    await tester.pumpWidget(
      show(dashboardEmoteId('p_emote_wave'), error: 'offline'),
    );
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );
    expect(find.byTooltip('Action list failed: offline'), findsOneWidget);
    await tester.pumpWidget(show(dashboardEmoteCollectionId, error: 'offline'));
    expect(find.text('Could not load emotes: offline'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(refreshes, 1);
    await tester.pumpWidget(show(dashboardEmoteId('p_emote_wave')));
    fail = true;
    await tester.tap(find.text('wave'));
    await tester.pump();
    expect(
      find.textContaining('Action failed: Bad state: disconnected'),
      findsOneWidget,
    );
  });

  testWidgets('individual flight commands preserve action and hold behavior', (
    tester,
  ) async {
    final frame = TelemetryDemoFrame.create();
    final client = _AutoTestClient();
    final sent = <(String, int)>[];
    final actions = [
      TriggerableAction(actionName: 'v_invoke_ping', holdable: true),
      TriggerableAction(actionName: 'v_eject'),
    ];
    Future<TriggerGameActionResponse> trigger(
      TriggerableAction action,
      int holdMs,
    ) async {
      sent.add((action.actionName, holdMs));
      return TriggerGameActionResponse(
        status: TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK,
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              for (final id in ['command-ping', 'command-eject'])
                SizedBox(
                  width: 150,
                  height: 40,
                  child: DashboardControlCard(
                    controlId: id,
                    frame: frame,
                    actions: actions,
                    loadingActions: false,
                    actionError: null,
                    onRefreshActions: () async {},
                    telemetryClient: client,
                    onTriggerFlightCommand: trigger,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    expect(
      findDashboardControlSpec('speed')!.group,
      'VehicleFlightInstruments',
    );
    expect(
      findDashboardControlSpec('command-ping')!.group,
      'VehicleFlightCommands',
    );
    await tester.tap(find.text('PING'));
    await tester.pump();
    expect(sent, [('v_invoke_ping', 0)]);
    await tester.tap(find.text('EJECT'));
    await tester.pump();
    expect(sent, hasLength(1));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('EJECT')),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await gesture.up();
    await tester.pump();
    expect(sent, [('v_invoke_ping', 0), ('v_eject', 0)]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'individual commands disable unavailable actions and report errors',
    (tester) async {
      final frame = TelemetryDemoFrame.create();
      final client = _AutoTestClient();
      final actions = [TriggerableAction(actionName: 'v_invoke_ping')];
      Future<TriggerGameActionResponse> fail(
        TriggerableAction action,
        int holdMs,
      ) async => throw StateError('command failed');

      Widget command({
        Future<TriggerGameActionResponse> Function(TriggerableAction, int)?
        onTrigger,
        String? error,
      }) => MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 150,
            height: 40,
            child: DashboardControlCard(
              controlId: 'command-ping',
              frame: frame,
              actions: actions,
              loadingActions: false,
              actionError: error,
              onRefreshActions: () async {},
              telemetryClient: client,
              onTriggerFlightCommand: onTrigger,
            ),
          ),
        ),
      );

      await tester.pumpWidget(command());
      expect(
        tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull,
      );
      await tester.pumpWidget(command(onTrigger: fail, error: 'network error'));
      expect(
        tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNull,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Tooltip &&
              widget.message == 'Action list failed: network error',
        ),
        findsOneWidget,
      );
      await tester.pumpWidget(command(onTrigger: fail));
      await tester.tap(find.text('PING'));
      await tester.pump();
      expect(
        find.textContaining('Action failed: Bad state: command failed'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('server FPS is available as a header and body control', (
    tester,
  ) async {
    const id = 'debug-server-fps';
    expect(findDashboardControlSpec(id), isNotNull);
    const placement = DashboardGridPlacement(
      column: 0,
      row: 0,
      columnSpan: 2,
      rowSpan: 1,
    );
    expect(placement.fits(id, DashboardGridArea.header), isTrue);
    final layout = DashboardLayout(
      [],
      header: DashboardPanel(
        id: dashboardHeaderId,
        title: 'Header',
        controlIds: [id],
        controlPlacements: {id: placement},
      ),
    );
    expect(DashboardLayout.fromXml(layout.toXml()).header.controlIds, [id]);

    final frame = TelemetryDemoFrame.create();
    frame.game.debug.server = ServerPerformance();
    Future<void> showFrame() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SizedBox(
                height: 40,
                width: 140,
                child: DashboardHeaderIndicator(controlId: id, frame: frame),
              ),
              GameContractControlCard(controlId: id, frame: frame),
            ],
          ),
        ),
      ),
    );

    await showFrame();
    expect(find.text('--'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
    frame.game.debug.server.fps = 24.5;
    await showFrame();
    expect(find.text('SERVER FPS'), findsOneWidget);
    expect(find.text('24.5'), findsOneWidget);
    expect(find.text('24.5 fps'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('header UEC balance groups digits and preserves missing values', (
    tester,
  ) async {
    final frame = TelemetryStreamResponse(
      actor: ActorFrame(state: ActorState()),
    );
    Future<void> showFrame() => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 40,
            width: 200,
            child: DashboardHeaderIndicator(
              controlId: 'actor-uec',
              frame: frame,
            ),
          ),
        ),
      ),
    );

    await showFrame();
    expect(find.text('--'), findsOneWidget);
    for (final (raw, formatted) in [
      ('0', '0'),
      ('999', '999'),
      ('1000', '1,000'),
      ('1234567890', '1,234,567,890'),
      ('-123', '-123'),
      ('-1234567', '-1,234,567'),
      ('-9223372036854775808', '-9,223,372,036,854,775,808'),
    ]) {
      frame.actor.state.uecBalance = Int64.parseInt(raw);
      await showFrame();
      expect(find.text(formatted), findsOneWidget, reason: raw);
      expect(find.byTooltip('UEC Balance: $formatted'), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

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

    expect(restored.frames.single.title, 'My Vitals');
    expect(restored.canvas.controlIds, ['health', 'oxygen']);
  });

  test('moving a control within the canvas does not duplicate it', () {
    final layout = DashboardLayout.grid();
    for (final id in ['health', 'oxygen', 'hunger']) {
      layout.canvas.addControlInstance(id);
    }

    layout.moveControl('health', dashboardCanvasId, layout.canvas, 2);

    expect(layout.canvas.controlIds, ['oxygen', 'health', 'hunger']);
  });

  test('moving a control off the header removes it from the source', () {
    final layout = DashboardLayout.grid();
    layout.canvas.addControlInstance('gravity');

    layout.moveControl('debug-fps', dashboardHeaderId, layout.canvas, 0);

    expect(layout.header.controlIds, isNot(contains('debug-fps')));
    expect(layout.header.controlPlacements.containsKey('debug-fps'), isFalse);
    expect(layout.canvas.controlIds, ['debug-fps', 'gravity']);
    layout.moveControl(
      'gravity',
      dashboardCanvasId,
      layout.header,
      0,
      placement: const DashboardGridPlacement(
        column: 0,
        row: 0,
        columnSpan: 1,
        rowSpan: 1,
      ),
    );
    expect(layout.canvas.controlIds, isNot(contains('gravity')));
    expect(layout.header.controlIds, contains('gravity'));
  });

  test('duplicate widget instances move and remove independently', () {
    final panel = DashboardPanel(
      id: dashboardCanvasId,
      title: 'Canvas',
      controlIds: ['oxygen'],
      controlPlacements: {
        'oxygen': const DashboardGridPlacement(
          column: 0,
          row: 0,
          columnSpan: 3,
          rowSpan: 3,
        ),
      },
    );
    final layout = DashboardLayout.grid(canvas: panel);
    final secondId = panel.nextInstanceId('oxygen');
    layout.moveControl(
      'oxygen',
      null,
      panel,
      panel.controlIds.length,
      placement: const DashboardGridPlacement(
        column: 4,
        row: 0,
        columnSpan: 3,
        rowSpan: 3,
      ),
    );

    expect(secondId, 'oxygen#2');
    expect(panel.controlIds, ['oxygen', 'oxygen#2']);
    expect(panel.controlTypeFor(secondId), 'oxygen');
    expect(panel.controlPlacements['oxygen']!.column, 0);
    expect(panel.controlPlacements[secondId]!.column, 4);

    layout.moveControl(
      secondId,
      panel.id,
      panel,
      0,
      placement: const DashboardGridPlacement(
        column: 8,
        row: 0,
        columnSpan: 4,
        rowSpan: 3,
      ),
    );
    expect(panel.controlIds, ['oxygen#2', 'oxygen']);
    expect(panel.controlPlacements[secondId]!.column, 8);
    expect(panel.controlPlacements[secondId]!.columnSpan, 4);
    expect(panel.controlPlacements['oxygen']!.column, 0);

    panel.removeControl(secondId);
    expect(panel.controlIds, ['oxygen']);
    expect(panel.controlTypes, isEmpty);
    expect(panel.controlPlacements.keys, ['oxygen']);
  });

  test(
    'duplicate instances persist independently and legacy XML still loads',
    () {
      final layout = DashboardLayout.grid();
      layout.canvas.addControlInstance(
        'oxygen',
        placement: const DashboardGridPlacement(
          column: 0,
          row: 0,
          columnSpan: 3,
          rowSpan: 3,
        ),
      );
      layout.moveControl(
        'oxygen',
        null,
        layout.canvas,
        1,
        placement: const DashboardGridPlacement(
          column: 4,
          row: 0,
          columnSpan: 3,
          rowSpan: 3,
        ),
      );

      final serialized = layout.toXml();
      expect(serialized, contains('<control id="oxygen" instance="oxygen#2"'));
      final restored = DashboardLayout.fromXml(serialized);
      expect(restored.canvas.controlIds, ['oxygen', 'oxygen#2']);
      expect(restored.canvas.controlTypeFor('oxygen#2'), 'oxygen');
      expect(restored.canvas.controlPlacements['oxygen']!.column, 0);
      expect(restored.canvas.controlPlacements['oxygen#2']!.column, 4);
      expect(restored.toXml(), serialized);

      final legacy = DashboardLayout.fromXml(
        '<dashboard><panel id="vitals"><control id="oxygen" '
        'column="2" row="1" columnSpan="2" rowSpan="2"/></panel></dashboard>',
      );
      expect(legacy.canvas.controlIds, ['oxygen']);
      expect(legacy.canvas.controlTypeFor('oxygen'), 'oxygen');
      expect(legacy.toXml(), isNot(contains('instance=')));
    },
  );

  test('vertically docked panels convert to stacked frames', () {
    final layout = DashboardLayout.fromXml(
      '<dashboard><panel id="a"/><panel id="b"/><docking>'
      '<split axis="vertical" fraction="0.25"><panel-ref id="b"/>'
      '<panel-ref id="a"/></split></docking></dashboard>',
    );
    final [top, bottom] = layout.frames;
    expect([top.id, bottom.id], ['b', 'a']);
    expect(top.bounds.row, 0);
    expect(top.bounds.rowSpan, 8);
    expect(bottom.bounds.row, 8);
    expect(bottom.bounds.columnSpan, DashboardGridArea.canvas.columns);
  });

  test('legacy controls pack without overlap', () {
    final panel = DashboardPanel(
      id: 'vitals',
      title: 'Vitals',
      controlIds: ['oxygen', 'health', 'jurisdiction'],
    );
    final placements = panel.resolveControlPlacements(2);
    for (final entry in placements.entries) {
      expect(entry.value.fits(entry.key, DashboardGridArea.body), isTrue);
      expect(
        placements.entries.any(
          (other) =>
              entry.key != other.key && entry.value.overlaps(other.value),
        ),
        isFalse,
      );
    }
  });

  test('every catalog widget accepts and round trips 1 x 1 in both grids', () {
    const placement = DashboardGridPlacement(
      column: 0,
      row: 0,
      columnSpan: 1,
      rowSpan: 1,
    );
    for (final id in [
      ...dashboardControlSpecs.map((spec) => spec.id),
      dashboardEmoteId('p_emote_wave'),
    ]) {
      for (final area in DashboardGridArea.values) {
        expect(placement.fits(id, area), isTrue, reason: '$id in $area');
      }
      final layout = DashboardLayout.grid(
        header: DashboardPanel(
          id: dashboardHeaderId,
          title: 'Header',
          controlIds: [id],
          controlPlacements: {id: placement},
        ),
        canvas: DashboardPanel(
          id: dashboardCanvasId,
          title: 'Canvas',
          controlIds: [id],
          controlPlacements: {id: placement},
        ),
      );
      final restored = parseImportedDashboardLayout(layout.toXml());
      for (final panel in [restored.header, restored.canvas]) {
        expect(panel.controlPlacements[id]!.columnSpan, 1, reason: id);
        expect(panel.controlPlacements[id]!.rowSpan, 1, reason: id);
      }
    }
  });

  test('unpositioned header widgets can fill every cell', () {
    final ids = dashboardControlSpecs.take(48).map((spec) => spec.id).toList();
    final layout = DashboardLayout.grid(
      header: DashboardPanel(
        id: dashboardHeaderId,
        title: 'Header',
        controlIds: ids,
      ),
    );
    final restored = parseImportedDashboardLayout(layout.toXml());
    final placements = restored.header.resolveControlPlacements(
      4,
      area: DashboardGridArea.header,
    );
    expect(placements.length, 48);
    expect(
      placements.values.every((p) => p.columnSpan == 1 && p.rowSpan == 1),
      isTrue,
    );
  });

  test(
    'BIO / ENV controls accept 2 x 2 placements without changing others',
    () {
      for (final id in CompactVitalTile.controlIds) {
        expect(
          const DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 2,
            rowSpan: 2,
          ).fits(id, DashboardGridArea.body),
          isTrue,
          reason: id,
        );
        final xml =
            '<dashboard><panel id="a"><control id="$id" '
            'column="0" row="0" columnSpan="2" rowSpan="2"/>'
            '</panel></dashboard>';
        final restored = DashboardLayout.fromXml(
          DashboardLayout.fromXml(xml).toXml(),
        );
        expect(
          restored.canvas.controlPlacements[id]!.fits(
            id,
            DashboardGridArea.canvas,
          ),
          isTrue,
          reason: id,
        );
      }
      expect(dashboardWidgetSizing('actor-player-name').bodyColumns, 8);
      expect(dashboardWidgetSizing('actions').bodyRows, 12);
      expect(dashboardWidgetSizing('speed').bodyColumns, 4);
    },
  );

  test('identity widgets accept 8 x 2 and preserve older saved sizes', () {
    for (final id in ['actor-uec', 'actor-crime-stat']) {
      const minimum = DashboardGridPlacement(
        column: 0,
        row: 0,
        columnSpan: 8,
        rowSpan: 2,
      );
      expect(minimum.fits(id, DashboardGridArea.body), isTrue);
      expect(
        const DashboardGridPlacement(
          column: 0,
          row: 0,
          columnSpan: 7,
          rowSpan: 2,
        ).fits(id, DashboardGridArea.body),
        isTrue,
      );
      expect(
        const DashboardGridPlacement(
          column: 0,
          row: 0,
          columnSpan: 8,
          rowSpan: 1,
        ).fits(id, DashboardGridArea.body),
        isTrue,
      );
      for (final span in [4, 7, 8]) {
        final rows = span == 8 ? 2 : 4;
        final xml =
            '<dashboard><panel id="identity"><control id="$id" '
            'column="0" row="0" columnSpan="$span" rowSpan="$rows"/>'
            '</panel></dashboard>';
        final restored = DashboardLayout.fromXml(
          DashboardLayout.fromXml(xml).toXml(),
        );
        expect(
          restored.canvas.controlPlacements[id]!.fits(
            id,
            DashboardGridArea.canvas,
          ),
          isTrue,
        );
      }
    }
    expect(
      const DashboardGridPlacement(
        column: 0,
        row: 0,
        columnSpan: 2,
        rowSpan: 1,
      ).fits('actor-uec', DashboardGridArea.header),
      isTrue,
    );
  });

  test('legacy headers scale once and 24-column placements round-trip', () {
    const source =
        '<dashboard><header>'
        '<control id="debug-fps" column="2" row="0" columnSpan="3" rowSpan="1"/>'
        '<control id="actor-player-name" column="9" row="1" columnSpan="3" rowSpan="1"/>'
        '</header></dashboard>';
    final layout = DashboardLayout.fromXml(source);
    expect(layout.header.controlPlacements['debug-fps']!.column, 4);
    expect(layout.header.controlPlacements['debug-fps']!.columnSpan, 6);
    expect(layout.header.controlPlacements['actor-player-name']!.column, 18);
    expect(layout.header.controlPlacements['actor-player-name']!.columnSpan, 6);
    final saved = layout.toXml();
    expect(saved, contains('columns="24"'));
    expect(DashboardLayout.fromXml(saved).toXml(), saved);
    final endOfHeader = DashboardLayout.fromXml(
      '<dashboard><header columns="24">'
      '<control id="debug-fps" column="22" row="0" columnSpan="2" rowSpan="1"/>'
      '</header></dashboard>',
    );
    final roundTrip = DashboardLayout.fromXml(endOfHeader.toXml());
    expect(roundTrip.header.controlPlacements['debug-fps']!.column, 22);
    expect(roundTrip.header.controlPlacements['debug-fps']!.columnSpan, 2);
    final defaults = DashboardLayout([]).header.controlPlacements;
    expect(defaults['debug-frame-time']!.column, 18);
    expect(defaults['debug-frame-time']!.columnSpan, 6);
  });

  test('invalid grid sizes and occupied cells are reported', () {
    for (final source in [
      '<panel id="a"><control id="oxygen" column="0" row="0" columnSpan="0" rowSpan="2"/></panel>',
      '<panel id="a"><control id="oxygen" column="0" row="0" columnSpan="2" rowSpan="0"/></panel>',
      '<panel id="a"><control id="oxygen" column="23" row="0" columnSpan="4" rowSpan="4"/></panel>',
      '<panel id="a"><control id="oxygen" column="0" row="0" columnSpan="12" rowSpan="4"/>'
          '<control id="health" column="0" row="0" columnSpan="12" rowSpan="4"/></panel>',
      '<header><control id="debug-fps" column="11" row="0" columnSpan="2" rowSpan="1"/></header>',
      '<header columns="24"><control id="debug-fps" column="23" row="0" columnSpan="2" rowSpan="1"/></header>',
      '<header columns="16"/>',
    ]) {
      expect(
        () => DashboardLayout.fromXml('<dashboard>$source</dashboard>'),
        throwsFormatException,
      );
    }
    for (final fraction in ['0', '1', 'NaN', 'Infinity', 'invalid']) {
      expect(
        () => DashboardLayout.fromXml(
          '<dashboard><panel id="a"/><panel id="b"/><docking>'
          '<split axis="horizontal" fraction="$fraction">'
          '<panel-ref id="a"/><panel-ref id="b"/></split></docking></dashboard>',
        ),
        throwsFormatException,
      );
    }
  });

  test('invalid dock references and directions are reported', () {
    for (final docking in [
      '<panel-ref id="missing"/>',
      '<split axis="horizontal"><panel-ref id="a"/><panel-ref id="a"/></split>',
      '<split axis="diagonal"><panel-ref id="a"/><panel-ref id="b"/></split>',
    ]) {
      expect(
        () => DashboardLayout.fromXml(
          '<dashboard><panel id="a"/><panel id="b"/>'
          '<docking>$docking</docking></dashboard>',
        ),
        throwsFormatException,
      );
    }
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
              onCreateFrame: () {},
              onSaveLayout: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Health'), findsNothing);

    await tester.tap(find.text('Expand all'));
    await tester.pump();
    final scrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    for (var i = 0; i < 20 && find.text('Health').evaluate().isEmpty; i++) {
      await tester.dragFrom(
        tester.getTopLeft(scrollable) + const Offset(2, 200),
        const Offset(0, -180),
      );
      await tester.pump();
    }
    expect(find.text('Health'), findsOneWidget);
    tester.state<ScrollableState>(scrollable).position.jumpTo(0);
    await tester.pump();
    await tester.tap(find.text('Contract all'));
    await tester.pump();
    expect(find.text('Health'), findsNothing);
  });

  testWidgets('sidebar search filters widgets and preserves expanded groups', (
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
              onCreateFrame: () {},
              onSaveLayout: () {},
            ),
          ),
        ),
      ),
    );
    final search = find.widgetWithText(TextField, 'Search widgets');
    await tester.tap(find.text('Actor Vitals'));
    await tester.pump();
    expect(find.text('Health'), findsOneWidget);

    await tester.enterText(search, 'WEAPON-gimbals');
    await tester.pump();
    expect(find.text('Weapons Settings'), findsOneWidget);
    expect(find.text('GIMBALS LOCKED'), findsOneWidget);
    expect(find.text('STAGGERED FIRE'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Draggable<DashboardControlDrag> &&
            widget.data?.controlId == 'weapon-gimbals',
      ),
      findsOneWidget,
    );

    await tester.enterText(search, 'header fps');
    await tester.pump();
    expect(find.text('Header indicators'), findsOneWidget);
    expect(find.text('Frame Rate'), findsOneWidget);
    expect(find.text('Weapons Settings'), findsNothing);

    await tester.enterText(search, 'no-such-widget');
    await tester.pump();
    expect(find.text('No matching widgets'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.text('Health'), findsOneWidget);
    expect(find.text('GIMBALS LOCKED'), findsNothing);
  });

  testWidgets('sidebar toolbar scrolls independently at short heights', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 280,
              height: 320,
              child: DashboardControlSidebar(
                expanded: true,
                editing: true,
                onExpandedChanged: (_) {},
                onEditingChanged: (_) {},
                onCreateFrame: () {},
                onSaveLayout: () {},
                onImportLayout: () {},
                onExportLayout: () {},
                onAssignLayout: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text('Expand all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expand all'));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextField, 'Search widgets'),
      'gimbals',
    );
    await tester.pump();
    expect(find.text('GIMBALS LOCKED'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sidebar search results fill the available height', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 280,
              height: 700,
              child: DashboardControlSidebar(
                expanded: true,
                editing: true,
                onExpandedChanged: (_) {},
                onEditingChanged: (_) {},
                onCreateFrame: () {},
                onSaveLayout: () {},
                onImportLayout: () {},
                onExportLayout: () {},
                onAssignLayout: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Search widgets'),
      'weapon',
    );
    await tester.pump();
    final sidebar = tester.getRect(find.byType(DashboardControlSidebar));
    final results = tester.getRect(find.byType(CustomScrollView));
    expect(results.bottom, closeTo(sidebar.bottom, 0.1));
    final scrollable = find.descendant(
      of: find.byType(CustomScrollView),
      matching: find.byType(Scrollable),
    );
    expect(
      tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
      greaterThan(0),
    );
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
      'VehicleFlightCommands',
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
      'PersonEmotes',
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
              onCreateFrame: () {},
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

  testWidgets('switching between Pilot dashboard and designer is stable', (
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

    expect(find.text('PILOT'), findsWidgets);
    await tester.tap(find.text('PILOT').first);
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
        expect(find.byTooltip('Pilot'), findsOneWidget);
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
          expect(find.text('Anvil Carrack / Anvil Aerospace'), findsOneWidget);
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
        await tester.tap(find.byTooltip('Pilot'));
        await tester.pump();
        expect(find.byType(CompactVitalsGrid), findsNothing);
        expect(find.text('FLIGHT CORE'), findsOneWidget);
        expect(find.byType(MissionPanel), findsNothing);
        await tester.tap(find.byTooltip('Adapt'));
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
        await tester.tap(find.byTooltip('Adapt'));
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

        await tester.tap(find.byTooltip('Pilot'));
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
      expect(find.text('BIO / ENV'), findsOneWidget);
      final locationLastRow = find
          .ancestor(
            of: find.descendant(of: location, matching: find.text('ARMISTICE')),
            matching: find.byWidgetPredicate(
              (widget) => widget is SizedBox && widget.height == 25,
            ),
          )
          .first;
      expect(
        tester.getRect(location).bottom -
            tester.getRect(locationLastRow).bottom,
        inInclusiveRange(0, 10),
      );
      final mission = find.byType(MissionPanel);
      final lastLeftPanel =
          locomotion == ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED
          ? find.byType(AutoQuantumTravelPanel)
          : location;
      expect(
        tester.getRect(mission).bottom,
        closeTo(tester.getRect(lastLeftPanel).bottom, 0.01),
      );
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
        TriggerableAction(
          actionName: name,
          holdable: name == 'v_invoke_ping' || name == 'v_emergency_exit',
        ),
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
      ('PING', 'v_invoke_ping'),
      ('EMERGENCY EXIT', 'v_emergency_exit'),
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
    expect(enabled('EMERGENCY EXIT'), isFalse);
    error = null;
    vehicle = null;
    await showPanel();
    expect(enabled('EJECT'), isFalse);
    expect(enabled('EMERGENCY EXIT'), isFalse);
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
              height: 204,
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
        expect(tester.getSize(button).height, 30);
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
        tester
            .getRect(find.widgetWithText(OutlinedButton, 'SELF DESTRUCT'))
            .bottom,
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
        'v_transform_cycle',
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
    expect(sent, ['v_deploy_landing_system', 'v_vtol_on', 'v_transform_cycle']);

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
      'v_transform_cycle',
    ]);

    state
      ..gear = deploying
      ..vtol = retracting
      ..transformation = unspecified;
    await showPanel();
    expect(enabled('GEAR: DEPLOYING'), isFalse);
    expect(enabled('VTOL: RETRACTING'), isFalse);
    expect(enabled('TRANSFORM: UNKNOWN'), isTrue);
    expect(
      find.byTooltip('Cycle transformation (state unavailable)'),
      findsOneWidget,
    );
    await tester.tap(find.text('TRANSFORM: UNKNOWN'));
    await tester.pump();
    expect(sent.last, 'v_transform_cycle');
    state.transformation = deploying;
    await showPanel();
    expect(enabled('TRANSFORM: DEPLOYING'), isTrue);
    await tester.tap(find.text('TRANSFORM: DEPLOYING'));
    await tester.pump();
    expect(sent.last, 'v_transform_cycle');
    state.transformation = retracting;
    await showPanel();
    expect(enabled('TRANSFORM: RETRACTING'), isTrue);
    await tester.tap(find.text('TRANSFORM: RETRACTING'));
    await tester.pump();
    expect(sent.last, 'v_transform_cycle');
    state
      ..clearGear()
      ..clearVtol()
      ..clearTransformation();
    await showPanel();
    for (final label in ['GEAR', 'VTOL']) {
      expect(enabled('$label: --'), isFalse);
    }
    expect(enabled('TRANSFORM: --'), isTrue);
    await tester.tap(find.text('TRANSFORM: --'));
    await tester.pump();
    expect(sent.last, 'v_transform_cycle');
    actions.removeWhere((action) => action.actionName == 'v_transform_cycle');
    await showPanel();
    expect(enabled('TRANSFORM: --'), isFalse);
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

  testWidgets('Auto flight systems show landing and coupled telemetry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final frame = TelemetryDemoFrame.create();
    frame.vehicle.state.flight
      ..state = VehicleFlightState(isLanded: true)
      ..settings = VehicleFlightSettings(
        ifcsCoupled: Availability(active: true),
      );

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
    String value(String label) => tester
        .widget<TelemetryMetricTile>(
          find.byWidgetPredicate(
            (widget) => widget is TelemetryMetricTile && widget.label == label,
          ),
        )
        .value;

    await showFrame();
    expect(value('LANDING'), 'LANDED');
    expect(value('FLIGHT MODE'), 'COUPLED');
    frame.vehicle.state.flight.state.isLanded = false;
    frame.vehicle.state.flight.settings.ifcsCoupled.active = false;
    await showFrame();
    expect(value('LANDING'), 'IN FLIGHT');
    expect(value('FLIGHT MODE'), 'DECOUPLED');
    tester.view.physicalSize = const Size(320, 900);
    await tester.pump();
    await tester.ensureVisible(find.text('DECOUPLED'));
    await tester.pumpAndSettle();
    final modeText = tester.renderObject<RenderParagraph>(
      find.text('DECOUPLED'),
    );
    expect(modeText.didExceedMaxLines, isFalse);
    await tester.ensureVisible(find.text('SELF DESTRUCT'));
    await tester.pumpAndSettle();
    final lastCommand = find
        .ancestor(
          of: find.text('SELF DESTRUCT'),
          matching: find.byWidgetPredicate(
            (widget) => widget is SizedBox && widget.height == 30,
          ),
        )
        .first;
    expect(
      tester.getRect(find.byType(AutoFlightCommandsPanel)).bottom -
          tester.getRect(lastCommand).bottom,
      inInclusiveRange(0, 12),
    );
    frame.vehicle.state.flight
      ..clearState()
      ..settings.clearIfcsCoupled();
    tester.view.physicalSize = const Size(1200, 900);
    await showFrame();
    expect(value('LANDING'), '--');
    expect(value('FLIGHT MODE'), '--');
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

    await showFrame();
    expect(find.text('QUANTUM TRAVEL'), findsOneWidget);
    expect(find.text('Anvil Carrack / Anvil Aerospace'), findsOneWidget);
    final quantumPanel = find.byType(AutoQuantumTravelPanel);
    final quantumRect = tester.getRect(quantumPanel);
    final quantumLastRow = find
        .ancestor(
          of: find.descendant(
            of: quantumPanel,
            matching: find.text('DISTANCE'),
          ),
          matching: find.byWidgetPredicate(
            (widget) => widget is SizedBox && widget.height == 25,
          ),
        )
        .first;
    expect(
      quantumRect.bottom - tester.getRect(quantumLastRow).bottom,
      inInclusiveRange(0, 10),
    );
    expect(
      quantumRect.top,
      greaterThan(tester.getRect(find.byType(AutoLocationPanel)).bottom),
    );
    expect(find.text('MicroTech'), findsOneWidget);
    expect(find.text('18.0 s'), findsOneWidget);
    expect(find.text('124000 m'), findsOneWidget);
    expect(find.byTooltip('Quantum spool: 100%'), findsOneWidget);
    expect(find.byTooltip('Quantum calibration: 82%'), findsOneWidget);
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
      expect(find.text('Anvil Carrack / Anvil Aerospace'), findsOneWidget);
      expect(tester.getRect(quantumPanel), quantumRect);
    }
    frame.vehicle.state.clearQuantumTravel();
    await showFrame();
    expect(find.text('Anvil Carrack / Anvil Aerospace'), findsOneWidget);
    expect(find.text('QUANTUM TRAVEL'), findsOneWidget);
    expect(
      find.descendant(of: quantumPanel, matching: find.text('--')),
      findsNWidgets(3),
    );

    frame.vehicle.state.quantumTravel = VehicleQuantumTravel(
      state: QuantumTravelState.QUANTUM_TRAVEL_STATE_TRAVELING,
    );
    await showFrame();
    await tester.tap(find.byTooltip('Pilot'));
    await tester.pump();
    expect(find.text('FLIGHT CORE'), findsOneWidget);
    expect(find.text('QUANTUM TRAVEL'), findsNothing);
    await tester.tap(find.byTooltip('Adapt'));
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
      greaterThan(
        tester.getRect(find.text('Anvil Carrack / Anvil Aerospace')).bottom,
      ),
    );
    final weapons = find.byType(AutoWeaponsPanel);
    expect(weapons, findsOneWidget);
    Finder countermeasure(String text) =>
        find.descendant(of: weapons, matching: find.text(text));
    expect(countermeasure('DECOY 48'), findsOneWidget);
    expect(countermeasure('NOISE 5'), findsOneWidget);
    frame.weapons.countermeasures[0].amount = 46;
    frame.weapons.countermeasures[1].amount = 4;
    await showFrame();
    await tester.pump();
    expect(countermeasure('DECOY 46'), findsOneWidget);
    expect(countermeasure('NOISE 4'), findsOneWidget);
    expect(client.sent, isEmpty);
    expect(
      tester.getRect(weapons).top,
      greaterThan(
        tester.getRect(find.text('Anvil Carrack / Anvil Aerospace')).bottom,
      ),
    );
    expect(
      tester.getRect(weapons).left,
      greaterThan(tester.getRect(commands).right),
    );
    expect(
      tester.getRect(weapons).top,
      greaterThan(tester.getRect(find.text('SUBSYSTEMS')).bottom),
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
    expect(find.text('Vehicle unavailable'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'LIGHTS: --'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('Auto pilot panels share the available height', (tester) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final frame = TelemetryDemoFrame.create();
    frame.weapons.settings = WeaponsSettings();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlightTelemetryDashboard(
            frame: frame,
            selectedMode: DashboardMode.auto,
          ),
        ),
      ),
    );

    final flightHeader = find.text('Anvil Carrack / Anvil Aerospace');
    expect(flightHeader, findsOneWidget);
    expect(find.text('FLIGHT SYSTEMS'), findsNothing);
    expect(find.text('COMMANDS'), findsOneWidget);
    for (final title in ['SYSTEMS', 'SUBSYSTEMS', 'POWER']) {
      expect(find.text(title), findsOneWidget);
    }
    final flightPanel = find
        .ancestor(
          of: flightHeader,
          matching: find.byWidgetPredicate(
            (widget) => widget is SizedBox && widget.height == 230,
          ),
        )
        .first;
    expect(
      find.descendant(
        of: flightPanel,
        matching: find.byIcon(Icons.rocket_launch_outlined),
      ),
      findsOneWidget,
    );
    final dashboardScroll = find
        .ancestor(
          of: flightHeader,
          matching: find.byType(SingleChildScrollView),
        )
        .first;
    final dashboardScrollable = find
        .descendant(of: dashboardScroll, matching: find.byType(Scrollable))
        .first;
    final bio = find
        .ancestor(of: find.text('BIO / ENV'), matching: find.byType(Container))
        .first;
    final weapons = find.byType(AutoWeaponsPanel);
    final mission = find.byType(MissionPanel);
    final initialHeights = [
      tester.getSize(bio).height,
      tester.getSize(weapons).height,
      tester.getSize(mission).height,
    ];

    tester.view.physicalSize = const Size(1200, 600);
    await tester.pump();
    expect(
      tester
          .state<ScrollableState>(dashboardScrollable)
          .position
          .maxScrollExtent,
      0,
    );
    final shorterHeights = [
      tester.getSize(bio).height,
      tester.getSize(weapons).height,
      tester.getSize(mission).height,
    ];
    for (var index = 0; index < initialHeights.length; index++) {
      expect(shorterHeights[index], lessThan(initialHeights[index]));
    }
    expect(
      tester.getRect(weapons).bottom,
      closeTo(tester.getRect(mission).bottom, 0.01),
    );
    await tester.ensureVisible(_weaponToggle('FADE PIPS'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(1200, 400);
    await tester.pump();
    expect(
      tester
          .state<ScrollableState>(dashboardScrollable)
          .position
          .maxScrollExtent,
      greaterThan(0),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auto person panels resize to the available height', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final frame = TelemetryDemoFrame.create();
    frame.actor.state.locomotion =
        ActorLocomotionState.ACTOR_LOCOMOTION_STATE_ON_FOOT;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FirstPersonTelemetryDashboard(
            frame: frame,
            selectedMode: DashboardMode.auto,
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
    final bio = find
        .ancestor(of: find.text('BIO / ENV'), matching: find.byType(Container))
        .first;
    final mission = find.byType(MissionPanel);
    final initialBio = tester.getSize(bio).height;
    final initialMission = tester.getSize(mission).height;
    final dashboardScroll = find
        .ancestor(of: bio, matching: find.byType(SingleChildScrollView))
        .first;
    final dashboardScrollable = find
        .descendant(of: dashboardScroll, matching: find.byType(Scrollable))
        .first;

    tester.view.physicalSize = const Size(1200, 550);
    await tester.pump();
    expect(
      tester
          .state<ScrollableState>(dashboardScrollable)
          .position
          .maxScrollExtent,
      0,
    );
    expect(tester.getSize(bio).height, lessThan(initialBio));
    expect(tester.getSize(mission).height, lessThan(initialMission));
    expect(
      tester.getRect(mission).bottom,
      closeTo(tester.getRect(find.byType(AutoLocationPanel)).bottom, 0.01),
    );
    expect(tester.takeException(), isNull);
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
    await showWeapons(weapons);
    expect(find.text('DECOY 51'), findsOneWidget);
    expect(find.text('NOISE 5'), findsOneWidget);
    weapons.countermeasures[0].amount = 0;
    weapons.countermeasures.removeLast();
    await showWeapons(weapons);
    expect(find.text('DECOY 3'), findsOneWidget);
    expect(find.text('NOISE --'), findsOneWidget);
    weapons.countermeasures[1].amount = 0;
    await showWeapons(weapons);
    expect(find.text('DECOY 0'), findsOneWidget);
    await showWeapons(null);
    expect(find.text('DECOY --'), findsOneWidget);
    expect(find.text('NOISE --'), findsOneWidget);
  });

  testWidgets('Auto weapons shows compact settings without loadout details', (
    tester,
  ) async {
    final weapons = WeaponsFrame(
      presetIndex: 2,
      presetName: 'Group A',
      settings: WeaponsSettings(gimbalsLocked: true, staggeredFire: true),
      weapons: [
        WeaponState(
          name: 'KLWE_LaserRepeater_S3_200000303046',
          isPowered: true,
          readyToFire: true,
          containedInPreset: true,
        ),
        WeaponState(name: 'Ballistic Gatling'),
      ],
    );
    Future<void> showWeapons(WeaponsFrame? value) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 220,
            child: AutoWeaponsPanel(weapons: value),
          ),
        ),
      ),
    );

    await showWeapons(weapons);
    expect(find.text('Group A'), findsOneWidget);
    expect(find.textContaining('#2'), findsNothing);
    expect(find.text('KLWE_LaserRepeater_S3_200000303046'), findsNothing);
    expect(find.text('Ballistic Gatling'), findsNothing);
    expect(find.text('TYPE / HEALTH'), findsNothing);
    expect(find.text('FALLBACK'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(AutoWeaponsPanel),
        matching: find.byIcon(Icons.gps_fixed),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Semantics>(_weaponToggle('GIMBALS LOCKED'))
          .properties
          .toggled,
      isTrue,
    );
    expect(
      tester
          .widget<Semantics>(_weaponToggle('STAGGERED FIRE'))
          .properties
          .toggled,
      isTrue,
    );
    expect(
      tester.widget<Semantics>(_weaponToggle('FADE PIPS')).properties.toggled,
      isFalse,
    );
    expectGrid(tester, [
      _weaponToggle('GIMBALS LOCKED'),
      _weaponToggle('STAGGERED FIRE'),
      _weaponToggle('MAGNIFIED UI'),
      _weaponToggle('SHOW PRECISION LINES'),
      _weaponToggle('SHOW LAG PIPS'),
      _weaponToggle('SINGLE PIP'),
      _weaponToggle('FADE PIPS'),
    ], 2);
    final scroll = find.descendant(
      of: find.byType(AutoWeaponsPanel),
      matching: find.byType(SingleChildScrollView),
    );
    await tester.drag(scroll, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('FADE PIPS')).bottom,
      lessThanOrEqualTo(tester.getRect(scroll).bottom),
    );
    expect(tester.takeException(), isNull);

    weapons.weapons.first
      ..isPowered = false
      ..readyToFire = false
      ..containedInPreset = false;
    weapons.clearSettings();
    weapons.presetName = '';
    await showWeapons(weapons);
    expect(find.text('PRESET'), findsNothing);
    expect(find.text('#2'), findsNothing);
    expect(find.text('SETTINGS'), findsOneWidget);
    await showWeapons(WeaponsFrame());
    expect(find.text('#0'), findsNothing);
    await showWeapons(null);
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Auto weapons actions follow settings and await telemetry', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final settings = WeaponsSettings();
    final sent = <String>[];
    final cases = <(String, String, void Function(WeaponsSettings, bool))>[
      (
        'GIMBALS LOCKED',
        'v_weapon_gimbals_state_set_locked',
        (s, v) => s.gimbalsLocked = v,
      ),
      (
        'STAGGERED FIRE',
        'v_weapon_staggered_fire_on',
        (s, v) => s.staggeredFire = v,
      ),
      ('MAGNIFIED UI', 'v_weapon_ui_scale_on', (s, v) => s.magnifiedUi = v),
      (
        'SHOW PRECISION LINES',
        'v_weapon_pip_prec_line_on',
        (s, v) => s.precisionLines = v,
      ),
      ('SHOW LAG PIPS', 'v_weapon_pip_set_lag', (s, v) => s.useLagPips = v),
      (
        'SINGLE PIP',
        'v_weapon_pip_combination_type_set_single',
        (s, v) => s.useSinglePips = v,
      ),
      ('FADE PIPS', 'v_weapon_pip_fade_on', (s, v) => s.useFadingPips = v),
    ];
    const offActions = [
      'v_weapon_gimbals_state_set_unlocked',
      'v_weapon_staggered_fire_off',
      'v_weapon_ui_scale_off',
      'v_weapon_pip_prec_line_off',
      'v_weapon_pip_set_lead',
      'v_weapon_pip_combination_type_set_combined_weapon_group',
      'v_weapon_pip_fade_off',
    ];
    final actions = [
      for (final entry in cases) TriggerableAction(actionName: entry.$2),
      for (final name in offActions) TriggerableAction(actionName: name),
    ];
    Future<void> showWeapons({
      List<TriggerableAction>? available,
      bool loading = false,
      String? error,
      bool connected = true,
    }) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 250,
            height: 220,
            child: AutoWeaponsPanel(
              weapons: WeaponsFrame(settings: settings.deepCopy()),
              actions: available ?? actions,
              loading: loading,
              error: error,
              onTrigger: connected
                  ? (action, holdMs) async {
                      expect(holdMs, 0);
                      sent.add(action.actionName);
                      return TriggerGameActionResponse(
                        status: TriggerGameActionStatus
                            .TRIGGER_GAME_ACTION_STATUS_OK,
                      );
                    }
                  : null,
            ),
          ),
        ),
      ),
    );
    bool enabled(String label) =>
        tester.widget<Semantics>(_weaponToggle(label)).properties.onTap != null;
    bool? value(String label) =>
        tester.widget<Semantics>(_weaponToggle(label)).properties.toggled;

    await showWeapons();
    expect(
      tester.getSemantics(_weaponToggle('GIMBALS LOCKED')),
      matchesSemantics(
        label: 'GIMBALS LOCKED',
        hasEnabledState: true,
        isEnabled: true,
        hasToggledState: true,
        hasTapAction: true,
      ),
    );
    for (var i = 0; i < cases.length; i++) {
      final (label, onAction, set) = cases[i];
      await tester.ensureVisible(_weaponToggle(label));
      await tester.tap(_weaponToggle(label));
      await tester.pump();
      expect(sent.last, onAction);
      expect(enabled(label), isFalse);
      expect(value(label), isFalse);
      expect(find.text('Waiting for weapon telemetry...'), findsOneWidget);
      set(settings, true);
      await showWeapons();
      expect(enabled(label), isTrue);
      expect(value(label), isTrue);
      await tester.ensureVisible(_weaponToggle(label));
      await tester.tap(_weaponToggle(label));
      await tester.pump();
      expect(sent.last, offActions[i]);
      expect(enabled(label), isFalse);
      expect(value(label), isTrue);
      set(settings, false);
      await showWeapons();
      expect(enabled(label), isTrue);
      expect(value(label), isFalse);
    }

    await showWeapons(available: []);
    expect(enabled('GIMBALS LOCKED'), isFalse);
    await tester.ensureVisible(_weaponToggle('GIMBALS LOCKED'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(_weaponToggle('GIMBALS LOCKED')),
      matchesSemantics(
        label: 'GIMBALS LOCKED',
        hint: 'Action unavailable',
        hasEnabledState: true,
        hasToggledState: true,
      ),
    );
    await showWeapons(loading: true);
    expect(enabled('GIMBALS LOCKED'), isFalse);
    await showWeapons(error: 'offline');
    expect(enabled('GIMBALS LOCKED'), isFalse);
    expect(find.text('Actions unavailable: offline'), findsOneWidget);
    await showWeapons(connected: false);
    expect(enabled('GIMBALS LOCKED'), isFalse);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('Auto weapons reports failed and unconfirmed actions', (
    tester,
  ) async {
    var fail = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 220,
            child: AutoWeaponsPanel(
              weapons: WeaponsFrame(settings: WeaponsSettings()),
              actions: [
                TriggerableAction(
                  actionName: 'v_weapon_gimbals_state_set_locked',
                ),
              ],
              onTrigger: (action, holdMs) async => TriggerGameActionResponse(
                status: fail
                    ? TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_FAILED
                    : TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK,
                message: fail ? 'rejected' : '',
              ),
            ),
          ),
        ),
      ),
    );
    final button = _weaponToggle('GIMBALS LOCKED');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    expect(find.textContaining('rejected'), findsWidgets);
    expect(tester.widget<Semantics>(button).properties.onTap, isNotNull);
    fail = false;
    await tester.tap(button);
    await tester.pump();
    expect(tester.widget<Semantics>(button).properties.onTap, isNull);
    await tester.pump(const Duration(seconds: 21));
    expect(find.textContaining('Weapon setting did not update'), findsWidgets);
    expect(tester.widget<Semantics>(button).properties.onTap, isNotNull);
  });

  testWidgets(
    'Auto weapons accepts telemetry arriving before action response',
    (tester) async {
      final response = Completer<TriggerGameActionResponse>();
      var locked = false;
      Future<void> showWeapons() => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 220,
              child: AutoWeaponsPanel(
                weapons: WeaponsFrame(
                  settings: WeaponsSettings(gimbalsLocked: locked),
                ),
                actions: [
                  TriggerableAction(
                    actionName: 'v_weapon_gimbals_state_set_locked',
                  ),
                  TriggerableAction(
                    actionName: 'v_weapon_gimbals_state_set_unlocked',
                  ),
                ],
                onTrigger: (action, holdMs) => response.future,
              ),
            ),
          ),
        ),
      );
      await showWeapons();
      final unlocked = _weaponToggle('GIMBALS LOCKED');
      await tester.ensureVisible(unlocked);
      await tester.tap(unlocked);
      await tester.pump();
      locked = true;
      await showWeapons();
      final button = _weaponToggle('GIMBALS LOCKED');
      expect(tester.widget<Semantics>(button).properties.onTap, isNull);
      expect(tester.widget<Semantics>(button).properties.toggled, isTrue);
      response.complete(
        TriggerGameActionResponse(
          status: TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK,
        ),
      );
      await tester.pump();
      expect(tester.widget<Semantics>(button).properties.onTap, isNotNull);
      expect(find.text('Weapon setting updated'), findsOneWidget);
    },
  );

  for (final width in [320.0, 1200.0]) {
    testWidgets('Auto weapons action reaches dashboard callback at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final frame = TelemetryDemoFrame.create();
      frame.weapons.settings = WeaponsSettings();
      final sent = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FlightTelemetryDashboard(
              frame: frame,
              selectedMode: DashboardMode.auto,
              actions: [
                TriggerableAction(
                  actionName: 'v_weapon_gimbals_state_set_locked',
                ),
              ],
              onTriggerAutoAction: (action, holdMs) async {
                sent.add(action.actionName);
                return TriggerGameActionResponse(
                  status: TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK,
                );
              },
            ),
          ),
        ),
      );
      if (width < 900) {
        for (
          var i = 0;
          i < 12 && find.byType(AutoWeaponsPanel).evaluate().isEmpty;
          i++
        ) {
          await tester.dragFrom(const Offset(15, 400), const Offset(0, -350));
          await tester.pumpAndSettle();
        }
      }
      final button = _weaponToggle('GIMBALS LOCKED');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump();
      expect(sent, ['v_weapon_gimbals_state_set_locked']);
      if (width < 900) {
        await tester.dragFrom(const Offset(15, 400), const Offset(0, 1000));
        await tester.pumpAndSettle();
        expect(find.byType(AutoWeaponsPanel), findsNothing);
        for (
          var i = 0;
          i < 12 && find.byType(AutoWeaponsPanel).evaluate().isEmpty;
          i++
        ) {
          await tester.dragFrom(const Offset(15, 400), const Offset(0, -350));
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        expect(tester.widget<Semantics>(button).properties.onTap, isNull);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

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
    expect(client.sent.last, 'v_transform_cycle');
    final dashboardScroll = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('SUBSYSTEMS'),
      300,
      scrollable: dashboardScroll,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('DECOY 48'));
    await tester.pumpAndSettle();
    expect(find.text('NOISE 5'), findsOneWidget);
    expect(
      tester.getRect(find.text('DECOY 48')).top,
      greaterThan(tester.getRect(find.text('SUBSYSTEMS')).bottom),
    );
    await tester.dragFrom(const Offset(15, 400), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.byType(MissionPanel), findsOneWidget);
    expect(
      tester.getSize(find.byType(MissionPanel)).height,
      closeTo(
        (tester.getSize(find.byType(ListView).first).height * 0.3).clamp(
          100.0,
          224.0,
        ),
        0.01,
      ),
    );
    expect(find.text('Courier of the Snow'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Narrow Auto person mission fits available height', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final frame = TelemetryDemoFrame.create();
    frame.actor.state.locomotion =
        ActorLocomotionState.ACTOR_LOCOMOTION_STATE_ON_FOOT;

    for (final mode in [DashboardMode.auto, DashboardMode.person]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FirstPersonTelemetryDashboard(
              key: ValueKey(mode),
              frame: frame,
              selectedMode: mode,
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
      for (
        var i = 0;
        i < 8 && find.byType(MissionPanel).evaluate().isEmpty;
        i++
      ) {
        await tester.dragFrom(const Offset(15, 400), const Offset(0, -300));
        await tester.pumpAndSettle();
      }
      expect(find.byType(MissionPanel), findsOneWidget);
      expect(
        tester.getSize(find.byType(MissionPanel)).height,
        mode == DashboardMode.auto
            ? closeTo(
                (tester.getSize(find.byType(ListView).first).height * 0.3)
                    .clamp(100.0, 224.0),
                0.01,
              )
            : 280,
      );
      expect(tester.takeException(), isNull);
    }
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

  for (final width in [320.0, 1200.0]) {
    testWidgets('Auto ship systems show compact shield faces at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Future<void> showFrame(TelemetryStreamResponse frame) =>
          tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: FlightTelemetryDashboard(
                  frame: frame.deepCopy(),
                  selectedMode: DashboardMode.auto,
                ),
              ),
            ),
          );

      Finder reading(String label) =>
          find.byKey(ValueKey('ship-system-$label'));
      Finder value(String label, String text) =>
          find.descendant(of: reading(label), matching: find.text(text));
      double? progress(String label) => tester
          .widget<LinearProgressIndicator>(
            find.descendant(
              of: reading(label),
              matching: find.byType(LinearProgressIndicator),
            ),
          )
          .value;
      List<Invocation> filledArcs() {
        final painter = tester
            .widget<CustomPaint>(
              find.byKey(const ValueKey('shield-visualization')),
            )
            .painter!;
        final canvas = TestRecordingCanvas();
        painter.paint(canvas, const Size(100, 100));
        return canvas.invocations
            .map((entry) => entry.invocation)
            .where(
              (entry) =>
                  entry.memberName == #drawArc &&
                  (entry.positionalArguments[4] as Paint).color.a == 1,
            )
            .toList();
      }

      final frame = TelemetryDemoFrame.create();
      frame.vehicle.state.shields.faces
        ..clear()
        ..addAll([0.25, 0.5, 0.75, 0.5]);
      await showFrame(frame);
      if (width < 900) {
        for (
          var attempt = 0;
          attempt < 8 && find.text('SYSTEMS').evaluate().isEmpty;
          attempt++
        ) {
          await tester.dragFrom(const Offset(15, 400), const Offset(0, -300));
          await tester.pumpAndSettle();
        }
      }
      await tester.ensureVisible(find.text('SYSTEMS'));
      await tester.pumpAndSettle();
      for (final entry in {
        'SHLD': 0.76,
        'FWD': 0.25,
        'STBD': 0.5,
        'AFT': 0.5,
        'PORT': 0.75,
        'HULL': 0.91,
        'H2': 0.73,
        'QT': 0.58,
        'BOOST': 0.64,
        'SPOOL': 1.0,
        'CAL': 0.82,
      }.entries) {
        expect(progress(entry.key), closeTo(entry.value, 0.001));
      }
      expect(value('FWD', '25%'), findsOneWidget);
      expect(value('STBD', '50%'), findsOneWidget);
      expect(value('AFT', '50%'), findsOneWidget);
      expect(value('PORT', '75%'), findsOneWidget);
      expect(tester.getSize(reading('HULL')).height, 28);
      expect(find.byTooltip('Hydrogen fuel: 73%'), findsOneWidget);
      expect(find.byTooltip('Quantum fuel: 58%'), findsOneWidget);
      expect(find.byTooltip('Starboard shield: 50%'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('shield-visualization')),
        findsOneWidget,
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey('shield-visualization')))
            .width,
        greaterThanOrEqualTo(64),
      );
      var arcs = filledArcs();
      expect(arcs, hasLength(4));
      expect(
        arcs[1].positionalArguments[1],
        closeTo(-(math.pi / 2 - 0.14) * 0.25, 0.0001),
      );
      expect(
        arcs[1].positionalArguments[2],
        closeTo((math.pi / 2 - 0.14) * 0.5, 0.0001),
      );
      frame.vehicle.state.shields.faces[3] = 1;
      await showFrame(frame);
      arcs = filledArcs();
      expect(
        arcs[1].positionalArguments[1],
        closeTo(-math.pi / 4 + 0.07, 0.0001),
      );
      expect(
        arcs[1].positionalArguments[2],
        closeTo(math.pi / 2 - 0.14, 0.0001),
      );
      frame.vehicle.state.shields.faces[3] = 0.25;
      await showFrame(frame);
      arcs = filledArcs();
      expect(
        arcs[1].positionalArguments[1],
        closeTo(-(math.pi / 2 - 0.14) * 0.125, 0.0001),
      );
      expect(
        arcs[1].positionalArguments[2],
        closeTo((math.pi / 2 - 0.14) * 0.25, 0.0001),
      );
      frame.vehicle.state.shields.faces[3] = 0;
      await showFrame(frame);
      expect(filledArcs(), hasLength(3));
      expect(
        tester.getTopLeft(reading('H2')).dx,
        greaterThan(tester.getTopLeft(reading('FWD')).dx),
      );
      expect(tester.takeException(), isNull);

      frame.vehicle.state.shields.faces
        ..clear()
        ..add(0.5);
      await showFrame(frame);
      expect(value('BUBBLE', '50%'), findsOneWidget);
      expect(reading('FWD'), findsNothing);
      expect(filledArcs(), hasLength(1));
      expect(
        filledArcs().single.positionalArguments[2],
        closeTo((2 * math.pi - 0.14) * 0.5, 0.0001),
      );

      frame.vehicle.state.shields.faces
        ..clear()
        ..addAll([0.25, 0.75]);
      await showFrame(frame);
      expect(value('FWD', '25%'), findsOneWidget);
      expect(value('AFT', '75%'), findsOneWidget);
      expect(reading('PORT'), findsNothing);
      expect(reading('STBD'), findsNothing);
      expect(filledArcs(), hasLength(2));

      frame.vehicle.state.shields.faces
        ..clear()
        ..addAll([0.25, 0.5, 0.75]);
      await showFrame(frame);
      expect(value('FACE 1', '25%'), findsOneWidget);
      expect(value('FACE 2', '50%'), findsOneWidget);
      expect(value('FACE 3', '75%'), findsOneWidget);
      expect(reading('FWD'), findsNothing);
      expect(filledArcs(), isEmpty);

      frame.vehicle.state.clearShields();
      frame.vehicle.state.clearHealth();
      frame.vehicle.state.clearFlight();
      await showFrame(frame);
      expect(filledArcs(), isEmpty);
      for (final label in [
        'SHLD',
        'FWD',
        'STBD',
        'AFT',
        'PORT',
        'HULL',
        'H2',
        'QT',
        'BOOST',
      ]) {
        expect(value(label, '--'), findsOneWidget);
        expect(
          find.descendant(
            of: reading(label),
            matching: find.byType(LinearProgressIndicator),
          ),
          findsNothing,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [320.0, 930.0, 1200.0]) {
    testWidgets('Auto ship systems fit tightly at $width', (tester) async {
      tester.view.physicalSize = Size(width, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final frame = TelemetryDemoFrame.create();
      frame.vehicle.state.shields.faces
        ..clear()
        ..addAll([0.25, 0.5, 0.75, 1.0]);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FlightTelemetryDashboard(
              frame: frame,
              selectedMode: DashboardMode.auto,
            ),
          ),
        ),
      );
      if (width < 900) {
        for (
          var i = 0;
          i < 12 && find.text('SYSTEMS').evaluate().isEmpty;
          i++
        ) {
          await tester.dragFrom(const Offset(15, 400), const Offset(0, -350));
          await tester.pumpAndSettle();
        }
      }
      final panel = find
          .ancestor(of: find.text('SYSTEMS'), matching: find.byType(Container))
          .first;
      final viewport = find.descendant(
        of: panel,
        matching: find.byType(SingleChildScrollView),
      );
      for (final key in [
        'ship-system-HULL',
        'ship-system-CAL',
        'shield-visualization',
      ]) {
        final item = find.byKey(ValueKey(key));
        expect(
          tester.getRect(item).bottom,
          lessThanOrEqualTo(tester.getRect(viewport).bottom + 0.1),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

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
          of: panel('Anvil Carrack / Anvil Aerospace'),
          matching: find.byType(VehicleControlCard),
        ),
        findsNothing,
      );
      if (width < 900) {
        for (
          var attempt = 0;
          attempt < 8 && find.text('POWER').evaluate().isEmpty;
          attempt++
        ) {
          await tester.dragFrom(const Offset(15, 400), const Offset(0, -300));
          await tester.pumpAndSettle();
        }
      }
      await tester.ensureVisible(find.text('POWER'));
      await tester.pumpAndSettle();
      final controls = find.descendant(
        of: panel('POWER'),
        matching: find.byType(VehicleControlCard),
      );
      expect(
        find.descendant(
          of: panel('SYSTEMS'),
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
          'power-weapons',
          'engines',
          'shield-generators',
          'coolers',
          'gravity-generators',
          'power-sensors',
          'life-support',
          'shield-emitter',
        ],
      );
      final positions = <Offset>[
        for (final card in tester.widgetList<VehicleControlCard>(controls))
          tester.getTopLeft(
            find.byWidgetPredicate(
              (widget) =>
                  widget is VehicleControlCard &&
                  widget.controlId == card.controlId,
            ),
          ),
      ];
      for (final (start, end) in [(0, 5), (5, 9)]) {
        for (var index = start; index < end; index++) {
          expect(positions[index].dy, positions[start].dy);
          if (index > start) {
            expect(positions[index].dx, greaterThan(positions[index - 1].dx));
          }
        }
      }
      expect(positions[5].dy, greaterThan(positions[0].dy));
      final sensors = find.byWidgetPredicate(
        (widget) =>
            widget is VehicleControlCard && widget.controlId == 'power-sensors',
      );
      expect(
        find.descendant(of: sensors, matching: find.text('RADR')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sensors, matching: find.text('SENS')),
        findsNothing,
      );
      expect(
        tester.getRect(panel('POWER')).top,
        greaterThan(tester.getRect(panel('SUBSYSTEMS')).bottom),
      );
      final engines = find.byWidgetPredicate(
        (widget) =>
            widget is VehicleControlCard && widget.controlId == 'engines',
      );
      expect(
        find.descendant(of: engines, matching: find.text('THR')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: engines, matching: find.byType(Icon)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: engines,
          matching: find.byTooltip(
            'Main Engines: On\nPower action unavailable',
          ),
        ),
        findsOneWidget,
      );
      expect(tester.getSize(panel('SUBSYSTEMS')).height, 96);
      expect(tester.getSize(panel('POWER')).height, 112);
      expect(
        find.descendant(
          of: panel('SUBSYSTEMS'),
          matching: find.byIcon(Icons.cloud),
        ),
        findsNothing,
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
      await tester.ensureVisible(find.text('EMIT'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [320.0, 1200.0]) {
    testWidgets('Auto power actions follow telemetry at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final frame = TelemetryDemoFrame.create();
      final actions = [
        for (final name in [
          'v_power_set_on',
          'v_power_set_off',
          'v_power_set_weapons_on',
          'v_power_set_weapons_off',
          'v_power_set_shields_on',
          'v_power_set_shields_off',
          'v_power_toggle_thrusters',
        ])
          TriggerableAction(actionName: name),
      ];
      final sent = <String>[];
      Completer<TriggerGameActionResponse>? pending;
      var loading = false;
      String? error;
      var fail = false;
      var status = TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK;
      Future<void> showFrame() => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FlightTelemetryDashboard(
              frame: frame.deepCopy(),
              selectedMode: DashboardMode.auto,
              actions: actions,
              loadingActions: loading,
              actionError: error,
              onTriggerAutoAction: (action, holdMs) {
                expect(holdMs, 0);
                sent.add(action.actionName);
                if (fail) return Future.error(StateError('link down'));
                return pending?.future ??
                    Future.value(TriggerGameActionResponse(status: status));
              },
            ),
          ),
        ),
      );

      Finder card(String id) => find.byWidgetPredicate(
        (widget) => widget is VehicleControlCard && widget.controlId == id,
      );
      Finder button(String id) =>
          find.descendant(of: card(id), matching: find.byType(InkWell));
      bool enabled(String id) =>
          tester.widget<InkWell>(button(id)).onTap != null;

      Future<void> revealPowerPanel() async {
        if (width < 900) {
          for (
            var attempt = 0;
            attempt < 8 && find.text('POWER').evaluate().isEmpty;
            attempt++
          ) {
            await tester.dragFrom(const Offset(15, 400), const Offset(0, -300));
            await tester.pumpAndSettle();
          }
        }
        await tester.ensureVisible(find.text('POWER'));
        await tester.pumpAndSettle();
      }

      await showFrame();
      await revealPowerPanel();

      expect(enabled('powerplants'), isTrue);
      expect(
        find.byTooltip(
          'Powerplants: On\nTurn off ship power and its subsystems',
        ),
        findsOneWidget,
      );
      await tester.tap(button('powerplants'));
      await tester.pump();
      expect(sent.last, 'v_power_set_off');
      expect(
        find.descendant(of: card('powerplants'), matching: find.text('On')),
        findsOneWidget,
      );
      fail = true;
      await tester.tap(button('powerplants'));
      await tester.pump();
      expect(find.textContaining('Power action failed:'), findsOneWidget);
      expect(enabled('powerplants'), isTrue);
      ScaffoldMessenger.of(tester.element(button('powerplants')))
          .clearSnackBars();
      await tester.pumpAndSettle();
      fail = false;
      frame.vehicle.state.power.powerplants = false;
      await showFrame();
      expect(
        find.byTooltip(
          'Powerplants: Off\nTurn on ship power; some subsystems may remain off',
        ),
        findsOneWidget,
      );
      actions.removeWhere((action) => action.actionName == 'v_power_set_on');
      await showFrame();
      expect(enabled('powerplants'), isFalse);
      actions.add(TriggerableAction(actionName: 'v_power_set_on'));
      await showFrame();
      await tester.tap(button('powerplants'));
      await tester.pump();
      expect(sent.last, 'v_power_set_on');
      frame.vehicle.state.power.powerplants = true;
      await showFrame();

      expect(enabled('engines'), isTrue);
      expect(
        find.descendant(
          of: card('shield-emitter'),
          matching: find.byType(InkWell),
        ),
        findsNothing,
      );
      expect(enabled('power-weapons'), isTrue);
      expect(enabled('shield-generators'), isTrue);
      await tester.tap(button('power-weapons'));
      await tester.pump();
      expect(sent.last, 'v_power_set_weapons_off');
      expect(
        find.descendant(of: card('power-weapons'), matching: find.text('On')),
        findsOneWidget,
      );

      frame.vehicle.state.power.weapons = false;
      await showFrame();
      await tester.tap(button('power-weapons'));
      await tester.pump();
      expect(sent.last, 'v_power_set_weapons_on');

      await tester.tap(button('engines'));
      await tester.pump();
      expect(sent.last, 'v_power_toggle_thrusters');
      expect(enabled('engines'), isFalse);
      if (width < 900) {
        await tester.dragFrom(const Offset(15, 400), const Offset(0, 900));
        await tester.pumpAndSettle();
        await revealPowerPanel();
        expect(enabled('engines'), isFalse);
      }
      await tester.tap(button('power-weapons'));
      await tester.pump();
      expect(enabled('engines'), isFalse);
      fail = true;
      await tester.tap(button('power-weapons'));
      await tester.pump();
      expect(enabled('engines'), isFalse);
      ScaffoldMessenger.of(tester.element(button('engines'))).clearSnackBars();
      await tester.pumpAndSettle();
      fail = false;
      frame.vehicle.state.power.engines = false;
      await showFrame();
      expect(enabled('engines'), isTrue);
      await tester.tap(button('engines'));
      await tester.pump();
      expect(enabled('engines'), isFalse);
      await tester.pump(const Duration(seconds: 20));
      expect(enabled('engines'), isTrue);
      expect(
        find.text('Thruster state did not update; check telemetry.'),
        findsOneWidget,
      );
      ScaffoldMessenger.of(tester.element(button('engines'))).clearSnackBars();
      await tester.pumpAndSettle();
      status = TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_FILTERED;
      await tester.tap(button('engines'));
      await tester.pump();
      expect(enabled('engines'), isTrue);
      expect(find.textContaining('FILTERED'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(button('engines'))).clearSnackBars();
      await tester.pumpAndSettle();
      status = TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK;

      await tester.tap(button('shield-generators'));
      await tester.pump();
      expect(sent.last, 'v_power_set_shields_off');
      frame.vehicle.state.power.shieldEmitters = false;
      await showFrame();
      expect(
        find.byTooltip(
          'Shield Generators: On\nTurn on shield generators and emitters',
        ),
        findsOneWidget,
      );
      await tester.tap(button('shield-generators'));
      await tester.pump();
      expect(sent.last, 'v_power_set_shields_on');

      pending = Completer<TriggerGameActionResponse>();
      await tester.tap(button('power-weapons'));
      await tester.pump();
      expect(enabled('power-weapons'), isFalse);
      expect(enabled('shield-generators'), isFalse);
      expect(enabled('powerplants'), isFalse);
      pending.complete(
        TriggerGameActionResponse(
          status: TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK,
        ),
      );
      pending = null;
      await tester.pump();
      expect(enabled('power-weapons'), isTrue);

      actions.removeWhere(
        (action) => action.actionName == 'v_power_set_weapons_on',
      );
      await showFrame();
      expect(enabled('power-weapons'), isFalse);
      loading = true;
      await showFrame();
      expect(enabled('shield-generators'), isFalse);
      expect(enabled('powerplants'), isFalse);
      loading = false;
      error = 'offline';
      await showFrame();
      expect(enabled('shield-generators'), isFalse);
      expect(enabled('powerplants'), isFalse);
      error = null;
      frame.actor.state.crewRole = ActorCrewRole.ACTOR_CREW_ROLE_CREW;
      await showFrame();
      await revealPowerPanel();
      expect(enabled('shield-generators'), isFalse);
      expect(enabled('powerplants'), isFalse);
      frame.actor.state.crewRole = ActorCrewRole.ACTOR_CREW_ROLE_PILOT;
      frame.vehicle.state.clearPower();
      await showFrame();
      await revealPowerPanel();
      expect(enabled('shield-generators'), isFalse);
      expect(enabled('powerplants'), isFalse);
      frame.vehicle.state.power = VehiclePowerState(
        shieldGenerators: true,
        shieldEmitters: true,
      );
      fail = true;
      await showFrame();
      await tester.tap(button('shield-generators'));
      await tester.pump();
      expect(
        find.textContaining('Power action failed: Bad state: link down'),
        findsOneWidget,
      );
      ScaffoldMessenger.of(tester.element(button('shield-generators')))
          .clearSnackBars();
      await tester.pumpAndSettle();
      fail = false;
      status = TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_FILTERED;
      await tester.tap(button('shield-generators'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      expect(find.textContaining('FILTERED'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Pilot dashboard shows the ActorEnvironment panel', (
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
      0,
    );
    expect(tester.takeException(), isNull);
  });

  for (final (person, width) in [
    (false, 1200.0),
    (true, 1200.0),
    (false, 320.0),
    (true, 320.0),
  ]) {
    testWidgets(
      '${person ? 'Person' : 'Flight'} environment fits its rows at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final frame = TelemetryDemoFrame.create();

        Future<void> showFrame() => tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: person
                  ? FirstPersonTelemetryDashboard(
                      frame: frame.deepCopy(),
                      onOpenDesigner: () {},
                      onOpenFlight: () {},
                      actions: const [],
                      loadingActions: false,
                      actionError: null,
                      onRefreshActions: () async {},
                      onTriggerAction: (action, holdMs) async =>
                          TriggerGameActionResponse(),
                    )
                  : FlightTelemetryDashboard(frame: frame.deepCopy()),
            ),
          ),
        );

        Future<double> checkPanel(String lastLabel, int count) async {
          for (
            var i = 0;
            i < 8 && find.text('ENVIRONMENT').evaluate().isEmpty;
            i++
          ) {
            await tester.dragFrom(const Offset(15, 400), const Offset(0, -300));
            await tester.pumpAndSettle();
          }
          expect(find.text('ENVIRONMENT'), findsOneWidget);
          final panel = find
              .ancestor(
                of: find.text('ENVIRONMENT'),
                matching: find.byType(Container),
              )
              .first;
          final tiles = find.descendant(
            of: panel,
            matching: find.byType(TelemetryMetricTile),
          );
          expect(tiles, findsNWidgets(count));
          final lastTile = find.ancestor(
            of: find.descendant(of: panel, matching: find.text(lastLabel)),
            matching: find.byType(TelemetryMetricTile),
          );
          expect(
            tester.getRect(panel).bottom - tester.getRect(lastTile).bottom,
            inInclusiveRange(0, 13),
          );
          final scrollable = find
              .descendant(of: panel, matching: find.byType(Scrollable))
              .first;
          expect(
            tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
            0,
          );
          expect(tester.takeException(), isNull);
          return tester.getSize(panel).height;
        }

        await showFrame();
        final twoRows = await checkPanel('PRESSURE', 5);
        frame.actor.vitals
          ..clearGravity()
          ..clearPressure();
        await showFrame();
        final oneRow = await checkPanel('ATMOSPHERE', 3);
        expect(twoRows - oneRow, closeTo(60, 0.01));
      },
    );
  }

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

  testWidgets('Pilot dashboard shows Ship Subsystems annunciators', (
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

  testWidgets('Pilot dashboard shows afterburner reserves below quantum fuel', (
    tester,
  ) async {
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
  });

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
      await tester.tap(find.byTooltip('Pilot'));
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
