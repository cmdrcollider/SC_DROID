import 'package:material_ui/material_ui.dart';

import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../../../generated/sc/game/telemetry/v1/types.pb.dart';
import 'dashboard_info_card.dart';
import 'dashboard_control_metadata.dart';
import 'telemetry_shared_widgets.dart';
import 'telemetry_vitals_widgets.dart';

class ActorControlCard extends StatelessWidget {
  const ActorControlCard({
    super.key,
    required this.controlId,
    required this.frame,
  });

  final String controlId;
  final TelemetryStreamResponse frame;

  @override
  Widget build(BuildContext context) {
    final metadata = metadataFor(controlId);
    final title = metadata.name;
    final icon = metadata.icon;
    final actor = frame.hasActor() ? frame.actor : null;
    if (actor == null) {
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

    final vitals = actor.vitals;
    switch (controlId) {
      case 'health':
      case 'oxygen':
      case 'hunger':
      case 'thirst':
        Gauge? gauge;
        if (controlId == 'health') {
          gauge = vitals.hasHealth() ? vitals.health : null;
        }
        if (controlId == 'oxygen') {
          gauge = vitals.hasOxygen() ? vitals.oxygen : null;
        }
        if (controlId == 'hunger') {
          gauge = vitals.hasHunger() ? vitals.hunger : null;
        }
        if (controlId == 'thirst') {
          gauge = vitals.hasThirst() ? vitals.thirst : null;
        }
        if (gauge != null) {
          return TelemetryGaugeCard(
            title: title,
            value: gauge.current,
            unit: '',
            progress: gauge.max > 0 ? gauge.current / gauge.max : 0,
            icon: icon,
            compact: true,
          );
        }
        break;
      case 'heart_rate':
        if (vitals.hasHeartRate()) {
          return TelemetryGaugeCard(
            title: title,
            value: vitals.heartRate,
            unit: 'bpm',
            progress: vitals.heartRate / 200,
            icon: icon,
            compact: true,
          );
        }
        break;
      case 'body_temperature':
        if (vitals.hasBodyTemperature()) {
          return TelemetryGaugeCard(
            title: title,
            value: vitals.bodyTemperature.current,
            unit: 'C',
            progress: vitals.bodyTemperature.current / 45,
            icon: icon,
            compact: true,
          );
        }
        break;
      case 'gravity':
        if (vitals.hasGravity()) {
          return TelemetryGaugeCard(
            title: title,
            value: vitals.gravity,
            unit: 'G',
            progress: vitals.gravity,
            icon: icon,
            compact: true,
          );
        }
        break;
      case 'pressure':
        if (vitals.hasPressure()) {
          return TelemetryGaugeCard(
            title: title,
            value: vitals.pressure,
            unit: 'atm',
            progress: vitals.pressure,
            icon: icon,
            compact: true,
          );
        }
        break;
      case 'intoxication_level':
        if (vitals.hasIntoxicationLevel()) {
          return TelemetryIntoxicationBar(level: vitals.intoxicationLevel);
        }
        break;
      case 'location':
        final location =
            actor.state.hasLocation() &&
                actor.state.location.hierarchy.isNotEmpty
            ? actor.state.location.hierarchy.last.displayName
            : 'Unavailable';
        return DashboardInfoCard(title: title, icon: icon, value: location);
      case 'jurisdiction':
        final jurisdiction =
            actor.state.hasLocation() && actor.state.location.hasJurisdiction()
            ? actor.state.location.jurisdiction.displayName
            : 'Unavailable';
        return DashboardInfoCard(title: title, icon: icon, value: jurisdiction);
      case 'armistice_zone':
        final value = actor.state.hasLocation()
            ? actor.state.location.armisticeZone
                  ? 'Active'
                  : 'Inactive'
            : 'Unavailable';
        return DashboardStatusCard(
          title: title,
          icon: icon,
          value: value,
          tone: actor.state.hasLocation() && actor.state.location.armisticeZone
              ? DashboardStatusTone.positive
              : value == 'Inactive'
              ? DashboardStatusTone.inactive
              : DashboardStatusTone.unavailable,
        );
      case 'external_temperature':
        final environment = actor.environment;
        final value = environment.hasExternalTemperature()
            ? '${environment.externalTemperature.toStringAsFixed(1)} C'
            : 'Unavailable';
        return DashboardInfoCard(title: title, icon: icon, value: value);
      case 'ambient_radiation_rate':
        final environment = actor.environment;
        final value = environment.hasAmbientRadiationRate()
            ? '${environment.ambientRadiationRate.toStringAsFixed(2)} rad'
            : 'Unavailable';
        return DashboardInfoCard(title: title, icon: icon, value: value);
      case 'breathable_atmosphere':
        return DashboardStatusCard(
          title: title,
          icon: icon,
          value: actor.environment.breathableAtmosphere
              ? 'Breathable'
              : 'Not breathable',
          tone: actor.environment.breathableAtmosphere
              ? DashboardStatusTone.positive
              : DashboardStatusTone.critical,
        );
      case 'actor-locomotion':
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: actor.state.locomotion.name,
        );
      case 'actor-crew-role':
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: actor.state.crewRole.name,
        );
      case 'actor-seat':
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: actor.state.seatName.isEmpty
              ? 'Unavailable'
              : actor.state.seatName,
        );
      case 'actor-uec':
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: actor.state.uecBalance.toString(),
        );
      case 'actor-operator':
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: actor.state.hasOperatorMode()
              ? actor.state.operatorMode.name
              : 'Unavailable',
        );
      case 'actor-crime-stat':
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: actor.state.crimeStat.toString(),
        );
      case 'actor-player-name':
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: actor.state.playerName.isEmpty
              ? 'Unavailable'
              : actor.state.playerName,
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
