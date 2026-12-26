import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../telemetry_formatters.dart';
import 'dashboard_info_card.dart';
import 'dashboard_control_metadata.dart';
import 'telemetry_shared_widgets.dart';

class VehicleControlCard extends StatelessWidget {
  const VehicleControlCard({
    super.key,
    required this.controlId,
    required this.frame,
    this.compactPower = false,
    this.compactPowerActionable = false,
    this.onCompactPowerPressed,
    this.compactPowerActionHint,
  });

  final String controlId;
  final TelemetryStreamResponse frame;
  final bool compactPower;
  final bool compactPowerActionable;
  final VoidCallback? onCompactPowerPressed;
  final String? compactPowerActionHint;

  @override
  Widget build(BuildContext context) {
    final metadata = metadataFor(controlId);
    final title = metadata.name;
    final icon = metadata.icon;
    final vehicle = frame.hasVehicle() && frame.vehicle.hasState()
        ? frame.vehicle.state
        : null;
    if (vehicle == null) {
      if (compactPower) {
        return _CompactPowerIndicator(
          label: title,
          abbreviation: _powerAbbreviation(controlId),
          value: 'Unavailable',
          color: CockpitPalette.of(context).muted,
          actionable: compactPowerActionable,
          onPressed: onCompactPowerPressed,
          actionHint: compactPowerActionHint,
        );
      }
      return TelemetryGaugeCard(
        title: title,
        value: 0,
        unit: '',
        progress: 0,
        icon: icon,
        enabled: false,
        compact: true,
      );
    }

    if (vehicle.hasFlight() && vehicle.flight.hasInstruments()) {
      final instruments = vehicle.flight.instruments;
      switch (controlId) {
        case 'speed':
          if (instruments.hasSpeed()) {
            return TelemetryGaugeCard(
              title: title,
              value: instruments.speed,
              unit: 'm/s',
              progress: normalizedValue(instruments.speed, 250),
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'altitude':
          if (instruments.hasAltitude()) {
            return TelemetryGaugeCard(
              title: title,
              value: instruments.altitude,
              unit: 'm',
              progress: normalizedValue(instruments.altitude, 5000),
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'vertical-speed':
          if (instruments.hasVerticalSpeedIndicator()) {
            return TelemetryGaugeCard(
              title: title,
              value: instruments.verticalSpeedIndicator,
              unit: 'm/s',
              progress: normalizedValue(
                instruments.verticalSpeedIndicator.abs(),
                100,
              ),
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'heading':
          if (instruments.hasHeading()) {
            return TelemetryGaugeCard(
              title: title,
              value: instruments.heading,
              unit: 'deg',
              progress: normalizedValue(instruments.heading, 360),
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'hydrogen':
          if (instruments.hasHydrogenFuel()) {
            return TelemetryGaugeCard(
              title: title,
              value: instruments.hydrogenFuel * 100,
              unit: '%',
              progress: instruments.hydrogenFuel,
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'quantum-fuel':
          if (instruments.hasQuantumFuel()) {
            return TelemetryGaugeCard(
              title: title,
              value: instruments.quantumFuel * 100,
              unit: '%',
              progress: instruments.quantumFuel,
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'g-meter':
          if (instruments.hasGMeter()) {
            return TelemetryGaugeCard(
              title: title,
              value: instruments.gMeter.current,
              unit: 'G',
              progress: instruments.gMeter.max > 0
                  ? instruments.gMeter.current / instruments.gMeter.max
                  : 0,
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'radar-altitude':
          if (instruments.hasRadarAltitude()) {
            return TelemetryGaugeCard(
              title: title,
              value: instruments.radarAltitude,
              unit: 'm',
              progress: normalizedValue(instruments.radarAltitude, 5000),
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'atmospheric-density':
          if (instruments.hasAtmosphericDensity()) {
            return TelemetryGaugeCard(
              title: title,
              value: instruments.atmosphericDensity,
              unit: 'kg/m3',
              progress: 0,
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'boost-engaged':
          if (instruments.hasBoost()) {
            return DashboardStatusCard(
              title: title,
              icon: icon,
              value: instruments.boost.engaged ? 'Engaged' : 'Idle',
              tone: instruments.boost.engaged
                  ? DashboardStatusTone.positive
                  : DashboardStatusTone.inactive,
            );
          }
          break;
        case 'boost-output':
          if (instruments.hasBoost()) {
            final output = instruments.boost.output.clamp(0.0, 1.0);
            return TelemetryGaugeCard(
              title: title,
              value: output * 100,
              unit: '%',
              progress: output,
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'boost-reserves':
          if (instruments.hasBoost()) {
            final reserves = instruments.boost.reserves.clamp(0.0, 1.0);
            return TelemetryGaugeCard(
              title: title,
              value: reserves * 100,
              unit: '%',
              progress: reserves,
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'boost-critical':
          if (instruments.hasBoost()) {
            return DashboardStatusCard(
              title: title,
              icon: icon,
              value: instruments.boost.critical ? 'Critical' : 'Normal',
              tone: instruments.boost.critical
                  ? DashboardStatusTone.critical
                  : DashboardStatusTone.positive,
            );
          }
          break;
      }
    }

    switch (controlId) {
      case 'vehicle-health':
        if (vehicle.hasHealth()) {
          return TelemetryGaugeCard(
            title: title,
            value: vehicle.health * 100,
            unit: '%',
            progress: vehicle.health,
            icon: icon,
            compact: true,
          );
        }
        break;
      case 'shields':
        if (vehicle.hasShields()) {
          return TelemetryGaugeCard(
            title: title,
            value: vehicle.shields.level * 100,
            unit: '%',
            progress: vehicle.shields.level,
            icon: icon,
            compact: true,
          );
        }
        break;
      case 'shields-faces':
        if (vehicle.hasShields()) {
          final faces = vehicle.shields.faces
              .map((face) => '${(face * 100).toStringAsFixed(0)}%')
              .join(', ');
          return DashboardInfoCard(
            title: title,
            icon: icon,
            value: faces.isEmpty ? 'Unavailable' : faces,
          );
        }
        break;
      case 'master-mode':
        if (vehicle.hasMasterMode()) {
          return DashboardStatusCard(
            title: title,
            icon: icon,
            value: telemetryEnumName(vehicle.masterMode.mode),
            tone: DashboardStatusTone.neutral,
          );
        }
        break;
      case 'spooled':
        if (vehicle.hasMasterMode()) {
          return DashboardStatusCard(
            title: title,
            icon: icon,
            value: vehicle.masterMode.spooled ? 'Spooled' : 'Not spooled',
            tone: vehicle.masterMode.spooled
                ? DashboardStatusTone.positive
                : DashboardStatusTone.inactive,
          );
        }
        break;
      case 'lights':
        return DashboardStatusCard(
          title: title,
          icon: icon,
          value: vehicle.lightsEnabled ? 'On' : 'Off',
          tone: vehicle.lightsEnabled
              ? DashboardStatusTone.positive
              : DashboardStatusTone.inactive,
        );
      case 'vehicle-name':
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: vehicle.hasName() ? vehicle.name : 'Unavailable',
        );
      case 'vehicle-class':
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: vehicle.hasClassName() ? vehicle.className : 'Unavailable',
        );
      case 'vehicle-manufacturer':
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: vehicle.hasManufacturer()
              ? vehicle.manufacturer
              : 'Unavailable',
        );
      case 'vehicle-type':
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: telemetryEnumName(vehicle.type),
        );
      case 'doors':
      case 'doors-open':
        if (vehicle.hasDoors()) {
          return DashboardStatusCard(
            title: title,
            icon: icon,
            value: telemetryEnumName(vehicle.doors.openState),
            tone: telemetryEnumName(vehicle.doors.openState).contains('OPENED')
                ? DashboardStatusTone.warning
                : DashboardStatusTone.positive,
          );
        }
        break;
      case 'doors-lock':
        if (vehicle.hasDoors()) {
          return DashboardStatusCard(
            title: title,
            icon: icon,
            value: telemetryEnumName(vehicle.doors.lockState),
            tone: telemetryEnumName(vehicle.doors.lockState).contains('LOCKED')
                ? DashboardStatusTone.positive
                : DashboardStatusTone.warning,
          );
        }
        break;
      case 'powerplants':
      case 'engines':
      case 'power-weapons':
      case 'coolers':
      case 'life-support':
      case 'gravity-generators':
      case 'power-sensors':
      case 'shield-generators':
      case 'shield-emitter':
        if (vehicle.hasPower()) {
          final power = vehicle.power;
          final active = switch (controlId) {
            'powerplants' => power.powerplants,
            'engines' => power.engines,
            'power-weapons' => power.weapons,
            'coolers' => power.coolers,
            'life-support' => power.lifeSupport,
            'gravity-generators' => power.gravityGenerators,
            'power-sensors' => power.sensors,
            'shield-generators' => power.shieldGenerators,
            _ => power.shieldEmitters,
          };
          if (compactPower) {
            return _CompactPowerIndicator(
              label: title,
              abbreviation: _powerAbbreviation(controlId),
              value: active ? 'On' : 'Off',
              color: active
                  ? CockpitPalette.of(context).accent
                  : CockpitPalette.of(context).muted,
              actionable: compactPowerActionable,
              onPressed: onCompactPowerPressed,
              actionHint: compactPowerActionHint,
            );
          }
          return DashboardStatusCard(
            title: title,
            icon: icon,
            value: active ? 'On' : 'Off',
            tone: active
                ? DashboardStatusTone.positive
                : DashboardStatusTone.inactive,
          );
        }
        break;
      case 'quantum':
        if (vehicle.hasQuantumTravel()) {
          return DashboardStatusCard(
            title: title,
            icon: icon,
            value: telemetryEnumName(vehicle.quantumTravel.state),
            tone: switch (telemetryEnumName(vehicle.quantumTravel.state)) {
              'TRAVELING' => DashboardStatusTone.positive,
              'ALIGNING' => DashboardStatusTone.warning,
              'COOLDOWN' => DashboardStatusTone.warning,
              'OFF' => DashboardStatusTone.inactive,
              _ => DashboardStatusTone.neutral,
            },
          );
        }
        break;
      case 'quantum-spool':
        if (vehicle.hasQuantumTravel()) {
          return TelemetryGaugeCard(
            title: title,
            value: vehicle.quantumTravel.spoolRatio * 100,
            unit: '%',
            progress: vehicle.quantumTravel.spoolRatio.clamp(0.0, 1.0),
            icon: icon,
            compact: true,
          );
        }
        break;
      case 'quantum-calibration':
        if (vehicle.hasQuantumTravel()) {
          return TelemetryGaugeCard(
            title: title,
            value: vehicle.quantumTravel.calibrationRatio * 100,
            unit: '%',
            progress: vehicle.quantumTravel.calibrationRatio.clamp(0.0, 1.0),
            icon: icon,
            compact: true,
          );
        }
        break;
      case 'quantum-destination':
        if (vehicle.hasQuantumTravel() &&
            vehicle.quantumTravel.hasDestination()) {
          return DashboardInfoCard(
            title: title,
            icon: icon,
            value: vehicle.quantumTravel.destination.displayName,
          );
        }
        break;
      case 'quantum-eta':
        if (vehicle.hasQuantumTravel() &&
            vehicle.quantumTravel.hasEtaSeconds()) {
          return DashboardInfoCard(
            title: title,
            icon: icon,
            value: '${vehicle.quantumTravel.etaSeconds.toStringAsFixed(1)} s',
          );
        }
        break;
      case 'quantum-distance':
        if (vehicle.hasQuantumTravel() &&
            vehicle.quantumTravel.hasRemainingDistanceM()) {
          return DashboardInfoCard(
            title: title,
            icon: icon,
            value:
                '${vehicle.quantumTravel.remainingDistanceM.toStringAsFixed(0)} m',
          );
        }
        break;
      case 'flight-landed':
      case 'flight-gear':
      case 'flight-vtol':
      case 'flight-transformation':
        if (vehicle.hasFlight()) {
          final flight = vehicle.flight.state;
          final value = switch (controlId) {
            'flight-landed' => flight.isLanded ? 'Landed' : 'Airborne',
            'flight-gear' =>
              flight.hasGear() ? telemetryEnumName(flight.gear) : 'Unavailable',
            'flight-vtol' =>
              flight.hasVtol() ? telemetryEnumName(flight.vtol) : 'Unavailable',
            _ =>
              flight.hasTransformation()
                  ? telemetryEnumName(flight.transformation)
                  : 'Unavailable',
          };
          return DashboardInfoCard(title: title, icon: icon, value: value);
        }
        break;
      case 'flight-coupled':
      case 'flight-esp':
      case 'flight-gravity':
      case 'flight-gsafe':
      case 'flight-cruise':
      case 'flight-speed-limiter':
      case 'flight-proximity':
      case 'flight-stability':
      case 'flight-core':
      case 'flight-wind':
        if (vehicle.hasFlight() && vehicle.flight.hasSettings()) {
          final settings = vehicle.flight.settings;
          final availability = switch (controlId) {
            'flight-coupled' => settings.ifcsCoupled,
            'flight-esp' => settings.ifcsEsp,
            'flight-gravity' => settings.ifcsGravityCompensation,
            'flight-gsafe' => settings.ifcsGSafe,
            'flight-cruise' => settings.ifcsCruiseMode,
            'flight-speed-limiter' => settings.ifcsSpeedLimiter,
            'flight-proximity' => settings.ifcsProximityAssist,
            'flight-stability' => settings.ifcsStability,
            'flight-core' => settings.ifcsCore,
            _ => settings.ifcsWindCompensation,
          };
          final value = !availability.enabled
              ? 'Unavailable'
              : availability.active
              ? 'Active'
              : 'Inactive';
          return DashboardStatusCard(
            title: title,
            icon: icon,
            value: value,
            tone: !availability.enabled
                ? DashboardStatusTone.unavailable
                : availability.active
                ? DashboardStatusTone.positive
                : DashboardStatusTone.inactive,
          );
        }
        break;
      case 'annunciator-pwr':
      case 'annunciator-wpn':
      case 'annunciator-thr':
      case 'annunciator-shld':
      case 'annunciator-cool':
      case 'annunciator-qdrv':
      case 'annunciator-radr':
      case 'annunciator-prox':
      case 'annunciator-hit':
      case 'annunciator-misl':
        if (vehicle.hasAnnunciators()) {
          final annunciator = vehicle.annunciators;
          final state = switch (controlId) {
            'annunciator-pwr' => annunciator.pwr,
            'annunciator-wpn' => annunciator.wpn,
            'annunciator-thr' => annunciator.thr,
            'annunciator-shld' => annunciator.shld,
            'annunciator-cool' => annunciator.cool,
            'annunciator-qdrv' => annunciator.qdrv,
            'annunciator-radr' => annunciator.radr,
            'annunciator-prox' => annunciator.prox,
            'annunciator-hit' => annunciator.hit,
            _ => annunciator.misl,
          };
          final text = telemetryEnumName(state);
          final normalized = text.toUpperCase();
          final tone = normalized.contains('OFF')
              ? DashboardStatusTone.inactive
              : normalized.contains('NOMINAL')
              ? DashboardStatusTone.positive
              : normalized.contains('MAJOR')
              ? DashboardStatusTone.critical
              : normalized.contains('MINOR') || normalized.contains('FLASH')
              ? DashboardStatusTone.warning
              : DashboardStatusTone.neutral;
          return DashboardStatusCard(
            title: title,
            icon: icon,
            value: text,
            tone: tone,
          );
        }
        break;
    }

    if (compactPower) {
      return _CompactPowerIndicator(
        label: title,
        abbreviation: _powerAbbreviation(controlId),
        value: 'Unavailable',
        color: CockpitPalette.of(context).muted,
        actionable: compactPowerActionable,
        onPressed: onCompactPowerPressed,
        actionHint: compactPowerActionHint,
      );
    }

    return TelemetryGaugeCard(
      title: title,
      value: 0,
      unit: '',
      progress: 0,
      icon: icon,
      enabled: false,
      compact: true,
    );
  }
}

String _powerAbbreviation(String controlId) => switch (controlId) {
  'powerplants' => 'PWR',
  'engines' => 'THR',
  'power-weapons' => 'WPN',
  'coolers' => 'COOL',
  'life-support' => 'LIFE',
  'gravity-generators' => 'GRAV',
  'power-sensors' => 'RADR',
  'shield-generators' => 'SHLD',
  'shield-emitter' => 'EMIT',
  _ => controlId,
};

class _CompactPowerIndicator extends StatelessWidget {
  const _CompactPowerIndicator({
    required this.label,
    required this.abbreviation,
    required this.value,
    required this.color,
    required this.actionable,
    this.onPressed,
    this.actionHint,
  });

  final String label;
  final String abbreviation;
  final String value;
  final Color color;
  final bool actionable;
  final VoidCallback? onPressed;
  final String? actionHint;

  @override
  Widget build(BuildContext context) {
    final description = '$label: $value';
    final content = Container(
      decoration: BoxDecoration(
        color: CockpitPalette.of(context).tile,
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: color.withValues(alpha: 0.72)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              abbreviation,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                decoration: onPressed == null ? null : TextDecoration.underline,
              ),
            ),
            Text(value, style: TextStyle(color: color, fontSize: 8)),
          ],
        ),
      ),
    );
    return Tooltip(
      message: actionHint == null ? description : '$description\n$actionHint',
      child: Semantics(
        label: description,
        hint: actionHint,
        button: actionable,
        enabled: actionable ? onPressed != null : null,
        onTap: onPressed,
        excludeSemantics: true,
        child: actionable ? InkWell(onTap: onPressed, child: content) : content,
      ),
    );
  }
}
