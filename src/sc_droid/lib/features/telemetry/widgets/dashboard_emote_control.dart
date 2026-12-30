import 'package:material_ui/material_ui.dart';

import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../dashboard_emotes.dart';
import '../telemetry_formatters.dart';
import 'auto_dashboard_panels.dart';

class DashboardEmoteControl extends StatefulWidget {
  const DashboardEmoteControl({
    super.key,
    required this.actionName,
    required this.actions,
    required this.loading,
    required this.busy,
    required this.error,
    required this.onRefresh,
    required this.onTrigger,
  });

  final String? actionName;
  final List<TriggerableAction> actions;
  final bool loading;
  final bool busy;
  final String? error;
  final Future<void> Function() onRefresh;
  final AutoActionCallback? onTrigger;

  @override
  State<DashboardEmoteControl> createState() => _DashboardEmoteControlState();
}

class _DashboardEmoteControlState extends State<DashboardEmoteControl> {
  bool _sending = false;
  String? _status;

  Future<void> _trigger(TriggerableAction action) async {
    final trigger = widget.onTrigger;
    if (trigger == null ||
        widget.loading ||
        widget.busy ||
        _sending ||
        widget.error != null) {
      return;
    }
    setState(() {
      _sending = true;
      _status = 'Sending ${action.actionName}...';
    });
    try {
      final response = await trigger(action, action.holdable ? 250 : 0);
      if (!mounted) return;
      final status =
          '${telemetryEnumName(response.status)}'
          '${response.message.isEmpty ? '' : ': ${response.message}'}';
      setState(() => _status = status);
      if (response.status !=
          TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text('${action.actionName}: $status')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Action failed: $error');
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text('Action failed: $error')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final emotes = personEmotes(widget.actions);
    final name = widget.actionName;
    if (name != null) {
      final matches = emotes.where((action) => action.actionName == name);
      final action = matches.isEmpty ? null : matches.first;
      return _button(name, action);
    }
    if (widget.loading) return const Text('Loading emotes...');
    if (widget.error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Could not load emotes: ${widget.error}'),
          TextButton(onPressed: widget.onRefresh, child: const Text('Retry')),
        ],
      );
    }
    if (emotes.isEmpty) return const Text('No player emotes available');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final action in emotes) _button(action.actionName, action),
          ],
        ),
        if (_status != null)
          Text(_status!, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }

  Widget _button(String name, TriggerableAction? action) {
    final enabled =
        action != null &&
        widget.onTrigger != null &&
        !widget.loading &&
        !widget.busy &&
        !_sending &&
        widget.error == null;
    final tooltip = widget.error != null
        ? 'Action list failed: ${widget.error}'
        : widget.loading
        ? 'Loading actions'
        : action == null
        ? '$name (unavailable)'
        : widget.onTrigger == null
        ? 'Actions are disabled in demo mode or while editing'
        : _status == null
        ? name
        : '$name: $_status';
    return Tooltip(
      message: tooltip,
      child: OutlinedButton(
        onPressed: enabled ? () => _trigger(action) : null,
        child: Text(
          dashboardEmoteLabel(name),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
