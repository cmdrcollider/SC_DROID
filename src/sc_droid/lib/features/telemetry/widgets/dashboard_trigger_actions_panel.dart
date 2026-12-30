import 'package:material_ui/material_ui.dart';

import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../telemetry_formatters.dart';

class TriggerActionsControlPanel extends StatefulWidget {
  const TriggerActionsControlPanel({
    super.key,
    required this.actions,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.onTrigger,
  });

  final List<TriggerableAction> actions;
  final bool loading;
  final String? error;
  final Future<void> Function() onRefresh;
  final Future<TriggerGameActionResponse> Function(
    TriggerableAction action,
    int holdMs,
  )?
  onTrigger;

  @override
  State<TriggerActionsControlPanel> createState() =>
      _TriggerActionsControlPanelState();
}

class _TriggerActionsControlPanelState
    extends State<TriggerActionsControlPanel> {
  String? _triggerStatus;
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _trigger(TriggerableAction action) async {
    setState(() {
      _triggerStatus = 'Triggering ${action.actionName}...';
    });
    try {
      final response = await widget.onTrigger!(
        action,
        action.holdable ? 250 : 0,
      );
      if (!mounted) return;
      setState(() {
        _triggerStatus =
            '${action.actionName}: ${telemetryEnumName(response.status)}';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _triggerStatus = '${action.actionName}: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading) {
      return const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (widget.error != null) {
      return SizedBox(
        height: 180,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Could not list actions',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                widget.error!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            TextButton.icon(
              onPressed: widget.onRefresh,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (widget.actions.isEmpty) {
      return const SizedBox(
        height: 180,
        child: Center(child: Text('No triggerable actions available')),
      );
    }

    final grouped = <String, List<TriggerableAction>>{};
    for (final action in widget.actions) {
      final category = action.category.isEmpty ? 'Other' : action.category;
      grouped.putIfAbsent(category, () => []).add(action);
    }

    return SizedBox(
      height: 240,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Scrollbar(
              thumbVisibility: true,
              controller: _scrollController,
              child: ListView(
                controller: _scrollController,
                children: [
                  for (final entry in grouped.entries) ...[
                    Card(
                      margin: EdgeInsets.zero,
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.key,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final action in entry.value)
                                  OutlinedButton.icon(
                                    onPressed: widget.onTrigger == null
                                        ? null
                                        : () => _trigger(action),
                                    icon: Icon(
                                      action.holdable
                                          ? Icons.touch_app
                                          : Icons.flash_on,
                                      size: 14,
                                    ),
                                    label: Text(action.actionName),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
          if (_triggerStatus != null)
            Text(
              _triggerStatus!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
        ],
      ),
    );
  }
}
