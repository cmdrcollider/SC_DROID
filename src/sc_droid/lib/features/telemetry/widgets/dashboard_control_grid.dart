import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../dashboard_layout.dart';
import '../dashboard_widget_sizing.dart';
import 'dashboard_control_catalog.dart';
import 'dashboard_control_metadata.dart';
import 'dashboard_frame_card.dart';
import 'dashboard_grid_background.dart';
import 'dashboard_responsive_grid.dart';

class DashboardFrameDrag {
  const DashboardFrameDrag(this.frame);

  final DashboardFrame frame;
}

/// Claims the pointer on contact so an enclosing scroll view cannot turn a
/// resize into a scroll.
class _ResizeHandle extends StatelessWidget {
  const _ResizeHandle({
    super.key,
    required this.onPanStart,
    required this.onPanUpdate,
    required this.onPanEnd,
    required this.onPanCancel,
    required this.child,
  });

  final GestureDragStartCallback onPanStart;
  final GestureDragUpdateCallback onPanUpdate;
  final GestureDragEndCallback onPanEnd;
  final GestureDragCancelCallback onPanCancel;
  final Widget child;

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    gestures: {
      _EagerPanGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<_EagerPanGestureRecognizer>(
            _EagerPanGestureRecognizer.new,
            (recognizer) => recognizer
              ..dragStartBehavior = DragStartBehavior.down
              ..onStart = onPanStart
              ..onUpdate = onPanUpdate
              ..onEnd = onPanEnd
              ..onCancel = onPanCancel,
          ),
    },
    child: child,
  );
}

class _EagerPanGestureRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class DashboardControlGrid extends StatefulWidget {
  const DashboardControlGrid({
    super.key,
    required this.panel,
    required this.editing,
    required this.controlBuilder,
    required this.onChanged,
    this.instanceBuilder,
    this.onRemoveInstance,
    this.area = DashboardGridArea.body,
    this.layout,
    this.responsiveLayout,
    this.frameBuilder,
    this.onLayoutChanged,
  });

  final DashboardPanel panel;
  final bool editing;
  final DashboardGridArea area;

  /// Supplies the frames of a canvas grid.
  final DashboardLayout? layout;

  /// Supplies responsive settings to the header without adding canvas frames.
  final DashboardLayout? responsiveLayout;
  final Widget Function(DashboardFrame frame, Widget? dragHandle)? frameBuilder;

  /// Applies a frame or category change to [layout].
  final void Function(VoidCallback change)? onLayoutChanged;

  final Widget Function(String controlId) controlBuilder;
  final Widget Function(String widgetTypeId, String instanceId)?
  instanceBuilder;
  final ValueChanged<String>? onRemoveInstance;
  final void Function(
    DashboardControlDrag? drag,
    Map<String, DashboardGridPlacement> placements,
  )
  onChanged;

  @override
  State<DashboardControlGrid> createState() => _DashboardControlGridState();
}

class _DashboardControlGridState extends State<DashboardControlGrid> {
  final _canvasKey = GlobalKey();
  final _horizontalScrollController = ScrollController();
  DashboardControlDrag? _incoming;
  DashboardFrameDrag? _incomingFrame;
  DashboardFrame? _resizingFrame;
  DashboardGridPlacement? _preview;
  String? _resizingId;
  DashboardGridPlacement? _resizeOrigin;
  Offset _resizeDelta = Offset.zero;

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    super.dispose();
  }

  bool _fits(
    String instanceId,
    String widgetTypeId,
    DashboardGridPlacement placement,
    Map<String, DashboardGridPlacement> placements,
  ) =>
      placement.fits(widgetTypeId, widget.area) &&
      !placements.entries.any(
        (entry) => entry.key != instanceId && placement.overlaps(entry.value),
      );

  void _blocked() => ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('That grid area is occupied. Choose an empty area.'),
    ),
  );

  void _clearPreview() => setState(() {
    _incoming = null;
    _incomingFrame = null;
    _resizingFrame = null;
    _preview = null;
    _resizingId = null;
    _resizeOrigin = null;
    _resizeDelta = Offset.zero;
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = (constraints.maxWidth / 156).floor().clamp(1, 4);
      final gridColumns = widget.area.columns;
      final isHeader = widget.area == DashboardGridArea.header;
      final isCanvas = widget.area == DashboardGridArea.canvas;
      final placements = widget.panel.resolveControlPlacements(
        columns,
        area: widget.area,
      );
      final frames = widget.layout?.frames ?? const <DashboardFrame>[];
      final occupiedRows =
          [
            ...placements.values,
            ...frames.map((frame) => frame.bounds),
          ].fold<int>(
            0,
            (last, placement) =>
                math.max(last, placement.row + placement.rowSpan),
          );
      final canvasRows = math.max(dashboardCanvasRows, occupiedRows);
      final gridRows = isCanvas
          ? math.min(widget.area.rows, canvasRows + (widget.editing ? 8 : 0))
          : isHeader &&
                !widget.editing &&
                placements.values.every((p) => p.row + p.rowSpan <= 1)
          ? 1
          : widget.area.rows;
      final minimumGridWidth = isCanvas
          ? gridColumns * dashboardCanvasCellSize
          : placements.isEmpty
          ? gridColumns *
                (isHeader ? 48.0 : 64.0) /
                (isHeader ? 2 : gridColumns ~/ columns)
          : placements.entries
                .map(
                  (entry) =>
                      gridColumns *
                      (isHeader
                          ? 48.0
                          : dashboardWidgetMinimumWidth(
                              widget.panel.controlTypeFor(entry.key),
                            )) /
                      math.max(2, entry.value.columnSpan),
                )
                .reduce(math.max);
      final minimumCellHeight = placements.isEmpty
          ? 18.0
          : placements.entries
                .map(
                  (entry) =>
                      dashboardWidgetMinimumHeight(
                        widget.panel.controlTypeFor(entry.key),
                      ) /
                      math.max(2, entry.value.rowSpan),
                )
                .reduce(math.max);
      final width = math.max(constraints.maxWidth, minimumGridWidth);
      final horizontalOverflow = width > constraints.maxWidth + 0.01;
      final responsiveLayout = widget.layout ?? widget.responsiveLayout;
      final responsive =
          (isCanvas || isHeader) &&
          !widget.editing &&
          responsiveLayout?.fillVertical == true &&
          constraints.hasBoundedWidth &&
          constraints.maxWidth > 2 &&
          horizontalOverflow;
      const scrollbarSpace = 12.0;
      final viewportHeight = constraints.hasBoundedHeight
          ? math.max(
              0.0,
              constraints.maxHeight -
                  (isCanvas && horizontalOverflow ? scrollbarSpace : 0),
            )
          : null;
      final viewportRows =
          widget.layout?.fillVertical == true && occupiedRows > 0
          ? occupiedRows
          : canvasRows;
      // Single-row widgets may intentionally be smaller than their contents.
      final canvasRowHeight = placements.entries.fold<double>(
        dashboardCanvasMinimumRowHeight,
        (minimum, entry) {
          final widgetHeight = dashboardFixedWidgetHeight(
            widget.panel.controlTypeFor(entry.key),
          );
          if (widgetHeight == null || entry.value.rowSpan == 1) return minimum;
          final frame = widget.layout?.frameForControl(entry.key);
          final frameOverhead = frame == null
              ? 0.0
              : (2 *
                            (widget.layout!.frameMargin +
                                widget.layout!.frameVerticalPadding +
                                1) +
                        (widget.editing || frame.showTitle ? 20 : 0)) /
                    frame.bounds.rowSpan;
          return math.max(
            minimum,
            widgetHeight / entry.value.rowSpan + frameOverhead,
          );
        },
      );
      final height = isCanvas
          ? gridRows *
                math.max<double>(
                  canvasRowHeight,
                  viewportHeight != null
                      ? viewportHeight / viewportRows
                      : dashboardCanvasCellSize,
                )
          : math.max(
              constraints.hasBoundedHeight ? constraints.maxHeight : 0.0,
              isHeader ? gridRows * 40.0 : gridRows * minimumCellHeight,
            );
      final cell = Size(width / gridColumns, height / gridRows);
      final canvasHeight = widget.editing || isHeader
          ? height
          : math.max(
              viewportHeight ?? (isCanvas ? 0.0 : 72.0),
              occupiedRows * cell.height,
            );

      Rect cellRect(DashboardGridPlacement p) => Rect.fromLTWH(
        p.column * cell.width,
        p.row * cell.height,
        p.columnSpan * cell.width,
        p.rowSpan * cell.height,
      );

      Rect frameContent(
        DashboardFrame frame, {
        DashboardGridPlacement? previewBounds,
      }) {
        final bounds = cellRect(previewBounds ?? frame.bounds);
        final geometry = DashboardFrameGeometry(
          size: bounds.size,
          margin: widget.layout!.frameMargin.toDouble(),
          horizontalPadding: widget.layout!.framePadding.toDouble(),
          verticalPadding: widget.layout!.frameVerticalPadding.toDouble(),
          showTitle: widget.editing || frame.showTitle,
        );
        return geometry.content.shift(bounds.topLeft);
      }

      Size frameCell(
        DashboardFrame frame, {
        DashboardGridPlacement? previewBounds,
      }) {
        final bounds = previewBounds ?? frame.bounds;
        final content = frameContent(frame, previewBounds: previewBounds);
        return Size(
          content.width / bounds.columnSpan,
          content.height / bounds.rowSpan,
        );
      }

      Rect rect(
        DashboardGridPlacement p,
        String? typeId, {
        DashboardFrame? frame,
      }) {
        final previewBounds = identical(frame, _resizingFrame)
            ? _preview
            : null;
        final unit = frame == null
            ? cell
            : frameCell(frame, previewBounds: previewBounds);
        final frameRect = frame == null
            ? null
            : frameContent(frame, previewBounds: previewBounds);
        final left = frame == null
            ? p.column * cell.width
            : frameRect!.left + (p.column - frame.bounds.column) * unit.width;
        final top = frame == null
            ? p.row * cell.height
            : frameRect!.top + (p.row - frame.bounds.row) * unit.height;
        final tileWidth = p.columnSpan * unit.width;
        final tileHeight = p.rowSpan * unit.height;
        final minimumWidth = typeId == null
            ? 0.0
            : isHeader
            ? 48.0
            : dashboardWidgetMinimumWidth(typeId);
        final horizontalInset = ((tileWidth - minimumWidth) / 2).clamp(
          0.0,
          3.0,
        );
        return Rect.fromLTWH(
          left + horizontalInset,
          top,
          tileWidth - 2 * horizontalInset,
          tileHeight,
        );
      }

      DashboardGridPlacement placementAt(
        DragTargetDetails<DashboardControlDrag> details,
      ) {
        final box = _canvasKey.currentContext!.findRenderObject()! as RenderBox;
        final offset = box.globalToLocal(details.offset);
        final widgetTypeId =
            details.data.widgetTypeId ?? details.data.controlId;
        final sameArea =
            (details.data.sourcePanelId == dashboardHeaderId) == isHeader;
        final sourceInstanceId =
            details.data.instanceId ??
            (details.data.sourcePanelId == null
                ? null
                : details.data.controlId);
        final original = sameArea
            ? details.data.placement ?? placements[sourceInstanceId]
            : null;
        final sizing = dashboardWidgetSizing(widgetTypeId);
        final columnSpan =
            (original?.columnSpan ??
                    (isCanvas
                        ? math.max(sizing.preferredColumns(widget.area), 6)
                        : isHeader
                        ? sizing.preferredColumns(widget.area)
                        : gridColumns ~/ columns))
                .clamp(1, gridColumns);
        final rowSpan =
            (original?.rowSpan ??
                    (isCanvas
                        ? math.max(sizing.preferredRows(widget.area), 3)
                        : sizing.preferredRows(widget.area)))
                .clamp(1, gridRows);
        for (final frame in frames.reversed) {
          if (columnSpan > frame.bounds.columnSpan ||
              rowSpan > frame.bounds.rowSpan ||
              !cellRect(frame.bounds).contains(offset)) {
            continue;
          }
          final content = frameContent(frame);
          final unit = frameCell(frame);
          return DashboardGridPlacement(
            column:
                frame.bounds.column +
                ((offset.dx - content.left) / unit.width).round().clamp(
                  0,
                  frame.bounds.columnSpan - columnSpan,
                ),
            row:
                frame.bounds.row +
                ((offset.dy - content.top) / unit.height).round().clamp(
                  0,
                  frame.bounds.rowSpan - rowSpan,
                ),
            columnSpan: columnSpan,
            rowSpan: rowSpan,
          );
        }
        return DashboardGridPlacement(
          column: (offset.dx / cell.width).round().clamp(
            0,
            gridColumns - columnSpan,
          ),
          row: (offset.dy / cell.height).round().clamp(0, gridRows - rowSpan),
          columnSpan: columnSpan,
          rowSpan: rowSpan,
        );
      }

      /// Places a block of the given size with its top left at the pointer.
      DashboardGridPlacement blockAt(Offset global, int columns, int rows) {
        final box = _canvasKey.currentContext!.findRenderObject()! as RenderBox;
        final offset = box.globalToLocal(global);
        return DashboardGridPlacement(
          column: (offset.dx / cell.width).round().clamp(
            0,
            gridColumns - columns,
          ),
          row: (offset.dy / cell.height).round().clamp(0, gridRows - rows),
          columnSpan: columns,
          rowSpan: rows,
        );
      }

      bool accepts(Object data) =>
          widget.editing &&
          (data is DashboardControlDrag ||
              (isCanvas &&
                  widget.layout != null &&
                  (data is DashboardFrameDrag ||
                      data is DashboardCategoryDrag)));

      void previewDrag(DragTargetDetails<Object> details) {
        if (!accepts(details.data)) return;
        setState(() {
          switch (details.data) {
            case final DashboardControlDrag drag:
              _incoming = drag;
              _preview = placementAt(
                DragTargetDetails(data: drag, offset: details.offset),
              );
            case final DashboardFrameDrag drag:
              _incomingFrame = drag;
              _preview = blockAt(
                details.offset,
                drag.frame.bounds.columnSpan,
                drag.frame.bounds.rowSpan,
              );
            case DashboardCategoryDrag():
              _preview = blockAt(details.offset, 18, 7);
          }
        });
      }

      // Other tiny widgets remain scrollable rather than becoming unreadable.
      const scrollableContentWidth = 200.0;
      Widget content(
        String typeId,
        String instanceId,
        DashboardGridPlacement placement,
      ) => LayoutBuilder(
        builder: (context, tileConstraints) {
          final compactHeight =
              (placement.columnSpan > 1 || typeId.startsWith('annunciator-'))
              ? dashboardCompactFitHeight(typeId)
              : null;
          final child =
              widget.instanceBuilder?.call(typeId, instanceId) ??
              widget.controlBuilder(typeId);
          if (compactHeight != null && !tileConstraints.biggest.isEmpty) {
            final scale = math.min(
              1.0,
              math.min(
                tileConstraints.maxWidth / dashboardWidgetMinimumWidth(typeId),
                tileConstraints.maxHeight / compactHeight,
              ),
            );
            return FittedBox(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: tileConstraints.maxWidth / scale,
                height: tileConstraints.maxHeight / scale,
                child: child,
              ),
            );
          }
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: widget.editing
                ? const NeverScrollableScrollPhysics()
                : null,
            child: SizedBox(
              width:
                  isHeader &&
                      dashboardWidgetSizing(typeId).headerColumns != null
                  ? math.max(tileConstraints.maxWidth, 24)
                  : (!responsive && placement.columnSpan == 1) ||
                        tileConstraints.maxWidth <
                            dashboardWidgetMinimumWidth(typeId)
                  ? math.max(tileConstraints.maxWidth, scrollableContentWidth)
                  : tileConstraints.maxWidth,
              child: SingleChildScrollView(
                // A clipped tile would otherwise swallow the drag that moves it.
                physics: widget.editing
                    ? const NeverScrollableScrollPhysics()
                    : null,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: tileConstraints.maxHeight,
                  ),
                  child: child,
                ),
              ),
            ),
          );
        },
      );

      Widget tile(
        String instanceId,
        String widgetTypeId,
        DashboardGridPlacement placement,
      ) {
        final child = content(widgetTypeId, instanceId, placement);
        final frame = widget.layout?.frameForControl(instanceId);
        final tileRect = rect(placement, widgetTypeId, frame: frame);
        final handleLimit = math.min(tileRect.width / 3, tileRect.height / 2);
        final resizeSize = math.min(isHeader ? 14.0 : 20.0, handleLimit);
        final removeSize = math.min(18.0, handleLimit);
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (!widget.editing)
                child
              else
                Draggable<DashboardControlDrag>(
                  data: DashboardControlDrag(
                    instanceId,
                    widget.panel.id,
                    placement,
                    instanceId,
                    widgetTypeId,
                  ),
                  dragAnchorStrategy: pointerDragAnchorStrategy,
                  feedback: Material(
                    elevation: 6,
                    child: SizedBox(
                      width: math.min(tileRect.width, 320),
                      height: math.min(tileRect.height, 220),
                      child: content(widgetTypeId, instanceId, placement),
                    ),
                  ),
                  childWhenDragging: Opacity(opacity: 0.35, child: child),
                  child: child,
                ),
              if (widget.editing)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Tooltip(
                    message:
                        'Resize control: ${metadataFor(widgetTypeId).name}',
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeUpLeftDownRight,
                      child: _ResizeHandle(
                        key: ValueKey(
                          'resize-control-${widget.panel.id}-$instanceId',
                        ),
                        onPanStart: (_) => setState(() {
                          _resizingId = instanceId;
                          _resizeOrigin = placement;
                          _resizeDelta = Offset.zero;
                          _preview = placement;
                        }),
                        onPanUpdate: (details) {
                          final origin = _resizeOrigin!;
                          _resizeDelta += details.delta;
                          final frame = widget.layout?.frameForControl(
                            instanceId,
                          );
                          final unit = frame == null ? cell : frameCell(frame);
                          final maxColumns = frame == null
                              ? gridColumns - origin.column
                              : frame.bounds.column +
                                    frame.bounds.columnSpan -
                                    origin.column;
                          final maxRows = frame == null
                              ? gridRows - origin.row
                              : frame.bounds.row +
                                    frame.bounds.rowSpan -
                                    origin.row;
                          setState(
                            () => _preview = DashboardGridPlacement(
                              column: origin.column,
                              row: origin.row,
                              columnSpan:
                                  (origin.columnSpan +
                                          (_resizeDelta.dx / unit.width)
                                              .round())
                                      .clamp(1, maxColumns),
                              rowSpan:
                                  (origin.rowSpan +
                                          (_resizeDelta.dy / unit.height)
                                              .round())
                                      .clamp(1, maxRows),
                            ),
                          );
                        },
                        onPanEnd: (_) {
                          final resized = _preview!;
                          if (_fits(
                            instanceId,
                            widgetTypeId,
                            resized,
                            placements,
                          )) {
                            widget.onChanged(null, {
                              ...placements,
                              instanceId: resized,
                            });
                          } else {
                            _blocked();
                          }
                          _clearPreview();
                        },
                        onPanCancel: _clearPreview,
                        child: SizedBox.square(
                          dimension: resizeSize,
                          child: Icon(
                            Icons.south_east,
                            size: resizeSize,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.editing && widget.onRemoveInstance != null)
                Positioned(
                  top: 0,
                  left: 0,
                  child: Tooltip(
                    message: isHeader
                        ? 'Remove header indicator: ${metadataFor(widgetTypeId).name}'
                        : 'Remove control: ${metadataFor(widgetTypeId).name}',
                    child: SizedBox(
                      width: removeSize,
                      height: removeSize,
                      child: InkWell(
                        key: ValueKey(
                          'remove-control-${widget.panel.id}-$instanceId',
                        ),
                        onTap: () => widget.onRemoveInstance!(instanceId),
                        child: Icon(
                          Icons.close,
                          size: math.min(14, removeSize),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      }

      if (responsive) {
        return DashboardResponsiveGrid(
          panel: widget.panel,
          layout: responsiveLayout!,
          area: widget.area,
          placements: placements,
          width: constraints.maxWidth,
          viewportHeight: constraints.hasBoundedHeight
              ? constraints.maxHeight
              : null,
          controlBuilder: (id, placement) =>
              content(widget.panel.controlTypeFor(id), id, placement),
          frameBuilder: widget.frameBuilder,
        );
      }

      String targetInstanceId(DashboardControlDrag drag, String widgetTypeId) {
        final sourceInstanceId = drag.instanceId ?? drag.controlId;
        if (drag.sourcePanelId == null ||
            (drag.sourcePanelId != widget.panel.id &&
                widget.panel.controlIds.contains(sourceInstanceId))) {
          return widget.panel.nextInstanceId(widgetTypeId);
        }
        return sourceInstanceId;
      }

      final preview = widget.editing ? _preview : null;
      final previewTypeId = _incoming?.widgetTypeId ?? _incoming?.controlId;
      final previewId =
          _resizingId ??
          (_incoming == null
              ? null
              : targetInstanceId(_incoming!, previewTypeId!));
      final frameDrag = _incomingFrame;
      final valid =
          preview == null ||
          (frameDrag != null
              ? widget.layout!.planFrameMove(
                      frameDrag.frame,
                      preview.column,
                      preview.row,
                    ) !=
                    null
              : previewId == null ||
                    _fits(
                      previewId,
                      previewTypeId ?? widget.panel.controlTypeFor(previewId),
                      preview,
                      placements,
                    ));

      Widget frameHandle(DashboardFrame frame) => Draggable<DashboardFrameDrag>(
        data: DashboardFrameDrag(frame),
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: Material(
          elevation: 8,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Text(frame.title),
          ),
        ),
        child: Tooltip(
          message: 'Move frame: ${frame.title}',
          child: const MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Icon(Icons.drag_indicator, size: 18),
          ),
        ),
      );

      Widget frameResizeHandle(DashboardFrame frame) => Positioned(
        // Left of the corner so a widget's own resize handle stays reachable.
        left: cellRect(frame.bounds).right - 44,
        top: cellRect(frame.bounds).bottom - 20,
        child: Tooltip(
          message: 'Resize frame: ${frame.title}',
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeUpLeftDownRight,
            child: _ResizeHandle(
              key: ValueKey('resize-frame-${frame.id}'),
              onPanStart: (_) => setState(() {
                _resizingFrame = frame;
                _resizeDelta = Offset.zero;
                _preview = frame.bounds;
              }),
              onPanUpdate: (details) {
                _resizeDelta += details.delta;
                final origin = frame.bounds;
                final maxColumns = gridColumns - origin.column;
                final maxRows = gridRows - origin.row;
                final minColumns = frame.controlPlacements.values.fold<int>(
                  math.min(4, maxColumns),
                  (minimum, p) => math.max(minimum, p.column + p.columnSpan),
                );
                final minRows = frame.controlPlacements.values.fold<int>(
                  math.min(2, maxRows),
                  (minimum, p) => math.max(minimum, p.row + p.rowSpan),
                );
                setState(
                  () => _preview = DashboardGridPlacement(
                    column: origin.column,
                    row: origin.row,
                    columnSpan:
                        (origin.columnSpan +
                                (_resizeDelta.dx / cell.width).round())
                            .clamp(minColumns, maxColumns),
                    rowSpan:
                        (origin.rowSpan +
                                (_resizeDelta.dy / cell.height).round())
                            .clamp(minRows, maxRows),
                  ),
                );
              },
              onPanEnd: (_) {
                final resized = _preview!;
                widget.onLayoutChanged!(
                  () => widget.layout!.resizeFrame(frame, resized),
                );
                _clearPreview();
              },
              onPanCancel: _clearPreview,
              child: Icon(
                Icons.open_in_full,
                size: 18,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
          ),
        ),
      );

      final canvas = SizedBox(
        key: _canvasKey,
        width: width,
        height: canvasHeight,
        child: DragTarget<Object>(
          onWillAcceptWithDetails: (details) {
            if (!accepts(details.data)) return false;
            previewDrag(details);
            return true;
          },
          onMove: previewDrag,
          onLeave: (_) => _clearPreview(),
          onAcceptWithDetails: (details) {
            switch (details.data) {
              case final DashboardControlDrag drag:
                final placement = placementAt(
                  DragTargetDetails(data: drag, offset: details.offset),
                );
                final widgetTypeId = drag.widgetTypeId ?? drag.controlId;
                final instanceId = targetInstanceId(drag, widgetTypeId);
                if (_fits(instanceId, widgetTypeId, placement, placements)) {
                  widget.onChanged(
                    DashboardControlDrag(
                      drag.controlId,
                      drag.sourcePanelId,
                      drag.placement,
                      instanceId,
                      widgetTypeId,
                    ),
                    {...placements, instanceId: placement},
                  );
                } else {
                  _blocked();
                }
              case DashboardFrameDrag(:final frame):
                final target = blockAt(
                  details.offset,
                  frame.bounds.columnSpan,
                  frame.bounds.rowSpan,
                );
                final layout = widget.layout!;
                if (layout.planFrameMove(frame, target.column, target.row) !=
                    null) {
                  widget.onLayoutChanged!(
                    () => layout.moveFrame(frame, target.column, target.row),
                  );
                } else {
                  _blocked();
                }
              case DashboardCategoryDrag(:final group):
                final target = blockAt(details.offset, 18, 7);
                widget.onLayoutChanged!(
                  () => widget.layout!.addFramedControls(
                    '$group-${DateTime.now().microsecondsSinceEpoch}',
                    dashboardControlGroupTitles[group] ?? group,
                    dashboardControlSpecs
                        .where((spec) => spec.group == group)
                        .map((spec) => spec.id)
                        .toList(),
                    column: target.column,
                    row: target.row,
                  ),
                );
            }
            _clearPreview();
          },
          builder: (context, _, _) => CustomPaint(
            key: ValueKey('control-grid-${widget.panel.id}'),
            painter: widget.editing
                ? DashboardGridBackground(
                    Theme.of(context).colorScheme.primary,
                    columns: gridColumns,
                    rows: gridRows,
                  )
                : null,
            child: Stack(
              children: [
                if (widget.editing && placements.isEmpty && frames.isEmpty)
                  const Center(child: Text('Drop controls on the grid')),
                for (final frame in frames)
                  Positioned.fromRect(
                    key: ValueKey('grid-frame-${frame.id}'),
                    rect: cellRect(
                      identical(_resizingFrame, frame) && preview != null
                          ? preview
                          : frame.bounds,
                    ),
                    child: Opacity(
                      opacity: widget.editing ? 0.8 : 1,
                      child: widget.frameBuilder!(
                        frame,
                        widget.editing ? frameHandle(frame) : null,
                      ),
                    ),
                  ),
                for (final entry in placements.entries)
                  Positioned.fromRect(
                    key: ValueKey(
                      'grid-control-${widget.panel.id}-${entry.key}',
                    ),
                    rect: rect(
                      _resizingId == entry.key && valid && preview != null
                          ? preview
                          : entry.value,
                      widget.panel.controlTypeFor(entry.key),
                      frame: widget.layout?.frameForControl(entry.key),
                    ),
                    child: tile(
                      entry.key,
                      widget.panel.controlTypeFor(entry.key),
                      entry.value,
                    ),
                  ),
                if (widget.editing)
                  for (final frame in frames) frameResizeHandle(frame),
                if (preview != null)
                  Positioned.fromRect(
                    rect: rect(
                      preview,
                      previewTypeId ??
                          (previewId == null
                              ? null
                              : widget.panel.controlTypeFor(previewId)),
                      frame: previewId == null
                          ? null
                          : _resizingId != null
                          ? widget.layout?.frameForControl(previewId)
                          : widget.layout?.frameAt(preview),
                    ),
                    child: IgnorePointer(
                      child: Container(
                        key: const ValueKey('control-grid-preview'),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color:
                              (valid
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context).colorScheme.error)
                                  .withValues(alpha: 0.2),
                          border: Border.all(
                            color: valid
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.error,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          valid
                              ? '${preview.columnSpan} x ${preview.rowSpan}'
                              : 'Occupied',
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      Widget scrollable = constraints.hasBoundedHeight
          ? SingleChildScrollView(child: canvas)
          : canvas;
      if (horizontalOverflow) {
        if (isCanvas) {
          final behavior = ScrollConfiguration.of(context);
          scrollable = ScrollConfiguration(
            behavior: behavior.copyWith(scrollbars: false),
            child: Scrollbar(
              key: ValueKey(
                'dashboard-horizontal-scrollbar-${widget.panel.id}',
              ),
              controller: _horizontalScrollController,
              thumbVisibility: true,
              trackVisibility: true,
              interactive: true,
              thickness: 8,
              child: SingleChildScrollView(
                controller: _horizontalScrollController,
                primary: false,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: width,
                  height: viewportHeight == null
                      ? canvasHeight + scrollbarSpace
                      : constraints.maxHeight,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: scrollbarSpace),
                    child: ScrollConfiguration(
                      behavior: behavior,
                      child: scrollable,
                    ),
                  ),
                ),
              ),
            ),
          );
        } else {
          scrollable = SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: width,
              height: constraints.hasBoundedHeight
                  ? constraints.maxHeight
                  : canvasHeight,
              child: scrollable,
            ),
          );
        }
      }
      return scrollable;
    },
  );
}
