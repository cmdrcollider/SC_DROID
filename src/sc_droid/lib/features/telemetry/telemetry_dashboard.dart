import 'package:material_ui/material_ui.dart';

import '../../core/network/telemetry_client.dart';
import '../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../../generated/sc/game/telemetry/v1/types.pb.dart';
import 'dashboard_default_layout.dart';
import 'dashboard_layout.dart';
import 'dashboard_layout_transfer.dart';
import 'dashboard_widget_sizing.dart';
import 'widgets/dashboard_control_card.dart';
import 'widgets/dashboard_control_grid.dart';
import 'widgets/dashboard_control_catalog.dart';
import 'widgets/dashboard_control_sidebar.dart';
import 'widgets/dashboard_frame_card.dart';
import 'widgets/dashboard_header_indicator.dart';
import 'widgets/auto_dashboard_panels.dart';
import 'widgets/compact_dashboard.dart';
import 'widgets/compact_power_controls.dart';
import 'widgets/first_person_dashboard.dart';
import 'widgets/dashboard_mode_switch.dart';

class TelemetryDashboard extends StatefulWidget {
  const TelemetryDashboard({
    super.key,
    required this.frame,
    required this.telemetryClient,
    this.demoMode = false,
    this.layoutFile,
    this.personLayoutFile,
    this.pilotLayoutFile,
    this.layoutTransfer,
    this.mode,
  });

  final TelemetryStreamResponse frame;
  final TelemetryClientService telemetryClient;
  final bool demoMode;
  final DashboardLayoutFile? layoutFile;
  final DashboardLayoutFile? personLayoutFile;
  final DashboardLayoutFile? pilotLayoutFile;
  final DashboardLayoutTransfer? layoutTransfer;
  final DashboardMode? mode;

  @override
  State<TelemetryDashboard> createState() => _TelemetryDashboardState();
}

class _TelemetryDashboardState extends State<TelemetryDashboard> {
  late final DashboardLayoutFile _layoutFile;
  late final Map<DashboardLayoutSlot, DashboardLayoutFile> _assignedFiles;
  final Map<DashboardLayoutSlot, DashboardLayout?> _assignedLayouts = {};
  final Set<DashboardLayoutSlot> _assignedLoading = {
    DashboardLayoutSlot.person,
    DashboardLayoutSlot.pilot,
  };
  late final DashboardLayoutTransfer _layoutTransfer;
  late DashboardLayout _layout;
  bool _editing = false;
  bool _sidebarExpanded = false;
  bool _compactMode = true;
  bool _firstPersonMode = false;
  bool _autoMode = true;
  List<TriggerableAction> _actions = [];
  bool _loadingActions = false;
  String? _actionError;
  bool _designerActionBusy = false;
  final _weaponSettingsController = WeaponSettingsController();
  int _layoutGeneration = 0;
  int _layoutLoadsInProgress = 0;
  bool _layoutBusy = false;

  void _noteLayoutInteraction() {
    if (_layoutLoadsInProgress > 0) _layoutGeneration++;
  }

  void _changeLayout(VoidCallback change) => setState(() {
    change();
    _layoutGeneration++;
  });

  void _applyMode(DashboardMode mode) {
    _compactMode = mode != DashboardMode.designer;
    _autoMode = mode == DashboardMode.auto;
    _firstPersonMode = mode == DashboardMode.person;
    _editing = false;
  }

  void _selectMode(DashboardMode mode) => setState(() => _applyMode(mode));

  @override
  void initState() {
    super.initState();
    if (widget.mode != null) _applyMode(widget.mode!);
    _layoutFile = widget.layoutFile ?? DashboardLayoutFile();
    _assignedFiles = {
      DashboardLayoutSlot.person:
          widget.personLayoutFile ??
          DashboardLayoutFile(DashboardLayoutSlot.person),
      DashboardLayoutSlot.pilot:
          widget.pilotLayoutFile ??
          DashboardLayoutFile(DashboardLayoutSlot.pilot),
    };
    _layoutTransfer = widget.layoutTransfer ?? DashboardLayoutTransfer();
    _weaponSettingsController.updateWeapons(
      widget.frame.hasWeapons() ? widget.frame.weapons : null,
    );
    _layout = createDefaultPilotDashboardLayout();
    _loadLayout();
    for (final slot in _assignedFiles.keys) {
      _loadAssignedLayout(slot);
    }
    _loadActions();
  }

  @override
  void didUpdateWidget(covariant TelemetryDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _weaponSettingsController.updateWeapons(
      widget.frame.hasWeapons() ? widget.frame.weapons : null,
    );
    if (widget.mode != null && widget.mode != oldWidget.mode) {
      _applyMode(widget.mode!);
    }
  }

  @override
  void dispose() {
    _weaponSettingsController.dispose();
    super.dispose();
  }

  Future<void> _loadLayout() async {
    final generation = _layoutGeneration;
    _layoutLoadsInProgress++;
    try {
      DashboardLayout? saved;
      try {
        saved = await _layoutFile.load();
      } catch (error) {
        if (mounted && generation == _layoutGeneration) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not load dashboard layout: $error')),
          );
        }
      }
      if (!mounted || generation != _layoutGeneration) return;
      final layout =
          saved ??
          await loadDefaultDashboardLayout(DashboardLayoutSlot.designer);
      if (mounted && generation == _layoutGeneration) {
        setState(() => _layout = layout);
      }
    } catch (error) {
      if (mounted && generation == _layoutGeneration) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not load built-in dashboard layout: $error'),
          ),
        );
      }
    } finally {
      _layoutLoadsInProgress--;
    }
  }

  Future<void> _loadAssignedLayout(DashboardLayoutSlot slot) async {
    DashboardLayout? layout;
    try {
      layout = await _assignedFiles[slot]!.load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not load ${slot.name} dashboard layout: $error',
            ),
          ),
        );
      }
    }
    try {
      layout ??= await loadDefaultDashboardLayout(slot);
      if (mounted) setState(() => _assignedLayouts[slot] = layout);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not load built-in ${slot.name} dashboard layout: $error',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _assignedLoading.remove(slot));
    }
  }

  Future<void> _assignLayout(DashboardAssignment assignment) async {
    if (_layoutBusy || _assignedLoading.isNotEmpty) return;
    final restoring =
        assignment == DashboardAssignment.restorePerson ||
        assignment == DashboardAssignment.restorePilot;
    final slot =
        assignment == DashboardAssignment.person ||
            assignment == DashboardAssignment.restorePerson
        ? DashboardLayoutSlot.person
        : DashboardLayoutSlot.pilot;
    final label = slot == DashboardLayoutSlot.person ? 'Person' : 'Pilot';
    setState(() => _layoutBusy = true);
    try {
      if (!restoring) _noteLayoutInteraction();
      final generation = _layoutGeneration;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            restoring ? 'Restore built-in $label?' : 'Replace $label layout?',
          ),
          content: Text(
            restoring
                ? 'This removes the custom $label layout and restores the built-in dashboard.'
                : 'The current Designer layout, including unsaved edits, will replace '
                      'the saved $label layout. Adapt will also use it.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(restoring ? 'Restore' : 'Replace'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      if (!restoring && generation != _layoutGeneration) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Layout assignment cancelled because the Designer layout changed.',
            ),
          ),
        );
        return;
      }
      if (restoring) {
        final builtIn = await loadDefaultDashboardLayout(slot);
        await _assignedFiles[slot]!.delete();
        if (!mounted) return;
        setState(() => _assignedLayouts[slot] = builtIn);
      } else {
        final snapshot = DashboardLayout.fromXml(_layout.toXml());
        await _assignedFiles[slot]!.save(snapshot);
        if (!mounted) return;
        setState(() => _assignedLayouts[slot] = snapshot);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            restoring
                ? 'Built-in $label dashboard restored.'
                : generation == _layoutGeneration
                ? 'Current layout assigned to $label.'
                : 'Layout assigned to $label; newer Designer changes are not included.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not update $label dashboard layout: $error'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _layoutBusy = false);
    }
  }

  Future<void> _reloadLayout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reload saved layout?'),
        content: const Text(
          'This discards unsaved layout changes and restores the last saved '
          'layout.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reload'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _layoutBusy) return;
    late final int generation;
    setState(() {
      _layoutBusy = true;
      generation = ++_layoutGeneration;
      _layoutLoadsInProgress++;
    });
    try {
      final saved = await _layoutFile.load();
      if (!mounted) return;
      final message = generation != _layoutGeneration
          ? 'Reload cancelled to protect current layout changes.'
          : saved == null
          ? 'No saved dashboard layout found.'
          : null;
      if (message != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      } else {
        setState(() => _layout = saved!);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved dashboard layout reloaded.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not reload dashboard layout: $error')),
        );
      }
    } finally {
      _layoutLoadsInProgress--;
      if (mounted) setState(() => _layoutBusy = false);
    }
  }

  Future<void> _resetLayout() async {
    if (_layoutBusy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset dashboard layout?'),
        content: const Text(
          'This replaces the current layout. Your saved layout is not changed '
          'until you select Save layout.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _layoutBusy) return;
    late final int generation;
    setState(() {
      _layoutBusy = true;
      generation = ++_layoutGeneration;
      _layoutLoadsInProgress++;
    });
    try {
      final layout = await loadDefaultDashboardLayout(
        DashboardLayoutSlot.designer,
      );
      if (!mounted) return;
      if (generation != _layoutGeneration) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reset cancelled to protect current layout changes.'),
          ),
        );
      } else {
        _changeLayout(() => _layout = layout);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Default layout restored. Save to keep it.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not reset dashboard layout: $error')),
        );
      }
    } finally {
      _layoutLoadsInProgress--;
      if (mounted) setState(() => _layoutBusy = false);
    }
  }

  Future<void> _saveLayout() async {
    if (_layoutBusy) return;
    late final int generation;
    setState(() {
      _layoutBusy = true;
      generation = ++_layoutGeneration;
    });
    try {
      final snapshot = DashboardLayout.fromXml(_layout.toXml());
      await _layoutFile.save(snapshot);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            generation == _layoutGeneration
                ? 'Layout saved to ${_layoutFile.file.path}'
                : 'Layout saved; newer changes are unsaved.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save dashboard layout: $error')),
      );
    } finally {
      if (mounted) setState(() => _layoutBusy = false);
    }
  }

  Future<void> _exportLayout() async {
    if (_layoutBusy) return;
    setState(() => _layoutBusy = true);
    try {
      final xml = _layout.toXml();
      final exported = await _layoutTransfer.exportLayout(xml);
      if (mounted && exported) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dashboard layout exported.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not export dashboard layout: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _layoutBusy = false);
    }
  }

  Future<void> _importLayout() async {
    if (_layoutBusy) return;
    final generation = _layoutGeneration;
    setState(() {
      _layoutBusy = true;
      _layoutLoadsInProgress++;
    });
    try {
      final xml = await _layoutTransfer.pickLayout();
      if (!mounted || xml == null) return;
      final imported = parseImportedDashboardLayout(xml);
      if (generation != _layoutGeneration) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Import cancelled to protect current layout changes.',
            ),
          ),
        );
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Import dashboard layout?'),
          content: const Text(
            'This replaces the current layout and the saved layout immediately. '
            'Unsaved changes will be lost.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Import'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      if (generation != _layoutGeneration) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Import cancelled to protect current layout changes.',
            ),
          ),
        );
        return;
      }
      final saveGeneration = ++_layoutGeneration;
      await _layoutFile.save(imported);
      if (!mounted) return;
      if (saveGeneration == _layoutGeneration) {
        setState(() => _layout = imported);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saveGeneration == _layoutGeneration
                ? 'Dashboard layout imported and saved.'
                : 'Layout imported and saved; newer changes are unsaved.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not import dashboard layout: $error')),
        );
      }
    } finally {
      _layoutLoadsInProgress--;
      if (mounted) setState(() => _layoutBusy = false);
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

  Future<TriggerGameActionResponse> _triggerDesignerAction(
    TriggerableAction action,
    int holdMs,
  ) async {
    if (_designerActionBusy) {
      throw StateError('Another dashboard action is in progress');
    }
    setState(() => _designerActionBusy = true);
    try {
      return await widget.telemetryClient.triggerGameAction(
        action.actionName,
        holdMs: holdMs,
      );
    } finally {
      if (mounted) setState(() => _designerActionBusy = false);
    }
  }

  Future<void> _openDashboardSettings() async {
    _noteLayoutInteraction();
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Text('Dashboard settings'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Frame horizontal padding: ${_layout.framePadding}'),
                  Slider(
                    key: const ValueKey('frame-padding'),
                    value: _layout.framePadding.toDouble(),
                    max: maxDashboardFrameSpacing.toDouble(),
                    divisions: maxDashboardFrameSpacing,
                    onChanged: (value) {
                      _changeLayout(() => _layout.framePadding = value.round());
                      updateDialog(() {});
                    },
                  ),
                  Text(
                    'Frame vertical padding: ${_layout.frameVerticalPadding}',
                  ),
                  Slider(
                    key: const ValueKey('frame-vertical-padding'),
                    value: _layout.frameVerticalPadding.toDouble(),
                    max: maxDashboardFrameSpacing.toDouble(),
                    divisions: maxDashboardFrameSpacing,
                    onChanged: (value) {
                      _changeLayout(
                        () => _layout.frameVerticalPadding = value.round(),
                      );
                      updateDialog(() {});
                    },
                  ),
                  Text('Frame margin: ${_layout.frameMargin}'),
                  Slider(
                    key: const ValueKey('frame-margin'),
                    value: _layout.frameMargin.toDouble(),
                    max: maxDashboardFrameSpacing.toDouble(),
                    divisions: maxDashboardFrameSpacing,
                    onChanged: (value) {
                      _changeLayout(() => _layout.frameMargin = value.round());
                      updateDialog(() {});
                    },
                  ),
                  SwitchListTile(
                    key: const ValueKey('dashboard-fill-vertical'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Fill available vertical space'),
                    subtitle: const Text(
                      'Reflow widgets on narrow screens in display mode.',
                    ),
                    value: _layout.fillVertical,
                    onChanged: (value) {
                      _changeLayout(() => _layout.fillVertical = value);
                      updateDialog(() {});
                    },
                  ),
                  const Text('Widgets fit inside the padded frame.'),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openFrameOptions(DashboardFrame frame) async {
    _noteLayoutInteraction();
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: Text('Frame options: ${frame.title}'),
          content: SwitchListTile(
            key: ValueKey('show-panel-title-${frame.id}'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Show frame title in display mode'),
            value: frame.showTitle,
            onChanged: (value) {
              _changeLayout(() => frame.showTitle = value);
              updateDialog(() {});
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createFrame() async {
    _noteLayoutInteraction();
    var name = 'New Frame';
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create frame'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Frame name'),
          onChanged: (value) => name = value,
          onFieldSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, name.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (!mounted || title == null || title.isEmpty) return;
    _changeLayout(
      () => _layout.addFrame(
        'frame-${DateTime.now().microsecondsSinceEpoch}',
        title,
      ),
    );
  }

  Future<void> _renameFrame(DashboardFrame frame) async {
    _noteLayoutInteraction();
    var name = frame.title;
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename frame'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          onChanged: (value) => name = value,
          onFieldSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, name.trim()),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    if (!mounted || title == null || title.isEmpty) return;
    _changeLayout(() => frame.title = title);
  }

  void _updateControls(
    DashboardPanel panel,
    DashboardControlDrag? drag,
    Map<String, DashboardGridPlacement> placements,
  ) => _changeLayout(() {
    if (drag != null) {
      _layout.moveControl(
        drag.controlId,
        drag.sourcePanelId,
        panel,
        panel.controlIds.length,
        placement: placements[drag.instanceId ?? drag.controlId],
      );
    }
    if (identical(panel, _layout.canvas)) {
      _layout.updateCanvasPlacements(
        placements,
        draggedInstanceId: drag?.instanceId ?? drag?.controlId,
      );
    } else {
      panel.controlPlacements
        ..clear()
        ..addAll(placements);
    }
  });

  Widget _buildDesignerHeader(
    DashboardLayout layout, {
    required CompactPowerState power,
    required bool editing,
    required DashboardMode selectedMode,
  }) => Padding(
    padding: widget.mode != null && !editing && layout.header.controlIds.isEmpty
        ? EdgeInsets.zero
        : const EdgeInsets.fromLTRB(12, 8, 12, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.mode == null)
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 176) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DashboardModeSwitch(
                    selected: selectedMode,
                    compact: true,
                    showDesigner: true,
                    onChanged: _selectMode,
                  ),
                );
              }
              return Row(
                children: [
                  if (constraints.maxWidth >= 400)
                    Expanded(
                      child: Text(
                        editing
                            ? 'HEADER / 2 x 24'
                            : selectedMode == DashboardMode.designer
                            ? 'DASHBOARD DESIGNER'
                            : selectedMode == DashboardMode.person
                            ? 'PERSON'
                            : selectedMode == DashboardMode.flight
                            ? 'PILOT'
                            : 'ADAPT',
                      ),
                    ),
                  if (constraints.maxWidth < 400) const Spacer(),
                  DashboardModeSwitch(
                    selected: selectedMode,
                    compact: constraints.maxWidth < 700,
                    showDesigner: true,
                    onChanged: _selectMode,
                  ),
                ],
              );
            },
          )
        else if (editing)
          const Text('HEADER / 2 x 24'),
        if (editing || layout.header.controlIds.isNotEmpty) ...[
          if (widget.mode == null || editing) const SizedBox(height: 4),
          DashboardControlGrid(
            panel: layout.header,
            responsiveLayout: layout,
            editing: editing,
            area: DashboardGridArea.header,
            onChanged: (drag, placements) =>
                _updateControls(layout.header, drag, placements),
            onRemoveInstance: (id) =>
                _changeLayout(() => layout.header.removeControl(id)),
            controlBuilder: (id) =>
                dashboardWidgetSizing(id).headerColumns == null
                ? _buildControlTile(id, power)
                : SizedBox(
                    height: 34,
                    child: DashboardHeaderIndicator(
                      key: ValueKey('header-indicator-$id'),
                      controlId: id,
                      frame: widget.frame,
                    ),
                  ),
          ),
        ],
      ],
    ),
  );

  Widget _buildBoundedHeader(
    DashboardLayout layout,
    BoxConstraints constraints, {
    required CompactPowerState power,
    required bool editing,
    required DashboardMode selectedMode,
  }) {
    final header = _buildDesignerHeader(
      layout,
      power: power,
      editing: editing,
      selectedMode: selectedMode,
    );
    if (!layout.fillVertical ||
        editing ||
        !constraints.hasBoundedHeight ||
        constraints.maxWidth >=
            DashboardGridArea.canvas.columns * dashboardCanvasCellSize) {
      return header;
    }
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.4),
      child: SingleChildScrollView(child: header),
    );
  }

  String _displayFrameTitle(DashboardFrame panel) {
    if (panel.id == 'player-identity' && panel.title == 'Player') {
      final name = widget.frame.hasActor() && widget.frame.actor.hasState()
          ? widget.frame.actor.state.playerName.trim()
          : '';
      if (name.isNotEmpty) return name;
    }
    if (panel.id == 'vehicle-instruments' &&
        panel.title == 'Vehicle Instruments') {
      final vehicle =
          widget.frame.hasVehicle() && widget.frame.vehicle.hasState()
          ? widget.frame.vehicle.state
          : null;
      final name = vehicle?.name.trim() ?? '';
      final className = vehicle?.className.trim() ?? '';
      final manufacturer = vehicle?.manufacturer.trim() ?? '';
      final displayName = name.isNotEmpty ? name : className;
      if (displayName.isNotEmpty) {
        return manufacturer.isEmpty
            ? displayName
            : '$displayName / $manufacturer';
      }
    }
    return panel.title;
  }

  IconData _frameIcon(DashboardFrame frame) => switch (frame.id) {
    'player-identity' => Icons.person,
    'bio-env' => Icons.favorite,
    'actor-location' => Icons.place,
    'quantum-travel' => Icons.blur_circular,
    'vehicle-instruments' => Icons.rocket_launch,
    'flight-commands' => Icons.gamepad,
    'mission' => Icons.flag,
    'vehicle-systems' => Icons.memory,
    'subsystems' => Icons.grid_view,
    'power' => Icons.bolt,
    'weapons' => Icons.gps_fixed,
    _ => Icons.dashboard_customize,
  };

  Widget _buildCanvas(
    DashboardLayout layout,
    CompactPowerState power, {
    required bool editing,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: DashboardControlGrid(
      panel: layout.canvas,
      layout: layout,
      editing: editing,
      area: DashboardGridArea.canvas,
      controlBuilder: (id) => _buildControlTile(id, power),
      frameBuilder: (frame, dragHandle) =>
          _buildFrame(layout, frame, dragHandle, editing: editing),
      onChanged: (drag, placements) =>
          _updateControls(layout.canvas, drag, placements),
      onRemoveInstance: (id) =>
          _changeLayout(() => layout.removeCanvasControl(id)),
      onLayoutChanged: _changeLayout,
    ),
  );

  Widget _buildFrame(
    DashboardLayout layout,
    DashboardFrame frame,
    Widget? dragHandle, {
    required bool editing,
  }) => DashboardFrameCard(
    key: ValueKey('designer-frame-${frame.id}'),
    title: _displayFrameTitle(frame),
    icon: _frameIcon(frame),
    cockpitStyle: const {
      'bio-env',
      'vehicle-instruments',
      'vehicle-systems',
      'subsystems',
      'power',
      'mission',
    }.contains(frame.id),
    showTitle: editing || frame.showTitle,
    padding: layout.framePadding.toDouble(),
    verticalPadding: layout.frameVerticalPadding.toDouble(),
    margin: layout.frameMargin.toDouble(),
    leading: dragHandle,
    trailing: editing
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _frameButton(
                'Frame options: ${frame.title}',
                Icons.settings,
                () => _openFrameOptions(frame),
              ),
              _frameButton(
                'Rename frame',
                Icons.edit,
                () => _renameFrame(frame),
              ),
              _frameButton(
                'Remove frame (keeps widgets)',
                Icons.close,
                () => _changeLayout(() => _layout.removeFrame(frame)),
              ),
            ],
          )
        : null,
  );

  Widget _frameButton(String tooltip, IconData icon, VoidCallback onTap) =>
      Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Icon(icon, size: 14),
          ),
        ),
      );

  Widget _buildControlTile(String controlId, CompactPowerState power) {
    return DashboardControlCard(
      controlId: controlId,
      frame: widget.frame,
      actions: _actions,
      loadingActions: _loadingActions,
      actionError: _actionError,
      onRefreshActions: _loadActions,
      telemetryClient: widget.telemetryClient,
      flightCommandBusy: _designerActionBusy,
      weaponSettingsController: _weaponSettingsController,
      powerState: power,
      onTriggerFlightCommand: widget.demoMode || _editing
          ? null
          : _triggerDesignerAction,
    );
  }

  @override
  Widget build(BuildContext context) {
    final actor = widget.frame.hasActor() && widget.frame.actor.hasState()
        ? widget.frame.actor.state
        : null;
    final pilot =
        actor?.locomotion ==
            ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED &&
        actor?.crewRole == ActorCrewRole.ACTOR_CREW_ROLE_PILOT;
    return CompactPowerScope(
      frame: widget.frame,
      pilot:
          pilot &&
          (_autoMode ||
              !_compactMode ||
              _assignedLayouts[_firstPersonMode
                      ? DashboardLayoutSlot.person
                      : DashboardLayoutSlot.pilot] !=
                  null),
      actions: _actions,
      loading: _loadingActions || _designerActionBusy,
      error: _actionError,
      onTrigger: widget.demoMode || (!_compactMode && _editing)
          ? null
          : _triggerDesignerAction,
      builder: (context, power) => _buildDashboard(context, power),
    );
  }

  Widget _buildDashboard(BuildContext context, CompactPowerState power) {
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
    if (_compactMode) {
      final slot = (_autoMode ? !autoFlight : _firstPersonMode)
          ? DashboardLayoutSlot.person
          : DashboardLayoutSlot.pilot;
      final assigned = _assignedLayouts[slot];
      if (assigned != null) {
        final selected = _autoMode
            ? DashboardMode.auto
            : _firstPersonMode
            ? DashboardMode.person
            : DashboardMode.flight;
        return LayoutBuilder(
          builder: (context, constraints) => Column(
            children: [
              _buildBoundedHeader(
                assigned,
                constraints,
                power: power,
                editing: false,
                selectedMode: selected,
              ),
              if (autoStatus != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Text(autoStatus),
                ),
              Expanded(child: _buildCanvas(assigned, power, editing: false)),
            ],
          ),
        );
      }
    }
    if (_compactMode && (_firstPersonMode || (_autoMode && !autoFlight))) {
      return FirstPersonTelemetryDashboard(
        frame: frame,
        actions: _actions,
        loadingActions: _loadingActions,
        actionError: _actionError,
        onRefreshActions: _loadActions,
        onTriggerAction: (action, holdMs) => widget.telemetryClient
            .triggerGameAction(action.actionName, holdMs: holdMs),
        onOpenDesigner: () => _selectMode(DashboardMode.designer),
        onOpenFlight: () => _selectMode(DashboardMode.flight),
        onModeChanged: _selectMode,
        selectedMode: _autoMode ? DashboardMode.auto : DashboardMode.person,
        autoStatus: autoStatus,
        showModeControls: widget.mode == null,
      );
    }
    if (_compactMode) {
      return Stack(
        children: [
          FlightTelemetryDashboard(
            frame: frame,
            powerState: power,
            weaponSettingsController: _weaponSettingsController,
            onOpenDesigner: () => _selectMode(DashboardMode.designer),
            onOpenFirstPerson: () => _selectMode(DashboardMode.person),
            onModeChanged: _selectMode,
            selectedMode: _autoMode ? DashboardMode.auto : DashboardMode.flight,
            showModeControls: widget.mode == null,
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
          child: Listener(
            onPointerDown: (_) {
              if (_editing) _noteLayoutInteraction();
            },
            child: LayoutBuilder(
              builder: (context, constraints) => Column(
                children: [
                  _buildBoundedHeader(
                    _layout,
                    constraints,
                    power: power,
                    editing: _editing,
                    selectedMode: DashboardMode.designer,
                  ),
                  Expanded(
                    child: _buildCanvas(_layout, power, editing: _editing),
                  ),
                ],
              ),
            ),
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
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.centerRight,
              minWidth: _sidebarExpanded ? 280 : 52,
              maxWidth: _sidebarExpanded ? 280 : 52,
              child: DashboardControlSidebar(
                expanded: _sidebarExpanded,
                editing: _editing,
                onExpandedChanged: (value) =>
                    setState(() => _sidebarExpanded = value),
                onEditingChanged: (value) => setState(() => _editing = value),
                onCreateFrame: _createFrame,
                onSaveLayout: _saveLayout,
                onReloadLayout: _reloadLayout,
                onImportLayout: _importLayout,
                onExportLayout: _exportLayout,
                onResetLayout: _resetLayout,
                onAssignLayout: _assignLayout,
                onOpenSettings: _openDashboardSettings,
                layoutBusy: _layoutBusy,
                assignmentBusy: _assignedLoading.isNotEmpty,
                onRefreshActions: _loadingActions ? null : _loadActions,
                actions: _actions,
                loadingActions: _loadingActions,
                actionError: _actionError,
              ),
            ),
          ),
        ),
      ],
    );
    return designer;
  }
}
