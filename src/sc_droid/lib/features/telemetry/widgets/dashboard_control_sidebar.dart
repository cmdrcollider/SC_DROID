import 'package:material_ui/material_ui.dart';

import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../dashboard_emotes.dart';
import '../dashboard_widget_sizing.dart';
import 'dashboard_control_catalog.dart';
import 'dashboard_control_metadata.dart';

enum DashboardAssignment { person, pilot, restorePerson, restorePilot }

class DashboardControlSidebar extends StatefulWidget {
  const DashboardControlSidebar({
    super.key,
    required this.expanded,
    required this.editing,
    required this.onExpandedChanged,
    required this.onEditingChanged,
    required this.onCreateFrame,
    required this.onSaveLayout,
    this.onReloadLayout,
    this.onImportLayout,
    this.onExportLayout,
    this.onRefreshActions,
    this.onResetLayout,
    this.onAssignLayout,
    this.onOpenSettings,
    this.actions = const [],
    this.loadingActions = false,
    this.actionError,
    this.layoutBusy = false,
    this.assignmentBusy = false,
  });

  final bool expanded;
  final bool editing;
  final ValueChanged<bool> onExpandedChanged;
  final ValueChanged<bool> onEditingChanged;
  final VoidCallback onCreateFrame;
  final VoidCallback onSaveLayout;
  final VoidCallback? onReloadLayout;
  final VoidCallback? onImportLayout;
  final VoidCallback? onExportLayout;
  final VoidCallback? onRefreshActions;
  final VoidCallback? onResetLayout;
  final ValueChanged<DashboardAssignment>? onAssignLayout;
  final VoidCallback? onOpenSettings;
  final List<TriggerableAction> actions;
  final bool loadingActions;
  final String? actionError;
  final bool layoutBusy;
  final bool assignmentBusy;

  @override
  State<DashboardControlSidebar> createState() =>
      _DashboardControlSidebarState();
}

class _DashboardControlSidebarState extends State<DashboardControlSidebar> {
  final Set<String> _expandedGroups = <String>{};
  final Set<String> _searchCollapsedGroups = <String>{};
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _searchChanged() {
    _searchCollapsedGroups.clear();
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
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
          if (widget.onOpenSettings != null)
            IconButton(
              tooltip: 'Dashboard settings',
              onPressed: widget.onOpenSettings,
              icon: const Icon(Icons.settings),
            ),
        ],
      );
    }

    final terms = _searchController.text
        .trim()
        .toLowerCase()
        .replaceAll(RegExp('[-_]'), ' ')
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList();
    final searching = terms.isNotEmpty;
    bool matches(DashboardControlSpec spec, {bool header = false}) {
      final searchable = [
        metadataFor(spec.id).name,
        spec.label,
        spec.id,
        spec.group,
        dashboardControlGroupTitles[spec.group] ?? '',
        if (header) 'Header indicators',
      ].join(' ').toLowerCase().replaceAll(RegExp('[-_]'), ' ');
      return terms.every(searchable.contains);
    }

    final grouped = dashboardControlGroupEntries
        .map(
          (entry) => MapEntry(
            entry.key,
            [
              ...entry.value,
              if (entry.key == dashboardEmoteGroup)
                for (final action in personEmotes(widget.actions))
                  findDashboardControlSpec(
                    dashboardEmoteId(action.actionName),
                  )!,
            ].where(matches).toList(growable: false),
          ),
        )
        .where((entry) => entry.value.isNotEmpty)
        .toList(growable: false);
    final headerControls = dashboardControlSpecs
        .where(
          (spec) =>
              dashboardWidgetSizing(spec.id).headerColumns != null &&
              matches(spec, header: true),
        )
        .toList(growable: false);
    final showHeader = !searching || headerControls.isNotEmpty;
    final noResults = searching && grouped.isEmpty && !showHeader;
    bool expanded(String group) => searching
        ? !_searchCollapsedGroups.contains(group)
        : _expandedGroups.contains(group);
    void toggleGroup(String group) => setState(() {
      final groups = searching ? _searchCollapsedGroups : _expandedGroups;
      if (!groups.add(group)) groups.remove(group);
    });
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
              if (widget.onOpenSettings != null)
                IconButton(
                  tooltip: 'Dashboard settings',
                  onPressed: widget.onOpenSettings,
                  icon: const Icon(Icons.settings),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Search widgets',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              border: const OutlineInputBorder(),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () => setState(() {
                        _searchController.clear();
                        _searchChanged();
                      }),
                      icon: const Icon(Icons.clear),
                    ),
            ),
            onChanged: (_) => setState(_searchChanged),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: constraints.maxHeight / 2,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        if (widget.onImportLayout != null &&
                            widget.onExportLayout != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Tooltip(
                                    message: 'Import layout',
                                    child: OutlinedButton.icon(
                                      onPressed: widget.layoutBusy
                                          ? null
                                          : widget.onImportLayout,
                                      icon: const Icon(
                                        Icons.upload_file,
                                        size: 16,
                                      ),
                                      label: const Text('Import'),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Tooltip(
                                    message: 'Export layout',
                                    child: OutlinedButton.icon(
                                      onPressed: widget.layoutBusy
                                          ? null
                                          : widget.onExportLayout,
                                      icon: const Icon(
                                        Icons.download,
                                        size: 16,
                                      ),
                                      label: const Text('Export'),
                                    ),
                                  ),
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
                                  onPressed: widget.editing
                                      ? widget.onCreateFrame
                                      : null,
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text(
                                    'Frame',
                                    maxLines: 1,
                                    softWrap: false,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: 'Save layout',
                                constraints: const BoxConstraints.tightFor(
                                  width: 40,
                                ),
                                onPressed: widget.layoutBusy
                                    ? null
                                    : widget.onSaveLayout,
                                icon: const Icon(Icons.save),
                              ),
                              if (widget.onReloadLayout != null)
                                IconButton(
                                  tooltip: 'Reload saved layout',
                                  constraints: const BoxConstraints.tightFor(
                                    width: 40,
                                  ),
                                  onPressed: widget.layoutBusy
                                      ? null
                                      : widget.onReloadLayout,
                                  icon: const Icon(
                                    Icons.file_download_outlined,
                                  ),
                                ),
                              if (widget.onResetLayout != null)
                                IconButton(
                                  tooltip: 'Reset to default',
                                  constraints: const BoxConstraints.tightFor(
                                    width: 40,
                                  ),
                                  onPressed: widget.layoutBusy
                                      ? null
                                      : widget.onResetLayout,
                                  icon: const Icon(Icons.restore),
                                ),
                              if (widget.onRefreshActions != null)
                                IconButton(
                                  tooltip: 'Refresh actions',
                                  constraints: const BoxConstraints.tightFor(
                                    width: 40,
                                  ),
                                  onPressed: widget.onRefreshActions,
                                  icon: const Icon(Icons.refresh),
                                ),
                            ],
                          ),
                        ),
                        if (widget.onAssignLayout != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                            child: PopupMenuButton<DashboardAssignment>(
                              tooltip: 'Person and Pilot layouts',
                              enabled:
                                  !widget.layoutBusy && !widget.assignmentBusy,
                              onSelected: widget.onAssignLayout,
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: DashboardAssignment.person,
                                  child: Text('Use current layout for Person'),
                                ),
                                PopupMenuItem(
                                  value: DashboardAssignment.pilot,
                                  child: Text('Use current layout for Pilot'),
                                ),
                                PopupMenuItem(
                                  value: DashboardAssignment.restorePerson,
                                  child: Text('Restore built-in Person'),
                                ),
                                PopupMenuItem(
                                  value: DashboardAssignment.restorePilot,
                                  child: Text('Restore built-in Pilot'),
                                ),
                              ],
                              child: const ListTile(
                                dense: true,
                                title: Text('Person and Pilot layouts'),
                                trailing: Icon(Icons.arrow_drop_down),
                              ),
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                          child: Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => setState(() {
                                    if (searching) {
                                      _searchCollapsedGroups.clear();
                                    } else {
                                      _expandedGroups
                                        ..clear()
                                        ..addAll(
                                          grouped.map((entry) => entry.key),
                                        )
                                        ..add('header-indicators');
                                    }
                                  }),
                                  icon: const Icon(Icons.unfold_more, size: 16),
                                  label: const Text('Expand all'),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => setState(() {
                                    if (searching) {
                                      _searchCollapsedGroups
                                        ..clear()
                                        ..addAll(
                                          grouped.map((entry) => entry.key),
                                        )
                                        ..add('header-indicators');
                                    } else {
                                      _expandedGroups.clear();
                                    }
                                  }),
                                  icon: const Icon(Icons.unfold_less, size: 16),
                                  label: const Text('Contract all'),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: CustomScrollView(
                    controller: _scrollController,
                    slivers: [
                      if (noResults)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('No matching widgets'),
                          ),
                        ),
                      SliverPadding(
                        padding: const EdgeInsets.only(bottom: 8),
                        sliver: SliverList.builder(
                          itemCount: grouped.length + (showHeader ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (showHeader && index == 0) {
                              return _headerControlsCard(
                                headerControls,
                                expanded('header-indicators'),
                                () => toggleGroup('header-indicators'),
                              );
                            }
                            final entry = grouped[index - (showHeader ? 1 : 0)];
                            return _groupCard(
                              entry,
                              expanded(entry.key),
                              () => toggleGroup(entry.key),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _headerControlsCard(
    List<DashboardControlSpec> controls,
    bool expanded,
    VoidCallback onToggle,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Column(
        children: [
          ListTile(
            dense: true,
            title: const Text('Header indicators'),
            subtitle: const Text('Compact / 2 x 24'),
            trailing: Icon(expanded ? Icons.expand_less : Icons.expand_more),
            onTap: onToggle,
          ),
          if (expanded)
            for (final spec in controls) _paletteDrag(spec),
        ],
      ),
    );
  }

  Widget _paletteDrag(DashboardControlSpec spec) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    child: Draggable<DashboardControlDrag>(
      data: DashboardControlDrag(spec.id),
      maxSimultaneousDrags: widget.editing ? 1 : 0,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(width: 220, child: _paletteItem(spec)),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: _paletteItem(spec)),
      child: _paletteItem(spec),
    ),
  );

  Widget _groupCard(
    MapEntry<String, List<DashboardControlSpec>> entry,
    bool expanded,
    VoidCallback onToggle,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (entry.key == dashboardEmoteGroup)
            InkWell(onTap: onToggle, child: _categoryItem(entry, expanded))
          else
            Draggable<DashboardCategoryDrag>(
              data: DashboardCategoryDrag(entry.key),
              maxSimultaneousDrags: widget.editing ? 1 : 0,
              dragAnchorStrategy: pointerDragAnchorStrategy,
              feedback: Material(
                elevation: 6,
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 220,
                  child: _categoryItem(entry, expanded),
                ),
              ),
              childWhenDragging: Opacity(
                opacity: 0.35,
                child: _categoryItem(entry, expanded),
              ),
              child: InkWell(
                onTap: onToggle,
                child: _categoryItem(entry, expanded),
              ),
            ),
          if (expanded)
            for (final spec in entry.value) _paletteDrag(spec),
          if (expanded &&
              entry.key == dashboardEmoteGroup &&
              personEmotes(widget.actions).isEmpty)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                widget.loadingActions
                    ? 'Loading emotes...'
                    : widget.actionError != null
                    ? 'Could not load emotes. Refresh actions to retry.'
                    : 'Connect to the game and refresh actions for individual emotes.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  Widget _paletteItem(DashboardControlSpec spec) {
    final sizing = dashboardWidgetSizing(spec.id);
    return Tooltip(
      message: 'Minimum size: 1 x 1',
      child: Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          dense: true,
          leading: Icon(spec.icon, size: 18),
          title: Text(metadataFor(spec.id).name),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (sizing.headerColumns != null)
                const Icon(Icons.view_headline, size: 14),
              const Icon(Icons.drag_indicator, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryItem(
    MapEntry<String, List<DashboardControlSpec>> entry,
    bool expanded,
  ) {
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
          Icon(expanded ? Icons.expand_less : Icons.expand_more),
          const SizedBox(width: 4),
          if (entry.key != dashboardEmoteGroup)
            const Icon(Icons.drag_indicator, size: 18),
        ],
      ),
    );
  }
}
