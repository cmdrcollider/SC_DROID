import 'package:material_ui/material_ui.dart';

import '../../core/network/telemetry_client.dart';
import '../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../../generated/sc/game/telemetry/v1/types.pb.dart';
import 'dashboard_layout.dart';
import 'widgets/dashboard_control_card.dart';
import 'widgets/dashboard_control_catalog.dart';
import 'widgets/dashboard_control_sidebar.dart';
import 'widgets/dashboard_panel_grid.dart';
import 'widgets/telemetry_compact_widgets.dart';
import 'widgets/compact_dashboard.dart';
import 'widgets/first_person_dashboard.dart';
import 'widgets/dashboard_mode_switch.dart';

class TelemetryDashboard extends StatefulWidget {
  const TelemetryDashboard({
    super.key,
    required this.frame,
    required this.telemetryClient,
    this.demoMode = false,
  });

  final TelemetryStreamResponse frame;
  final TelemetryClientService telemetryClient;
  final bool demoMode;

  @override
  State<TelemetryDashboard> createState() => _TelemetryDashboardState();
}

class _TelemetryDashboardState extends State<TelemetryDashboard> {
  final DashboardLayoutFile _layoutFile = DashboardLayoutFile();
  late DashboardLayout _layout;
  bool _editing = true;
  bool _sidebarExpanded = true;
  bool _compactMode = true;
  bool _firstPersonMode = false;
  bool _autoMode = true;
  List<TriggerableAction> _actions = [];
  bool _loadingActions = false;
  String? _actionError;

  void _selectMode(DashboardMode mode) {
    setState(() {
      _compactMode = true;
      _autoMode = mode == DashboardMode.auto;
      _firstPersonMode = mode == DashboardMode.person;
    });
  }

  @override
  void initState() {
    super.initState();
    _layout = DashboardLayout([
      DashboardPanel(
        id: 'actor-vitals',
        title: 'Actor Vitals',
        controlIds: const [
          'health',
          'oxygen',
          'hunger',
          'thirst',
          'body_temperature',
          'heart_rate',
          'gravity',
          'pressure',
          'intoxication_level',
        ],
      ),
      DashboardPanel(
        id: 'environment',
        title: 'Environment',
        controlIds: const [
          'external_temperature',
          'ambient_radiation_rate',
          'breathable_atmosphere',
        ],
      ),
      DashboardPanel(
        id: 'vehicle-instruments',
        title: 'Vehicle Instruments',
        controlIds: const [
          'speed',
          'altitude',
          'vertical-speed',
          'heading',
          'hydrogen',
        ],
      ),
      DashboardPanel(
        id: 'vehicle-systems',
        title: 'Vehicle Systems',
        controlIds: const [
          'vehicle-health',
          'shields',
          'master-mode',
          'lights',
        ],
      ),
    ]);
    _loadLayout();
    _loadActions();
  }

  Future<void> _loadLayout() async {
    try {
      final saved = await _layoutFile.load();
      if (saved != null && saved.panels.isNotEmpty && mounted) {
        setState(() => _layout = saved);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load dashboard layout')),
        );
      }
    }
  }

  Future<void> _saveLayout() async {
    try {
      await _layoutFile.save(_layout);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Layout saved to ${_layoutFile.file.path}')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save dashboard layout')),
      );
    }
  }

  Future<void> _loadActions() async {
    setState(() {
      _loadingActions = true;
      _actionError = null;
    });
    try {
      final response = await widget.telemetryClient.listTriggerableActions();
      if (!mounted) return;
      setState(() => _actions = response.actions.toList(growable: false));
    } catch (error) {
      if (!mounted) return;
      setState(() => _actionError = error.toString());
    } finally {
      if (mounted) setState(() => _loadingActions = false);
    }
  }

  Future<void> _createPanel() async {
    final controller = TextEditingController(text: 'New Panel');
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create panel'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Panel name'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.isEmpty) return;
    setState(() {
      _layout.panels.add(
        DashboardPanel(
          id: 'panel-${DateTime.now().microsecondsSinceEpoch}',
          title: title,
        ),
      );
    });
  }

  Future<void> _renamePanel(DashboardPanel panel) async {
    final controller = TextEditingController(text: panel.title);
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename panel'),
        content: TextField(
          controller: controller,
          autofocus: true,
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.isEmpty) return;
    setState(() => panel.title = title);
  }

  void _movePanel(DashboardPanel panel, int targetIndex) {
    setState(() => _layout.movePanel(panel, targetIndex));
  }

  void _addCategoryPanel(String group, int targetIndex) {
    setState(() {
      final controlIds = dashboardControlSpecs
          .where((spec) => spec.group == group)
          .map((spec) => spec.id)
          .toList();
      final panel = DashboardPanel(
        id: '$group-${DateTime.now().microsecondsSinceEpoch}',
        title: dashboardControlGroupTitles[group] ?? group,
        controlIds: controlIds,
      );
      final index = targetIndex.clamp(0, _layout.panels.length);
      _layout.panels.insert(index, panel);
    });
  }

  void _moveControl(
    DashboardControlDrag drag,
    DashboardPanel targetPanel,
    int targetIndex,
  ) {
    setState(
      () => _layout.moveControl(
        drag.controlId,
        drag.sourcePanelId,
        targetPanel,
        targetIndex,
      ),
    );
  }

  Widget _buildPanel(DashboardPanel panel, int index) {
    final content = Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                const Icon(Icons.dashboard_customize, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    panel.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (_editing)
                  IconButton(
                    tooltip: 'Rename panel',
                    onPressed: () => _renamePanel(panel),
                    icon: const Icon(Icons.edit, size: 16),
                  ),
                if (_editing)
                  IconButton(
                    tooltip: 'Remove panel',
                    onPressed: () =>
                        setState(() => _layout.panels.remove(panel)),
                    icon: const Icon(Icons.close, size: 16),
                  ),
              ],
            ),
          ),
          DragTarget<DashboardControlDrag>(
            onWillAcceptWithDetails: (_) => _editing,
            onAcceptWithDetails: (details) =>
                _moveControl(details.data, panel, panel.controlIds.length),
            builder: (context, candidateData, _) => Container(
              constraints: const BoxConstraints(minHeight: 90),
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              decoration: candidateData.isNotEmpty
                  ? BoxDecoration(
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    )
                  : null,
              child: panel.controlIds.isEmpty
                  ? const SizedBox(
                      height: 90,
                      child: Center(child: Text('Drop controls here')),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        const spacing = 6.0;
                        const minimumWidth = 150.0;
                        final available = constraints.maxWidth.isFinite
                            ? constraints.maxWidth
                            : minimumWidth;
                        final columns = (available / (minimumWidth + spacing))
                            .floor()
                            .clamp(1, 5);
                        final tileWidth =
                            (available - (spacing * (columns - 1))) / columns;

                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            for (
                              var controlIndex = 0;
                              controlIndex < panel.controlIds.length;
                              controlIndex++
                            )
                              DragTarget<DashboardControlDrag>(
                                onWillAcceptWithDetails: (_) => _editing,
                                onAcceptWithDetails: (details) => _moveControl(
                                  details.data,
                                  panel,
                                  controlIndex,
                                ),
                                builder: (context, highlighted, _) => SizedBox(
                                  width: tileWidth,
                                  child: _buildControlTile(
                                    panel.controlIds[controlIndex],
                                    panel,
                                    highlighted.isNotEmpty,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );

    if (!_editing) return content;
    return Draggable<DashboardPanelDrag>(
      data: DashboardPanelDrag(panel),
      feedback: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Opacity(opacity: 0.92, child: content),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: content),
      child: content,
    );
  }

  Widget _buildControlTile(
    String controlId,
    DashboardPanel panel,
    bool highlighted,
  ) {
    final tile = Container(
      decoration: highlighted
          ? BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: Theme.of(context).colorScheme.primary,
                  width: 3,
                ),
              ),
            )
          : null,
      child: Stack(
        children: [
          DashboardControlCard(
            controlId: controlId,
            frame: widget.frame,
            actions: _actions,
            loadingActions: _loadingActions,
            actionError: _actionError,
            onRefreshActions: _loadActions,
            telemetryClient: widget.telemetryClient,
          ),
          if (_editing)
            Positioned(
              top: 2,
              right: 2,
              child: IconButton(
                tooltip: 'Remove control',
                visualDensity: VisualDensity.compact,
                onPressed: () =>
                    setState(() => panel.controlIds.remove(controlId)),
                icon: const Icon(Icons.close, size: 14),
              ),
            ),
        ],
      ),
    );

    if (!_editing) return tile;
    return Draggable<DashboardControlDrag>(
      data: DashboardControlDrag(controlId, panel.id),
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(width: 150, child: tile),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: tile),
      child: tile,
    );
  }

  @override
  Widget build(BuildContext context) {
    final frame = widget.frame;
    final state = frame.hasActor() && frame.actor.hasState()
        ? frame.actor.state
        : null;
    final seated =
        state?.locomotion == ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED;
    final autoFlight =
        seated && state?.crewRole == ActorCrewRole.ACTOR_CREW_ROLE_PILOT;
    final autoStatus = !_autoMode
        ? null
        : seated && state?.crewRole == ActorCrewRole.ACTOR_CREW_ROLE_GUNNER
        ? 'Gunner panels are not yet available; showing person panels.'
        : seated && state?.crewRole == ActorCrewRole.ACTOR_CREW_ROLE_CREW
        ? 'Crew panels are not yet available; showing person panels.'
        : state == null ||
              state.locomotion ==
                  ActorLocomotionState.ACTOR_LOCOMOTION_STATE_UNSPECIFIED ||
              (seated &&
                  state.crewRole == ActorCrewRole.ACTOR_CREW_ROLE_UNSPECIFIED)
        ? 'Actor role or locomotion unavailable; showing person panels.'
        : null;
    if (_compactMode && (_firstPersonMode || (_autoMode && !autoFlight))) {
      return FirstPersonTelemetryDashboard(
        frame: frame,
        actions: _actions,
        loadingActions: _loadingActions,
        actionError: _actionError,
        onRefreshActions: _loadActions,
        onTriggerAction: (action, holdMs) => widget.telemetryClient
            .triggerGameAction(action.actionName, holdMs: holdMs),
        onOpenDesigner: () => setState(() {
          _compactMode = false;
        }),
        onOpenFlight: () => _selectMode(DashboardMode.flight),
        onModeChanged: _selectMode,
        selectedMode: _autoMode ? DashboardMode.auto : DashboardMode.person,
        autoStatus: autoStatus,
      );
    }
    if (_compactMode) {
      return Stack(
        children: [
          FlightTelemetryDashboard(
            frame: frame,
            onOpenDesigner: () => setState(() => _compactMode = false),
            onOpenFirstPerson: () => _selectMode(DashboardMode.person),
            onModeChanged: _selectMode,
            selectedMode: _autoMode ? DashboardMode.auto : DashboardMode.flight,
            actions: _actions,
            loadingActions: _loadingActions,
            actionError: _actionError,
            onRefreshActions: _loadActions,
            onTriggerAutoAction: widget.demoMode
                ? null
                : (action, holdMs) => widget.telemetryClient.triggerGameAction(
                    action.actionName,
                    holdMs: holdMs,
                  ),
          ),
        ],
      );
    }

    final designer = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: TelemetryGameStatusBar(
                  game: frame.hasGame() ? frame.game : null,
                  frameSequence: frame.hasHeader()
                      ? frame.header.sequence.toInt()
                      : null,
                ),
              ),
              Expanded(
                child: DashboardPanelGrid(
                  panels: _layout.panels,
                  editing: _editing,
                  panelBuilder: _buildPanel,
                  onMovePanel: _movePanel,
                  onAddCategory: _addCategoryPanel,
                ),
              ),
            ],
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: _sidebarExpanded ? 280 : 52,
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: Theme.of(context).dividerColor),
            ),
            color: Theme.of(context).colorScheme.surfaceContainerLow,
          ),
          child: DashboardControlSidebar(
            expanded: _sidebarExpanded,
            editing: _editing,
            onExpandedChanged: (value) =>
                setState(() => _sidebarExpanded = value),
            onEditingChanged: (value) => setState(() => _editing = value),
            onCreatePanel: _createPanel,
            onSaveLayout: _saveLayout,
          ),
        ),
      ],
    );
    return Stack(
      children: [
        designer,
        Positioned(
          top: 18,
          right: _sidebarExpanded ? 298 : 70,
          child: DashboardModeSwitch(
            selected: DashboardMode.person,
            onChanged: _selectMode,
          ),
        ),
      ],
    );
  }
}
