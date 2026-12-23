import 'package:material_ui/material_ui.dart';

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
        final grid = ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var column = 0; column < columnCount; column++) ...[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (
                          var index = column;
                          index < panels.length;
                          index += columnCount
                        )
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: DragTarget<Object>(
                              onWillAcceptWithDetails: (details) =>
                                  editing &&
                                  (details.data is DashboardPanelDrag ||
                                      details.data is DashboardCategoryDrag),
                              onAcceptWithDetails: (details) {
                                final box =
                                    context.findRenderObject() as RenderBox?;
                                final targetIndex =
                                    box == null ||
                                        box.globalToLocal(details.offset).dx <
                                            box.size.width / 2
                                    ? index
                                    : index + 1;
                                if (details.data is DashboardCategoryDrag) {
                                  onAddCategory(
                                    (details.data as DashboardCategoryDrag)
                                        .group,
                                    targetIndex,
                                  );
                                  return;
                                }
                                if (box == null) {
                                  onMovePanel(
                                    (details.data as DashboardPanelDrag).panel,
                                    index,
                                  );
                                  return;
                                }
                                onMovePanel(
                                  (details.data as DashboardPanelDrag).panel,
                                  targetIndex,
                                );
                              },
                              builder: (context, candidateData, _) =>
                                  DecoratedBox(
                                    decoration: candidateData.isEmpty
                                        ? const BoxDecoration()
                                        : BoxDecoration(
                                            border: Border.all(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                              width: 2,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                    child: panelBuilder(panels[index], index),
                                  ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (column < columnCount - 1) const SizedBox(width: 8),
                ],
              ],
            ),
          ],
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
