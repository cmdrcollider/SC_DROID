import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

class DashboardInfoCard extends StatelessWidget {
  const DashboardInfoCard({
    super.key,
    required this.title,
    required this.icon,
    required this.value,
  });

  final String title;
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final enabled = value != 'Unavailable';
    final color = enabled
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).disabledColor;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: enabled ? null : Theme.of(context).disabledColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum DashboardStatusTone {
  neutral,
  positive,
  warning,
  critical,
  inactive,
  unavailable,
}

class DashboardStatusCard extends StatelessWidget {
  const DashboardStatusCard({
    super.key,
    required this.title,
    required this.icon,
    required this.value,
    this.tone = DashboardStatusTone.neutral,
  });

  final String title;
  final IconData icon;
  final String value;
  final DashboardStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      DashboardStatusTone.positive => CockpitPalette.of(
        context,
      ).telemetryColor(Colors.green),
      DashboardStatusTone.warning => Colors.amber,
      DashboardStatusTone.critical => Colors.red,
      DashboardStatusTone.inactive => Theme.of(context).disabledColor,
      DashboardStatusTone.unavailable => Theme.of(context).disabledColor,
      DashboardStatusTone.neutral => Theme.of(context).colorScheme.primary,
    };
    final indicator = switch (tone) {
      DashboardStatusTone.positive => Icons.check_circle,
      DashboardStatusTone.warning => Icons.warning_amber,
      DashboardStatusTone.critical => Icons.error,
      DashboardStatusTone.inactive => Icons.power_off,
      DashboardStatusTone.unavailable => Icons.help_outline,
      DashboardStatusTone.neutral => Icons.info_outline,
    };

    return Card(
      margin: EdgeInsets.zero,
      color: color.withValues(alpha: 0.07),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(
            CockpitPalette.of(context).radius,
          ),
          border: Border.all(color: color.withValues(alpha: 0.38)),
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(indicator, size: 18, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700, color: color),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
