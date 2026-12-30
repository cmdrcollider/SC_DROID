import 'package:material_ui/material_ui.dart';

import '../dashboard_weapon_settings.dart';
import '../dashboard_emotes.dart';
import 'dashboard_control_catalog.dart';
import 'systems_dashboard_panel.dart';

enum DashboardWidgetKind {
  gauge,
  metric,
  status,
  text,
  boolean,
  collection,
  action,
}

class DashboardControlMetadata {
  const DashboardControlMetadata({
    required this.name,
    required this.kind,
    required this.icon,
    this.description,
    this.unit,
    this.max,
  });

  final String name;
  final DashboardWidgetKind kind;
  final IconData icon;
  final String? description;
  final String? unit;
  final double? max;
}

const dashboardControlMetadata = <String, DashboardControlMetadata>{
  'weapon-settings-status': DashboardControlMetadata(
    name: 'Weapon Settings Status',
    kind: DashboardWidgetKind.status,
    icon: Icons.tune,
  ),
  'countermeasure-decoy': DashboardControlMetadata(
    name: 'Decoy Count',
    kind: DashboardWidgetKind.metric,
    icon: Icons.scatter_plot,
  ),
  'countermeasure-noise': DashboardControlMetadata(
    name: 'Noise Count',
    kind: DashboardWidgetKind.metric,
    icon: Icons.scatter_plot,
  ),
  'contract-deadline': DashboardControlMetadata(
    name: 'Contract Deadline',
    kind: DashboardWidgetKind.text,
    icon: Icons.schedule,
  ),
  'contract-progress': DashboardControlMetadata(
    name: 'Contract Progress',
    kind: DashboardWidgetKind.text,
    icon: Icons.task_alt,
  ),
  'health': DashboardControlMetadata(
    name: 'Health',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.favorite,
  ),
  'oxygen': DashboardControlMetadata(
    name: 'Oxygen',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.air,
  ),
  'hunger': DashboardControlMetadata(
    name: 'Hunger',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.restaurant,
    description: 'Decreases over time and is replenished by eating',
  ),
  'thirst': DashboardControlMetadata(
    name: 'Thirst',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.water_drop,
    description: 'Hydration level replenished by drinking',
  ),
  'body_temperature': DashboardControlMetadata(
    name: 'Body Temperature',
    kind: DashboardWidgetKind.metric,
    icon: Icons.thermostat,
    unit: 'C',
  ),
  'heart_rate': DashboardControlMetadata(
    name: 'Heart Rate',
    kind: DashboardWidgetKind.metric,
    icon: Icons.monitor_heart,
    unit: 'bpm',
    max: 200,
  ),
  'gravity': DashboardControlMetadata(
    name: 'Gravity',
    kind: DashboardWidgetKind.metric,
    icon: Icons.downloading,
    unit: 'G',
  ),
  'pressure': DashboardControlMetadata(
    name: 'Pressure',
    kind: DashboardWidgetKind.metric,
    icon: Icons.speed,
    unit: 'atm',
  ),
  'intoxication_level': DashboardControlMetadata(
    name: 'Intoxication',
    kind: DashboardWidgetKind.status,
    icon: Icons.science,
    description: '0 sober, 1 mildly intoxicated, 2 intoxicated, 3 overdosed',
  ),
  'external_temperature': DashboardControlMetadata(
    name: 'External Temperature',
    kind: DashboardWidgetKind.metric,
    icon: Icons.thermostat,
    unit: 'C',
  ),
  'ambient_radiation_rate': DashboardControlMetadata(
    name: 'Ambient Radiation',
    kind: DashboardWidgetKind.metric,
    icon: Icons.radar,
    unit: 'rad',
  ),
  'breathable_atmosphere': DashboardControlMetadata(
    name: 'Breathable Atmosphere',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.air,
  ),
  'location': DashboardControlMetadata(
    name: 'Location',
    kind: DashboardWidgetKind.text,
    icon: Icons.location_on,
  ),
  'jurisdiction': DashboardControlMetadata(
    name: 'Jurisdiction',
    kind: DashboardWidgetKind.text,
    icon: Icons.gavel,
  ),
  'armistice_zone': DashboardControlMetadata(
    name: 'Armistice Zone',
    kind: DashboardWidgetKind.status,
    icon: Icons.shield,
  ),
  'actor-locomotion': DashboardControlMetadata(
    name: 'Locomotion',
    kind: DashboardWidgetKind.status,
    icon: Icons.directions_walk,
  ),
  'actor-crew-role': DashboardControlMetadata(
    name: 'Crew Role',
    kind: DashboardWidgetKind.status,
    icon: Icons.groups,
  ),
  'actor-seat': DashboardControlMetadata(
    name: 'Seat',
    kind: DashboardWidgetKind.text,
    icon: Icons.event_seat,
  ),
  'actor-uec': DashboardControlMetadata(
    name: 'UEC Balance',
    kind: DashboardWidgetKind.metric,
    icon: Icons.paid,
    unit: 'UEC',
  ),
  'actor-operator': DashboardControlMetadata(
    name: 'Operator Mode',
    kind: DashboardWidgetKind.status,
    icon: Icons.tune,
  ),
  'actor-crime-stat': DashboardControlMetadata(
    name: 'CrimeStat',
    kind: DashboardWidgetKind.metric,
    icon: Icons.gavel,
  ),
  'actor-player-name': DashboardControlMetadata(
    name: 'Player',
    kind: DashboardWidgetKind.text,
    icon: Icons.person,
  ),
  'speed': DashboardControlMetadata(
    name: 'Speed',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.speed,
    unit: 'm/s',
    max: 250,
  ),
  'altitude': DashboardControlMetadata(
    name: 'Altitude',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.flight,
    unit: 'm',
    max: 5000,
  ),
  'vertical-speed': DashboardControlMetadata(
    name: 'Vertical Speed',
    kind: DashboardWidgetKind.metric,
    icon: Icons.vertical_align_center,
    unit: 'm/s',
    max: 100,
  ),
  'heading': DashboardControlMetadata(
    name: 'Heading',
    kind: DashboardWidgetKind.metric,
    icon: Icons.explore,
    unit: 'deg',
    max: 360,
  ),
  'hydrogen': DashboardControlMetadata(
    name: 'Hydrogen Fuel',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.local_gas_station,
    unit: '%',
    max: 100,
  ),
  'quantum-fuel': DashboardControlMetadata(
    name: 'Quantum Fuel',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.propane,
    unit: '%',
    max: 100,
  ),
  'g-meter': DashboardControlMetadata(
    name: 'G Meter',
    kind: DashboardWidgetKind.metric,
    icon: Icons.speed,
    unit: 'G',
  ),
  'radar-altitude': DashboardControlMetadata(
    name: 'Radar Altitude',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.height,
    unit: 'm',
    max: 5000,
  ),
  'atmospheric-density': DashboardControlMetadata(
    name: 'Atmospheric Density',
    kind: DashboardWidgetKind.metric,
    icon: Icons.cloud,
    unit: 'kg/m3',
  ),
  'boost-engaged': DashboardControlMetadata(
    name: 'Afterburner Engaged',
    kind: DashboardWidgetKind.status,
    icon: Icons.rocket_launch,
  ),
  'boost-output': DashboardControlMetadata(
    name: 'Afterburner Output',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.speed,
    unit: '%',
    max: 100,
  ),
  'boost-reserves': DashboardControlMetadata(
    name: 'Afterburner Reserves',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.battery_full,
    unit: '%',
    max: 100,
  ),
  'boost-critical': DashboardControlMetadata(
    name: 'Afterburner Critical',
    kind: DashboardWidgetKind.status,
    icon: Icons.warning,
  ),
  'vehicle-health': DashboardControlMetadata(
    name: 'Vehicle Health',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.health_and_safety,
    unit: '%',
    max: 100,
  ),
  'shields': DashboardControlMetadata(
    name: 'Shields',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.shield,
    unit: '%',
    max: 100,
  ),
  'shields-faces': DashboardControlMetadata(
    name: 'Shield Faces',
    kind: DashboardWidgetKind.metric,
    icon: Icons.shield_moon,
  ),
  'master-mode': DashboardControlMetadata(
    name: 'Master Mode',
    kind: DashboardWidgetKind.status,
    icon: Icons.tune,
  ),
  'spooled': DashboardControlMetadata(
    name: 'Master Mode Spooled',
    kind: DashboardWidgetKind.status,
    icon: Icons.sync,
  ),
  'lights': DashboardControlMetadata(
    name: 'Exterior Lights',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.lightbulb,
  ),
  'vehicle-name': DashboardControlMetadata(
    name: 'Vehicle',
    kind: DashboardWidgetKind.text,
    icon: Icons.directions_boat,
  ),
  'vehicle-class': DashboardControlMetadata(
    name: 'Vehicle Class',
    kind: DashboardWidgetKind.text,
    icon: Icons.category,
  ),
  'vehicle-manufacturer': DashboardControlMetadata(
    name: 'Manufacturer',
    kind: DashboardWidgetKind.text,
    icon: Icons.factory,
  ),
  'vehicle-type': DashboardControlMetadata(
    name: 'Vehicle Type',
    kind: DashboardWidgetKind.status,
    icon: Icons.toys,
  ),
  'doors': DashboardControlMetadata(
    name: 'Doors',
    kind: DashboardWidgetKind.status,
    icon: Icons.door_front_door,
  ),
  'doors-open': DashboardControlMetadata(
    name: 'Door State',
    kind: DashboardWidgetKind.status,
    icon: Icons.door_front_door,
  ),
  'doors-lock': DashboardControlMetadata(
    name: 'Door Lock',
    kind: DashboardWidgetKind.status,
    icon: Icons.lock,
  ),
  'quantum': DashboardControlMetadata(
    name: 'Quantum Travel',
    kind: DashboardWidgetKind.status,
    icon: Icons.blur_circular,
  ),
  'quantum-spool': DashboardControlMetadata(
    name: 'Quantum Spool',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.donut_large,
    unit: '%',
    max: 100,
  ),
  'quantum-calibration': DashboardControlMetadata(
    name: 'Quantum Calibration',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.tune,
    unit: '%',
    max: 100,
  ),
  'quantum-destination': DashboardControlMetadata(
    name: 'Quantum Destination',
    kind: DashboardWidgetKind.text,
    icon: Icons.place,
  ),
  'quantum-eta': DashboardControlMetadata(
    name: 'Quantum ETA',
    kind: DashboardWidgetKind.metric,
    icon: Icons.timer,
    unit: 's',
  ),
  'quantum-distance': DashboardControlMetadata(
    name: 'Distance Remaining',
    kind: DashboardWidgetKind.metric,
    icon: Icons.route,
    unit: 'm',
  ),
  'powerplants': DashboardControlMetadata(
    name: 'Powerplants',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.electrical_services,
  ),
  'engines': DashboardControlMetadata(
    name: 'Main Engines',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.settings,
  ),
  'power-weapons': DashboardControlMetadata(
    name: 'Weapon Power',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.gps_fixed,
  ),
  'coolers': DashboardControlMetadata(
    name: 'Coolers',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.ac_unit,
  ),
  'life-support': DashboardControlMetadata(
    name: 'Life Support',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.favorite,
  ),
  'gravity-generators': DashboardControlMetadata(
    name: 'Gravity Generators',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.downloading,
  ),
  'power-sensors': DashboardControlMetadata(
    name: 'Sensors',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.radar,
  ),
  'shield-generators': DashboardControlMetadata(
    name: 'Shield Generators',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.shield,
  ),
  'shield-emitter': DashboardControlMetadata(
    name: 'Shield Emitters',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.radio,
  ),
  'contract-revision': DashboardControlMetadata(
    name: 'Contract Revision',
    kind: DashboardWidgetKind.metric,
    icon: Icons.sync,
  ),
  'contract-title': DashboardControlMetadata(
    name: 'Contract',
    kind: DashboardWidgetKind.text,
    icon: Icons.description,
  ),
  'contract-giver': DashboardControlMetadata(
    name: 'Contract Giver',
    kind: DashboardWidgetKind.text,
    icon: Icons.person,
  ),
  'contract-objective': DashboardControlMetadata(
    name: 'Current Objective',
    kind: DashboardWidgetKind.text,
    icon: Icons.flag,
  ),
  'contract-completed': DashboardControlMetadata(
    name: 'Objectives Completed',
    kind: DashboardWidgetKind.metric,
    icon: Icons.done,
  ),
  'contract-total': DashboardControlMetadata(
    name: 'Objectives Total',
    kind: DashboardWidgetKind.metric,
    icon: Icons.list,
  ),
  'weapon-preset-index': DashboardControlMetadata(
    name: 'Active Preset Index',
    kind: DashboardWidgetKind.metric,
    icon: Icons.format_list_numbered,
  ),
  'weapon-preset-name': DashboardControlMetadata(
    name: 'Active Preset',
    kind: DashboardWidgetKind.text,
    icon: Icons.list,
  ),
  'weapon-status': DashboardControlMetadata(
    name: 'Weapons',
    kind: DashboardWidgetKind.collection,
    icon: Icons.gps_fixed,
  ),
  'countermeasures-status': DashboardControlMetadata(
    name: 'Countermeasure Pods',
    kind: DashboardWidgetKind.collection,
    icon: Icons.scatter_plot,
  ),
  'events': DashboardControlMetadata(
    name: 'Recent Events',
    kind: DashboardWidgetKind.collection,
    icon: Icons.event,
  ),
  'gunfire-feedback': DashboardControlMetadata(
    name: 'Gunfire Recoil',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.vibration,
    unit: '%',
    max: 100,
  ),
  'stick-shaker': DashboardControlMetadata(
    name: 'Stick Shaker',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.vibration,
    unit: '%',
    max: 100,
  ),
  'feedback-angular': DashboardControlMetadata(
    name: 'Angular Feedback',
    kind: DashboardWidgetKind.metric,
    icon: Icons.rotate_right,
  ),
  'feedback-linear': DashboardControlMetadata(
    name: 'Linear Feedback',
    kind: DashboardWidgetKind.metric,
    icon: Icons.open_with,
  ),
  'turret-light': DashboardControlMetadata(
    name: 'Turret Light Amplification',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.light_mode,
  ),
  'game-state': DashboardControlMetadata(
    name: 'Game State',
    kind: DashboardWidgetKind.status,
    icon: Icons.sports_esports,
  ),
  'game-menu': DashboardControlMetadata(
    name: 'Pause Menu',
    kind: DashboardWidgetKind.boolean,
    icon: Icons.menu,
  ),
  'game-mode': DashboardControlMetadata(
    name: 'Game Mode',
    kind: DashboardWidgetKind.text,
    icon: Icons.games,
  ),
  'debug-fps': DashboardControlMetadata(
    name: 'Frame Rate',
    kind: DashboardWidgetKind.gauge,
    icon: Icons.speed,
    unit: 'fps',
    max: 144,
  ),
  'debug-server-fps': DashboardControlMetadata(
    name: 'Server Frame Rate',
    kind: DashboardWidgetKind.metric,
    icon: Icons.speed,
    unit: 'fps',
  ),
  'debug-frame-time': DashboardControlMetadata(
    name: 'Frame Time',
    kind: DashboardWidgetKind.metric,
    icon: Icons.timer,
    unit: 'ms',
    max: 20,
  ),
  'debug-vram': DashboardControlMetadata(
    name: 'Video Memory',
    kind: DashboardWidgetKind.metric,
    icon: Icons.memory,
    unit: 'MiB',
  ),
  'debug-ping': DashboardControlMetadata(
    name: 'Server Ping',
    kind: DashboardWidgetKind.metric,
    icon: Icons.network_ping,
    unit: 'ms',
  ),
  'actions': DashboardControlMetadata(
    name: 'Triggerable Actions',
    kind: DashboardWidgetKind.action,
    icon: Icons.play_circle,
  ),
};

DashboardControlMetadata metadataFor(String controlId) {
  final emote = dashboardEmoteActionName(controlId);
  if (emote != null) {
    return DashboardControlMetadata(
      name: 'Emote: ${dashboardEmoteLabel(emote)}',
      kind: DashboardWidgetKind.action,
      icon: Icons.emoji_emotions,
    );
  }
  if (controlId == dashboardEmoteCollectionId) {
    return const DashboardControlMetadata(
      name: 'All Player Emotes',
      kind: DashboardWidgetKind.collection,
      icon: Icons.emoji_emotions,
    );
  }
  final weapon = dashboardWeaponSettings[controlId];
  if (weapon != null) {
    return DashboardControlMetadata(
      name: weapon.label,
      kind: DashboardWidgetKind.boolean,
      icon: weapon.icon,
    );
  }
  final system = systemsDashboardControls[controlId];
  if (system != null) {
    return DashboardControlMetadata(
      name: system.name,
      kind: controlId == 'system-shield-graphic'
          ? DashboardWidgetKind.collection
          : controlId == 'system-master'
          ? DashboardWidgetKind.status
          : DashboardWidgetKind.gauge,
      icon: system.icon,
    );
  }
  final command = dashboardFlightCommands[controlId];
  if (command != null) {
    return DashboardControlMetadata(
      name: command,
      kind: DashboardWidgetKind.action,
      icon: Icons.gamepad,
    );
  }
  return dashboardControlMetadata[controlId] ??
      DashboardControlMetadata(
        name: controlId.replaceAll('_', ' ').replaceAll('-', ' '),
        kind: DashboardWidgetKind.status,
        icon: Icons.widgets,
      );
}
