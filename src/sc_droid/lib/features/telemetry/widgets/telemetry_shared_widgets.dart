import 'package:material_ui/material_ui.dart';

class TelemetryInfoCard extends StatelessWidget {
  final String title;
  final List<(String, String)> rows;

  const TelemetryInfoCard({super.key, required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        row.$1,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Expanded(child: Text(row.$2)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class TelemetryGaugeCard extends StatelessWidget {
  final String title;
  final double value;
  final String unit;
  final double progress;
  final IconData icon;
  final Color? color;
  final bool enabled;
  final bool compact;

  const TelemetryGaugeCard({
    super.key,
    required this.title,
    required this.value,
    required this.unit,
    required this.progress,
    required this.icon,
    this.color,
    this.enabled = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final gaugeColor = enabled
        ? (color ?? Theme.of(context).colorScheme.primary)
        : Theme.of(context).disabledColor;
    final ratio = progress.clamp(0.0, 1.0);

    return Card(
      margin: EdgeInsets.zero,
      color: enabled
          ? null
          : Theme.of(context).colorScheme.surfaceContainerLowest,
      child: Padding(
        padding: compact
            ? const EdgeInsets.all(6)
            : const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: compact ? 14 : 18, color: gaugeColor),
                SizedBox(width: compact ? 5 : 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: compact
                        ? Theme.of(context).textTheme.labelMedium
                        : Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                if (!enabled) Icon(Icons.power_off, size: compact ? 12 : 16),
              ],
            ),
            if (compact) const SizedBox(height: 4) else const Spacer(),
            Text(
              enabled
                  ? '${value.toStringAsFixed(value.abs() >= 100 ? 0 : 1)} $unit'
                  : 'Unavailable',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (compact
                          ? Theme.of(context).textTheme.titleMedium
                          : Theme.of(context).textTheme.headlineSmall)
                      ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              borderRadius: BorderRadius.circular(4),
              color: gaugeColor,
            ),
          ],
        ),
      ),
    );
  }
}

class TelemetryDisabledSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final String reason;

  const TelemetryDisabledSection({
    super.key,
    required this.title,
    required this.icon,
    required this.reason,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).disabledColor;
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: color),
                  ),
                  const SizedBox(height: 2),
                  Text(reason, style: TextStyle(color: color)),
                ],
              ),
            ),
            Icon(Icons.power_off, color: color),
          ],
        ),
      ),
    );
  }
}
