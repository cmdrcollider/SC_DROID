import 'package:material_ui/material_ui.dart';

import '../dashboard_layout.dart';

/// Compact Designer controls, grouped by the telemetry message they read.
const systemsDashboardControls =
    <String, ({String name, String group, IconData icon})>{
      'system-shield': (
        name: 'Compact shields',
        group: 'VehicleShields',
        icon: Icons.shield,
      ),
      'system-face-1': (
        name: 'Shield face 1',
        group: 'VehicleShields',
        icon: Icons.shield,
      ),
      'system-face-2': (
        name: 'Shield face 2',
        group: 'VehicleShields',
        icon: Icons.shield,
      ),
      'system-face-3': (
        name: 'Shield face 3',
        group: 'VehicleShields',
        icon: Icons.shield,
      ),
      'system-face-4': (
        name: 'Shield face 4',
        group: 'VehicleShields',
        icon: Icons.shield,
      ),
      'system-shield-graphic': (
        name: 'Shield visualization',
        group: 'VehicleShields',
        icon: Icons.shield_moon,
      ),
      'system-hull': (
        name: 'Compact hull',
        group: 'VehicleState',
        icon: Icons.health_and_safety,
      ),
      'system-hydrogen': (
        name: 'Compact hydrogen fuel',
        group: 'VehicleFlightInstruments',
        icon: Icons.local_gas_station,
      ),
      'system-quantum-fuel': (
        name: 'Compact quantum fuel',
        group: 'VehicleFlightInstruments',
        icon: Icons.propane,
      ),
      'system-boost': (
        name: 'Compact boost reserves',
        group: 'VehicleThrusterBoost',
        icon: Icons.rocket_launch,
      ),
      'system-master': (
        name: 'Compact master mode',
        group: 'VehicleMasterModeState',
        icon: Icons.tune,
      ),
      'system-spool': (
        name: 'Compact quantum spool',
        group: 'VehicleQuantumTravel',
        icon: Icons.donut_large,
      ),
      'system-calibration': (
        name: 'Compact quantum calibration',
        group: 'VehicleQuantumTravel',
        icon: Icons.tune,
      ),
    };

/// Creates an independent Systems panel; callers choose when to add it to a layout.
DashboardPanel createSystemsDashboardPanel({String id = 'systems'}) {
  const placements = <String, DashboardGridPlacement>{
    'system-shield': DashboardGridPlacement(
      column: 0,
      row: 0,
      columnSpan: 8,
      rowSpan: 2,
    ),
    'system-face-1': DashboardGridPlacement(
      column: 0,
      row: 2,
      columnSpan: 8,
      rowSpan: 2,
    ),
    'system-face-2': DashboardGridPlacement(
      column: 0,
      row: 4,
      columnSpan: 8,
      rowSpan: 2,
    ),
    'system-face-3': DashboardGridPlacement(
      column: 0,
      row: 6,
      columnSpan: 8,
      rowSpan: 2,
    ),
    'system-face-4': DashboardGridPlacement(
      column: 0,
      row: 8,
      columnSpan: 8,
      rowSpan: 2,
    ),
    'system-hull': DashboardGridPlacement(
      column: 0,
      row: 10,
      columnSpan: 8,
      rowSpan: 2,
    ),
    'system-shield-graphic': DashboardGridPlacement(
      column: 8,
      row: 2,
      columnSpan: 8,
      rowSpan: 8,
    ),
    'system-hydrogen': DashboardGridPlacement(
      column: 16,
      row: 0,
      columnSpan: 8,
      rowSpan: 2,
    ),
    'system-quantum-fuel': DashboardGridPlacement(
      column: 16,
      row: 2,
      columnSpan: 8,
      rowSpan: 2,
    ),
    'system-boost': DashboardGridPlacement(
      column: 16,
      row: 4,
      columnSpan: 8,
      rowSpan: 2,
    ),
    'system-master': DashboardGridPlacement(
      column: 16,
      row: 6,
      columnSpan: 8,
      rowSpan: 2,
    ),
    'system-spool': DashboardGridPlacement(
      column: 16,
      row: 8,
      columnSpan: 8,
      rowSpan: 2,
    ),
    'system-calibration': DashboardGridPlacement(
      column: 16,
      row: 10,
      columnSpan: 8,
      rowSpan: 2,
    ),
  };
  return DashboardPanel(
    id: id,
    title: 'Systems',
    controlIds: placements.keys.toList(),
    controlPlacements: placements,
  );
}
