import 'package:material_ui/material_ui.dart';

import '../dashboard_layout.dart';
import '../dashboard_emotes.dart';
import '../dashboard_weapon_settings.dart';
import 'systems_dashboard_panel.dart';

class DashboardControlDrag {
  const DashboardControlDrag(
    this.controlId, [
    this.sourcePanelId,
    this.placement,
    this.instanceId,
    this.widgetTypeId,
  ]);

  /// Instance ID for placed controls, widget type ID for palette controls.
  final String controlId;
  final String? sourcePanelId;
  final DashboardGridPlacement? placement;
  final String? instanceId;
  final String? widgetTypeId;
}

class DashboardCategoryDrag {
  const DashboardCategoryDrag(this.group);

  final String group;
}

class DashboardControlSpec {
  const DashboardControlSpec({
    required this.id,
    required this.group,
    required this.label,
    required this.icon,
  });

  final String id;
  final String group;
  final String label;
  final IconData icon;
}

const dashboardControlGroups = <String, String>{
  'ActorVitals': 'Player character vital signs',
  'ActorEnvironment':
      'Environmental conditions surrounding the player character',
  'ActorState': 'Player character situation and economy state',
  'ActorLocation': 'A named location',
  'ActorContract': 'The contract the player tracks',
  'VehicleFlightInstruments': 'Real-time flight instrument readings',
  'VehicleFlightState':
      'Current mechanical state of the vehicle flight systems',
  'VehicleFlightSettings': 'Pilot-configurable flight control settings',
  'VehicleFlightCommands': 'Flight commands and vehicle actions',
  'VehiclePowerState': 'Power toggle state for each vehicle system group',
  'VehicleThrusterBoost': 'Afterburner boost state',
  'VehicleShields': 'Shield state of the vehicle',
  'VehicleMasterModeState': 'Master mode of the vehicle',
  'VehicleState': 'Identity and status of the vehicle',
  'VehicleQuantumTravel': 'Quantum drive state of the vehicle',
  'VehicleAnnunciator': 'Warning panel indicator states',
  'WeaponsFrame': 'Weapon system telemetry',
  'WeaponsSettings': 'Weapon display and control settings',
  'WeaponState': 'Status of an individual weapon',
  'Countermeasures': 'Countermeasure pod status',
  'EventsFrame': 'Discrete game events',
  'ForceFeedbackFrame': 'Force feedback and haptic data',
  'TurretFrame': 'Turret-specific telemetry',
  'GameFrame': 'Coarse game session telemetry',
  'GameDebugInfo': 'Debug statistics for the game client',
  'NetworkStats': 'Connection from the game client to the game server',
  'TriggerGameAction': 'Game actions available for triggering',
  dashboardEmoteGroup: 'Player emotes available from the game',
};

const dashboardControlGroupTitles = <String, String>{
  'ActorVitals': 'Actor Vitals',
  'ActorEnvironment': 'Actor Environment',
  'ActorState': 'Actor State',
  'ActorLocation': 'Actor Location',
  'ActorContract': 'Actor Contract',
  'VehicleFlightInstruments': 'Vehicle Flight Instruments',
  'VehicleFlightState': 'Vehicle Flight State',
  'VehicleFlightSettings': 'Vehicle Flight Settings',
  'VehicleFlightCommands': 'Vehicle Flight Commands',
  'VehiclePowerState': 'Vehicle Power State',
  'VehicleThrusterBoost': 'Vehicle Thruster Boost',
  'VehicleShields': 'Vehicle Shields',
  'VehicleMasterModeState': 'Vehicle Master Mode State',
  'VehicleState': 'Vehicle State',
  'VehicleQuantumTravel': 'Vehicle Quantum Travel',
  'VehicleAnnunciator': 'Vehicle Annunciator',
  'WeaponsFrame': 'Weapons Frame',
  'WeaponsSettings': 'Weapons Settings',
  'WeaponState': 'Weapon State',
  'Countermeasures': 'Countermeasures',
  'EventsFrame': 'Events Frame',
  'ForceFeedbackFrame': 'Force Feedback Frame',
  'TurretFrame': 'Turret Frame',
  'GameFrame': 'Game Frame',
  'GameDebugInfo': 'Game Debug Info',
  'NetworkStats': 'Network Stats',
  'TriggerGameAction': 'Trigger Game Action',
  dashboardEmoteGroup: 'Player Emotes',
};

const dashboardFlightCommands = <String, String>{
  'command-light-amp': 'Light amplification',
  'command-lights': 'Exterior lights',
  'command-doors': 'Doors',
  'command-gear': 'Landing gear',
  'command-vtol': 'VTOL',
  'command-transform': 'Transformation',
  'command-door-lock': 'Door lock',
  'command-port-lock': 'Port locks',
  'command-flight-ready': 'Flight ready',
  'command-quantum': 'Quantum drive',
  'command-master-mode': 'Master mode',
  'command-atc': 'ATC request',
  'command-ping': 'Ping',
  'command-emergency-exit': 'Emergency exit',
  'command-eject': 'Eject',
  'command-self-destruct': 'Self destruct',
};

const _baseControlSpecs = <DashboardControlSpec>[
  DashboardControlSpec(
    id: 'health',
    group: 'ActorVitals',
    label: 'health',
    icon: Icons.favorite,
  ),
  DashboardControlSpec(
    id: 'oxygen',
    group: 'ActorVitals',
    label: 'oxygen',
    icon: Icons.air,
  ),
  DashboardControlSpec(
    id: 'hunger',
    group: 'ActorVitals',
    label: 'hunger',
    icon: Icons.restaurant,
  ),
  DashboardControlSpec(
    id: 'thirst',
    group: 'ActorVitals',
    label: 'thirst',
    icon: Icons.water_drop,
  ),
  DashboardControlSpec(
    id: 'body_temperature',
    group: 'ActorVitals',
    label: 'body_temperature',
    icon: Icons.thermostat,
  ),
  DashboardControlSpec(
    id: 'heart_rate',
    group: 'ActorVitals',
    label: 'heart_rate',
    icon: Icons.monitor_heart,
  ),
  DashboardControlSpec(
    id: 'gravity',
    group: 'ActorVitals',
    label: 'gravity',
    icon: Icons.downloading,
  ),
  DashboardControlSpec(
    id: 'pressure',
    group: 'ActorVitals',
    label: 'pressure',
    icon: Icons.speed,
  ),
  DashboardControlSpec(
    id: 'intoxication_level',
    group: 'ActorVitals',
    label: 'intoxication_level',
    icon: Icons.science,
  ),
  DashboardControlSpec(
    id: 'external_temperature',
    group: 'ActorEnvironment',
    label: 'external_temperature',
    icon: Icons.thermostat,
  ),
  DashboardControlSpec(
    id: 'ambient_radiation_rate',
    group: 'ActorEnvironment',
    label: 'ambient_radiation_rate',
    icon: Icons.radar,
  ),
  DashboardControlSpec(
    id: 'breathable_atmosphere',
    group: 'ActorEnvironment',
    label: 'breathable_atmosphere',
    icon: Icons.air,
  ),
  DashboardControlSpec(
    id: 'location',
    group: 'ActorLocation',
    label: 'location hierarchy',
    icon: Icons.location_on,
  ),
  DashboardControlSpec(
    id: 'jurisdiction',
    group: 'ActorLocation',
    label: 'jurisdiction',
    icon: Icons.gavel,
  ),
  DashboardControlSpec(
    id: 'armistice_zone',
    group: 'ActorLocation',
    label: 'armistice_zone',
    icon: Icons.shield,
  ),
  DashboardControlSpec(
    id: 'actor-locomotion',
    group: 'ActorState',
    label: 'locomotion',
    icon: Icons.directions_walk,
  ),
  DashboardControlSpec(
    id: 'actor-crew-role',
    group: 'ActorState',
    label: 'crew_role',
    icon: Icons.groups,
  ),
  DashboardControlSpec(
    id: 'actor-seat',
    group: 'ActorState',
    label: 'seat_name',
    icon: Icons.event_seat,
  ),
  DashboardControlSpec(
    id: 'actor-uec',
    group: 'ActorState',
    label: 'uec_balance',
    icon: Icons.paid,
  ),
  DashboardControlSpec(
    id: 'actor-operator',
    group: 'ActorState',
    label: 'operator_mode',
    icon: Icons.tune,
  ),
  DashboardControlSpec(
    id: 'actor-crime-stat',
    group: 'ActorState',
    label: 'crime_stat',
    icon: Icons.gavel,
  ),
  DashboardControlSpec(
    id: 'actor-player-name',
    group: 'ActorState',
    label: 'player_name',
    icon: Icons.person,
  ),
  DashboardControlSpec(
    id: 'contract-revision',
    group: 'ActorContract',
    label: 'revision',
    icon: Icons.sync,
  ),
  DashboardControlSpec(
    id: 'contract-title',
    group: 'ActorContract',
    label: 'title',
    icon: Icons.description,
  ),
  DashboardControlSpec(
    id: 'contract-giver',
    group: 'ActorContract',
    label: 'giver_name',
    icon: Icons.person,
  ),
  DashboardControlSpec(
    id: 'contract-objective',
    group: 'ActorContract',
    label: 'current_objective',
    icon: Icons.flag,
  ),
  DashboardControlSpec(
    id: 'contract-completed',
    group: 'ActorContract',
    label: 'objectives_completed',
    icon: Icons.done,
  ),
  DashboardControlSpec(
    id: 'contract-total',
    group: 'ActorContract',
    label: 'objectives_total',
    icon: Icons.list,
  ),
  DashboardControlSpec(
    id: 'contract-deadline',
    group: 'ActorContract',
    label: 'ends_at_unix_ms',
    icon: Icons.schedule,
  ),
  DashboardControlSpec(
    id: 'contract-progress',
    group: 'ActorContract',
    label: 'objective progress',
    icon: Icons.task_alt,
  ),
  DashboardControlSpec(
    id: 'speed',
    group: 'VehicleFlightInstruments',
    label: 'speed',
    icon: Icons.speed,
  ),
  DashboardControlSpec(
    id: 'altitude',
    group: 'VehicleFlightInstruments',
    label: 'altitude',
    icon: Icons.flight,
  ),
  DashboardControlSpec(
    id: 'vertical-speed',
    group: 'VehicleFlightInstruments',
    label: 'vertical_speed_indicator',
    icon: Icons.vertical_align_center,
  ),
  DashboardControlSpec(
    id: 'heading',
    group: 'VehicleFlightInstruments',
    label: 'heading',
    icon: Icons.explore,
  ),
  DashboardControlSpec(
    id: 'hydrogen',
    group: 'VehicleFlightInstruments',
    label: 'hydrogen_fuel',
    icon: Icons.local_gas_station,
  ),
  DashboardControlSpec(
    id: 'quantum-fuel',
    group: 'VehicleFlightInstruments',
    label: 'quantum_fuel',
    icon: Icons.propane,
  ),
  DashboardControlSpec(
    id: 'g-meter',
    group: 'VehicleFlightInstruments',
    label: 'g_meter',
    icon: Icons.speed,
  ),
  DashboardControlSpec(
    id: 'radar-altitude',
    group: 'VehicleFlightInstruments',
    label: 'radar_altitude',
    icon: Icons.height,
  ),
  DashboardControlSpec(
    id: 'atmospheric-density',
    group: 'VehicleFlightInstruments',
    label: 'atmospheric_density',
    icon: Icons.cloud,
  ),
  DashboardControlSpec(
    id: 'flight-landed',
    group: 'VehicleFlightState',
    label: 'is_landed',
    icon: Icons.park,
  ),
  DashboardControlSpec(
    id: 'flight-gear',
    group: 'VehicleFlightState',
    label: 'gear',
    icon: Icons.settings,
  ),
  DashboardControlSpec(
    id: 'flight-vtol',
    group: 'VehicleFlightState',
    label: 'vtol',
    icon: Icons.flight,
  ),
  DashboardControlSpec(
    id: 'flight-transformation',
    group: 'VehicleFlightState',
    label: 'transformation',
    icon: Icons.transform,
  ),
  DashboardControlSpec(
    id: 'flight-coupled',
    group: 'VehicleFlightSettings',
    label: 'ifcs_coupled',
    icon: Icons.link,
  ),
  DashboardControlSpec(
    id: 'flight-esp',
    group: 'VehicleFlightSettings',
    label: 'ifcs_esp',
    icon: Icons.adjust,
  ),
  DashboardControlSpec(
    id: 'flight-gravity',
    group: 'VehicleFlightSettings',
    label: 'ifcs_gravity_compensation',
    icon: Icons.downloading,
  ),
  DashboardControlSpec(
    id: 'flight-gsafe',
    group: 'VehicleFlightSettings',
    label: 'ifcs_g_safe',
    icon: Icons.health_and_safety,
  ),
  DashboardControlSpec(
    id: 'flight-cruise',
    group: 'VehicleFlightSettings',
    label: 'ifcs_cruise_mode',
    icon: Icons.speed,
  ),
  DashboardControlSpec(
    id: 'flight-speed-limiter',
    group: 'VehicleFlightSettings',
    label: 'ifcs_speed_limiter',
    icon: Icons.speed,
  ),
  DashboardControlSpec(
    id: 'flight-proximity',
    group: 'VehicleFlightSettings',
    label: 'ifcs_proximity_assist',
    icon: Icons.radar,
  ),
  DashboardControlSpec(
    id: 'flight-stability',
    group: 'VehicleFlightSettings',
    label: 'ifcs_stability',
    icon: Icons.balance,
  ),
  DashboardControlSpec(
    id: 'flight-core',
    group: 'VehicleFlightSettings',
    label: 'ifcs_core',
    icon: Icons.memory,
  ),
  DashboardControlSpec(
    id: 'flight-wind',
    group: 'VehicleFlightSettings',
    label: 'ifcs_wind_compensation',
    icon: Icons.air,
  ),
  DashboardControlSpec(
    id: 'annunciator-pwr',
    group: 'VehicleAnnunciator',
    label: 'pwr',
    icon: Icons.bolt,
  ),
  DashboardControlSpec(
    id: 'annunciator-wpn',
    group: 'VehicleAnnunciator',
    label: 'wpn',
    icon: Icons.gps_fixed,
  ),
  DashboardControlSpec(
    id: 'annunciator-thr',
    group: 'VehicleAnnunciator',
    label: 'thr',
    icon: Icons.rocket_launch,
  ),
  DashboardControlSpec(
    id: 'annunciator-shld',
    group: 'VehicleAnnunciator',
    label: 'shld',
    icon: Icons.shield,
  ),
  DashboardControlSpec(
    id: 'annunciator-cool',
    group: 'VehicleAnnunciator',
    label: 'cool',
    icon: Icons.ac_unit,
  ),
  DashboardControlSpec(
    id: 'annunciator-qdrv',
    group: 'VehicleAnnunciator',
    label: 'qdrv',
    icon: Icons.blur_circular,
  ),
  DashboardControlSpec(
    id: 'annunciator-radr',
    group: 'VehicleAnnunciator',
    label: 'radr',
    icon: Icons.radar,
  ),
  DashboardControlSpec(
    id: 'annunciator-prox',
    group: 'VehicleAnnunciator',
    label: 'prox',
    icon: Icons.social_distance,
  ),
  DashboardControlSpec(
    id: 'annunciator-hit',
    group: 'VehicleAnnunciator',
    label: 'hit',
    icon: Icons.my_location,
  ),
  DashboardControlSpec(
    id: 'annunciator-misl',
    group: 'VehicleAnnunciator',
    label: 'misl',
    icon: Icons.warning,
  ),
  DashboardControlSpec(
    id: 'powerplants',
    group: 'VehiclePowerState',
    label: 'powerplants',
    icon: Icons.electrical_services,
  ),
  DashboardControlSpec(
    id: 'engines',
    group: 'VehiclePowerState',
    label: 'engines',
    icon: Icons.settings,
  ),
  DashboardControlSpec(
    id: 'power-weapons',
    group: 'VehiclePowerState',
    label: 'weapons',
    icon: Icons.gps_fixed,
  ),
  DashboardControlSpec(
    id: 'coolers',
    group: 'VehiclePowerState',
    label: 'coolers',
    icon: Icons.ac_unit,
  ),
  DashboardControlSpec(
    id: 'life-support',
    group: 'VehiclePowerState',
    label: 'life_support',
    icon: Icons.favorite,
  ),
  DashboardControlSpec(
    id: 'gravity-generators',
    group: 'VehiclePowerState',
    label: 'gravity_generators',
    icon: Icons.downloading,
  ),
  DashboardControlSpec(
    id: 'power-sensors',
    group: 'VehiclePowerState',
    label: 'sensors',
    icon: Icons.radar,
  ),
  DashboardControlSpec(
    id: 'shield-generators',
    group: 'VehiclePowerState',
    label: 'shield_generators',
    icon: Icons.shield,
  ),
  DashboardControlSpec(
    id: 'shield-emitter',
    group: 'VehiclePowerState',
    label: 'shield_emitters',
    icon: Icons.radio,
  ),
  DashboardControlSpec(
    id: 'boost-engaged',
    group: 'VehicleThrusterBoost',
    label: 'engaged',
    icon: Icons.rocket_launch,
  ),
  DashboardControlSpec(
    id: 'boost-output',
    group: 'VehicleThrusterBoost',
    label: 'output',
    icon: Icons.speed,
  ),
  DashboardControlSpec(
    id: 'boost-reserves',
    group: 'VehicleThrusterBoost',
    label: 'reserves',
    icon: Icons.battery_full,
  ),
  DashboardControlSpec(
    id: 'boost-critical',
    group: 'VehicleThrusterBoost',
    label: 'critical',
    icon: Icons.warning,
  ),
  DashboardControlSpec(
    id: 'shields',
    group: 'VehicleShields',
    label: 'level',
    icon: Icons.shield,
  ),
  DashboardControlSpec(
    id: 'shields-faces',
    group: 'VehicleShields',
    label: 'faces',
    icon: Icons.shield_moon,
  ),
  DashboardControlSpec(
    id: 'master-mode',
    group: 'VehicleMasterModeState',
    label: 'mode',
    icon: Icons.tune,
  ),
  DashboardControlSpec(
    id: 'spooled',
    group: 'VehicleMasterModeState',
    label: 'spooled',
    icon: Icons.sync,
  ),
  DashboardControlSpec(
    id: 'vehicle-name',
    group: 'VehicleState',
    label: 'name',
    icon: Icons.directions_boat,
  ),
  DashboardControlSpec(
    id: 'vehicle-class',
    group: 'VehicleState',
    label: 'class_name',
    icon: Icons.category,
  ),
  DashboardControlSpec(
    id: 'vehicle-manufacturer',
    group: 'VehicleState',
    label: 'manufacturer',
    icon: Icons.factory,
  ),
  DashboardControlSpec(
    id: 'vehicle-type',
    group: 'VehicleState',
    label: 'type',
    icon: Icons.toys,
  ),
  DashboardControlSpec(
    id: 'vehicle-health',
    group: 'VehicleState',
    label: 'health',
    icon: Icons.health_and_safety,
  ),
  DashboardControlSpec(
    id: 'lights',
    group: 'VehicleState',
    label: 'lights_enabled',
    icon: Icons.lightbulb,
  ),
  DashboardControlSpec(
    id: 'doors',
    group: 'VehicleState',
    label: 'doors',
    icon: Icons.door_front_door,
  ),
  DashboardControlSpec(
    id: 'doors-open',
    group: 'VehicleState',
    label: 'doors.open_state',
    icon: Icons.door_front_door,
  ),
  DashboardControlSpec(
    id: 'doors-lock',
    group: 'VehicleState',
    label: 'doors.lock_state',
    icon: Icons.lock,
  ),
  DashboardControlSpec(
    id: 'quantum',
    group: 'VehicleQuantumTravel',
    label: 'state',
    icon: Icons.blur_circular,
  ),
  DashboardControlSpec(
    id: 'quantum-spool',
    group: 'VehicleQuantumTravel',
    label: 'spool_ratio',
    icon: Icons.donut_large,
  ),
  DashboardControlSpec(
    id: 'quantum-calibration',
    group: 'VehicleQuantumTravel',
    label: 'calibration_ratio',
    icon: Icons.tune,
  ),
  DashboardControlSpec(
    id: 'quantum-destination',
    group: 'VehicleQuantumTravel',
    label: 'destination',
    icon: Icons.place,
  ),
  DashboardControlSpec(
    id: 'quantum-eta',
    group: 'VehicleQuantumTravel',
    label: 'eta_seconds',
    icon: Icons.timer,
  ),
  DashboardControlSpec(
    id: 'quantum-distance',
    group: 'VehicleQuantumTravel',
    label: 'remaining_distance_m',
    icon: Icons.route,
  ),
  DashboardControlSpec(
    id: 'weapon-preset-index',
    group: 'WeaponsFrame',
    label: 'preset_index',
    icon: Icons.format_list_numbered,
  ),
  DashboardControlSpec(
    id: 'weapon-settings-status',
    group: 'WeaponsSettings',
    label: 'settings status',
    icon: Icons.tune,
  ),
  DashboardControlSpec(
    id: 'countermeasure-decoy',
    group: 'Countermeasures',
    label: 'decoy amount',
    icon: Icons.scatter_plot,
  ),
  DashboardControlSpec(
    id: 'countermeasure-noise',
    group: 'Countermeasures',
    label: 'noise amount',
    icon: Icons.scatter_plot,
  ),
  DashboardControlSpec(
    id: 'weapon-preset-name',
    group: 'WeaponsFrame',
    label: 'preset_name',
    icon: Icons.list,
  ),
  DashboardControlSpec(
    id: 'weapon-fallback-convergence',
    group: 'WeaponsSettings',
    label: 'fallback_convergence_distance',
    icon: Icons.gps_fixed,
  ),
  DashboardControlSpec(
    id: 'weapon-status',
    group: 'WeaponState',
    label: 'weapons',
    icon: Icons.gps_fixed,
  ),
  DashboardControlSpec(
    id: 'countermeasures-status',
    group: 'Countermeasures',
    label: 'countermeasures',
    icon: Icons.scatter_plot,
  ),
  DashboardControlSpec(
    id: 'events',
    group: 'EventsFrame',
    label: 'events',
    icon: Icons.event,
  ),
  DashboardControlSpec(
    id: 'gunfire-feedback',
    group: 'ForceFeedbackFrame',
    label: 'gunfire',
    icon: Icons.vibration,
  ),
  DashboardControlSpec(
    id: 'stick-shaker',
    group: 'ForceFeedbackFrame',
    label: 'stick_shaker',
    icon: Icons.vibration,
  ),
  DashboardControlSpec(
    id: 'feedback-angular',
    group: 'ForceFeedbackFrame',
    label: 'angular',
    icon: Icons.rotate_right,
  ),
  DashboardControlSpec(
    id: 'feedback-linear',
    group: 'ForceFeedbackFrame',
    label: 'linear',
    icon: Icons.open_with,
  ),
  DashboardControlSpec(
    id: 'turret-light',
    group: 'TurretFrame',
    label: 'light_amplification',
    icon: Icons.light_mode,
  ),
  DashboardControlSpec(
    id: 'game-state',
    group: 'GameFrame',
    label: 'state',
    icon: Icons.sports_esports,
  ),
  DashboardControlSpec(
    id: 'game-menu',
    group: 'GameFrame',
    label: 'menu_open',
    icon: Icons.menu,
  ),
  DashboardControlSpec(
    id: 'game-mode',
    group: 'GameFrame',
    label: 'game_mode',
    icon: Icons.games,
  ),
  DashboardControlSpec(
    id: 'debug-fps',
    group: 'GameDebugInfo',
    label: 'fps',
    icon: Icons.speed,
  ),
  DashboardControlSpec(
    id: 'debug-server-fps',
    group: 'GameDebugInfo',
    label: 'server.fps',
    icon: Icons.speed,
  ),
  DashboardControlSpec(
    id: 'debug-frame-time',
    group: 'GameDebugInfo',
    label: 'frame_time_ms',
    icon: Icons.timer,
  ),
  DashboardControlSpec(
    id: 'debug-vram',
    group: 'GameDebugInfo',
    label: 'vram',
    icon: Icons.memory,
  ),
  DashboardControlSpec(
    id: 'debug-ping',
    group: 'GameDebugInfo',
    label: 'ping_ms',
    icon: Icons.network_ping,
  ),
  DashboardControlSpec(
    id: dashboardEmoteCollectionId,
    group: dashboardEmoteGroup,
    label: 'All player emotes',
    icon: Icons.emoji_emotions,
  ),
  DashboardControlSpec(
    id: 'actions',
    group: 'TriggerGameAction',
    label: 'TriggerableAction',
    icon: Icons.play_circle,
  ),
];

final dashboardControlSpecs = List<DashboardControlSpec>.unmodifiable([
  ..._baseControlSpecs,
  for (final entry in dashboardWeaponSettings.entries)
    DashboardControlSpec(
      id: entry.key,
      group: 'WeaponsSettings',
      label: entry.value.paletteLabel,
      icon: entry.value.icon,
    ),
  for (final entry in systemsDashboardControls.entries)
    DashboardControlSpec(
      id: entry.key,
      group: entry.value.group,
      label: entry.value.name,
      icon: entry.value.icon,
    ),
  for (final entry in dashboardFlightCommands.entries)
    DashboardControlSpec(
      id: entry.key,
      group: 'VehicleFlightCommands',
      label: entry.value,
      icon: Icons.gamepad,
    ),
]);

final dashboardControlSpecsById =
    Map<String, DashboardControlSpec>.unmodifiable({
      for (final spec in dashboardControlSpecs) spec.id: spec,
    });

final dashboardControlSpecsByGroup = _groupDashboardControlSpecs();

final dashboardControlGroupEntries =
    List<MapEntry<String, List<DashboardControlSpec>>>.unmodifiable(
      dashboardControlSpecsByGroup.entries,
    );

Map<String, List<DashboardControlSpec>> _groupDashboardControlSpecs() {
  final grouped = <String, List<DashboardControlSpec>>{};
  for (final spec in dashboardControlSpecs) {
    grouped.putIfAbsent(spec.group, () => []).add(spec);
  }
  return Map<String, List<DashboardControlSpec>>.unmodifiable({
    for (final entry in grouped.entries)
      entry.key: List<DashboardControlSpec>.unmodifiable(entry.value),
  });
}

DashboardControlSpec? findDashboardControlSpec(String id) {
  final spec = dashboardControlSpecsById[id];
  if (spec != null) return spec;
  final action = dashboardEmoteActionName(id);
  if (action == null) return null;
  return DashboardControlSpec(
    id: id,
    group: dashboardEmoteGroup,
    label: dashboardEmoteLabel(action),
    icon: Icons.emoji_emotions,
  );
}
