import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid/core/settings/settings_service.dart';
import 'package:sc_droid/features/telemetry/dashboard_default_layout.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout_transfer.dart';
import 'package:sc_droid/features/telemetry/dashboard_widget_sizing.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_grid.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_frame_card.dart';
import 'package:xml/xml.dart';

const _legacyXml = '''
<dashboard>
  <panel id="left" title="Left">
    <control id="oxygen" column="0" row="0" columnSpan="24" rowSpan="12"/>
  </panel>
  <panel id="right" title="Right" showTitle="false">
    <control id="stamina" column="0" row="0" columnSpan="24" rowSpan="12"/>
  </panel>
  <docking>
    <split axis="horizontal" fraction="0.5">
      <panel-ref id="left"/>
      <panel-ref id="right"/>
    </split>
  </docking>
</dashboard>
''';

DashboardGridPlacement _at(int column, int row) =>
    DashboardGridPlacement(column: column, row: row, columnSpan: 8, rowSpan: 6);

DashboardLayout _framedLayout() => DashboardLayout.grid(
  canvas: DashboardLayout.emptyCanvas()
    ..addControlInstance('oxygen', placement: _at(0, 1))
    ..addControlInstance('stamina', placement: _at(24, 1)),
  frames: [
    DashboardFrame(
      id: 'vitals',
      title: 'Vitals',
      bounds: const DashboardGridPlacement(
        column: 0,
        row: 0,
        columnSpan: 10,
        rowSpan: 8,
      ),
    ),
  ],
);

List<int> _cells(DashboardGridPlacement p) => [
  p.column,
  p.row,
  p.columnSpan,
  p.rowSpan,
];

void main() {
  test('converted layouts keep widgets legal and inside their frames', () {
    for (final layout in [
      createDefaultPilotDashboardLayout(),
      DashboardLayout.fromXml(_legacyXml),
    ]) {
      final placements = layout.canvas.controlPlacements;
      expect(placements, hasLength(layout.canvas.controlIds.length));
      for (final MapEntry(:key, :value) in placements.entries) {
        expect(
          value.fits(
            layout.canvas.controlTypeFor(key),
            DashboardGridArea.canvas,
          ),
          isTrue,
          reason: key,
        );
        expect(
          placements.entries.where(
            (other) => other.key != key && other.value.overlaps(value),
          ),
          isEmpty,
          reason: key,
        );
        expect(
          layout.frames.where((frame) => frame.bounds.contains(value)),
          hasLength(1),
          reason: key,
        );
      }
    }
  });

  test('a converted layout survives the canvas format', () {
    final layout = DashboardLayout.fromXml(_legacyXml);
    final restored = DashboardLayout.fromXml(layout.toXml());

    expect(layout.frames.map((frame) => frame.bounds.column), [0, 24]);
    expect(layout.frames.map((frame) => frame.showTitle), [true, false]);
    expect(layout.frames.first.controlPlacements['oxygen']!.row, 0);
    expect(restored.toXml(), layout.toXml());
  });

  test('moving a frame carries its widgets and refuses to cover others', () {
    final layout = _framedLayout();
    final frame = layout.frames.single;

    expect(layout.moveFrame(frame, 20, 0), isFalse);
    expect(_cells(frame.bounds), [0, 0, 10, 8]);

    expect(layout.moveFrame(frame, 4, 10), isTrue);
    expect(_cells(frame.bounds), [4, 10, 10, 8]);
    expect(_cells(layout.canvas.controlPlacements['oxygen']!), [4, 11, 8, 6]);
    expect(_cells(layout.canvas.controlPlacements['stamina']!), [24, 1, 8, 6]);
  });

  test('legacy containment becomes persistent frame-relative membership', () {
    final layout = DashboardLayout.fromXml('''
<dashboard>
  <canvas columns="48">
    <control id="oxygen" column="5" row="7" columnSpan="3" rowSpan="2"/>
  </canvas>
  <frame id="outer" column="0" row="0" columnSpan="20" rowSpan="20"/>
  <frame id="inner" column="4" row="5" columnSpan="8" rowSpan="8"/>
</dashboard>''');
    final inner = layout.frames.last;
    expect(layout.frameForControl('oxygen'), same(inner));
    expect(_cells(inner.controlPlacements['oxygen']!), [1, 2, 3, 2]);

    final saved = layout.toXml();
    final canvas = XmlDocument.parse(saved).rootElement.getElement('canvas')!;
    final control = canvas.getElement('control')!;
    expect(canvas.getAttribute('frameCoordinates'), 'relative');
    expect(control.getAttribute('frame'), 'inner');
    expect(control.getAttribute('column'), '5');
    expect(control.getAttribute('row'), '7');
    expect(control.getAttribute('frameColumn'), '1');
    expect(control.getAttribute('frameRow'), '2');
    final legacyCompatible = XmlDocument.parse(saved);
    final legacyCanvas = legacyCompatible.rootElement.getElement('canvas')!;
    legacyCanvas.removeAttribute('frameCoordinates');
    for (final element in legacyCanvas.findElements('control')) {
      element.removeAttribute('frame');
      element.removeAttribute('frameColumn');
      element.removeAttribute('frameRow');
    }
    final legacyLayout = DashboardLayout.fromXml(
      legacyCompatible.toXmlString(),
    );
    expect(_cells(legacyLayout.canvas.controlPlacements['oxygen']!), [
      5,
      7,
      3,
      2,
    ]);
    final restored = parseImportedDashboardLayout(saved);
    final restoredFrame = restored.frames.last;
    expect(_cells(restored.canvas.controlPlacements['oxygen']!), [5, 7, 3, 2]);
    expect(restored.frameForControl('oxygen'), same(restoredFrame));
    expect(restored.moveFrame(restoredFrame, 10, 10), isTrue);
    expect(_cells(restored.canvas.controlPlacements['oxygen']!), [
      11,
      12,
      3,
      2,
    ]);
    expect(_cells(restoredFrame.controlPlacements['oxygen']!), [1, 2, 3, 2]);
    expect(
      restored.toXml(),
      parseImportedDashboardLayout(restored.toXml()).toXml(),
    );
  });

  test('dragging changes membership and shrinking keeps grouped widgets', () {
    final layout = _framedLayout();
    final frame = layout.frames.single;
    expect(layout.frameForControl('oxygen'), same(frame));
    final small = DashboardGridPlacement(
      column: frame.bounds.column,
      row: frame.bounds.row,
      columnSpan: 7,
      rowSpan: 6,
    );
    expect(layout.resizeFrame(frame, small), isFalse);
    expect(_cells(frame.bounds), [0, 0, 10, 8]);
    final movedOut = _at(12, 10);
    layout.updateCanvasPlacements({
      ...layout.canvas.controlPlacements,
      'oxygen': movedOut,
    }, draggedInstanceId: 'oxygen');
    expect(layout.frameForControl('oxygen'), isNull);
    expect(layout.resizeFrame(frame, small), isTrue);
    final movedIn = const DashboardGridPlacement(
      column: 1,
      row: 1,
      columnSpan: 3,
      rowSpan: 2,
    );
    layout.updateCanvasPlacements({
      ...layout.canvas.controlPlacements,
      'oxygen': movedIn,
    }, draggedInstanceId: 'oxygen');
    expect(_cells(frame.controlPlacements['oxygen']!), [1, 1, 3, 2]);
    layout.removeFrame(frame);
    expect(layout.frameForControl('oxygen'), isNull);
    expect(_cells(layout.canvas.controlPlacements['oxygen']!), [1, 1, 3, 2]);
  });

  test(
    'cross-grid moves and duplicate instances keep membership independent',
    () {
      final layout = DashboardLayout.grid(
        header: DashboardPanel(id: dashboardHeaderId, title: 'Header'),
        canvas: DashboardLayout.emptyCanvas()
          ..addControlInstance('oxygen', placement: _at(0, 1)),
        frames: [
          DashboardFrame(
            id: 'first',
            title: 'First',
            bounds: const DashboardGridPlacement(
              column: 0,
              row: 0,
              columnSpan: 10,
              rowSpan: 8,
            ),
          ),
          DashboardFrame(
            id: 'second',
            title: 'Second',
            bounds: const DashboardGridPlacement(
              column: 12,
              row: 0,
              columnSpan: 10,
              rowSpan: 8,
            ),
          ),
        ],
      );
      final first = layout.frames.first;
      final second = layout.frames.last;
      expect(layout.frameForControl('oxygen'), same(first));
      layout.moveControl(
        'oxygen',
        dashboardCanvasId,
        layout.canvas,
        0,
        placement: _at(12, 1),
      );
      expect(layout.frameForControl('oxygen'), same(second));
      expect(first.controlPlacements, isEmpty);
      layout.moveControl(
        'oxygen',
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
      expect(second.controlPlacements, isEmpty);
      layout.moveControl(
        'oxygen',
        null,
        layout.canvas,
        0,
        placement: _at(0, 1),
      );
      layout.moveControl(
        'oxygen',
        null,
        layout.canvas,
        1,
        placement: _at(12, 1),
      );
      expect(layout.frameForControl('oxygen'), same(first));
      expect(layout.frameForControl('oxygen#2'), same(second));
      layout.removeCanvasControl('oxygen#2');
      expect(second.controlPlacements, isEmpty);
      expect(layout.frameForControl('oxygen'), same(first));
      layout.moveControl(
        'oxygen',
        dashboardHeaderId,
        layout.canvas,
        1,
        placement: _at(12, 1),
      );
      expect(layout.header.controlIds, isEmpty);
      expect(layout.frameForControl('oxygen#2'), same(second));
      expect(layout.frameForControl('oxygen'), same(first));
    },
  );

  test('explicitly ungrouped widgets do not rejoin on reload', () {
    final layout = _framedLayout();
    layout.removeCanvasControl('stamina');
    final frame = layout.frames.single;
    final overlay = DashboardFrame(
      id: 'overlay',
      title: 'Overlay',
      bounds: frame.bounds,
    );
    layout.frames.add(overlay);
    layout.removeFrame(frame);
    expect(layout.frameForControl('oxygen'), isNull);
    final restored = parseImportedDashboardLayout(layout.toXml());
    expect(restored.frameForControl('oxygen'), isNull);
    expect(restored.moveFrame(restored.frames.single, 0, 10), isTrue);
    expect(_cells(restored.canvas.controlPlacements['oxygen']!), [0, 1, 8, 6]);
  });

  test('invalid frame references and relative placements are rejected', () {
    for (final control in [
      '<control id="oxygen" frame="missing" column="0" row="0" columnSpan="1" rowSpan="1"/>',
      '<control id="oxygen" frame="f" frameColumn="9" frameRow="0" column="9" row="0" columnSpan="2" rowSpan="1"/>',
      '<control id="oxygen" frame="f" frameColumn="1" frameRow="0" column="2" row="0" columnSpan="1" rowSpan="1"/>',
      '<control id="oxygen" frame="f"/>',
    ]) {
      expect(
        () => parseImportedDashboardLayout('''
<dashboard>
  <canvas columns="48" frameCoordinates="relative">$control</canvas>
  <frame id="f" column="0" row="0" columnSpan="10" rowSpan="8"/>
</dashboard>'''),
        throwsFormatException,
      );
    }
  });

  test('saving keeps a copy of the panel layout it replaces', () async {
    final directory = await Directory.systemTemp.createTemp('sc-droid-canvas-');
    final previous = SettingsService.debugSettingsFile;
    SettingsService.debugSettingsFile = File(
      '${directory.path}${Platform.pathSeparator}settings.ini',
    );
    addTearDown(() async {
      SettingsService.debugSettingsFile = previous;
      await directory.delete(recursive: true);
    });
    final file = DashboardLayoutFile();
    await file.file.writeAsString(_legacyXml);
    final layout = (await file.load())!;

    await file.save(layout);
    await file.save(layout);

    expect(await File('${file.file.path}.bak').readAsString(), _legacyXml);
    expect(await file.file.readAsString(), layout.toXml());
  });

  testWidgets('frames can be dragged and resized on the grid', (tester) async {
    tester.view.physicalSize = const Size(1152, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final layout = _framedLayout();
    final frame = layout.frames.single;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => DashboardControlGrid(
              panel: layout.canvas,
              layout: layout,
              editing: true,
              area: DashboardGridArea.canvas,
              controlBuilder: (id) => Text(id),
              frameBuilder: (frame, dragHandle) =>
                  Align(alignment: Alignment.topLeft, child: dragHandle),
              onChanged: (_, _) {},
              onLayoutChanged: setState,
            ),
          ),
        ),
      ),
    );
    final origin = tester.getTopLeft(find.byType(DashboardControlGrid));
    final handle = find.byTooltip('Move frame: Vitals');

    await tester.timedDragFrom(
      tester.getCenter(handle),
      origin + const Offset(12 * 24, 14 * 24) - tester.getCenter(handle),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();

    expect(_cells(frame.bounds), [12, 14, 10, 8]);
    expect(_cells(layout.canvas.controlPlacements['oxygen']!), [12, 15, 8, 6]);

    await tester.drag(
      find.byKey(const ValueKey('resize-frame-vitals')),
      const Offset(4 * 24, 2 * 24),
    );
    await tester.pumpAndSettle();

    expect(_cells(frame.bounds), [12, 14, 14, 10]);
    await tester.drag(
      find.byKey(const ValueKey('resize-frame-vitals')),
      const Offset(-1000, -1000),
    );
    await tester.pumpAndSettle();
    expect(_cells(frame.bounds), [12, 14, 8, 7]);
    expect(_cells(layout.canvas.controlPlacements['oxygen']!), [12, 15, 8, 6]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('frame spacing insets its entire relative grid', (tester) async {
    tester.view.physicalSize = const Size(1152, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const first = DashboardGridPlacement(
      column: 0,
      row: 0,
      columnSpan: 2,
      rowSpan: 2,
    );
    const last = DashboardGridPlacement(
      column: 8,
      row: 6,
      columnSpan: 2,
      rowSpan: 2,
    );
    final layout = DashboardLayout.grid(
      framePadding: 12,
      frameVerticalPadding: 8,
      frameMargin: 5,
      canvas: DashboardLayout.emptyCanvas()
        ..addControlInstance('health', placement: first)
        ..addControlInstance('oxygen', placement: last),
      frames: [
        DashboardFrame(
          id: 'frame',
          title: 'Frame',
          bounds: const DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 10,
            rowSpan: 8,
          ),
        ),
      ],
    );
    late StateSetter update;
    var editing = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return DashboardControlGrid(
                panel: layout.canvas,
                layout: layout,
                editing: editing,
                area: DashboardGridArea.canvas,
                controlBuilder: (id) => Text(id),
                frameBuilder: (frame, dragHandle) => DashboardFrameCard(
                  title: frame.title,
                  icon: Icons.dashboard,
                  showTitle: editing || frame.showTitle,
                  padding: layout.framePadding.toDouble(),
                  verticalPadding: layout.frameVerticalPadding.toDouble(),
                  margin: layout.frameMargin.toDouble(),
                  leading: dragHandle,
                ),
                onChanged: (drag, placements) => setState(() {
                  if (drag != null) {
                    layout.moveControl(
                      drag.controlId,
                      drag.sourcePanelId,
                      layout.canvas,
                      layout.canvas.controlIds.length,
                      placement: placements[drag.instanceId ?? drag.controlId],
                    );
                  }
                  layout.updateCanvasPlacements(
                    placements,
                    draggedInstanceId: drag?.instanceId ?? drag?.controlId,
                  );
                }),
                onLayoutChanged: setState,
              );
            },
          ),
        ),
      ),
    );
    Rect bounds(String id) => tester.getRect(
      find.byKey(ValueKey('grid-control-dashboard-canvas-$id')),
    );
    Rect frameBounds() =>
        tester.getRect(find.byKey(const ValueKey('grid-frame-frame')));
    final frame = frameBounds();
    expect(bounds('health').left, closeTo(frame.left + 18, 0.01));
    expect(bounds('health').top, closeTo(frame.top + 34, 0.01));
    expect(bounds('oxygen').right, closeTo(frame.right - 18, 0.01));
    expect(bounds('oxygen').bottom, closeTo(frame.bottom - 14, 0.01));

    update(() {
      editing = false;
      layout.frames.single.showTitle = false;
      layout.frameVerticalPadding = 3;
    });
    await tester.pump();
    expect(bounds('health').top, closeTo(frameBounds().top + 9, 0.01));
    expect(bounds('oxygen').bottom, closeTo(frameBounds().bottom - 9, 0.01));
    expect(_cells(layout.canvas.controlPlacements['health']!), [0, 0, 2, 2]);
    expect(_cells(layout.canvas.controlPlacements['oxygen']!), [8, 6, 2, 2]);

    update(() => editing = true);
    await tester.pump();
    final visibleFrame = frameBounds();
    final inner = Rect.fromLTRB(
      visibleFrame.left + 18,
      visibleFrame.top + 29,
      visibleFrame.right - 18,
      visibleFrame.bottom - 9,
    );
    final gesture = await tester.startGesture(bounds('health').center);
    await gesture.moveTo(
      inner.topLeft + Offset(inner.width * 4 / 10, inner.height * 2 / 8),
    );
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_cells(layout.canvas.controlPlacements['health']!), [4, 2, 2, 2]);
    expect(
      bounds('health').left,
      closeTo(inner.left + inner.width * 4 / 10, 0.01),
    );
    expect(
      bounds('health').top,
      closeTo(inner.top + inner.height * 2 / 8, 0.01),
    );
    await tester.drag(
      find.byKey(const ValueKey('resize-control-dashboard-canvas-health')),
      Offset(inner.width * 2 / 10, inner.height / 8),
    );
    await tester.pumpAndSettle();
    expect(_cells(layout.canvas.controlPlacements['health']!), [4, 2, 4, 3]);
    final resize = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('resize-frame-frame'))),
    );
    await resize.moveBy(const Offset(24, 24));
    await tester.pump();
    expect(frameBounds().width, greaterThan(visibleFrame.width));
    expect(bounds('oxygen').right, lessThanOrEqualTo(frameBounds().right - 18));
    expect(
      bounds('oxygen').bottom,
      lessThanOrEqualTo(frameBounds().bottom - 9),
    );
    await resize.up();
    await tester.pumpAndSettle();
    expect(_cells(layout.canvas.controlPlacements['health']!), [4, 2, 4, 3]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('large spacing keeps a one-cell frame usable', (tester) async {
    tester.view.physicalSize = const Size(1152, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final layout = DashboardLayout.grid(
      framePadding: 32,
      frameVerticalPadding: 32,
      frameMargin: 32,
      canvas: DashboardLayout.emptyCanvas()
        ..addControlInstance(
          'health',
          placement: const DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 1,
            rowSpan: 1,
          ),
        ),
      frames: [
        DashboardFrame(
          id: 'small',
          title: 'Small',
          bounds: const DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 1,
            rowSpan: 1,
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardControlGrid(
            panel: layout.canvas,
            layout: layout,
            editing: true,
            area: DashboardGridArea.canvas,
            controlBuilder: (id) => Text(id),
            frameBuilder: (frame, dragHandle) => DashboardFrameCard(
              title: frame.title,
              icon: Icons.dashboard,
              padding: layout.framePadding.toDouble(),
              verticalPadding: layout.frameVerticalPadding.toDouble(),
              margin: layout.frameMargin.toDouble(),
              leading: dragHandle,
            ),
            onChanged: (_, _) {},
            onLayoutChanged: (change) => change(),
          ),
        ),
      ),
    );
    final frame = tester.getRect(
      find.byKey(const ValueKey('grid-frame-small')),
    );
    final control = tester.getRect(
      find.byKey(const ValueKey('grid-control-dashboard-canvas-health')),
    );
    expect(control.width, greaterThanOrEqualTo(12));
    expect(control.height, greaterThanOrEqualTo(12));
    expect(control.left, greaterThan(frame.left));
    expect(control.top, greaterThan(frame.top));
    expect(control.right, lessThan(frame.right));
    expect(control.bottom, lessThan(frame.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'vertical fill stretches occupied rows and preserves placements',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 600);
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
          )
          ..addControlInstance(
            'quantum-eta',
            placement: const DashboardGridPlacement(
              column: 0,
              row: 12,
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
      late StateSetter update;
      var editing = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return DashboardControlGrid(
                  panel: layout.canvas,
                  layout: layout,
                  area: DashboardGridArea.canvas,
                  editing: editing,
                  frameBuilder: (_, _) => const ColoredBox(color: Colors.black),
                  controlBuilder: (id) => Text(id),
                  onChanged: (_, _) {},
                  onLayoutChanged: setState,
                );
              },
            ),
          ),
        ),
      );
      Rect frame(String id) =>
          tester.getRect(find.byKey(ValueKey('grid-frame-$id')));
      final viewport = tester.getRect(find.byType(DashboardControlGrid));
      final original = frame('first');
      expect(frame('last').bottom, closeTo(viewport.top + 300, 0.01));

      update(() => layout.fillVertical = true);
      await tester.pump();
      expect(frame('first').height, closeTo(original.height * 2, 0.01));
      expect(frame('last').top, closeTo(viewport.top + 450, 0.01));
      expect(frame('last').bottom, closeTo(viewport.bottom, 0.01));
      expect(_cells(layout.canvas.controlPlacements['quantum-eta']!), [
        0,
        12,
        4,
        1,
      ]);

      update(() => editing = true);
      await tester.pump();
      expect(frame('last').bottom, closeTo(viewport.bottom, 0.01));
      final vertical = tester
          .stateList<ScrollableState>(
            find.descendant(
              of: find.byType(DashboardControlGrid),
              matching: find.byType(Scrollable),
            ),
          )
          .firstWhere((state) => state.position.axis == Axis.vertical);
      expect(vertical.position.maxScrollExtent, greaterThan(0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('vertical fill handles tall and empty canvases', (tester) async {
    tester.view.physicalSize = const Size(1200, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final layout = DashboardLayout.grid(
      fillVertical: true,
      frames: [
        DashboardFrame(
          id: 'tall',
          title: 'Tall',
          bounds: const DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 8,
            rowSpan: 40,
          ),
        ),
      ],
    );
    Widget show(DashboardLayout value) => MaterialApp(
      home: Scaffold(
        body: DashboardControlGrid(
          panel: value.canvas,
          layout: value,
          area: DashboardGridArea.canvas,
          editing: false,
          frameBuilder: (_, _) => const ColoredBox(color: Colors.black),
          controlBuilder: (id) => Text(id),
          onChanged: (_, _) {},
        ),
      ),
    );
    await tester.pumpWidget(show(layout));
    final vertical = tester
        .stateList<ScrollableState>(
          find.descendant(
            of: find.byType(DashboardControlGrid),
            matching: find.byType(Scrollable),
          ),
        )
        .firstWhere((state) => state.position.axis == Axis.vertical);
    expect(vertical.position.maxScrollExtent, greaterThan(0));
    vertical.position.jumpTo(vertical.position.maxScrollExtent);
    await tester.pump();
    expect(
      tester.getRect(find.byKey(const ValueKey('grid-frame-tall'))).bottom,
      closeTo(tester.getRect(find.byType(DashboardControlGrid)).bottom, 0.01),
    );
    await tester.pumpWidget(show(DashboardLayout.grid(fillVertical: true)));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('vertical fill reflows frames and widgets on narrow screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    DashboardGridPlacement vital(int column) => DashboardGridPlacement(
      column: column,
      row: 0,
      columnSpan: 4,
      rowSpan: 2,
    );
    final layout = DashboardLayout.grid(
      fillVertical: true,
      framePadding: 8,
      frameVerticalPadding: 6,
      frameMargin: 3,
      canvas: DashboardLayout.emptyCanvas()
        ..addControlInstance('health', placement: vital(0))
        ..addControlInstance('oxygen', placement: vital(4))
        ..addControlInstance('thirst', placement: vital(8))
        ..addControlInstance('hunger', placement: vital(12))
        ..addControlInstance('location', placement: _at(16, 0))
        ..addControlInstance('quantum-eta', placement: _at(32, 8)),
      frames: [
        DashboardFrame(
          id: 'first',
          title: 'First',
          bounds: const DashboardGridPlacement(
            column: 0,
            row: 0,
            columnSpan: 16,
            rowSpan: 6,
          ),
        ),
        DashboardFrame(
          id: 'second',
          title: 'Second',
          bounds: const DashboardGridPlacement(
            column: 16,
            row: 0,
            columnSpan: 16,
            rowSpan: 6,
          ),
        ),
      ],
    );
    final original = layout.toXml();
    String? activated;
    Widget show(double width, {bool editing = false, double height = 300}) =>
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                height: height,
                child: DashboardControlGrid(
                  panel: layout.canvas,
                  layout: layout,
                  area: DashboardGridArea.canvas,
                  editing: editing,
                  frameBuilder: (_, _) => const ColoredBox(color: Colors.black),
                  controlBuilder: (id) => GestureDetector(
                    onTap: () => activated = id,
                    child: Text(id),
                  ),
                  onChanged: (_, _) {},
                  onLayoutChanged: (change) => change(),
                ),
              ),
            ),
          ),
        );
    Rect frame(String id) =>
        tester.getRect(find.byKey(ValueKey('grid-frame-$id')));
    Rect control(String id) => tester.getRect(
      find.byKey(ValueKey('grid-control-dashboard-canvas-$id')),
    );
    await tester.pumpWidget(show(320));
    await tester.pumpAndSettle();
    expect(
      find.byKey(
        const ValueKey('dashboard-horizontal-scrollbar-dashboard-canvas'),
      ),
      findsNothing,
    );
    final viewport = tester.getRect(find.byType(DashboardControlGrid));
    await tester.tap(find.text('health'));
    expect(activated, 'health');
    expect(frame('first').width, closeTo(320, 0.01));
    expect(frame('second').top, greaterThanOrEqualTo(frame('first').bottom));
    expect(control('hunger').top, greaterThan(control('health').top));
    for (final id in ['health', 'oxygen', 'thirst', 'hunger']) {
      final rect = control(id);
      expect(rect.left, greaterThan(frame('first').left));
      expect(rect.right, lessThan(frame('first').right));
      expect(rect.top, greaterThan(frame('first').top));
      expect(rect.bottom, lessThan(frame('first').bottom));
    }
    final vitalRects = [
      for (final id in ['health', 'oxygen', 'thirst', 'hunger']) control(id),
    ];
    for (var i = 0; i < vitalRects.length; i++) {
      for (var j = i + 1; j < vitalRects.length; j++) {
        expect(vitalRects[i].overlaps(vitalRects[j]), isFalse);
      }
    }
    expect(control('quantum-eta').right, lessThanOrEqualTo(viewport.right));
    final vertical = tester
        .stateList<ScrollableState>(
          find.descendant(
            of: find.byType(DashboardControlGrid),
            matching: find.byType(Scrollable),
          ),
        )
        .firstWhere((state) => state.position.axis == Axis.vertical);
    expect(vertical.position.maxScrollExtent, greaterThan(0));
    expect(layout.toXml(), original);

    final shortHeight = frame('first').height;
    await tester.pumpWidget(show(320, height: 900));
    await tester.pumpAndSettle();
    expect(frame('first').height, greaterThan(shortHeight));
    expect(
      control('quantum-eta').bottom,
      closeTo(tester.getRect(find.byType(DashboardControlGrid)).bottom, 0.01),
    );

    await tester.pumpWidget(show(900));
    await tester.pumpAndSettle();
    expect(frame('first').top, closeTo(frame('second').top, 0.01));
    expect(frame('first').right, closeTo(frame('second').left, 0.01));
    expect(layout.toXml(), original);

    await tester.pumpWidget(show(1200));
    await tester.pumpAndSettle();
    expect(frame('first').width, closeTo(400, 0.01));
    expect(frame('second').left, closeTo(frame('first').right, 0.01));

    await tester.pumpWidget(show(320, editing: true));
    await tester.pumpAndSettle();
    expect(
      find.byKey(
        const ValueKey('dashboard-horizontal-scrollbar-dashboard-canvas'),
      ),
      findsOneWidget,
    );
    expect(frame('first').width, closeTo(16 * 24, 0.01));
    expect(layout.toXml(), original);
    layout.fillVertical = false;
    await tester.pumpWidget(show(320));
    await tester.pumpAndSettle();
    expect(
      find.byKey(
        const ValueKey('dashboard-horizontal-scrollbar-dashboard-canvas'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow canvas exposes an interactive horizontal scrollbar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1300, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final layout = DashboardLayout.grid(
      canvas: DashboardLayout.emptyCanvas()
        ..addControlInstance(
          'location',
          placement: const DashboardGridPlacement(
            column: 44,
            row: 0,
            columnSpan: 4,
            rowSpan: 1,
          ),
        ),
    );
    Widget show(
      double width, {
      TargetPlatform platform = TargetPlatform.android,
    }) => MaterialApp(
      theme: ThemeData(platform: platform),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            height: 400,
            child: DashboardControlGrid(
              panel: layout.canvas,
              layout: layout,
              area: DashboardGridArea.canvas,
              editing: false,
              controlBuilder: (id) => Text(id),
              onChanged: (_, _) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(show(600));
    await tester.pumpAndSettle();
    final scrollbar = find.byKey(
      const ValueKey('dashboard-horizontal-scrollbar-dashboard-canvas'),
    );
    expect(scrollbar, findsOneWidget);
    final horizontal = tester
        .stateList<ScrollableState>(
          find.descendant(of: scrollbar, matching: find.byType(Scrollable)),
        )
        .firstWhere((state) => state.position.axis == Axis.horizontal);
    expect(horizontal.position.maxScrollExtent, greaterThan(0));
    final bounds = tester.getRect(scrollbar);
    await tester.dragFrom(
      bounds.bottomLeft + const Offset(50, -6),
      const Offset(400, 0),
    );
    await tester.pumpAndSettle();
    expect(horizontal.position.pixels, greaterThan(0));
    await tester.pumpWidget(show(1200));
    await tester.pumpAndSettle();
    expect(scrollbar, findsNothing);
    await tester.pumpWidget(show(600, platform: TargetPlatform.windows));
    await tester.pumpAndSettle();
    final desktopHorizontal = tester
        .stateList<ScrollableState>(
          find.descendant(of: scrollbar, matching: find.byType(Scrollable)),
        )
        .firstWhere((state) => state.position.axis == Axis.horizontal);
    desktopHorizontal.position.jumpTo(0);
    await tester.pump();
    await tester.dragFrom(
      tester.getRect(scrollbar).bottomLeft + const Offset(50, -6),
      const Offset(400, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(desktopHorizontal.position.pixels, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow canvas handles unbounded and tiny heights', (
    tester,
  ) async {
    final layout = DashboardLayout.grid(fillVertical: true);
    Widget grid() => DashboardControlGrid(
      panel: layout.canvas,
      layout: layout,
      area: DashboardGridArea.canvas,
      editing: false,
      controlBuilder: (id) => Text(id),
      onChanged: (_, _) {},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: 500, child: grid()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 500, height: 5, child: grid()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
