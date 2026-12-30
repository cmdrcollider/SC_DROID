import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid/core/network/telemetry_client.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout_legacy.dart';
import 'package:sc_droid/features/telemetry/dashboard_emotes.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout_transfer.dart';
import 'package:sc_droid/features/telemetry/dashboard_widget_sizing.dart';
import 'package:sc_droid/features/telemetry/telemetry_dashboard.dart';
import 'package:sc_droid/features/telemetry/telemetry_demo.dart';
import 'package:sc_droid/features/telemetry/widgets/auto_dashboard_panels.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_card.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_catalog.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_emote_control.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_grid.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_frame_card.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_grid_background.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_mode_switch.dart';
import 'package:sc_droid/features/telemetry/widgets/telemetry_vitals_widgets.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/api.pb.dart';

import 'shown_layout.dart';

class _DesignerClient extends TelemetryClientService {
  _DesignerClient([this.actions = const []]);

  final List<TriggerableAction> actions;
  final sent = <(String, int)>[];

  @override
  Future<ListTriggerableActionsResponse> listTriggerableActions() async =>
      ListTriggerableActionsResponse(actions: actions);

  @override
  Future<TriggerGameActionResponse> triggerGameAction(
    String actionName, {
    int holdMs = 0,
  }) async {
    sent.add((actionName, holdMs));
    return TriggerGameActionResponse(
      status: TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK,
    );
  }
}

class _MemoryLayoutFile extends DashboardLayoutFile {
  String xml = DashboardLayout([]).toXml();

  @override
  Future<DashboardLayout?> load() async => DashboardLayout.fromXml(xml);

  @override
  Future<void> save(DashboardLayout layout) async {
    xml = layout.toXml();
  }
}

class _NoAssignedLayoutFile extends DashboardLayoutFile {
  @override
  Future<DashboardLayout?> load() async => null;
}

Finder _paletteControl(String id) => find.byWidgetPredicate(
  (widget) =>
      widget is Draggable<DashboardControlDrag> &&
      widget.data?.controlId == id &&
      widget.data?.sourcePanelId == null,
);

Future<void> _openDesigner(
  WidgetTester tester,
  _MemoryLayoutFile layoutFile,
  TelemetryClientService client, {
  bool expandControls = true,
  bool editing = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: TelemetryDashboard(
          key: UniqueKey(),
          frame: TelemetryDemoFrame.create(),
          telemetryClient: client,
          layoutFile: layoutFile,
          demoMode: true,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Open dashboard designer'));
  await tester.pumpAndSettle();
  if (editing) {
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
  }
  if (expandControls) {
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Actor Vitals'));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('discovered emotes can be placed, saved, imported and used', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = _DesignerClient([
      TriggerableAction(actionName: 'p_emote_wave', category: 'Emotes'),
      TriggerableAction(actionName: 'p_emote_bow', category: 'Emotes'),
      TriggerableAction(actionName: 'v_turret_emote', category: 'Emotes'),
    ]);
    final layoutFile = _MemoryLayoutFile()
      ..xml = DashboardLayout([DashboardPanel(id: 'target', title: 'Target')])
          .toXml();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: TelemetryDemoFrame.create(),
            telemetryClient: client,
            mode: DashboardMode.designer,
            layoutFile: layoutFile,
            personLayoutFile: _NoAssignedLayoutFile(),
            pilotLayoutFile: _NoAssignedLayoutFile(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    final search = find.widgetWithText(TextField, 'Search widgets');
    final target = tester.getRect(
      find.byKey(const ValueKey('grid-frame-target')),
    );
    Future<void> place(String query, String id, Offset offset) async {
      await tester.enterText(search, query);
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(
        tester.getCenter(_paletteControl(id)),
      );
      await gesture.moveTo(target.topLeft + offset);
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
    }

    final wave = dashboardEmoteId('p_emote_wave');
    await place(
      'emote wave',
      wave,
      Offset(target.width * 0.1, target.height * 0.1),
    );
    await place(
      'all player emotes',
      dashboardEmoteCollectionId,
      Offset(target.width * 0.5, target.height * 0.5),
    );
    expect(
      shownLayout(tester).canvas.controlIds,
      containsAll([wave, dashboardEmoteCollectionId]),
    );
    Finder waveButton() => find.descendant(
      of: find.byWidgetPredicate(
        (widget) =>
            widget is DashboardEmoteControl &&
            widget.actionName == 'p_emote_wave',
      ),
      matching: find.byType(OutlinedButton),
    );
    expect(tester.widget<OutlinedButton>(waveButton()).onPressed, isNull);
    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    expect(
      parseImportedDashboardLayout(layoutFile.xml).canvas.controlIds,
      containsAll([wave, dashboardEmoteCollectionId]),
    );
    await tester.tap(find.byTooltip('Finish editing'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('wave').first);
    await tester.pumpAndSettle();
    expect(client.sent, [('p_emote_wave', 0)]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            key: UniqueKey(),
            frame: TelemetryDemoFrame.create(),
            telemetryClient: client,
            demoMode: true,
            mode: DashboardMode.designer,
            layoutFile: layoutFile,
            personLayoutFile: _NoAssignedLayoutFile(),
            pilotLayoutFile: _NoAssignedLayoutFile(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<OutlinedButton>(waveButton()).onPressed, isNull);
    expect(client.sent, [('p_emote_wave', 0)]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a searched weapon toggle can be placed and saved', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final layoutFile = _MemoryLayoutFile()
      ..xml = DashboardLayout([DashboardPanel(id: 'target', title: 'Target')])
          .toXml();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: TelemetryDemoFrame.create(),
            telemetryClient: _DesignerClient(),
            demoMode: true,
            mode: DashboardMode.designer,
            layoutFile: layoutFile,
            personLayoutFile: _NoAssignedLayoutFile(),
            pilotLayoutFile: _NoAssignedLayoutFile(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Search widgets'),
      'gimbals',
    );
    await tester.pumpAndSettle();
    final target = tester.getRect(
      find.byKey(const ValueKey('grid-frame-target')),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(_paletteControl('weapon-gimbals')),
    );
    await gesture.moveTo(
      target.topLeft + Offset(target.width * 0.1, target.height * 0.1),
    );
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(shownLayout(tester).canvas.controlIds, contains('weapon-gimbals'));
    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    expect(
      DashboardLayout.fromXml(layoutFile.xml).canvas.controlIds,
      contains('weapon-gimbals'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('externally selected designer retains editing across frames', (
    tester,
  ) async {
    final client = _DesignerClient();
    final layoutFile = _MemoryLayoutFile();
    Future<void> showFrame(DashboardMode mode) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelemetryDashboard(
              frame: TelemetryDemoFrame.create(),
              telemetryClient: client,
              layoutFile: layoutFile,
              mode: mode,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await showFrame(DashboardMode.designer);
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
    await showFrame(DashboardMode.designer);
    expect(find.byTooltip('Finish editing'), findsOneWidget);
    await showFrame(DashboardMode.auto);
    await showFrame(DashboardMode.designer);
    expect(find.byTooltip('Edit dashboard'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 1260.0]) {
    testWidgets(
      'designer opens in display mode and selects its button at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await _openDesigner(
          tester,
          _MemoryLayoutFile(),
          _DesignerClient(),
          expandControls: false,
          editing: false,
        );

        expect(find.byTooltip('Edit dashboard'), findsOneWidget);
        expect(find.byTooltip('Finish editing'), findsNothing);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is CustomPaint &&
                widget.painter is DashboardGridBackground,
          ),
          findsNothing,
        );
        expect(
          tester
              .widget<DashboardModeSwitch>(find.byType(DashboardModeSwitch))
              .selected,
          DashboardMode.designer,
        );
        for (final mode in [DashboardMode.person, DashboardMode.flight]) {
          await tester.tap(
            find.byTooltip(mode == DashboardMode.person ? 'Person' : 'Pilot'),
          );
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<DashboardModeSwitch>(find.byType(DashboardModeSwitch))
                .selected,
            mode,
          );
          await tester.tap(find.byTooltip('Open dashboard designer'));
          await tester.pumpAndSettle();
          expect(find.byTooltip('Edit dashboard'), findsOneWidget);
        }
        final selected = tester
            .widget<SegmentedButton<DashboardMode>>(
              find.byType(SegmentedButton<DashboardMode>),
            )
            .selected;
        expect(selected, {DashboardMode.designer});
        expect(find.byTooltip('Dashboard designer'), findsOneWidget);

        await tester.tap(find.byTooltip('Edit dashboard'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Finish editing'), findsOneWidget);
        await tester.tap(find.byTooltip('Adapt'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Open dashboard designer'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Edit dashboard'), findsOneWidget);
        expect(
          tester
              .widget<DashboardModeSwitch>(find.byType(DashboardModeSwitch))
              .selected,
          DashboardMode.designer,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('frame title settings persist and remain visible when editing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1260, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final file = _MemoryLayoutFile()
      ..xml = DashboardLayout([
        DashboardPanel(id: 'alpha', title: 'Alpha', controlIds: ['speed']),
        DashboardPanel(id: 'beta', title: 'Beta', controlIds: ['speed']),
      ]).toXml();
    final client = _DesignerClient();
    await _openDesigner(
      tester,
      file,
      client,
      expandControls: false,
      editing: false,
    );
    final alpha = find.byKey(const ValueKey('designer-frame-alpha'));
    final beta = find.byKey(const ValueKey('designer-frame-beta'));
    final alphaControl = find.byKey(
      const ValueKey('grid-control-dashboard-canvas-speed'),
    );
    Finder title(Finder frame, String text) =>
        find.descendant(of: frame, matching: find.text(text));
    double contentOffset() =>
        tester.getTopLeft(alphaControl).dy - tester.getTopLeft(alpha).dy;

    final titleOffset = contentOffset();
    expect(title(alpha, 'Alpha'), findsOneWidget);
    expect(title(beta, 'Beta'), findsOneWidget);
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Frame options: Alpha'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('show-panel-title-alpha')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(title(alpha, 'Alpha'), findsOneWidget);
    expect(title(beta, 'Beta'), findsOneWidget);
    // Widgets are placed on the canvas, so hiding a title never moves them.
    expect(contentOffset(), closeTo(titleOffset, 0.01));

    expect(title(alpha, 'Alpha'), findsOneWidget);
    expect(find.byTooltip('Move frame: Alpha'), findsOneWidget);
    await tester.tap(find.byTooltip('Finish editing'));
    await tester.pumpAndSettle();
    expect(title(alpha, 'Alpha'), findsNothing);

    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    final saved = DashboardLayout.fromXml(file.xml);
    expect(saved.frames.map((frame) => frame.showTitle), [false, true]);
    await _openDesigner(
      tester,
      file,
      client,
      expandControls: false,
      editing: false,
    );
    expect(title(alpha, 'Alpha'), findsNothing);
    expect(title(beta, 'Beta'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TelemetryDashboard(
            frame: TelemetryDemoFrame.create(),
            telemetryClient: client,
            mode: DashboardMode.person,
            personLayoutFile: file,
            pilotLayoutFile: _NoAssignedLayoutFile(),
            layoutFile: file,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(title(alpha, 'Alpha'), findsNothing);
    expect(title(beta, 'Beta'), findsOneWidget);

    await _openDesigner(
      tester,
      file,
      client,
      expandControls: false,
      editing: false,
    );
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Frame options: Alpha'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('show-panel-title-alpha')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Finish editing'));
    await tester.pumpAndSettle();
    expect(title(alpha, 'Alpha'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard frame spacing applies to all frames and persists', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1260, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final layout = DashboardLayout([
      DashboardPanel(id: 'alpha', title: 'Alpha', controlIds: ['speed']),
      DashboardPanel(id: 'beta', title: 'Beta'),
    ]);
    final beta = layout.frames.last;
    beta.bounds = DashboardGridPlacement(
      column: beta.bounds.column,
      row: beta.bounds.row,
      columnSpan: 4,
      rowSpan: beta.bounds.rowSpan,
    );
    final file = _MemoryLayoutFile()..xml = layout.toXml();
    final client = _DesignerClient();
    await _openDesigner(tester, file, client, expandControls: false);
    final control = find.byKey(
      const ValueKey('grid-control-dashboard-canvas-speed'),
    );
    final originalPosition = tester.getTopLeft(control);
    await tester.tap(find.byTooltip('Dashboard settings'));
    await tester.pumpAndSettle();
    expect(find.text('Show frame title in display mode'), findsNothing);
    tester
        .widget<Slider>(find.byKey(const ValueKey('frame-padding')))
        .onChanged!(32);
    await tester.pumpAndSettle();
    tester
        .widget<Slider>(find.byKey(const ValueKey('frame-margin')))
        .onChanged!(32);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Dashboard settings'));
    await tester.pumpAndSettle();
    tester
        .widget<Slider>(find.byKey(const ValueKey('frame-padding')))
        .onChanged!(12);
    await tester.pumpAndSettle();
    tester
        .widget<Slider>(find.byKey(const ValueKey('frame-vertical-padding')))
        .onChanged!(8);
    await tester.pumpAndSettle();
    tester
        .widget<Slider>(find.byKey(const ValueKey('frame-margin')))
        .onChanged!(4);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    for (final id in ['alpha', 'beta']) {
      final card = tester.widget<DashboardFrameCard>(
        find.byKey(ValueKey('designer-frame-$id')),
      );
      expect(card.padding, 12);
      expect(card.verticalPadding, 8);
      expect(card.margin, 4);
      final container = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(ValueKey('designer-frame-$id')),
              matching: find.byWidgetPredicate(
                (widget) => widget is Container && widget.decoration != null,
              ),
            )
            .first,
      );
      expect(container.padding, const EdgeInsets.symmetric(horizontal: 12));
      expect(container.margin, const EdgeInsets.all(4));
    }
    expect(tester.getTopLeft(control), isNot(originalPosition));
    final controlRect = tester.getRect(control);
    final frameRect = tester.getRect(
      find.byKey(const ValueKey('grid-frame-alpha')),
    );
    expect(controlRect.left, greaterThanOrEqualTo(frameRect.left + 17));
    expect(controlRect.top, greaterThanOrEqualTo(frameRect.top + 33));
    expect(controlRect.right, lessThanOrEqualTo(frameRect.right - 17));
    expect(controlRect.bottom, lessThanOrEqualTo(frameRect.bottom - 13));
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    final saved = DashboardLayout.fromXml(file.xml);
    expect(saved.framePadding, 12);
    expect(saved.frameVerticalPadding, 8);
    expect(saved.frameMargin, 4);
    await _openDesigner(tester, file, client, expandControls: false);
    final restored = tester.widget<DashboardFrameCard>(
      find.byKey(const ValueKey('designer-frame-alpha')),
    );
    expect(restored.padding, 12);
    expect(restored.verticalPadding, 8);
    expect(restored.margin, 4);
    expect(tester.takeException(), isNull);
  });

  testWidgets('vertical fill updates the canvas and survives saving', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final layout = DashboardLayout.grid(
      canvas: DashboardLayout.emptyCanvas()
        ..addControlInstance(
          'location',
          placement: const DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 4,
            rowSpan: 1,
          ),
        ),
      frames: [
        DashboardFrame(
          id: 'first',
          title: 'First',
          bounds: const DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 8,
            rowSpan: 8,
          ),
        ),
        DashboardFrame(
          id: 'last',
          title: 'Last',
          bounds: const DashboardGridPlacement(
            column: 0,
            row: 12,
            columnSpan: 8,
            rowSpan: 4,
          ),
        ),
      ],
    );
    final file = _MemoryLayoutFile()..xml = layout.toXml();
    final client = _DesignerClient();
    await _openDesigner(tester, file, client, expandControls: false);
    final first = find.byKey(const ValueKey('grid-frame-first'));
    final last = find.byKey(const ValueKey('grid-frame-last'));
    final before = tester.getSize(first).height;
    await tester.tap(find.byTooltip('Dashboard settings'));
    await tester.pumpAndSettle();
    final fill = find.byKey(const ValueKey('dashboard-fill-vertical'));
    expect(tester.widget<SwitchListTile>(fill).value, isFalse);
    await tester.tap(fill);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(tester.getSize(first).height, greaterThan(before));
    expect(
      tester.getRect(last).bottom,
      closeTo(tester.getRect(canvasGridFinder).bottom, 0.01),
    );
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    expect(DashboardLayout.fromXml(file.xml).fillVertical, isTrue);
    await _openDesigner(tester, file, client, expandControls: false);
    expect(shownLayout(tester).fillVertical, isTrue);
    expect(shownLayout(tester).canvas.controlPlacements['location']!.row, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('vertical fill reflows display but keeps editing on the grid', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final layout = DashboardLayout.grid(
      frames: [
        DashboardFrame(
          id: 'left',
          title: 'Left',
          bounds: const DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 16,
            rowSpan: 4,
          ),
        ),
        DashboardFrame(
          id: 'right',
          title: 'Right',
          bounds: const DashboardGridPlacement(
            column: 16,
            row: 0,
            columnSpan: 16,
            rowSpan: 4,
          ),
        ),
      ],
    );
    final file = _MemoryLayoutFile()..xml = layout.toXml();
    final client = _DesignerClient();
    await _openDesigner(tester, file, client, expandControls: false);
    final scrollbar = find.byKey(
      const ValueKey('dashboard-horizontal-scrollbar-dashboard-canvas'),
    );
    expect(scrollbar, findsOneWidget);
    await tester.tap(find.byTooltip('Dashboard settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('dashboard-fill-vertical')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(scrollbar, findsOneWidget);
    await tester.tap(find.byTooltip('Finish editing'));
    await tester.pumpAndSettle();
    expect(scrollbar, findsNothing);
    final left = tester.getRect(find.byKey(const ValueKey('grid-frame-left')));
    final right = tester.getRect(
      find.byKey(const ValueKey('grid-frame-right')),
    );
    expect(right.top, greaterThanOrEqualTo(left.bottom));
    expect(shownLayout(tester).frames.last.bounds.column, 16);
    await tester.tap(find.byTooltip('Edit dashboard'));
    await tester.pumpAndSettle();
    expect(scrollbar, findsOneWidget);
    await tester.tap(find.byTooltip('Expand controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    await _openDesigner(
      tester,
      file,
      client,
      expandControls: false,
      editing: false,
    );
    expect(shownLayout(tester).fillVertical, isTrue);
    expect(scrollbar, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('catalog widgets reflow from one-cell placements', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controls = dashboardControlSpecs.map((spec) => spec.id).toList();
    final canvas = DashboardLayout.emptyCanvas();
    for (final (index, id) in controls.indexed) {
      canvas.addControlInstance(
        id,
        placement: DashboardGridPlacement(
          column: index % 48,
          row: index ~/ 48,
          columnSpan: 1,
          rowSpan: 1,
        ),
      );
    }
    final layout = DashboardLayout.grid(
      fillVertical: true,
      canvas: canvas,
      frames: [
        DashboardFrame(
          id: 'all',
          title: 'All',
          bounds: DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 48,
            rowSpan: (controls.length / 48).ceil(),
          ),
        ),
      ],
    );
    final file = _MemoryLayoutFile()..xml = layout.toXml();
    await _openDesigner(
      tester,
      file,
      _DesignerClient(),
      expandControls: false,
      editing: false,
    );
    for (final id in controls) {
      final tile = find.byKey(ValueKey('grid-control-dashboard-canvas-$id'));
      expect(tile, findsOneWidget, reason: id);
      final horizontalOverflow = tester
          .stateList<ScrollableState>(
            find.descendant(of: tile, matching: find.byType(Scrollable)),
          )
          .where(
            (state) =>
                state.position.axis == Axis.horizontal &&
                state.position.maxScrollExtent > 0.01,
          );
      expect(horizontalOverflow, isEmpty, reason: id);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('all catalog widgets render at one cell in both grids', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1260, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const placement = DashboardGridPlacement(
      column: 0,
      row: 0,
      columnSpan: 1,
      rowSpan: 1,
    );
    final client = _DesignerClient();
    for (final id in [
      ...dashboardControlSpecs.map((spec) => spec.id),
      dashboardEmoteId('p_emote_wave'),
    ]) {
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
      final file = _MemoryLayoutFile()..xml = layout.toXml();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TelemetryDashboard(
              key: ValueKey(id),
              frame: TelemetryDemoFrame.create(),
              telemetryClient: client,
              mode: DashboardMode.designer,
              layoutFile: file,
              personLayoutFile: _NoAssignedLayoutFile(),
              pilotLayoutFile: _NoAssignedLayoutFile(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey('grid-control-dashboard-header-$id')),
        findsOneWidget,
        reason: id,
      );
      expect(
        find.byKey(ValueKey('grid-control-dashboard-canvas-$id')),
        findsOneWidget,
        reason: id,
      );
      if (id == 'oxygen') {
        final tile = find.byKey(
          const ValueKey('grid-control-dashboard-canvas-oxygen'),
        );
        final scrollables = tester.stateList<ScrollableState>(
          find.descendant(of: tile, matching: find.byType(Scrollable)),
        );
        final horizontal = scrollables.firstWhere(
          (scrollable) => scrollable.position.axis == Axis.horizontal,
        );
        final vertical = scrollables.firstWhere(
          (scrollable) => scrollable.position.axis == Axis.vertical,
        );
        expect(horizontal.position.maxScrollExtent, greaterThan(0));
        expect(vertical.position.maxScrollExtent, greaterThan(0));
        await tester.dragFrom(tester.getCenter(tile), const Offset(-40, 0));
        await tester.pumpAndSettle();
        expect(horizontal.position.pixels, greaterThan(0));
        await tester.dragFrom(tester.getCenter(tile), const Offset(0, -40));
        await tester.pumpAndSettle();
        expect(vertical.position.pixels, greaterThan(0));
      }
      expect(tester.takeException(), isNull, reason: id);
    }
  });

  testWidgets('empty control grid only prompts while editing', (tester) async {
    final panel = DashboardPanel(id: 'empty', title: 'Empty');
    var editing = false;
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return DashboardControlGrid(
                panel: panel,
                editing: editing,
                controlBuilder: (_) => const SizedBox(),
                onChanged: (_, _) {},
              );
            },
          ),
        ),
      ),
    );
    final prompt = find.text('Drop controls on the grid');
    expect(prompt, findsNothing);
    rebuild(() => editing = true);
    await tester.pump();
    expect(prompt, findsOneWidget);
    rebuild(() => editing = false);
    await tester.pump();
    expect(prompt, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wide one-row widget does not force horizontal scrolling', (
    tester,
  ) async {
    final panel = DashboardPanel(
      id: dashboardCanvasId,
      title: 'Canvas',
      controlIds: ['contract-progress'],
      controlPlacements: const {
        'contract-progress': DashboardGridPlacement(
          column: 0,
          row: 0,
          columnSpan: 4,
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
            area: DashboardGridArea.canvas,
            controlBuilder: (_) => const Text('Progress'),
            onChanged: (_, _) {},
          ),
        ),
      ),
    );
    final tile = find.byKey(
      const ValueKey('grid-control-dashboard-canvas-contract-progress'),
    );
    final horizontal = tester
        .stateList<ScrollableState>(
          find.descendant(of: tile, matching: find.byType(Scrollable)),
        )
        .firstWhere((state) => state.position.axis == Axis.horizontal);
    expect(tester.getSize(tile).width, lessThan(200));
    expect(horizontal.position.maxScrollExtent, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('control spacing yields to minimum width and height', (
    tester,
  ) async {
    final panel = DashboardPanel(
      id: 'spacing',
      title: 'Spacing',
      controlIds: ['command-ping'],
      controlPlacements: const {
        'command-ping': DashboardGridPlacement(
          column: 0,
          row: 0,
          columnSpan: 4,
          rowSpan: 2,
        ),
      },
    );
    final tile = find.byKey(
      const ValueKey('grid-control-spacing-command-ping'),
    );
    final grid = find.byKey(const ValueKey('control-grid-spacing'));

    for (final (width, height, xInset) in [
      (384.0, 42.0, 0.0),
      (396.0, 42.0, 1.0),
      (420.0, 576.0, 3.0),
      (384.0, 576.0, 0.0),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                height: height,
                child: DashboardControlGrid(
                  panel: panel,
                  editing: false,
                  controlBuilder: (_) => const SizedBox(
                    width: 64,
                    height: 42,
                    child: Text('Command'),
                  ),
                  onChanged: (_, _) {},
                ),
              ),
            ),
          ),
        ),
      );
      final tileRect = tester.getRect(tile);
      final gridRect = tester.getRect(grid);
      expect(tileRect.left - gridRect.left, closeTo(xInset, 0.001));
      expect(tileRect.top - gridRect.top, closeTo(0, 0.001));
      expect(tileRect.width, greaterThanOrEqualTo(64));
      expect(tileRect.height, greaterThanOrEqualTo(42));
      for (final scrollable in tester.stateList<ScrollableState>(
        find.descendant(
          of: find.byType(DashboardControlGrid),
          matching: find.byType(Scrollable),
        ),
      )) {
        expect(scrollable.position.maxScrollExtent, 0);
      }
      expect(tester.takeException(), isNull);
    }
  });

  for (final area in DashboardGridArea.values) {
    for (final editing in [false, true]) {
      testWidgets(
        '$area controls use adjacent rows without gaps (editing: $editing)',
        (tester) async {
          final isHeader = area == DashboardGridArea.header;
          final ids = isHeader
              ? ['debug-fps', 'debug-ping']
              : ['command-ping', 'command-eject'];
          final rowSpan = isHeader ? 1 : 2;
          final contentHeight = switch (area) {
            DashboardGridArea.header => 40.0,
            DashboardGridArea.body => 48.0,
            DashboardGridArea.canvas => 2 * dashboardCanvasMinimumRowHeight,
          };
          final panel = DashboardPanel(
            id: 'tight',
            title: 'Tight',
            controlIds: ids,
            controlPlacements: {
              for (final (index, id) in ids.indexed)
                id: DashboardGridPlacement(
                  column: 0,
                  row: index * rowSpan,
                  columnSpan: 4,
                  rowSpan: rowSpan,
                ),
            },
          );
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 420,
                    height: isHeader ? 80 : 576,
                    child: DashboardControlGrid(
                      panel: panel,
                      area: area,
                      editing: editing,
                      controlBuilder: (_) => SizedBox(height: contentHeight),
                      onChanged: (_, _) {},
                    ),
                  ),
                ),
              ),
            ),
          );
          final first = tester.getRect(
            find.byKey(ValueKey('grid-control-tight-${ids.first}')),
          );
          final second = tester.getRect(
            find.byKey(ValueKey('grid-control-tight-${ids.last}')),
          );
          expect(first.height, contentHeight);
          expect(second.height, contentHeight);
          expect(first.bottom, second.top);
          for (final scrollable in tester.stateList<ScrollableState>(
            find.descendant(
              of: find.byType(DashboardControlGrid),
              matching: find.byType(Scrollable),
            ),
          )) {
            // The canvas is wider than this box, and keeps spare rows to edit.
            if (area == DashboardGridArea.canvas &&
                (editing || scrollable.axisDirection == AxisDirection.right)) {
              continue;
            }
            expect(scrollable.position.maxScrollExtent, 0);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('panel grid scrolls only for occupied rows outside edit mode', (
    tester,
  ) async {
    final panel = DashboardPanel(
      id: 'vitals',
      title: 'Vitals',
      controlIds: ['health', 'oxygen'],
      controlPlacements: {
        'health': const DashboardGridPlacement(
          column: 0,
          row: 0,
          columnSpan: 2,
          rowSpan: 2,
        ),
        'oxygen': const DashboardGridPlacement(
          column: 2,
          row: 0,
          columnSpan: 2,
          rowSpan: 2,
        ),
      },
    );
    final grid = find.byKey(const ValueKey('control-grid-vitals'));
    final health = find.byKey(const ValueKey('grid-control-vitals-health'));

    Widget buildGrid({required bool editing, bool bounded = true}) {
      final child = DashboardControlGrid(
        panel: panel,
        editing: editing,
        controlBuilder: (_) => const SizedBox(height: 64),
        onChanged: (_, _) {},
      );
      return MaterialApp(
        home: Scaffold(
          body: bounded
              ? Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(width: 900, height: 120, child: child),
                )
              : SingleChildScrollView(
                  child: SizedBox(width: 900, child: child),
                ),
        ),
      );
    }

    ScrollPosition gridScrollPosition() => tester
        .state<ScrollableState>(
          find.ancestor(of: grid, matching: find.byType(Scrollable)).first,
        )
        .position;

    await tester.pumpWidget(buildGrid(editing: true));
    final editTileSize = tester.getSize(health);
    expect(gridScrollPosition().maxScrollExtent, greaterThan(0));
    await tester.pumpWidget(buildGrid(editing: false));
    await tester.pumpAndSettle();
    expect(tester.getSize(health), editTileSize);
    expect(tester.getSize(grid).height, 120);
    expect(gridScrollPosition().maxScrollExtent, 0);
    expect(gridScrollPosition().pixels, 0);

    panel.controlPlacements['oxygen'] = const DashboardGridPlacement(
      column: 2,
      row: 6,
      columnSpan: 2,
      rowSpan: 2,
    );
    await tester.pumpWidget(buildGrid(editing: false));
    await tester.pumpAndSettle();
    expect(gridScrollPosition().maxScrollExtent, greaterThan(0));
    await tester.ensureVisible(
      find.byKey(const ValueKey('grid-control-vitals-oxygen')),
    );
    await tester.pumpAndSettle();
    expect(gridScrollPosition().pixels, greaterThan(0));

    panel.controlPlacements['oxygen'] = const DashboardGridPlacement(
      column: 2,
      row: 0,
      columnSpan: 2,
      rowSpan: 2,
    );
    await tester.pumpWidget(buildGrid(editing: false, bounded: false));
    await tester.pumpAndSettle();
    expect(tester.getSize(grid).height, 72);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'duplicate grid instances move, resize and remove independently',
    (tester) async {
      tester.view.physicalSize = const Size(960, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final panel = DashboardPanel(
        id: 'vitals',
        title: 'Vitals',
        controlIds: ['oxygen', 'oxygen#2'],
        controlTypes: {'oxygen#2': 'oxygen'},
        controlPlacements: {
          'oxygen': const DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 2,
            rowSpan: 2,
          ),
          'oxygen#2': const DashboardGridPlacement(
            column: 4,
            row: 0,
            columnSpan: 2,
            rowSpan: 2,
          ),
        },
      );
      late StateSetter refresh;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                refresh = setState;
                return SizedBox(
                  width: 960,
                  height: 500,
                  child: DashboardControlGrid(
                    panel: panel,
                    editing: true,
                    controlBuilder: (_) => const SizedBox.expand(),
                    instanceBuilder: (typeId, instanceId) =>
                        Text('$typeId:$instanceId'),
                    onChanged: (_, placements) => refresh(() {
                      panel.controlPlacements
                        ..clear()
                        ..addAll(placements);
                    }),
                    onRemoveInstance: (instanceId) => refresh(() {
                      panel.removeControl(instanceId);
                    }),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('oxygen:oxygen'), findsOneWidget);
      expect(find.text('oxygen:oxygen#2'), findsOneWidget);

      final second = find.byKey(const ValueKey('grid-control-vitals-oxygen#2'));
      await tester.drag(second, const Offset(120, 0));
      await tester.pumpAndSettle();
      expect(panel.controlPlacements['oxygen#2']!.column, 8);
      expect(panel.controlPlacements['oxygen']!.column, 0);

      await tester.drag(
        find.byKey(const ValueKey('resize-control-vitals-oxygen')),
        const Offset(40, 0),
      );
      await tester.pumpAndSettle();
      expect(panel.controlPlacements['oxygen']!.columnSpan, 3);
      expect(panel.controlPlacements['oxygen#2']!.columnSpan, 2);

      await tester.tap(
        find.byKey(const ValueKey('remove-control-vitals-oxygen#2')),
      );
      await tester.pumpAndSettle();
      expect(panel.controlIds, ['oxygen']);
      expect(panel.controlPlacements.keys, ['oxygen']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('identity body widgets resize down to one cell', (tester) async {
    tester.view.physicalSize = const Size(960, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final panel = DashboardPanel(
      id: 'identity',
      title: 'Identity',
      controlIds: ['actor-uec', 'actor-crime-stat'],
      controlPlacements: {
        'actor-uec': const DashboardGridPlacement(
          column: 0,
          row: 0,
          columnSpan: 12,
          rowSpan: 4,
        ),
        'actor-crime-stat': const DashboardGridPlacement(
          column: 0,
          row: 6,
          columnSpan: 12,
          rowSpan: 4,
        ),
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => DashboardControlGrid(
              panel: panel,
              editing: true,
              controlBuilder: (id) => AutoIdentityControl(
                controlId: id,
                actor: TelemetryDemoFrame.create().actor,
              ),
              onChanged: (_, placements) => setState(() {
                panel.controlPlacements
                  ..clear()
                  ..addAll(placements);
              }),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final id in panel.controlIds) {
      await tester.drag(
        find.byKey(ValueKey('resize-control-identity-$id')),
        const Offset(-1000, -1000),
      );
      await tester.pumpAndSettle();
      expect(panel.controlPlacements[id]!.columnSpan, 1);
      expect(panel.controlPlacements[id]!.rowSpan, 1);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('duplicate widgets survive a cross-panel move and reload', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final layoutFile = _MemoryLayoutFile()
      ..xml = DashboardLayout([
        DashboardPanel(id: 'source', title: 'Source'),
        DashboardPanel(id: 'target', title: 'Target'),
      ]).toXml();
    final client = _DesignerClient();

    DashboardPanel canvas() => shownLayout(tester).canvas;
    bool inFrame(String frameId, String id) =>
        shownLayout(tester).frames
            .singleWhere((frame) => frame.id == frameId)
            .bounds
            .contains(canvas().controlPlacements[id]!);
    Offset point(String id, double x, double y) {
      final rect = tester.getRect(find.byKey(ValueKey('grid-frame-$id')));
      return rect.topLeft + Offset(rect.width * x, rect.height * y);
    }

    Future<void> dragTo(Finder source, Offset target) async {
      final gesture = await tester.startGesture(tester.getCenter(source));
      await gesture.moveTo(target);
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await _openDesigner(tester, layoutFile, client);
    await dragTo(_paletteControl('oxygen'), point('source', 0.1, 0.1));
    await dragTo(_paletteControl('oxygen'), point('source', 0.6, 0.1));
    expect(canvas().controlIds, ['oxygen', 'oxygen#2']);

    await dragTo(_paletteControl('oxygen'), point('target', 0.01, 0.1));
    await dragTo(_paletteControl('oxygen'), point('target', 0.34, 0.1));
    await dragTo(
      find.byKey(const ValueKey('grid-control-dashboard-canvas-oxygen#2')),
      point('target', 0.68, 0.1),
    );
    const ids = ['oxygen', 'oxygen#2', 'oxygen#3', 'oxygen#4'];
    expect(canvas().controlIds, unorderedEquals(ids));
    expect(inFrame('source', 'oxygen'), isTrue);
    for (final id in ids.skip(1)) {
      expect(inFrame('target', id), isTrue, reason: id);
    }

    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    await _openDesigner(tester, layoutFile, client);
    expect(canvas().controlIds, unorderedEquals(ids));
    expect(canvas().controlTypeFor('oxygen#3'), 'oxygen');
    expect(inFrame('target', 'oxygen#2'), isTrue);
    await tester.tap(
      find.byKey(const ValueKey('remove-control-dashboard-canvas-oxygen#3')),
    );
    await tester.pumpAndSettle();
    expect(
      canvas().controlIds,
      unorderedEquals(['oxygen', 'oxygen#2', 'oxygen#4']),
    );
    expect(canvas().controlTypeFor('oxygen#4'), 'oxygen');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a framed BIO / ENV row fits without scrolling', (tester) async {
    tester.view.physicalSize = const Size(1340, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controls = CompactVitalTile.controlIds;
    final layoutFile = _MemoryLayoutFile()
      ..xml = DashboardLayout(
        [
          DashboardPanel(
            id: 'bio',
            title: 'BIO / ENV',
            controlIds: controls,
            controlPlacements: {
              for (var i = 0; i < controls.length; i++)
                controls[i]: DashboardGridPlacement(
                  column: i * 2,
                  row: 0,
                  columnSpan: 2,
                  rowSpan: 2,
                ),
            },
          ),
          DashboardPanel(id: 'location', title: 'Actor Location'),
        ],
        dockRoot: const DashboardDockSplit(
          axis: DashboardSplitAxis.vertical,
          first: DashboardDockPanel('bio'),
          second: DashboardDockPanel('location'),
          fraction: 0.3,
        ),
      ).toXml();
    await _openDesigner(tester, layoutFile, _DesignerClient());
    await tester.tap(find.byTooltip('Finish editing'));
    await tester.pumpAndSettle();

    final grid = find.byKey(const ValueKey('control-grid-dashboard-canvas'));
    final gridScroll = tester.state<ScrollableState>(
      find.ancestor(of: grid, matching: find.byType(Scrollable)).first,
    );
    expect(gridScroll.position.maxScrollExtent, 0);
    final bounds = tester.getRect(
      find.byKey(const ValueKey('designer-frame-bio')),
    );
    for (final id in controls) {
      final control = find.byKey(ValueKey('grid-control-dashboard-canvas-$id'));
      final tile = tester.getRect(control);
      expect(bounds.contains(tile.topLeft), isTrue, reason: id);
      expect(bounds.contains(tile.bottomRight), isTrue, reason: id);
      final scroll = tester
          .stateList<ScrollableState>(
            find.descendant(of: control, matching: find.byType(Scrollable)),
          )
          .firstWhere((state) => state.position.axis == Axis.vertical);
      expect(scroll.position.maxScrollExtent, 0, reason: id);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('framed widgets fit vertically in short windows', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final layout = DashboardLayout.grid(
      canvas: DashboardPanel(
        id: dashboardCanvasId,
        title: 'Canvas',
        controlIds: ['health', 'oxygen', 'heading', 'speed'],
        controlPlacements: const {
          'health': DashboardGridPlacement(
            column: 0,
            row: 1,
            columnSpan: 3,
            rowSpan: 3,
          ),
          'oxygen': DashboardGridPlacement(
            column: 3,
            row: 1,
            columnSpan: 3,
            rowSpan: 3,
          ),
          'heading': DashboardGridPlacement(
            column: 13,
            row: 0,
            columnSpan: 5,
            rowSpan: 2,
          ),
          'speed': DashboardGridPlacement(
            column: 13,
            row: 2,
            columnSpan: 5,
            rowSpan: 2,
          ),
        },
      ),
      frames: [
        DashboardFrame(
          id: 'bio',
          title: 'BIO / ENV',
          bounds: const DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 12,
            rowSpan: 36,
          ),
        ),
      ],
    );
    for (final height in [768.0, 500.0]) {
      tester.view.physicalSize = Size(1514, height);
      for (final editing in [false, true]) {
        final file = _MemoryLayoutFile()..xml = layout.toXml();
        await _openDesigner(
          tester,
          file,
          _DesignerClient(),
          expandControls: false,
          editing: editing,
        );
        for (final id in layout.canvas.controlIds) {
          final control = find.byKey(
            ValueKey('grid-control-dashboard-canvas-$id'),
          );
          final scroll = tester
              .stateList<ScrollableState>(
                find.descendant(of: control, matching: find.byType(Scrollable)),
              )
              .firstWhere((state) => state.position.axis == Axis.vertical);
          expect(
            scroll.position.maxScrollExtent,
            closeTo(0, 0.01),
            reason: '$id at height $height (editing: $editing)',
          );
        }
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('expanded canvas rows do not add empty scrolling', (
    tester,
  ) async {
    final panel = DashboardPanel(
      id: dashboardCanvasId,
      title: 'Canvas',
      controlIds: ['heading'],
      controlPlacements: const {
        'heading': DashboardGridPlacement(
          column: 0,
          row: 0,
          columnSpan: 5,
          rowSpan: 2,
        ),
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 600,
            child: DashboardControlGrid(
              panel: panel,
              area: DashboardGridArea.canvas,
              editing: false,
              controlBuilder: (_) => const SizedBox(height: 54),
              onChanged: (_, _) {},
            ),
          ),
        ),
      ),
    );
    final grid = find.byKey(const ValueKey('control-grid-dashboard-canvas'));
    final scroll = tester.state<ScrollableState>(
      find.ancestor(of: grid, matching: find.byType(Scrollable)).first,
    );
    expect(scroll.position.maxScrollExtent, 0);
    expect(
      tester
          .getSize(
            find.byKey(const ValueKey('grid-control-dashboard-canvas-heading')),
          )
          .height,
      greaterThanOrEqualTo(dashboardFlightInstrumentHeight),
    );
  });

  testWidgets('frame name dialogs remain usable through dismissal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1260, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = _DesignerClient();
    await _openDesigner(tester, _MemoryLayoutFile(), client);

    await tester.tap(find.text('Frame'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(shownLayout(tester).frames, isEmpty);

    await tester.tap(find.text('Frame'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('New Frame'), findsOneWidget);

    await tester.tap(find.byTooltip('Rename frame'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Discarded',
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('New Frame'), findsOneWidget);

    await tester.tap(find.text('Frame'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      '  Second frame  ',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Second frame'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final externalMode in [false, true]) {
    testWidgets(
      'empty header collapses outside editing (external: $externalMode)',
      (tester) async {
        tester.view.physicalSize = const Size(1260, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final client = _DesignerClient();
        final layoutFile = _MemoryLayoutFile()
          ..xml = DashboardLayout(
            [DashboardPanel(id: 'body', title: 'Body')],
            header: DashboardPanel(
              id: dashboardHeaderId,
              title: 'Header',
              controlIds: ['actor-player-name'],
            ),
          ).toXml();
        if (externalMode) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: TelemetryDashboard(
                  frame: TelemetryDemoFrame.create(),
                  telemetryClient: client,
                  mode: DashboardMode.designer,
                  layoutFile: layoutFile,
                  personLayoutFile: _NoAssignedLayoutFile(),
                  pilotLayoutFile: _NoAssignedLayoutFile(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        } else {
          await _openDesigner(
            tester,
            layoutFile,
            client,
            editing: false,
            expandControls: false,
          );
        }

        final header = find.byKey(
          const ValueKey('control-grid-dashboard-header'),
        );
        final panelGrid = canvasGridFinder;
        expect(header, findsOneWidget);
        await tester.tap(find.byTooltip('Edit dashboard'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Remove header indicator: Player'));
        await tester.pumpAndSettle();
        expect(header, findsOneWidget);
        expect(
          find.descendant(
            of: header,
            matching: find.text('Drop controls on the grid'),
          ),
          findsOneWidget,
        );
        await tester.tap(find.byTooltip('Finish editing'));
        await tester.pumpAndSettle();
        expect(header, findsNothing);
        if (externalMode) {
          expect(tester.getTopLeft(panelGrid).dy, 8);
        } else {
          final modeSwitch = find.byType(DashboardModeSwitch);
          expect(modeSwitch, findsOneWidget);
          expect(
            tester.getTopLeft(panelGrid).dy,
            closeTo(tester.getBottomLeft(modeSwitch).dy + 8, 0.01),
          );
        }
        await tester.tap(find.byTooltip('Edit dashboard'));
        await tester.pumpAndSettle();
        expect(header, findsOneWidget);
        expect(tester.getSize(header).height, 80);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('header collapses only when the second row is unoccupied', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1260, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = _DesignerClient();
    final layoutFile = _MemoryLayoutFile();
    final headerGrid = find.byKey(
      const ValueKey('control-grid-dashboard-header'),
    );

    for (final placement in [
      const DashboardGridPlacement(
        column: 0,
        row: 0,
        columnSpan: 2,
        rowSpan: 1,
      ),
      const DashboardGridPlacement(
        column: 0,
        row: 1,
        columnSpan: 2,
        rowSpan: 1,
      ),
      const DashboardGridPlacement(
        column: 0,
        row: 0,
        columnSpan: 2,
        rowSpan: 2,
      ),
    ]) {
      layoutFile.xml = DashboardLayout(
        [],
        header: DashboardPanel(
          id: dashboardHeaderId,
          title: 'Header',
          controlIds: ['actor-player-name'],
          controlPlacements: {'actor-player-name': placement},
        ),
      ).toXml();
      await _openDesigner(tester, layoutFile, client, expandControls: false);
      expect(find.byTooltip('Expand controls'), findsOneWidget);
      expect(find.text('Dashboard Controls'), findsNothing);
      expect(tester.getSize(headerGrid).height, 80);

      await tester.tap(find.byTooltip('Finish editing'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(headerGrid).height,
        placement.row == 0 && placement.rowSpan == 1 ? 40 : 80,
      );
      final indicator = find.byKey(
        const ValueKey('header-indicator-actor-player-name'),
      );
      expect(indicator, findsOneWidget);
      expect(
        tester.getRect(headerGrid).contains(tester.getCenter(indicator)),
        isTrue,
      );

      await tester.tap(find.byTooltip('Edit dashboard'));
      await tester.pumpAndSettle();
      expect(tester.getSize(headerGrid).height, 80);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('widgets can be resized to one cell and placed in either grid', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1260, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = _DesignerClient();
    final layoutFile = _MemoryLayoutFile()
      ..xml = DashboardLayout(
        [
          DashboardPanel(
            id: 'vitals',
            title: 'Vitals',
            controlIds: ['oxygen'],
            controlPlacements: {
              'oxygen': const DashboardGridPlacement(
                column: 0,
                row: 0,
                columnSpan: 4,
                rowSpan: 4,
              ),
            },
          ),
        ],
        header: DashboardPanel(
          id: dashboardHeaderId,
          title: 'Header',
          controlIds: ['debug-fps'],
          controlPlacements: {
            'debug-fps': const DashboardGridPlacement(
              column: 0,
              row: 0,
              columnSpan: 2,
              rowSpan: 1,
            ),
          },
        ),
        dockRoot: const DashboardDockPanel('vitals'),
      ).toXml();
    await _openDesigner(tester, layoutFile, client);
    DashboardPanel body() => shownLayout(tester).canvas;
    final headerGrid = find.byKey(
      const ValueKey('control-grid-dashboard-header'),
    );
    var headerRect = tester.getRect(headerGrid);
    final painter =
        tester.widget<CustomPaint>(headerGrid).painter!
            as DashboardGridBackground;
    expect(painter.columns, 24);
    expect(painter.rows, 2);

    await tester.drag(
      find.byKey(const ValueKey('resize-control-dashboard-canvas-oxygen')),
      const Offset(-1000, -1000),
    );
    await tester.pumpAndSettle();
    final bodyPlacement = body().controlPlacements['oxygen']!;
    expect(bodyPlacement.columnSpan, 1);
    expect(bodyPlacement.rowSpan, 1);
    final canvasGrid = find.byKey(
      const ValueKey('control-grid-dashboard-canvas'),
    );
    final oxygenTile = find.byKey(
      const ValueKey('grid-control-dashboard-canvas-oxygen'),
    );
    await tester.dragFrom(
      tester.getCenter(oxygenTile),
      Offset(tester.getSize(canvasGrid).width / 12, 0),
    );
    await tester.pumpAndSettle();
    expect(body().controlPlacements['oxygen']!.column, greaterThan(0));
    expect(body().controlPlacements['oxygen']!.columnSpan, 1);
    final oxygenResize = find.byKey(
      const ValueKey('resize-control-dashboard-canvas-oxygen'),
    );
    await tester.drag(
      oxygenResize,
      Offset(tester.getSize(canvasGrid).width / 48, 20),
    );
    await tester.pumpAndSettle();
    expect(body().controlPlacements['oxygen']!.columnSpan, 2);
    await tester.drag(oxygenResize, const Offset(-1000, -1000));
    await tester.pumpAndSettle();
    expect(body().controlPlacements['oxygen']!.columnSpan, 1);
    expect(body().controlPlacements['oxygen']!.rowSpan, 1);

    var gesture = await tester.startGesture(
      tester.getCenter(_paletteControl('oxygen')),
    );
    await gesture.moveTo(headerRect.topLeft + Offset(headerRect.width / 2, 4));
    await tester.pump();
    expect(find.text('Body only'), findsNothing);
    await gesture.up();
    await tester.pumpAndSettle();
    final headerWidget = tester.widget<DashboardControlGrid>(
      find.byWidgetPredicate(
        (widget) =>
            widget is DashboardControlGrid &&
            widget.area == DashboardGridArea.header,
      ),
    );
    final header = headerWidget.panel;
    expect(header.controlIds, ['debug-fps', 'oxygen']);
    expect(find.byType(CompactVitalTile), findsWidgets);
    expect(body().controlIds, ['oxygen']);

    gesture = await tester.startGesture(
      tester.getCenter(
        find.byKey(const ValueKey('grid-control-dashboard-header-oxygen')),
      ),
    );
    final canvasRect = tester.getRect(canvasGrid);
    await gesture.moveTo(
      canvasRect.topLeft + Offset(canvasRect.width * 0.75, 4),
    );
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(header.controlIds, isNot(contains('oxygen')));
    expect(body().controlIds, contains('oxygen#2'));
    gesture = await tester.startGesture(
      tester.getCenter(
        find.byKey(const ValueKey('grid-control-dashboard-canvas-oxygen#2')),
      ),
    );
    await gesture.moveTo(
      headerRect.topLeft + Offset(headerRect.width * 0.75, 4),
    );
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(header.controlIds, contains('oxygen#2'));
    expect(body().controlIds, ['oxygen']);

    final fps = find.byKey(
      const ValueKey('grid-control-dashboard-header-debug-fps'),
    );
    gesture = await tester.startGesture(tester.getCenter(fps));
    await gesture.moveTo(
      headerRect.topLeft +
          Offset(headerRect.width * 4 / 24 + 2, headerRect.height / 2 + 2),
    );
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(header.controlPlacements['debug-fps']!.column, 4);
    expect(header.controlPlacements['debug-fps']!.row, 1);
    await tester.drag(
      find.byKey(const ValueKey('resize-control-dashboard-header-debug-fps')),
      Offset(headerRect.width * 2 / 24, 0),
    );
    await tester.pumpAndSettle();
    expect(header.controlPlacements['debug-fps']!.columnSpan, 4);
    expect(tester.getSize(fps).width, closeTo(headerRect.width / 6 - 6, 0.01));

    await tester.tap(find.text('Header indicators'));
    await tester.pumpAndSettle();
    final playerSource = _paletteControl('actor-player-name');
    await tester.ensureVisible(playerSource);
    await tester.pumpAndSettle();
    headerRect = tester.getRect(headerGrid);
    gesture = await tester.startGesture(tester.getCenter(playerSource));
    await gesture.moveTo(headerRect.topLeft + const Offset(2, 2));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(header.controlIds, contains('actor-player-name'));
    expect(header.controlPlacements['actor-player-name']!.columnSpan, 2);
    expect(header.controlPlacements['actor-player-name']!.rowSpan, 1);
    await tester.drag(
      find.byKey(
        const ValueKey('resize-control-dashboard-header-actor-player-name'),
      ),
      Offset(headerRect.width / 24, 0),
    );
    await tester.pumpAndSettle();
    expect(header.controlPlacements['actor-player-name']!.columnSpan, 3);
    await tester.drag(
      find.byKey(
        const ValueKey('resize-control-dashboard-header-actor-player-name'),
      ),
      const Offset(-1000, -1000),
    );
    await tester.pumpAndSettle();
    expect(header.controlPlacements['actor-player-name']!.columnSpan, 1);

    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    final saved = DashboardLayout.fromXml(layoutFile.xml);
    expect(saved.header.controlPlacements['debug-fps']!.columnSpan, 4);
    expect(saved.header.controlPlacements['debug-fps']!.row, 1);
    expect(saved.header.controlPlacements['actor-player-name']!.columnSpan, 1);
    expect(saved.canvas.controlPlacements['oxygen']!.columnSpan, 1);
    expect(saved.canvas.controlPlacements['oxygen']!.rowSpan, 1);
    expect(saved.header.controlIds, contains('oxygen#2'));
    await _openDesigner(tester, layoutFile, client);
    expect(
      find.byKey(const ValueKey('header-indicator-actor-player-name')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Adapt'));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardControlGrid), findsNothing);
    expect(
      find.byKey(const ValueKey('header-indicator-debug-fps')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(320, 500);
    await _openDesigner(tester, layoutFile, client);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Jurisdiction moves, widens and refuses occupied cells', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1260, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = _DesignerClient();
    final layoutFile = _MemoryLayoutFile()
      ..xml = DashboardLayout.grid(
        canvas: DashboardLayout.emptyCanvas()
          ..addControlInstance(
            'oxygen',
            placement: const DashboardGridPlacement(
              column: 0,
              row: 0,
              columnSpan: 8,
              rowSpan: 6,
            ),
          )
          ..addControlInstance(
            'jurisdiction',
            placement: const DashboardGridPlacement(
              column: 8,
              row: 0,
              columnSpan: 8,
              rowSpan: 3,
            ),
          ),
      ).toXml();
    await _openDesigner(tester, layoutFile, client);
    DashboardGridPlacement placement() =>
        shownLayout(tester).canvas.controlPlacements['jurisdiction']!;
    final jurisdiction = find.byKey(
      const ValueKey('grid-control-dashboard-canvas-jurisdiction'),
    );
    final gridRect = tester.getRect(
      find.byKey(const ValueKey('control-grid-dashboard-canvas')),
    );
    final cellWidth = gridRect.width / DashboardGridArea.canvas.columns;
    final cellHeight = tester.getSize(jurisdiction).height / 3;

    var gesture = await tester.startGesture(tester.getCenter(jurisdiction));
    await gesture.moveTo(gridRect.topLeft + Offset(2, cellHeight * 12 + 2));
    await tester.pump();
    expect(find.byKey(const ValueKey('control-grid-preview')), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(placement().column, 0);
    expect(placement().row, 12);

    await tester.drag(
      find.byKey(
        const ValueKey('resize-control-dashboard-canvas-jurisdiction'),
      ),
      Offset(cellWidth * 8, 0),
    );
    await tester.pumpAndSettle();
    expect(placement().columnSpan, 16);
    expect(
      tester.getSize(jurisdiction).width,
      closeTo(cellWidth * 16 - 6, 0.01),
    );

    gesture = await tester.startGesture(tester.getCenter(jurisdiction));
    await gesture.moveTo(gridRect.topLeft + const Offset(2, 2));
    await tester.pump();
    expect(find.text('Occupied'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(placement().row, 12);
    expect(find.textContaining('grid area is occupied'), findsOneWidget);

    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    await _openDesigner(tester, layoutFile, client);
    expect(placement().row, 12);
    expect(placement().columnSpan, 16);
    await tester.tap(find.byTooltip('Finish editing'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Resize control: Jurisdiction'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is DashboardGridBackground,
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'designer BIO / ENV tiles match Auto, including unavailable data',
    (tester) async {
      final client = _DesignerClient();
      for (final frame in [
        TelemetryDemoFrame.create(),
        TelemetryStreamResponse(),
      ]) {
        final actor = frame.hasActor() ? frame.actor : null;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 600,
                height: 400,
                child: CompactVitalsGrid(
                  vitals: actor?.hasVitals() == true ? actor!.vitals : null,
                  environment: actor?.hasEnvironment() == true
                      ? actor!.environment
                      : null,
                ),
              ),
            ),
          ),
        );
        List<Object?> appearance(CompactTelemetryTile tile) => [
          tile.label,
          tile.icon,
          tile.value,
          tile.color,
          tile.progress,
          tile.alert,
        ];
        final expected = tester
            .widgetList<CompactTelemetryTile>(find.byType(CompactTelemetryTile))
            .map(appearance)
            .toList();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 600,
                height: 400,
                child: CompactTelemetryGrid(
                  tiles: [
                    for (final id in CompactVitalTile.controlIds)
                      DashboardControlCard(
                        controlId: id,
                        frame: frame,
                        actions: const [],
                        loadingActions: false,
                        actionError: null,
                        onRefreshActions: () async {},
                        telemetryClient: client,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        final actual = tester
            .widgetList<CompactTelemetryTile>(find.byType(CompactTelemetryTile))
            .map(appearance)
            .toList();
        expect(actual, expected);
        expect(actual, hasLength(12));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('controls drop widgets, move frames by handle, and restore', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = _DesignerClient();
    final layoutFile = _MemoryLayoutFile();

    Future<void> openDesigner() => _openDesigner(tester, layoutFile, client);
    DashboardLayout layout() => shownLayout(tester);
    DashboardGridPlacement hunger() =>
        layout().canvas.controlPlacements['hunger']!;
    Future<void> dragTo(Finder source, Offset target) async {
      final gesture = await tester.startGesture(tester.getCenter(source));
      await gesture.moveTo(target);
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await openDesigner();
    expect(layout().canvas.controlIds, isEmpty);
    await dragTo(_paletteControl('hunger'), tester.getCenter(canvasGridFinder));
    expect(layout().canvas.controlIds, ['hunger']);
    expect(layout().frames, isEmpty);

    await tester.tap(find.text('Frame'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    final frameId = layout().frames.single.id;
    final card = find.byKey(ValueKey('designer-frame-$frameId'));
    final control = find.byKey(
      const ValueKey('grid-control-dashboard-canvas-hunger'),
    );
    await dragTo(control, tester.getTopLeft(card) + const Offset(2, 30));
    final bounds = layout().frames.single.bounds;
    expect(bounds.contains(hunger()), isTrue);
    final grouped = layout().frames.single;
    expect(layout().frameForControl('hunger'), same(grouped));
    await tester.drag(
      find.byKey(const ValueKey('resize-control-dashboard-canvas-hunger')),
      const Offset(1000, 1000),
    );
    await tester.pumpAndSettle();
    expect(bounds.contains(hunger()), isTrue);
    expect(
      hunger().column + hunger().columnSpan,
      bounds.column + bounds.columnSpan,
    );
    expect(hunger().row + hunger().rowSpan, bounds.row + bounds.rowSpan);

    final before = hunger();
    final gridRect = tester.getRect(
      find.byKey(const ValueKey('control-grid-dashboard-canvas')),
    );
    final cell = tester.getSize(card).width / bounds.columnSpan;
    await dragTo(
      find.byTooltip('Move frame: New Frame'),
      gridRect.topLeft + Offset(cell * 2, gridRect.height * 0.4),
    );
    final moved = layout().frames.single.bounds;
    expect(moved.column, 2);
    expect(moved.row, isNot(bounds.row));
    expect(hunger().column - before.column, moved.column - bounds.column);
    expect(hunger().row - before.row, moved.row - bounds.row);

    await tester.tap(find.byTooltip('Save layout'));
    await tester.pumpAndSettle();
    final savedXml = layoutFile.xml;
    await openDesigner();
    expect(layout().frames.single.bounds.row, moved.row);
    expect(layout().frameForControl('hunger'), same(layout().frames.single));
    expect(layoutFile.xml, savedXml);

    await tester.tap(find.byTooltip('Finish editing'));
    await tester.pumpAndSettle();
    expect(find.byType(Draggable<DashboardFrameDrag>), findsNothing);
    await dragTo(_paletteControl('health'), tester.getCenter(card));
    expect(layout().canvas.controlIds, ['hunger']);

    await tester.tap(find.byTooltip('Collapse controls'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(320, 500);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final horizontalScroll = tester
        .stateList<ScrollableState>(
          find.descendant(
            of: canvasGridFinder,
            matching: find.byType(Scrollable),
          ),
        )
        .firstWhere((state) => state.axisDirection == AxisDirection.right);
    expect(horizontalScroll.position.maxScrollExtent, greaterThan(0));
  });
}
