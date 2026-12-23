import 'package:material_ui/material_ui.dart';

import '../../../generated/sc/game/telemetry/v1/types.pb.dart';
import '../telemetry_formatters.dart';

class TelemetryCompactPanel extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final bool enabled;
  final String reason;

  const TelemetryCompactPanel({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.enabled = true,
    this.reason = 'Telemetry is unavailable',
  });

  @override
  Widget build(BuildContext context) {
    final compactCardHeight = 220.0;

    if (!enabled) {
      final color = Theme.of(context).disabledColor;
      return SizedBox(
        height: compactCardHeight,
        child: Card(
          color: Theme.of(context).colorScheme.surfaceContainerLowest,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 18, color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: color),
                      ),
                    ),
                    Icon(Icons.power_off, size: 18, color: color),
                  ],
                ),
                const Spacer(),
                Text(reason, style: TextStyle(color: color)),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(title, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Scrollbar(child: SingleChildScrollView(child: child)),
            ),
          ],
        ),
      ),
    );
  }
}

class TelemetryGameStatusBar extends StatefulWidget {
  final GameFrame? game;
  final int? frameSequence;

  const TelemetryGameStatusBar({
    super.key,
    required this.game,
    this.frameSequence,
  });

  @override
  State<TelemetryGameStatusBar> createState() => _TelemetryGameStatusBarState();
}

class _TelemetryGameStatusBarState extends State<TelemetryGameStatusBar> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.game == null
        ? Theme.of(context).disabledColor
        : Theme.of(context).colorScheme.primary;

    return Card(
      color: widget.game == null
          ? Theme.of(context).colorScheme.surfaceContainerLowest
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Scrollbar(
            controller: _scrollController,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    widget.game == null
                        ? Icons.power_off
                        : Icons.sports_esports,
                    size: 18,
                    color: color,
                  ),
                  const SizedBox(width: 8),
                  _GameStatusItem(
                    label: 'State',
                    value: widget.game == null
                        ? 'Unavailable'
                        : telemetryEnumName(widget.game!.state),
                  ),
                  _GameStatusItem(
                    label: 'Mode',
                    value: widget.game == null
                        ? 'Unavailable'
                        : widget.game!.gameMode.isEmpty
                        ? 'Unknown'
                        : widget.game!.gameMode,
                  ),
                  _GameStatusItem(
                    label: 'Menu',
                    value: widget.game == null
                        ? 'Unavailable'
                        : widget.game!.menuOpen
                        ? 'Open'
                        : 'Closed',
                  ),
                  if (widget.game?.hasDebug() == true)
                    _GameStatusItem(
                      label: 'FPS',
                      value: widget.game!.debug.fps.toStringAsFixed(1),
                    ),
                  if (widget.game?.hasDebug() == true)
                    _GameStatusItem(
                      label: 'Frame time',
                      value:
                          '${widget.game!.debug.frameTimeMs.toStringAsFixed(2)} ms',
                    ),
                  if (widget.game?.hasDebug() == true &&
                      widget.game!.debug.hasNetwork())
                    _GameStatusItem(
                      label: 'Ping',
                      value:
                          '${widget.game!.debug.network.pingMs.toStringAsFixed(1)} ms',
                    ),
                  if (widget.frameSequence != null)
                    _GameStatusItem(
                      label: 'Frame',
                      value: widget.frameSequence.toString(),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GameStatusItem extends StatelessWidget {
  final String label;
  final String value;

  const _GameStatusItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: Theme.of(context).textTheme.labelMedium),
          Text(value, style: Theme.of(context).textTheme.titleSmall),
        ],
      ),
    );
  }
}
