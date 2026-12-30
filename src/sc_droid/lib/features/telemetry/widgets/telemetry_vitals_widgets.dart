import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../generated/sc/game/telemetry/v1/types.pb.dart';
import '../dashboard_widget_sizing.dart';

class CompactVitalsGrid extends StatelessWidget {
  const CompactVitalsGrid({
    super.key,
    required this.vitals,
    required this.environment,
  });

  final ActorVitals? vitals;
  final ActorEnvironment? environment;

  @override
  Widget build(BuildContext context) => CompactTelemetryGrid(
    tiles: [
      for (final controlId in CompactVitalTile.controlIds)
        CompactVitalTile(
          controlId: controlId,
          vitals: vitals,
          environment: environment,
        ),
    ],
  );
}

class CompactVitalTile extends StatelessWidget {
  const CompactVitalTile({
    super.key,
    required this.controlId,
    required this.vitals,
    required this.environment,
  });

  static const controlIds = dashboardBioEnvControlIds;

  final String controlId;
  final ActorVitals? vitals;
  final ActorEnvironment? environment;

  @override
  Widget build(BuildContext context) {
    Widget gauge(String label, IconData icon, Gauge? value, Color color) {
      final current = value?.current;
      return CompactTelemetryTile(
        label: label,
        icon: icon,
        value: current == null
            ? '--'
            : current.toStringAsFixed(current >= 100 ? 0 : 1),
        color: color,
        progress: value == null || value.max <= 0
            ? null
            : (value.current / value.max).clamp(0.0, 1.0),
      );
    }

    final level = vitals?.intoxicationLevel.clamp(0, 3);
    final intoxicationColor = switch (level) {
      1 => Colors.yellow,
      2 => Colors.orange,
      3 => const Color(0xFFEF5A67),
      _ => CockpitPalette.of(context).muted,
    };
    final intoxicationLabel = switch (level) {
      0 => 'SOBER',
      1 => 'MILD',
      2 => 'INTOXICATED',
      3 => 'OVERDOSED',
      _ => '--',
    };
    return switch (controlId) {
      'health' => gauge(
        'HEALTH',
        Icons.favorite,
        vitals?.hasHealth() == true ? vitals!.health : null,
        const Color(0xFFEF5A67),
      ),
      'oxygen' => gauge(
        'OXYGEN',
        Icons.air,
        vitals?.hasOxygen() == true ? vitals!.oxygen : null,
        const Color(0xFF55C8F2),
      ),
      'heart_rate' => CompactTelemetryTile(
        label: 'HEART RATE',
        icon: Icons.monitor_heart,
        value: vitals?.hasHeartRate() == true
            ? '${vitals!.heartRate.toStringAsFixed(0)} bpm'
            : '--',
        color: const Color(0xFFEF5A67),
      ),
      'thirst' => gauge(
        'THIRST',
        Icons.water_drop,
        vitals?.hasThirst() == true ? vitals!.thirst : null,
        const Color(0xFF66A7FF),
      ),
      'hunger' => gauge(
        'HUNGER',
        Icons.restaurant,
        vitals?.hasHunger() == true ? vitals!.hunger : null,
        const Color(0xFFF2A65A),
      ),
      'intoxication_level' => CompactTelemetryTile(
        label: 'INTOXICATION',
        icon: Icons.science,
        value: level == null ? '--' : '$level/3 $intoxicationLabel',
        color: intoxicationColor,
        alert: level != null && level > 0,
        progress: level == null ? null : [0.0, 0.5, 0.75, 1.0][level],
      ),
      'body_temperature' => CompactTelemetryTile(
        label: 'BODY TEMP',
        icon: Icons.thermostat,
        value: vitals?.hasBodyTemperature() == true
            ? '${vitals!.bodyTemperature.current.toStringAsFixed(1)} C'
            : '--',
        color: const Color(0xFFF2A65A),
      ),
      'external_temperature' => CompactTelemetryTile(
        label: 'EXT. TEMP',
        icon: Icons.thermostat,
        value: environment?.hasExternalTemperature() == true
            ? '${environment!.externalTemperature.toStringAsFixed(1)} C'
            : '--',
        color: const Color(0xFFF2A65A),
      ),
      'ambient_radiation_rate' => CompactTelemetryTile(
        label: 'RADIATION',
        icon: Icons.radar,
        value: environment?.hasAmbientRadiationRate() == true
            ? '${environment!.ambientRadiationRate.toStringAsFixed(2)} rad'
            : '--',
        color: const Color(0xFFE0C34B),
      ),
      'breathable_atmosphere' => CompactTelemetryTile(
        label: 'ATMOS',
        icon: environment == null
            ? Icons.air
            : environment!.breathableAtmosphere
            ? Icons.check_circle
            : Icons.cancel,
        value: environment == null
            ? '--'
            : environment!.breathableAtmosphere
            ? 'SAFE'
            : 'NOT SAFE',
        color: environment == null
            ? CockpitPalette.of(context).muted
            : environment!.breathableAtmosphere
            ? CockpitPalette.of(context).accent
            : const Color(0xFFEF5A67),
        alert: environment != null && !environment!.breathableAtmosphere,
      ),
      'gravity' => CompactTelemetryTile(
        label: 'GRAVITY',
        icon: Icons.downloading,
        value: vitals?.hasGravity() == true
            ? '${vitals!.gravity.toStringAsFixed(2)} G'
            : '--',
        color: CockpitPalette.of(context).muted,
      ),
      'pressure' => CompactTelemetryTile(
        label: 'PRESSURE',
        icon: Icons.speed,
        value: vitals?.hasPressure() == true
            ? '${vitals!.pressure.toStringAsFixed(2)} atm'
            : '--',
        color: CockpitPalette.of(context).muted,
      ),
      _ => throw ArgumentError.value(
        controlId,
        'controlId',
        'Unknown BIO / ENV control',
      ),
    };
  }
}

class CompactTelemetryGrid extends StatelessWidget {
  const CompactTelemetryGrid({super.key, required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 5.0;
        final columns = ((constraints.maxWidth + spacing) / 83).floor().clamp(
          1,
          tiles.length,
        );
        final width =
            ((constraints.maxWidth - spacing * (columns - 1)) / columns).clamp(
              0.0,
              100.0,
            );
        return SingleChildScrollView(
          child: Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final tile in tiles)
                SizedBox(width: width, height: 64, child: tile),
            ],
          ),
        );
      },
    );
  }
}

class CompactTelemetryTile extends StatelessWidget {
  const CompactTelemetryTile({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.color,
    this.progress,
    this.alert = false,
  });

  final String label;
  final IconData icon;
  final String value;
  final Color color;
  final double? progress;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final palette = CockpitPalette.of(context);
    final displayColor = alert ? color : palette.telemetryColor(color);
    return Semantics(
      label: '$label: $value',
      child: Container(
        decoration: BoxDecoration(
          color: CockpitPalette.of(context).tile,
          borderRadius: BorderRadius.circular(
            CockpitPalette.of(context).radius,
          ),
          border: Border.all(color: displayColor.withValues(alpha: 0.35)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(icon, size: 16, color: displayColor),
                        const SizedBox(width: 3),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              label,
                              style: TextStyle(
                                color: CockpitPalette.of(context).muted,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value,
                        style: TextStyle(
                          color: displayColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (progress != null)
              SizedBox(
                width: 7,
                child: ColoredBox(
                  color: palette.screenControls
                      ? palette.background
                      : const Color(0xFF1A2A31),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor: progress,
                      widthFactor: 1,
                      child: ColoredBox(color: displayColor),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class TelemetryVitalGauge extends StatelessWidget {
  const TelemetryVitalGauge({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.max,
    required this.color,
  });

  final String label;
  final IconData icon;
  final double? value;
  final double? max;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = CockpitPalette.of(context);
    final displayColor = palette.telemetryColor(color);
    final progress = value == null || max == null || max! <= 0
        ? 0.0
        : (value! / max!).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: displayColor),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: palette.telemetryColor(const Color(0xFFA6BAC3)),
                  fontSize: 9,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                value == null
                    ? '--'
                    : value!.toStringAsFixed(value! >= 100 ? 0 : 1),
                style: TextStyle(
                  color: displayColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              color: displayColor,
              backgroundColor: palette.screenControls
                  ? palette.background
                  : const Color(0xFF1A2A31),
            ),
          ),
        ],
      ),
    );
  }
}

class TelemetryIntoxicationBar extends StatelessWidget {
  const TelemetryIntoxicationBar({super.key, required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final normalizedLevel = level.clamp(0, 3);
    final progress = switch (normalizedLevel) {
      0 => 0.0,
      1 => 0.50,
      2 => 0.75,
      _ => 1.0,
    };
    final color = switch (normalizedLevel) {
      0 => const Color(0xFF71858E),
      1 => Colors.yellow,
      2 => Colors.orange,
      _ => const Color(0xFFEF5A67),
    };
    final label = switch (normalizedLevel) {
      0 => 'SOBER',
      1 => 'MILD',
      2 => 'INTOXICATED',
      _ => 'OVERDOSED',
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final title = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.science, size: 13, color: color),
                  const SizedBox(width: 5),
                  Text(
                    'INTOXICATION',
                    style: TextStyle(
                      color: CockpitPalette.of(context)
                          .mutedColor(const Color(0xFFA6BAC3)),
                      fontSize: 9,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              );
              final status = Text(
                '$normalizedLevel / 3  $label',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [title, const SizedBox(height: 2), status],
              );
            },
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              color: color,
              backgroundColor: CockpitPalette.of(context).screenControls
                  ? CockpitPalette.of(context).background
                  : const Color(0xFF1A2A31),
            ),
          ),
        ],
      ),
    );
  }
}

class TelemetryMetricTile extends StatelessWidget {
  const TelemetryMetricTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.color,
    this.height = 54,
    this.alert = false,
    this.fitText = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? color;
  final double height;
  final bool alert;
  final bool fitText;

  @override
  Widget build(BuildContext context) {
    final palette = CockpitPalette.of(context);
    final tileColor = color == null
        ? palette.muted
        : alert
        ? color!
        : palette.telemetryColor(color!);
    Widget fit(Widget child) => fitText
        ? FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: child,
          )
        : child;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: CockpitPalette.of(context).tile,
        borderRadius: BorderRadius.circular(CockpitPalette.of(context).radius),
        border: Border.all(color: tileColor.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: tileColor),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                fit(
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: CockpitPalette.of(context).muted,
                      fontSize: 8,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                fit(
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: value == '--'
                          ? CockpitPalette.of(context).muted
                          : palette.telemetryColor(Colors.white),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TelemetryEnvironmentPanel extends StatelessWidget {
  const TelemetryEnvironmentPanel({
    super.key,
    required this.environment,
    this.gravity,
    this.pressure,
  });

  final ActorEnvironment? environment;
  final double? gravity;
  final double? pressure;

  @override
  Widget build(BuildContext context) {
    final breathable = environment?.breathableAtmosphere == true;
    final baseTiles = <TelemetryMetricTile>[
      TelemetryMetricTile(
        icon: Icons.thermostat,
        label: 'EXTERNAL TEMP',
        value: environment?.hasExternalTemperature() == true
            ? '${environment!.externalTemperature.toStringAsFixed(1)} C'
            : '--',
        color: const Color(0xFFF2A65A),
      ),
      TelemetryMetricTile(
        icon: Icons.radar,
        label: 'RADIATION',
        value: environment?.hasAmbientRadiationRate() == true
            ? '${environment!.ambientRadiationRate.toStringAsFixed(2)} rad'
            : '--',
        color: const Color(0xFFE0C34B),
      ),
      TelemetryMetricTile(
        icon: breathable ? Icons.check_circle : Icons.cancel,
        label: 'ATMOSPHERE',
        value: environment == null
            ? '--'
            : breathable
            ? 'BREATHABLE'
            : 'NOT BREATHABLE',
        color: environment == null
            ? null
            : breathable
            ? CockpitPalette.of(context).accent
            : const Color(0xFFEF5A67),
        alert: environment != null && !breathable,
      ),
    ];
    final extraTiles = <TelemetryMetricTile>[
      if (gravity != null)
        TelemetryMetricTile(
          icon: Icons.downloading,
          label: 'GRAVITY',
          value: '${gravity!.toStringAsFixed(2)} G',
        ),
      if (pressure != null)
        TelemetryMetricTile(
          icon: Icons.speed,
          label: 'PRESSURE',
          value: '${pressure!.toStringAsFixed(2)} atm',
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = (constraints.maxWidth - 12) / 3;
        final isFirstPerson = gravity != null || pressure != null;
        final tiles = isFirstPerson
            ? <TelemetryMetricTile>[...baseTiles, ...extraTiles]
            : baseTiles;
        return SingleChildScrollView(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var index = 0; index < tiles.length && index < 5; index++)
                SizedBox(
                  width: tileWidth,
                  child: TelemetryMetricTile(
                    icon: tiles[index].icon,
                    label: tiles[index].label,
                    value: tiles[index].value,
                    color: tiles[index].color,
                    height: 54,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
