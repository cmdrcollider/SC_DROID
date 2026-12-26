import 'package:material_ui/material_ui.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../dashboard_layout.dart';
import 'dashboard_control_catalog.dart';

class DashboardPanelDrag {
  const DashboardPanelDrag(this.panel);

  final DashboardPanel panel;
}

class DashboardPanelGrid extends StatelessWidget {
  const DashboardPanelGrid({
    super.key,
    required this.panels,
    required this.editing,
    required this.panelBuilder,
    required this.onMovePanel,
    required this.onAddCategory,
  });

  final List<DashboardPanel> panels;
  final bool editing;
  final Widget Function(DashboardPanel panel, int index) panelBuilder;
  final void Function(DashboardPanel panel, int targetIndex) onMovePanel;
  final void Function(String group, int targetIndex) onAddCategory;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final capacity = constraints.maxWidth >= 1800
            ? 4
            : constraints.maxWidth >= 1320
            ? 3
            : constraints.maxWidth >= 720
            ? 2
            : 1;
        final columnCount = panels.isEmpty
            ? capacity
            : capacity < panels.length
            ? capacity
            : panels.length;
        final grid = MasonryGridView.builder(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          gridDelegate: SliverSimpleGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columnCount,
          ),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          itemCount: panels.length,
          itemBuilder: (context, index) => DragTarget<Object>(
            onWillAcceptWithDetails: (details) =>
                editing &&
                (details.data is DashboardPanelDrag ||
                    details.data is DashboardCategoryDrag),
            onAcceptWithDetails: (details) {
              final box = context.findRenderObject() as RenderBox?;
              final targetIndex =
                  box == null ||
                      box.globalToLocal(details.offset).dy < box.size.height / 2
                  ? index
                  : index + 1;
              if (details.data is DashboardCategoryDrag) {
                onAddCategory(
                  (details.data as DashboardCategoryDrag).group,
                  targetIndex,
                );
                return;
              }
              onMovePanel(
                (details.data as DashboardPanelDrag).panel,
                targetIndex,
              );
            },
            builder: (context, candidateData, _) => DecoratedBox(
              decoration: candidateData.isEmpty
                  ? const BoxDecoration()
                  : BoxDecoration(
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
              child: panelBuilder(panels[index], index),
            ),
          ),
        );
        return DragTarget<Object>(
          onWillAcceptWithDetails: (details) =>
              editing && details.data is DashboardCategoryDrag,
          onAcceptWithDetails: (details) {
            if (details.data is DashboardCategoryDrag) {
              onAddCategory(
                (details.data as DashboardCategoryDrag).group,
                panels.length,
              );
            }
          },
          builder: (context, candidateData, _) => DecoratedBox(
            decoration: candidateData.isEmpty
                ? const BoxDecoration()
                : BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).colorScheme.primary,
                      width: 2,
                    ),
                  ),
            child: grid,
          ),
        );
      },
    );
  }
}
