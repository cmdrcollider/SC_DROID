/// Reads the docked panel layouts used before the free-form canvas and
/// converts them into canvas widgets with one frame per panel.
library;

import 'dart:math' as math;

import 'package:xml/xml.dart';

import 'dashboard_layout.dart';
import 'dashboard_widget_sizing.dart';

enum DashboardSplitAxis { horizontal, vertical }

sealed class DashboardDockNode {
  const DashboardDockNode();

  Iterable<String> get panelIds;
}

class DashboardDockPanel extends DashboardDockNode {
  const DashboardDockPanel(this.panelId);

  final String panelId;

  @override
  Iterable<String> get panelIds => [panelId];
}

class DashboardDockSplit extends DashboardDockNode {
  const DashboardDockSplit({
    required this.axis,
    required this.first,
    required this.second,
    this.fraction,
  }) : assert(fraction == null || (fraction > 0 && fraction < 1));

  final DashboardSplitAxis axis;
  final DashboardDockNode first;
  final DashboardDockNode second;
  final double? fraction;

  @override
  Iterable<String> get panelIds => [...first.panelIds, ...second.panelIds];
}

DashboardDockNode readDashboardDockNode(XmlElement element) {
  if (element.name.local == 'panel-ref') {
    final id = element.getAttribute('id');
    if (id == null || element.childElements.isNotEmpty) {
      throw const FormatException('Invalid docked panel reference.');
    }
    return DashboardDockPanel(id);
  }
  if (element.name.local == 'split') {
    final axis = switch (element.getAttribute('axis')) {
      'horizontal' => DashboardSplitAxis.horizontal,
      'vertical' => DashboardSplitAxis.vertical,
      _ => throw const FormatException('Invalid docking split axis.'),
    };
    final children = element.childElements.toList();
    if (children.length != 2) {
      throw const FormatException('A docking split must have two children.');
    }
    final fractionText = element.getAttribute('fraction');
    final fraction = fractionText == null
        ? null
        : double.tryParse(fractionText);
    if (fractionText != null &&
        (fraction == null ||
            !fraction.isFinite ||
            fraction <= 0 ||
            fraction >= 1)) {
      throw const FormatException('Invalid docking split fraction.');
    }
    return DashboardDockSplit(
      axis: axis,
      first: readDashboardDockNode(children[0]),
      second: readDashboardDockNode(children[1]),
      fraction: fraction,
    );
  }
  throw FormatException('Unknown docking element: ${element.name}');
}

typedef _Cells = ({int columns, int rows});

const _emptyFrame = (columns: 8, rows: 4);

/// Layouts without docking were shown as columns of panels.
DashboardDockNode? _defaultRoot(List<DashboardPanel> panels, [int depth = 0]) {
  if (panels.isEmpty) return null;
  if (panels.length == 1) return DashboardDockPanel(panels.single.id);
  final middle = (panels.length / 2).ceil();
  return DashboardDockSplit(
    axis: depth.isEven
        ? DashboardSplitAxis.horizontal
        : DashboardSplitAxis.vertical,
    first: _defaultRoot(panels.sublist(0, middle), depth + 1)!,
    second: _defaultRoot(panels.sublist(middle), depth + 1)!,
  );
}

({double columns, double rows}) _requiredScale(
  DashboardPanel panel,
  Map<String, DashboardGridPlacement> placements,
) {
  var columns = 0.0;
  var rows = 0.0;
  for (final MapEntry(:key, :value) in placements.entries) {
    final sizing = dashboardWidgetSizing(panel.controlTypeFor(key));
    columns = math.max(
      columns,
      sizing.preferredColumns(DashboardGridArea.canvas) / value.columnSpan,
    );
    rows = math.max(
      rows,
      sizing.preferredRows(DashboardGridArea.canvas) / value.rowSpan,
    );
  }
  return (columns: columns, rows: rows);
}

int _occupiedRows(Map<String, DashboardGridPlacement> placements) =>
    placements.values.fold(0, (last, p) => math.max(last, p.row + p.rowSpan));

({DashboardPanel canvas, List<DashboardFrame> frames}) convertPanelLayout(
  List<DashboardPanel> panels,
  DashboardDockNode? dockRoot,
) {
  final byId = {for (final panel in panels) panel.id: panel};
  final placementsById = {
    for (final panel in panels) panel.id: panel.resolveControlPlacements(4),
  };
  final canvas = DashboardLayout.emptyCanvas();
  final frames = <DashboardFrame>[];
  final width = DashboardGridArea.canvas.columns;

  // Panels that cannot fit side by side are stacked instead.
  bool sideBySide(DashboardDockSplit split, _Cells first, _Cells second) =>
      split.axis == DashboardSplitAxis.horizontal &&
      first.columns + second.columns <= width;

  _Cells minimum(DashboardDockNode node) {
    switch (node) {
      case DashboardDockPanel(:final panelId):
        final placements = placementsById[panelId]!;
        if (placements.isEmpty) return _emptyFrame;
        final scale = _requiredScale(byId[panelId]!, placements);
        return (
          columns: (dashboardGridSize * scale.columns - 1e-9).ceil(),
          rows: (_occupiedRows(placements) * scale.rows - 1e-9).ceil(),
        );
      case final DashboardDockSplit split:
        final first = minimum(split.first);
        final second = minimum(split.second);
        return sideBySide(split, first, second)
            ? (
                columns: first.columns + second.columns,
                rows: math.max(first.rows, second.rows),
              )
            : (
                columns: math.max(first.columns, second.columns),
                rows: first.rows + second.rows,
              );
    }
  }

  void place(
    DashboardDockNode node,
    int column,
    int row,
    int columns,
    int rows,
  ) {
    switch (node) {
      case DashboardDockPanel(:final panelId):
        final panel = byId[panelId]!;
        frames.add(
          DashboardFrame(
            id: panel.id,
            title: panel.title,
            showTitle: panel.showTitle,
            bounds: DashboardGridPlacement(
              column: column,
              row: row,
              columnSpan: columns,
              rowSpan: rows,
            ),
          ),
        );
        final placements = placementsById[panelId]!;
        if (placements.isEmpty) return;
        final scaleX = columns / dashboardGridSize;
        // The frame content area already reserves space for the title.
        final scaleY = math.max(
          rows / dashboardGridSize,
          _requiredScale(panel, placements).rows,
        );
        for (final id in panel.controlIds) {
          final source = placements[id]!;
          final left = (source.column * scaleX).round();
          final right = ((source.column + source.columnSpan) * scaleX).round();
          final top = (source.row * scaleY).round();
          final bottom = ((source.row + source.rowSpan) * scaleY).round();
          final typeId = panel.controlTypeFor(id);
          canvas.addControlInstance(
            typeId,
            instanceId: canvas.controlIds.contains(id)
                ? canvas.nextInstanceId(typeId)
                : id,
            placement: DashboardGridPlacement(
              column: column + left,
              row: row + top,
              columnSpan: right - left,
              rowSpan: bottom - top,
            ),
          );
        }
      case final DashboardDockSplit split:
        final first = minimum(split.first);
        final second = minimum(split.second);
        final horizontal = sideBySide(split, first, second);
        final total = horizontal ? columns : rows;
        final firstMinimum = horizontal ? first.columns : first.rows;
        final secondMinimum = horizontal ? second.columns : second.rows;
        final fraction =
            (horizontal == (split.axis == DashboardSplitAxis.horizontal)
                ? split.fraction
                : null) ??
            firstMinimum / (firstMinimum + secondMinimum);
        final size = (total * fraction).round().clamp(
          firstMinimum,
          total - secondMinimum,
        );
        if (horizontal) {
          place(split.first, column, row, size, rows);
          place(split.second, column + size, row, columns - size, rows);
        } else {
          place(split.first, column, row, columns, size);
          place(split.second, column, row + size, columns, rows - size);
        }
    }
  }

  final root = dockRoot ?? _defaultRoot(panels);
  if (root != null) {
    final rows = math.max(dashboardCanvasRows, minimum(root).rows);
    if (rows > DashboardGridArea.canvas.rows) {
      throw const FormatException('This layout is too tall for the canvas.');
    }
    place(root, 0, 0, width, rows);
  }
  return (canvas: canvas, frames: frames);
}
