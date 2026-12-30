import 'dart:io';
import 'dart:math' as math;

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xml/xml.dart';

import '../../core/settings/settings_service.dart';
import 'dashboard_layout_legacy.dart';
import 'dashboard_widget_sizing.dart';

const dashboardGridSize = 24;
const dashboardHeaderId = 'dashboard-header';
const dashboardCanvasId = 'dashboard-canvas';
const defaultDashboardFramePadding = 6;
const defaultDashboardFrameVerticalPadding = 4;
const defaultDashboardFrameMargin = 1;
const maxDashboardFrameSpacing = 32;

class DashboardGridPlacement {
  const DashboardGridPlacement({
    required this.column,
    required this.row,
    this.columnSpan = 12,
    this.rowSpan = 4,
  }) : assert(column >= 0 && row >= 0),
       assert(columnSpan > 0 && rowSpan > 0),
       assert(column + columnSpan <= 48),
       assert(row + rowSpan <= 240);

  final int column;
  final int row;
  final int columnSpan;
  final int rowSpan;

  bool fits(String controlId, DashboardGridArea area) {
    return column >= 0 &&
        row >= 0 &&
        columnSpan > 0 &&
        rowSpan > 0 &&
        column + columnSpan <= area.columns &&
        row + rowSpan <= area.rows;
  }

  bool overlaps(DashboardGridPlacement other) =>
      column < other.column + other.columnSpan &&
      column + columnSpan > other.column &&
      row < other.row + other.rowSpan &&
      row + rowSpan > other.row;

  bool contains(DashboardGridPlacement other) =>
      other.column >= column &&
      other.row >= row &&
      other.column + other.columnSpan <= column + columnSpan &&
      other.row + other.rowSpan <= row + rowSpan;
}

/// A canvas frame with widget placements relative to its top-left cell.
class DashboardFrame {
  DashboardFrame({
    required this.id,
    required this.title,
    required this.bounds,
    this.showTitle = true,
  });

  final String id;
  String title;
  bool showTitle;
  DashboardGridPlacement bounds;
  final Map<String, DashboardGridPlacement> _controlPlacements = {};

  Map<String, DashboardGridPlacement> get controlPlacements =>
      Map.unmodifiable(_controlPlacements);
}

/// A collection of widgets sharing one grid: the header or the canvas.
class DashboardPanel {
  DashboardPanel({
    required this.id,
    required this.title,
    this.showTitle = true,
    List<String>? controlIds,
    Map<String, DashboardGridPlacement>? controlPlacements,
    Map<String, String>? controlTypes,
  }) : controlIds = List<String>.from(controlIds ?? const []),
       controlPlacements = Map<String, DashboardGridPlacement>.from(
         controlPlacements ?? const {},
       ),
       controlTypes = Map<String, String>.from(controlTypes ?? const {});

  final String id;
  String title;
  bool showTitle;

  /// Instance IDs. Legacy layouts use the widget type ID as the instance ID.
  final List<String> controlIds;
  final Map<String, DashboardGridPlacement> controlPlacements;

  /// Widget type IDs keyed by instance ID; only non-legacy IDs need entries.
  final Map<String, String> controlTypes;

  String controlTypeFor(String instanceId) =>
      controlTypes[instanceId] ?? instanceId;

  String nextInstanceId(String widgetTypeId) {
    if (!controlIds.contains(widgetTypeId)) return widgetTypeId;
    for (var suffix = 2; ; suffix++) {
      final candidate = '$widgetTypeId#$suffix';
      if (!controlIds.contains(candidate)) return candidate;
    }
  }

  String addControlInstance(
    String widgetTypeId, {
    DashboardGridPlacement? placement,
    String? instanceId,
  }) {
    final id = instanceId ?? nextInstanceId(widgetTypeId);
    if (controlIds.contains(id)) {
      throw ArgumentError.value(id, 'instanceId', 'Already exists in panel.');
    }
    controlIds.add(id);
    if (id != widgetTypeId) controlTypes[id] = widgetTypeId;
    if (placement != null) controlPlacements[id] = placement;
    return id;
  }

  void removeControl(String instanceId) {
    controlIds.remove(instanceId);
    controlPlacements.remove(instanceId);
    controlTypes.remove(instanceId);
  }

  Map<String, DashboardGridPlacement> resolveControlPlacements(
    int columns, {
    DashboardGridArea area = DashboardGridArea.body,
  }) {
    if (controlPlacements.isNotEmpty) {
      if (controlPlacements.length != controlIds.length ||
          !controlPlacements.keys.toSet().containsAll(controlIds)) {
        throw StateError('Every control must have a grid placement.');
      }
      return Map.of(controlPlacements);
    }
    if (controlIds.isEmpty) return {};
    for (final compactness in [0, 1, 2]) {
      final result = <String, DashboardGridPlacement>{};
      for (final instanceId in controlIds) {
        final widgetTypeId = controlTypeFor(instanceId);
        final sizing = dashboardWidgetSizing(widgetTypeId);
        final minimum = sizing.preferredColumns(area);
        final preferred = area.columns ~/ columns.clamp(1, area.columns);
        final width = compactness == 2
            ? 1
            : compactness == 1 || minimum > preferred
            ? minimum
            : preferred;
        final height = compactness == 2 ? 1 : sizing.preferredRows(area);
        DashboardGridPlacement? found;
        for (var row = 0; row <= area.rows - height && found == null; row++) {
          for (var column = 0; column <= area.columns - width; column++) {
            final candidate = DashboardGridPlacement(
              column: column,
              row: row,
              columnSpan: width,
              rowSpan: height,
            );
            if (!result.values.any(candidate.overlaps)) {
              found = candidate;
              break;
            }
          }
        }
        if (found == null) break;
        result[instanceId] = found;
      }
      if (result.length == controlIds.length) return result;
    }
    throw StateError('The dashboard control grid is full.');
  }
}

class DashboardLayout {
  /// Arranges titled widget groups on the canvas, one frame per group.
  factory DashboardLayout(
    List<DashboardPanel> panels, {
    DashboardDockNode? dockRoot,
    DashboardPanel? header,
    int framePadding = defaultDashboardFramePadding,
    int frameVerticalPadding = defaultDashboardFrameVerticalPadding,
    int frameMargin = defaultDashboardFrameMargin,
    bool fillVertical = false,
  }) {
    final converted = convertPanelLayout(panels, dockRoot);
    return DashboardLayout.grid(
      header: header,
      canvas: converted.canvas,
      frames: converted.frames,
      framePadding: framePadding,
      frameVerticalPadding: frameVerticalPadding,
      frameMargin: frameMargin,
      fillVertical: fillVertical,
    );
  }

  DashboardLayout.grid({
    DashboardPanel? header,
    DashboardPanel? canvas,
    List<DashboardFrame>? frames,
    this.framePadding = defaultDashboardFramePadding,
    this.frameVerticalPadding = defaultDashboardFrameVerticalPadding,
    this.frameMargin = defaultDashboardFrameMargin,
    this.fillVertical = false,
    Map<String, String>? frameMembership,
  }) : header = header ?? _defaultHeader(),
       canvas = canvas ?? emptyCanvas(),
       frames = frames ?? [] {
    for (final entry in this.canvas.controlPlacements.entries) {
      final frame = frameMembership == null
          ? frameAt(entry.value)
          : _frameById(frameMembership[entry.key]);
      if (frame != null) _assignToFrame(entry.key, entry.value, frame);
    }
  }

  final DashboardPanel header;
  final DashboardPanel canvas;
  final List<DashboardFrame> frames;
  int framePadding;
  int frameVerticalPadding;
  int frameMargin;
  bool fillVertical;

  DashboardFrame? _frameById(String? id) {
    if (id == null) return null;
    for (final frame in frames) {
      if (frame.id == id) return frame;
    }
    return null;
  }

  DashboardFrame? frameAt(DashboardGridPlacement placement) {
    for (final frame in frames.reversed) {
      if (frame.bounds.contains(placement)) return frame;
    }
    return null;
  }

  DashboardFrame? frameForControl(String instanceId) {
    for (final frame in frames) {
      if (frame._controlPlacements.containsKey(instanceId)) return frame;
    }
    return null;
  }

  void _unassignControl(String instanceId) {
    for (final frame in frames) {
      frame._controlPlacements.remove(instanceId);
    }
  }

  void _assignToFrame(
    String instanceId,
    DashboardGridPlacement placement,
    DashboardFrame frame,
  ) {
    if (!frame.bounds.contains(placement)) {
      throw ArgumentError('The widget does not fit inside the frame.');
    }
    _unassignControl(instanceId);
    frame._controlPlacements[instanceId] = DashboardGridPlacement(
      column: placement.column - frame.bounds.column,
      row: placement.row - frame.bounds.row,
      columnSpan: placement.columnSpan,
      rowSpan: placement.rowSpan,
    );
  }

  void updateCanvasPlacements(
    Map<String, DashboardGridPlacement> placements, {
    String? draggedInstanceId,
  }) {
    for (final entry in placements.entries) {
      final frame = entry.key == draggedInstanceId
          ? frameAt(entry.value)
          : frameForControl(entry.key);
      if (frame != null && !frame.bounds.contains(entry.value)) {
        throw ArgumentError('The widget does not fit inside the frame.');
      }
    }
    for (final entry in placements.entries) {
      final frame = entry.key == draggedInstanceId
          ? frameAt(entry.value)
          : frameForControl(entry.key);
      if (frame == null) {
        _unassignControl(entry.key);
      } else {
        _assignToFrame(entry.key, entry.value, frame);
      }
    }
    canvas.controlPlacements
      ..clear()
      ..addAll(placements);
  }

  void removeCanvasControl(String instanceId) {
    _unassignControl(instanceId);
    canvas.removeControl(instanceId);
  }

  void removeFrame(DashboardFrame frame) {
    frame._controlPlacements.clear();
    frames.remove(frame);
  }

  bool frameContainsControls(DashboardFrame frame, DashboardGridPlacement p) =>
      frame._controlPlacements.values.every(
        (control) =>
            control.column + control.columnSpan <= p.columnSpan &&
            control.row + control.rowSpan <= p.rowSpan,
      );

  bool resizeFrame(DashboardFrame frame, DashboardGridPlacement bounds) {
    if (bounds.column != frame.bounds.column ||
        bounds.row != frame.bounds.row ||
        !bounds.fits('', DashboardGridArea.canvas) ||
        !frameContainsControls(frame, bounds)) {
      return false;
    }
    frame.bounds = bounds;
    return true;
  }

  static DashboardPanel emptyCanvas() =>
      DashboardPanel(id: dashboardCanvasId, title: 'Canvas');

  static DashboardPanel _defaultHeader() => DashboardPanel(
    id: dashboardHeaderId,
    title: 'Header',
    controlIds: [
      'game-state',
      'game-mode',
      'debug-fps',
      'debug-ping',
      'debug-frame-time',
      'actor-player-name',
      'actor-uec',
    ],
    controlPlacements: {
      'game-state': const DashboardGridPlacement(
        column: 0,
        row: 0,
        columnSpan: 4,
        rowSpan: 1,
      ),
      'game-mode': const DashboardGridPlacement(
        column: 4,
        row: 0,
        columnSpan: 6,
        rowSpan: 1,
      ),
      'debug-fps': const DashboardGridPlacement(
        column: 10,
        row: 0,
        columnSpan: 4,
        rowSpan: 1,
      ),
      'debug-ping': const DashboardGridPlacement(
        column: 14,
        row: 0,
        columnSpan: 4,
        rowSpan: 1,
      ),
      'debug-frame-time': const DashboardGridPlacement(
        column: 18,
        row: 0,
        columnSpan: 6,
        rowSpan: 1,
      ),
      'actor-player-name': const DashboardGridPlacement(
        column: 0,
        row: 1,
        columnSpan: 12,
        rowSpan: 1,
      ),
      'actor-uec': const DashboardGridPlacement(
        column: 12,
        row: 1,
        columnSpan: 12,
        rowSpan: 1,
      ),
    },
  );

  void moveControl(
    String controlId,
    String? sourcePanelId,
    DashboardPanel targetPanel,
    int targetIndex, {
    DashboardGridPlacement? placement,
  }) {
    DashboardPanel? sourcePanel;
    if (sourcePanelId != null) {
      for (final panel in [header, canvas]) {
        if (panel.id == sourcePanelId) {
          sourcePanel = panel;
          break;
        }
      }
    }
    final isPaletteDrop = sourcePanelId == null;
    final widgetTypeId = sourcePanel?.controlTypeFor(controlId) ?? controlId;
    final area = identical(targetPanel, header)
        ? DashboardGridArea.header
        : DashboardGridArea.canvas;
    if (placement != null && !placement.fits(widgetTypeId, area)) {
      throw ArgumentError('The widget does not fit the target grid.');
    }

    var adjustedIndex = targetIndex;
    if (sourcePanel != null) {
      final sourceIndex = sourcePanel.controlIds.indexOf(controlId);
      if (identical(sourcePanel, targetPanel) &&
          sourceIndex >= 0 &&
          sourceIndex < adjustedIndex) {
        adjustedIndex--;
      }
      if (identical(sourcePanel, canvas)) _unassignControl(controlId);
      sourcePanel.removeControl(controlId);
    }

    final targetHasIdentityConflict =
        sourcePanel != null &&
        !identical(sourcePanel, targetPanel) &&
        targetPanel.controlIds.contains(controlId);
    final targetInstanceId = isPaletteDrop || targetHasIdentityConflict
        ? targetPanel.nextInstanceId(widgetTypeId)
        : controlId;
    if (!isPaletteDrop && !targetHasIdentityConflict) {
      targetPanel.removeControl(targetInstanceId);
    }
    adjustedIndex = adjustedIndex.clamp(0, targetPanel.controlIds.length);
    targetPanel.controlIds.insert(adjustedIndex, targetInstanceId);
    if (targetInstanceId != widgetTypeId) {
      targetPanel.controlTypes[targetInstanceId] = widgetTypeId;
    }
    if (placement != null) {
      targetPanel.controlPlacements[targetInstanceId] = placement;
      if (identical(targetPanel, canvas)) {
        final frame = frameAt(placement);
        if (frame != null) {
          _assignToFrame(targetInstanceId, placement, frame);
        }
      }
    }
  }

  /// The first area free of widgets and frames, preferring [column] and [row].
  DashboardGridPlacement findFreeArea(
    int columnSpan,
    int rowSpan, {
    int column = 0,
    int row = 0,
  }) {
    final maxColumn = DashboardGridArea.canvas.columns - columnSpan;
    final occupied = [
      ...canvas.controlPlacements.values,
      ...frames.map((frame) => frame.bounds),
    ];
    for (
      var candidateRow = row;
      candidateRow <= DashboardGridArea.canvas.rows - rowSpan;
      candidateRow++
    ) {
      for (final candidateColumn in [
        column.clamp(0, maxColumn),
        for (var index = 0; index <= maxColumn; index++) index,
      ]) {
        final candidate = DashboardGridPlacement(
          column: candidateColumn,
          row: candidateRow,
          columnSpan: columnSpan,
          rowSpan: rowSpan,
        );
        if (!occupied.any(candidate.overlaps)) return candidate;
      }
    }
    throw StateError('The dashboard canvas is full.');
  }

  DashboardFrame addFrame(String id, String title) {
    final frame = DashboardFrame(
      id: id,
      title: title,
      bounds: findFreeArea(12, 8),
    );
    frames.add(frame);
    return frame;
  }

  /// Adds a frame filled with one widget of each of [widgetTypeIds].
  void addFramedControls(
    String id,
    String title,
    List<String> widgetTypeIds, {
    int column = 0,
    int row = 0,
  }) {
    const width = 18;
    var left = 0;
    var top = 1;
    var lineHeight = 0;
    final offsets = <({String type, DashboardGridPlacement placement})>[];
    for (final type in widgetTypeIds) {
      final sizing = dashboardWidgetSizing(type);
      final columns = math.max(
        6,
        sizing.preferredColumns(DashboardGridArea.canvas),
      );
      final rows = math.max(3, sizing.preferredRows(DashboardGridArea.canvas));
      if (left + columns > width) {
        left = 0;
        top += lineHeight;
        lineHeight = 0;
      }
      offsets.add((
        type: type,
        placement: DashboardGridPlacement(
          column: left,
          row: top,
          columnSpan: columns,
          rowSpan: rows,
        ),
      ));
      left += columns;
      lineHeight = math.max(lineHeight, rows);
    }
    final bounds = findFreeArea(
      width,
      top + lineHeight,
      column: column,
      row: row,
    );
    final frame = DashboardFrame(id: id, title: title, bounds: bounds);
    frames.add(frame);
    for (final (:type, :placement) in offsets) {
      final absolute = DashboardGridPlacement(
        column: bounds.column + placement.column,
        row: bounds.row + placement.row,
        columnSpan: placement.columnSpan,
        rowSpan: placement.rowSpan,
      );
      final instance = canvas.addControlInstance(type, placement: absolute);
      _assignToFrame(instance, absolute, frame);
    }
  }

  /// The positions after moving [frame] and its grouped widgets, or
  /// null when they would leave the canvas or cover other widgets.
  Map<String, DashboardGridPlacement>? planFrameMove(
    DashboardFrame frame,
    int column,
    int row,
  ) {
    final bounds = frame.bounds;
    if (column < 0 ||
        row < 0 ||
        column + bounds.columnSpan > DashboardGridArea.canvas.columns ||
        row + bounds.rowSpan > DashboardGridArea.canvas.rows) {
      return null;
    }
    final moved = <String, DashboardGridPlacement>{};
    final others = <DashboardGridPlacement>[];
    for (final MapEntry(:key, value: p) in canvas.controlPlacements.entries) {
      if (frame._controlPlacements.containsKey(key)) {
        moved[key] = DashboardGridPlacement(
          column: p.column + column - bounds.column,
          row: p.row + row - bounds.row,
          columnSpan: p.columnSpan,
          rowSpan: p.rowSpan,
        );
      } else {
        others.add(p);
      }
    }
    return moved.values.any((p) => others.any(p.overlaps)) ? null : moved;
  }

  bool moveFrame(DashboardFrame frame, int column, int row) {
    final moved = planFrameMove(frame, column, row);
    if (moved == null) return false;
    canvas.controlPlacements.addAll(moved);
    frame.bounds = DashboardGridPlacement(
      column: column,
      row: row,
      columnSpan: frame.bounds.columnSpan,
      rowSpan: frame.bounds.rowSpan,
    );
    return true;
  }

  String toXml() {
    final builder = XmlNodeBuilder();
    builder.processing('xml', 'version="1.0"');
    builder.element(
      'dashboard',
      attributes: {
        if (framePadding != defaultDashboardFramePadding)
          'framePadding': '$framePadding',
        if (frameVerticalPadding != defaultDashboardFrameVerticalPadding)
          'frameVerticalPadding': '$frameVerticalPadding',
        if (frameMargin != defaultDashboardFrameMargin)
          'frameMargin': '$frameMargin',
        if (fillVertical) 'fillVertical': 'true',
      },
      nest: () {
        builder.element(
          'header',
          attributes: {'columns': '${DashboardGridArea.header.columns}'},
          nest: () => _writeControls(builder, header),
        );
        builder.element(
          'canvas',
          attributes: {
            'columns': '${DashboardGridArea.canvas.columns}',
            'frameCoordinates': 'relative',
          },
          nest: () => _writeControls(builder, canvas, includeFrames: true),
        );
        for (final frame in frames) {
          builder.element(
            'frame',
            attributes: {
              'id': frame.id,
              'title': frame.title,
              if (!frame.showTitle) 'showTitle': 'false',
              ..._placementAttributes(frame.bounds),
            },
          );
        }
      },
    );
    return '${builder.buildDocument().toXmlString(pretty: true, indent: '  ')}\n';
  }

  /// Reads canvas layouts, converting layouts made of docked panels.
  static DashboardLayout fromXml(String source) {
    final root = XmlDocument.parse(source).rootElement;
    final framePadding = _readFrameSpacing(
      root,
      'framePadding',
      defaultDashboardFramePadding,
    );
    final frameMargin = _readFrameSpacing(
      root,
      'frameMargin',
      defaultDashboardFrameMargin,
    );
    final frameVerticalPadding = _readFrameSpacing(
      root,
      'frameVerticalPadding',
      defaultDashboardFrameVerticalPadding,
    );
    final fillVertical = switch (root.getAttribute('fillVertical')) {
      null || 'false' => false,
      'true' => true,
      _ => throw const FormatException('Invalid dashboard vertical fill.'),
    };
    final headers = root.findElements('header').toList();
    if (headers.length > 1) {
      throw const FormatException('Expected at most one header.');
    }
    final header = headers.isEmpty
        ? null
        : _readPanel(headers.single, DashboardGridArea.header);
    final canvases = root.findElements('canvas').toList();
    if (canvases.length > 1) {
      throw const FormatException('Expected at most one canvas.');
    }
    if (canvases.isEmpty) {
      return _fromPanelXml(
        root,
        header,
        framePadding,
        frameVerticalPadding,
        frameMargin,
        fillVertical,
      );
    }
    if (canvases.single.getAttribute('columns') !=
        '${DashboardGridArea.canvas.columns}') {
      throw const FormatException('Unsupported canvas column count.');
    }
    final frames = root.findElements('frame').map(_readFrame).toList();
    if (frames.map((frame) => frame.id).toSet().length != frames.length) {
      throw const FormatException('Frame IDs must be unique.');
    }
    final coordinates = canvases.single.getAttribute('frameCoordinates');
    if (coordinates != null && coordinates != 'relative') {
      throw const FormatException('Unsupported frame coordinates.');
    }
    final membership = coordinates == null ? null : <String, String>{};
    final canvas = _readPanel(
      canvases.single,
      DashboardGridArea.canvas,
      frames: frames,
      frameMembership: membership,
    );
    return DashboardLayout.grid(
      header: header,
      canvas: canvas,
      frames: frames,
      framePadding: framePadding,
      frameVerticalPadding: frameVerticalPadding,
      frameMargin: frameMargin,
      fillVertical: fillVertical,
      frameMembership: membership,
    );
  }

  static int _readFrameSpacing(XmlElement root, String name, int defaultValue) {
    final text = root.getAttribute(name);
    if (text == null) return defaultValue;
    final value = int.tryParse(text);
    if (value == null || value < 0 || value > maxDashboardFrameSpacing) {
      throw FormatException('Invalid dashboard $name.');
    }
    return value;
  }

  static DashboardLayout _fromPanelXml(
    XmlElement root,
    DashboardPanel? header,
    int framePadding,
    int frameVerticalPadding,
    int frameMargin,
    bool fillVertical,
  ) {
    final panels = [
      for (final element in root.findElements('panel'))
        _readPanel(element, DashboardGridArea.body),
    ];
    final dockingElements = root.findElements('docking').toList();
    if (dockingElements.length > 1) {
      throw const FormatException('Expected at most one docking layout.');
    }
    final docking = dockingElements.singleOrNull;
    final panelIds = panels.map((panel) => panel.id).toSet();
    if (panelIds.length != panels.length) {
      throw const FormatException('Panel IDs must be unique.');
    }
    DashboardDockNode? dockRoot;
    if (docking != null) {
      dockRoot = readDashboardDockNode(docking.childElements.single);
      final ids = dockRoot.panelIds.toList();
      if (ids.length != panels.length ||
          ids.toSet().length != ids.length ||
          !panelIds.containsAll(ids)) {
        throw const FormatException(
          'Docking must reference every panel exactly once.',
        );
      }
    }
    return DashboardLayout(
      panels,
      dockRoot: dockRoot,
      header: header,
      framePadding: framePadding,
      frameVerticalPadding: frameVerticalPadding,
      frameMargin: frameMargin,
      fillVertical: fillVertical,
    );
  }

  static DashboardFrame _readFrame(XmlElement element) {
    final id = element.getAttribute('id');
    final numbers = _placementNames
        .map((name) => int.tryParse(element.getAttribute(name) ?? ''))
        .toList();
    if (id == null ||
        numbers.any((value) => value == null) ||
        numbers[0]! < 0 ||
        numbers[1]! < 0 ||
        numbers[2]! < 1 ||
        numbers[3]! < 1 ||
        numbers[0]! + numbers[2]! > DashboardGridArea.canvas.columns ||
        numbers[1]! + numbers[3]! > DashboardGridArea.canvas.rows) {
      throw const FormatException('Invalid dashboard frame.');
    }
    return DashboardFrame(
      id: id,
      title: element.getAttribute('title') ?? 'Frame',
      showTitle: _readShowTitle(element),
      bounds: DashboardGridPlacement(
        column: numbers[0]!,
        row: numbers[1]!,
        columnSpan: numbers[2]!,
        rowSpan: numbers[3]!,
      ),
    );
  }

  static bool _readShowTitle(XmlElement element) =>
      switch (element.getAttribute('showTitle')) {
        null || 'true' => true,
        'false' => false,
        _ => throw const FormatException('Invalid panel title visibility.'),
      };

  static const _placementNames = ['column', 'row', 'columnSpan', 'rowSpan'];

  static Map<String, String> _placementAttributes(DashboardGridPlacement p) => {
    'column': '${p.column}',
    'row': '${p.row}',
    'columnSpan': '${p.columnSpan}',
    'rowSpan': '${p.rowSpan}',
  };

  void _writeControls(
    XmlNodeBuilder builder,
    DashboardPanel panel, {
    bool includeFrames = false,
  }) {
    for (final id in panel.controlIds) {
      final frame = includeFrames ? frameForControl(id) : null;
      final local = frame?._controlPlacements[id];
      final p = panel.controlPlacements[id];
      builder.element(
        'control',
        attributes: {
          'id': panel.controlTypeFor(id),
          if (panel.controlTypeFor(id) != id) 'instance': id,
          if (frame != null) 'frame': frame.id,
          if (local != null) 'frameColumn': '${local.column}',
          if (local != null) 'frameRow': '${local.row}',
          if (p != null) ..._placementAttributes(p),
        },
      );
    }
  }

  static DashboardPanel _readPanel(
    XmlElement panelElement,
    DashboardGridArea area, {
    List<DashboardFrame>? frames,
    Map<String, String>? frameMembership,
  }) {
    final headerColumns = area == DashboardGridArea.header
        ? panelElement.getAttribute('columns')
        : null;
    if (headerColumns != null &&
        headerColumns != '12' &&
        headerColumns != '${DashboardGridArea.header.columns}') {
      throw const FormatException('Unsupported header column count.');
    }
    final legacyHeader =
        area == DashboardGridArea.header &&
        (headerColumns == null || headerColumns == '12');
    final inputColumns = legacyHeader ? 12 : area.columns;
    final (id, title) = switch (area) {
      DashboardGridArea.header => (dashboardHeaderId, 'Header'),
      DashboardGridArea.canvas => (dashboardCanvasId, 'Canvas'),
      DashboardGridArea.body => (
        panelElement.getAttribute('id') ?? 'panel',
        panelElement.getAttribute('title') ?? 'Panel',
      ),
    };
    final showTitle = _readShowTitle(panelElement);
    final controlIds = <String>[];
    final controlTypes = <String, String>{};
    final placements = <String, DashboardGridPlacement>{};
    for (final element in panelElement.findElements('control')) {
      final controlId = element.getAttribute('id');
      final instanceId = element.getAttribute('instance') ?? controlId;
      final frameId = element.getAttribute('frame');
      DashboardFrame? frame;
      if (frameId != null) {
        if (frameMembership == null || frames == null) {
          throw const FormatException('Unexpected frame reference.');
        }
        for (final candidate in frames) {
          if (candidate.id == frameId) {
            frame = candidate;
            break;
          }
        }
        if (frame == null) {
          throw const FormatException('Unknown frame reference.');
        }
      }
      if (controlId != null && instanceId != null) {
        if (instanceId.isEmpty || controlIds.contains(instanceId)) {
          throw const FormatException('Control instance IDs must be unique.');
        }
        controlIds.add(instanceId);
        if (instanceId != controlId) controlTypes[instanceId] = controlId;
      }
      final values = _placementNames.map(element.getAttribute).toList();
      if (values.every((value) => value == null)) {
        if (frame != null) {
          throw const FormatException('Grouped widgets require a placement.');
        }
        continue;
      }
      final numbers = values.map((value) => int.tryParse(value ?? '')).toList();
      if (controlId == null ||
          instanceId == null ||
          numbers.any((value) => value == null) ||
          numbers[0]! < 0 ||
          numbers[1]! < 0 ||
          numbers[2]! < 1 ||
          numbers[3]! < 1 ||
          numbers[0]! + numbers[2]! > inputColumns ||
          numbers[1]! + numbers[3]! > area.rows) {
        throw const FormatException('Invalid control grid placement.');
      }
      if (frame != null) {
        final localColumn = int.tryParse(
          element.getAttribute('frameColumn') ?? '',
        );
        final localRow = int.tryParse(element.getAttribute('frameRow') ?? '');
        if (localColumn == null ||
            localRow == null ||
            localColumn < 0 ||
            localRow < 0 ||
            localColumn + numbers[2]! > frame.bounds.columnSpan ||
            localRow + numbers[3]! > frame.bounds.rowSpan ||
            numbers[0]! != frame.bounds.column + localColumn ||
            numbers[1]! != frame.bounds.row + localRow) {
          throw const FormatException('Invalid frame-relative placement.');
        }
      }
      final placement = DashboardGridPlacement(
        column: numbers[0]! * (legacyHeader ? 2 : 1),
        row: numbers[1]!,
        columnSpan: numbers[2]! * (legacyHeader ? 2 : 1),
        rowSpan: numbers[3]!,
      );
      if (placements.containsKey(instanceId) ||
          placements.values.any(placement.overlaps)) {
        throw const FormatException(
          'Control grid placements must not overlap.',
        );
      }
      placements[instanceId] = placement;
      if (frame != null) frameMembership![instanceId] = frame.id;
    }
    if ((placements.isNotEmpty || area == DashboardGridArea.canvas) &&
        placements.length != controlIds.length) {
      throw const FormatException('Every control must have a grid placement.');
    }
    return DashboardPanel(
      id: id,
      title: title,
      showTitle: showTitle,
      controlIds: controlIds,
      controlPlacements: placements,
      controlTypes: controlTypes,
    );
  }
}

enum DashboardLayoutSlot { designer, person, pilot }

class DashboardLayoutFile {
  DashboardLayoutFile([this.slot = DashboardLayoutSlot.designer]);
  static const String _androidLayoutKey = 'scdroid.dashboard_layout.xml';

  final DashboardLayoutSlot slot;

  File get file {
    final directory = SettingsService().file.parent;
    final name = slot == DashboardLayoutSlot.designer
        ? 'dashboard_layout.xml'
        : 'dashboard_${slot.name}_layout.xml';
    return File('${directory.path}${Platform.pathSeparator}$name');
  }

  Future<File> _resolvedFile() async {
    if (Platform.isAndroid && slot != DashboardLayoutSlot.designer) {
      final directory = await getApplicationSupportDirectory();
      return File(
        '${directory.path}${Platform.pathSeparator}dashboard_${slot.name}_layout.xml',
      );
    }
    return file;
  }

  static bool _isPanelLayout(String source) => source.contains('<panel ');

  Future<DashboardLayout?> load() async {
    if (Platform.isAndroid && slot == DashboardLayoutSlot.designer) {
      final prefs = await SharedPreferences.getInstance();
      final source = prefs.getString(_androidLayoutKey);
      if (source == null || source.isEmpty) return null;
      return DashboardLayout.fromXml(source);
    }
    final layoutFile = await _resolvedFile();
    if (!await layoutFile.exists()) return null;
    return DashboardLayout.fromXml(await layoutFile.readAsString());
  }

  Future<void> save(DashboardLayout layout) async {
    if (Platform.isAndroid && slot == DashboardLayoutSlot.designer) {
      final prefs = await SharedPreferences.getInstance();
      final previous = prefs.getString(_androidLayoutKey);
      const backupKey = '$_androidLayoutKey.bak';
      if (previous != null &&
          _isPanelLayout(previous) &&
          !prefs.containsKey(backupKey)) {
        await prefs.setString(backupKey, previous);
      }
      if (!await prefs.setString(_androidLayoutKey, layout.toXml())) {
        throw StateError('Dashboard layout was not saved');
      }
      return;
    }
    final layoutFile = await _resolvedFile();
    await layoutFile.parent.create(recursive: true);
    // Keep the original of a converted panel layout.
    final backup = File('${layoutFile.path}.bak');
    if (await layoutFile.exists() &&
        !await backup.exists() &&
        _isPanelLayout(await layoutFile.readAsString())) {
      await layoutFile.copy(backup.path);
    }
    if (slot == DashboardLayoutSlot.designer) {
      await layoutFile.writeAsString(layout.toXml());
      return;
    }
    final temporaryDirectory = await layoutFile.parent.createTemp(
      '.dashboard-layout-',
    );
    final temporaryFile = File(
      '${temporaryDirectory.path}${Platform.pathSeparator}layout.xml',
    );
    try {
      await temporaryFile.writeAsString(layout.toXml(), flush: true);
      await temporaryFile.rename(layoutFile.path);
    } finally {
      if (await temporaryFile.exists()) await temporaryFile.delete();
      await temporaryDirectory.delete();
    }
  }

  Future<void> delete() async {
    if (slot == DashboardLayoutSlot.designer) {
      throw StateError('Cannot delete the Designer layout');
    }
    final layoutFile = await _resolvedFile();
    if (await layoutFile.exists()) await layoutFile.delete();
  }
}
