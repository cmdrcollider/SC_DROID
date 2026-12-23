import 'package:material_ui/material_ui.dart';

import 'dashboard_control_catalog.dart';
import 'dashboard_control_metadata.dart';

class DashboardControlSidebar extends StatefulWidget {
  const DashboardControlSidebar({
    super.key,
    required this.expanded,
    required this.editing,
    required this.onExpandedChanged,
    required this.onEditingChanged,
    required this.onCreatePanel,
    required this.onSaveLayout,
  });

  final bool expanded;
  final bool editing;
  final ValueChanged<bool> onExpandedChanged;
  final ValueChanged<bool> onEditingChanged;
  final VoidCallback onCreatePanel;
  final VoidCallback onSaveLayout;

  @override
  State<DashboardControlSidebar> createState() =>
      _DashboardControlSidebarState();
}

class _DashboardControlSidebarState extends State<DashboardControlSidebar> {
  final Set<String> _expandedGroups = <String>{};

  Map<String, List<DashboardControlSpec>> get _grouped {
    final grouped = <String, List<DashboardControlSpec>>{};
    for (final spec in dashboardControlSpecs) {
      grouped.putIfAbsent(spec.group, () => []).add(spec);
    }
    return grouped;
  }

  @override
  void initState() {
    super.initState();
    _expandedGroups.addAll(_grouped.keys);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.expanded) {
      return Column(
        children: [
          IconButton(
            tooltip: 'Expand controls',
            onPressed: () => widget.onExpandedChanged(true),
            icon: const Icon(Icons.chevron_left),
          ),
          IconButton(
            tooltip: widget.editing ? 'Finish editing' : 'Edit dashboard',
            onPressed: () => widget.onEditingChanged(!widget.editing),
            icon: Icon(widget.editing ? Icons.done : Icons.edit),
          ),
        ],
      );
    }

    final grouped = _grouped;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Collapse controls',
                onPressed: () => widget.onExpandedChanged(false),
                icon: const Icon(Icons.chevron_right),
              ),
              const Expanded(
                child: Text(
                  'Dashboard Controls',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: widget.editing ? 'Finish editing' : 'Edit dashboard',
                onPressed: () => widget.onEditingChanged(!widget.editing),
                icon: Icon(widget.editing ? Icons.done : Icons.edit),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: widget.editing ? widget.onCreatePanel : null,
                  icon: const Icon(Icons.add),
                  label: const Text('Panel'),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Save layout',
                onPressed: widget.onSaveLayout,
                icon: const Icon(Icons.save),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _expandedGroups
                      ..clear()
                      ..addAll(grouped.keys);
                  }),
                  icon: const Icon(Icons.unfold_more, size: 16),
                  label: const Text('Expand all'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _expandedGroups.clear()),
                  icon: const Icon(Icons.unfold_less, size: 16),
                  label: const Text('Contract all'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 8),
            children: [
              for (final entry in grouped.entries)
                Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Draggable<DashboardCategoryDrag>(
                        data: DashboardCategoryDrag(entry.key),
                        feedback: Material(
                          elevation: 6,
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 220,
                            child: _categoryItem(entry),
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.35,
                          child: _categoryItem(entry),
                        ),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              if (_expandedGroups.contains(entry.key)) {
                                _expandedGroups.remove(entry.key);
                              } else {
                                _expandedGroups.add(entry.key);
                              }
                            });
                          },
                          child: _categoryItem(entry),
                        ),
                      ),
                      if (_expandedGroups.contains(entry.key))
                        for (final spec in entry.value)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            child: Draggable<DashboardControlDrag>(
                              data: DashboardControlDrag(spec.id),
                              feedback: Material(
                                elevation: 6,
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  width: 220,
                                  child: _paletteItem(spec),
                                ),
                              ),
                              childWhenDragging: Opacity(
                                opacity: 0.35,
                                child: _paletteItem(spec),
                              ),
                              child: _paletteItem(spec),
                            ),
                          ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _paletteItem(DashboardControlSpec spec) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        dense: true,
        leading: Icon(spec.icon, size: 18),
        title: Text(metadataFor(spec.id).name),
        trailing: const Icon(Icons.drag_indicator, size: 18),
      ),
    );
  }

  Widget _categoryItem(MapEntry<String, List<DashboardControlSpec>> entry) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.category, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  dashboardControlGroupTitles[entry.key] ?? entry.key,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  dashboardControlGroups[entry.key] ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Icon(
            _expandedGroups.contains(entry.key)
                ? Icons.expand_less
                : Icons.expand_more,
          ),
          const SizedBox(width: 4),
          const Icon(Icons.drag_indicator, size: 18),
        ],
      ),
    );
  }
}
