import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../dashboard_layout.dart';
import '../dashboard_widget_sizing.dart';
import 'dashboard_frame_card.dart';

class DashboardResponsiveGrid extends StatelessWidget {
  const DashboardResponsiveGrid({
    super.key,
    required this.panel,
    required this.layout,
    required this.area,
    required this.placements,
    required this.width,
    required this.viewportHeight,
    required this.controlBuilder,
    this.frameBuilder,
  });

  final DashboardPanel panel;
  final DashboardLayout layout;
  final DashboardGridArea area;
  final Map<String, DashboardGridPlacement> placements;
  final double width;
  final double? viewportHeight;
  final Widget Function(String id, DashboardGridPlacement placement)
  controlBuilder;
  final Widget Function(DashboardFrame frame, Widget? dragHandle)? frameBuilder;

  @override
  Widget build(BuildContext context) {
    final isHeader = area == DashboardGridArea.header;
    final frames = isHeader ? <DashboardFrame>[] : layout.frames;
    final items = <_FlowItem>[
      for (final frame in frames) _FlowItem.frame(frame),
      for (final entry in placements.entries)
        if (isHeader || layout.frameForControl(entry.key) == null)
          _FlowItem.control(entry.key, entry.value, panel, isHeader),
    ]..sort(_compareItems);
    final rows = _pack(items, width);
    final frameRows = <DashboardFrame, List<_FlowRow>>{};

    for (final row in rows) {
      for (final entry in row.entries) {
        final frame = entry.item.frame;
        if (frame == null) continue;
        final measuringHeight =
            2.0 * (layout.frameMargin + layout.frameVerticalPadding + 1) + 32;
        final geometry = _geometry(frame, Size(entry.width, measuringHeight));
        final children = [
          for (final control in frame.controlPlacements.entries)
            _FlowItem.control(control.key, control.value, panel, false),
        ]..sort(_compareItems);
        final childRows = _pack(children, geometry.content.width);
        frameRows[frame] = childRows;
        final contentHeight = childRows.fold<double>(
          0,
          (height, childRow) => height + childRow.height,
        );
        entry.height = math.max(
          frame.bounds.rowSpan * dashboardCanvasCellSize,
          measuringHeight - geometry.content.height + contentHeight,
        );
      }
      row.updateHeight();
    }

    final naturalHeight = rows.fold<double>(0, (sum, row) => sum + row.height);
    final scale = viewportHeight == null || naturalHeight == 0
        ? 1.0
        : math.max(1.0, viewportHeight! / naturalHeight);
    final height = math.max(viewportHeight ?? 0, naturalHeight * scale);
    final children = <Widget>[];
    var top = 0.0;
    for (final row in rows) {
      final rowHeight = row.height * scale;
      for (final entry in row.entries) {
        final frame = entry.item.frame;
        if (frame == null) {
          children.add(
            _control(
              entry.item,
              Rect.fromLTWH(entry.left, top, entry.width, entry.height * scale),
            ),
          );
          continue;
        }
        final frameRect = Rect.fromLTWH(
          entry.left,
          top,
          entry.width,
          rowHeight,
        );
        children.add(
          Positioned.fromRect(
            key: ValueKey('grid-frame-${frame.id}'),
            rect: frameRect,
            child: frameBuilder!(frame, null),
          ),
        );
        final geometry = _geometry(frame, frameRect.size);
        final childRows = frameRows[frame]!;
        final naturalContentHeight = childRows.fold<double>(
          0,
          (sum, childRow) => sum + childRow.height,
        );
        final childScale = naturalContentHeight == 0
            ? 1.0
            : geometry.content.height / naturalContentHeight;
        var childTop = frameRect.top + geometry.content.top;
        for (final childRow in childRows) {
          for (final child in childRow.entries) {
            children.add(
              _control(
                child.item,
                Rect.fromLTWH(
                  frameRect.left + geometry.content.left + child.left,
                  childTop,
                  child.width,
                  child.height * childScale,
                ),
              ),
            );
          }
          childTop += childRow.height * childScale;
        }
      }
      top += rowHeight;
    }
    final canvas = SizedBox(
      key: ValueKey('control-grid-${panel.id}'),
      width: width,
      height: height,
      child: Stack(children: children),
    );
    return viewportHeight == null
        ? canvas
        : SingleChildScrollView(child: canvas);
  }

  DashboardFrameGeometry _geometry(DashboardFrame frame, Size size) =>
      DashboardFrameGeometry(
        size: size,
        margin: layout.frameMargin.toDouble(),
        horizontalPadding: layout.framePadding.toDouble(),
        verticalPadding: layout.frameVerticalPadding.toDouble(),
        showTitle: frame.showTitle,
      );

  Widget _control(_FlowItem item, Rect rect) => Positioned.fromRect(
    key: ValueKey('grid-control-${panel.id}-${item.id}'),
    rect: rect,
    child: ClipRect(child: controlBuilder(item.id!, item.placement)),
  );
}

class _FlowItem {
  _FlowItem.frame(DashboardFrame value)
    : frame = value,
      id = null,
      placement = value.bounds,
      preferredWidth = math.max(
        240,
        value.bounds.columnSpan * dashboardCanvasCellSize,
      ),
      height = 0;

  _FlowItem.control(
    String value,
    this.placement,
    DashboardPanel panel,
    bool header,
  ) : frame = null,
      id = value,
      preferredWidth = math.max(
        dashboardWidgetMinimumWidth(panel.controlTypeFor(value)),
        placement.columnSpan * dashboardCanvasCellSize,
      ),
      height =
          header &&
              dashboardWidgetSizing(panel.controlTypeFor(value))
                      .headerColumns !=
                  null
          ? 40.0 * placement.rowSpan
          : math.max(
              dashboardWidgetMinimumHeight(panel.controlTypeFor(value)),
              placement.rowSpan * dashboardCanvasCellSize,
            );

  final DashboardFrame? frame;
  final String? id;
  final DashboardGridPlacement placement;
  final double preferredWidth;
  final double height;
}

int _compareItems(_FlowItem a, _FlowItem b) {
  final row = a.placement.row.compareTo(b.placement.row);
  if (row != 0) return row;
  final column = a.placement.column.compareTo(b.placement.column);
  if (column != 0) return column;
  return (a.id ?? a.frame!.id).compareTo(b.id ?? b.frame!.id);
}

class _FlowEntry {
  _FlowEntry(this.item, this.width) : height = item.height;

  final _FlowItem item;
  double left = 0;
  double width;
  double height;
}

class _FlowRow {
  final entries = <_FlowEntry>[];
  double width = 0;
  double height = 0;

  void updateHeight() {
    height = entries.fold<double>(
      0,
      (maximum, entry) => math.max(maximum, entry.height),
    );
  }
}

List<_FlowRow> _pack(List<_FlowItem> items, double width) {
  final rows = <_FlowRow>[];
  for (final item in items) {
    final itemWidth = math.min(width, item.preferredWidth);
    if (rows.isEmpty ||
        (rows.last.entries.isNotEmpty &&
            rows.last.width + itemWidth > width + 0.01)) {
      rows.add(_FlowRow());
    }
    final row = rows.last;
    row.entries.add(_FlowEntry(item, itemWidth));
    row.width += itemWidth;
  }
  for (final row in rows) {
    var left = 0.0;
    for (final entry in row.entries) {
      entry.left = left;
      entry.width = row.width == 0 ? 0 : entry.width * width / row.width;
      left += entry.width;
    }
    row.updateHeight();
  }
  return rows;
}
