import 'package:flutter/services.dart';

import 'dashboard_layout.dart';
import 'dashboard_layout_legacy.dart';
import 'dashboard_widget_sizing.dart';
import 'widgets/dashboard_control_catalog.dart';
import 'widgets/mission_telemetry_widgets.dart';
import 'widgets/systems_dashboard_panel.dart';

Future<DashboardLayout> loadDefaultDashboardLayout(
  DashboardLayoutSlot slot,
) async {
  final asset = switch (slot) {
    DashboardLayoutSlot.person => 'assets/layouts/dashboard_person_layout.xml',
    DashboardLayoutSlot.pilot => 'assets/layouts/dashboard_pilot_layout.xml',
    DashboardLayoutSlot.designer => 'assets/layouts/dashboard_layout.xml',
  };
  return DashboardLayout.fromXml(await rootBundle.loadString(asset));
}

DashboardPanel _rows(String id, String title, List<String> controls) {
  assert(controls.length == 3);
  return DashboardPanel(
    id: id,
    title: title,
    controlIds: controls,
    controlPlacements: {
      for (final (index, control) in controls.indexed)
        control: DashboardGridPlacement(
          column: 0,
          row: index * 8,
          columnSpan: 24,
          rowSpan: 8,
        ),
    },
  );
}

DashboardPanel _grid(
  String id,
  String title,
  List<String> controls, {
  required int columns,
  required int rows,
}) => DashboardPanel(
  id: id,
  title: title,
  controlIds: controls,
  controlPlacements: {
    for (final (index, control) in controls.indexed)
      control: DashboardGridPlacement(
        column: (index % columns) * 24 ~/ columns,
        row: (index ~/ columns) * 24 ~/ rows,
        columnSpan:
            ((index % columns) + 1) * 24 ~/ columns -
            (index % columns) * 24 ~/ columns,
        rowSpan: 24 ~/ rows,
      ),
  },
);

DashboardLayout createDefaultPilotDashboardLayout() {
  final player = _grid(
    'player-identity',
    'Player',
    const ['actor-uec', 'actor-crime-stat'],
    columns: 2,
    rows: 1,
  );
  final bio = _grid(
    'bio-env',
    'BIO / ENV',
    dashboardBioEnvControlIds,
    columns: 4,
    rows: 3,
  );
  final location = _rows('actor-location', 'Location', const [
    'location',
    'jurisdiction',
    'armistice_zone',
  ]);
  final quantum = _rows('quantum-travel', 'Quantum Travel', const [
    'quantum-destination',
    'quantum-eta',
    'quantum-distance',
  ]);
  final flight = DashboardPanel(
    id: 'vehicle-instruments',
    title: 'Vehicle Instruments',
    controlIds: const [
      'heading',
      'altitude',
      'radar-altitude',
      'vertical-speed',
      'speed',
      'g-meter',
      'boost-engaged',
      'atmospheric-density',
      'flight-landed',
      'flight-coupled',
    ],
    controlPlacements: {
      for (final (index, id) in const [
        'heading',
        'altitude',
        'radar-altitude',
        'vertical-speed',
        'speed',
        'g-meter',
        'boost-engaged',
        'atmospheric-density',
      ].indexed)
        id: DashboardGridPlacement(
          column: (index % 4) * 6,
          row: (index ~/ 4) * 8,
          columnSpan: 6,
          rowSpan: 8,
        ),
      'flight-landed': const DashboardGridPlacement(
        column: 0,
        row: 16,
        columnSpan: 12,
        rowSpan: 8,
      ),
      'flight-coupled': const DashboardGridPlacement(
        column: 12,
        row: 16,
        columnSpan: 12,
        rowSpan: 8,
      ),
    },
  );
  final commands = _grid(
    'flight-commands',
    'Commands',
    dashboardFlightCommands.keys.toList(growable: false),
    columns: 4,
    rows: 4,
  );
  final mission = DashboardPanel(
    id: 'mission',
    title: 'Mission',
    controlIds: MissionTelemetryIds.all,
    controlPlacements: const {
      MissionTelemetryIds.title: DashboardGridPlacement(
        column: 0,
        row: 0,
        columnSpan: 24,
        rowSpan: 5,
      ),
      MissionTelemetryIds.objective: DashboardGridPlacement(
        column: 0,
        row: 5,
        columnSpan: 24,
        rowSpan: 9,
      ),
      MissionTelemetryIds.giver: DashboardGridPlacement(
        column: 0,
        row: 14,
        columnSpan: 16,
        rowSpan: 5,
      ),
      MissionTelemetryIds.progress: DashboardGridPlacement(
        column: 16,
        row: 14,
        columnSpan: 8,
        rowSpan: 5,
      ),
      MissionTelemetryIds.deadline: DashboardGridPlacement(
        column: 0,
        row: 19,
        columnSpan: 24,
        rowSpan: 5,
      ),
    },
  );
  final systems = createSystemsDashboardPanel(id: 'vehicle-systems');
  final subsystems = _grid(
    'subsystems',
    'Subsystems',
    const [
      'annunciator-pwr',
      'annunciator-wpn',
      'annunciator-thr',
      'annunciator-shld',
      'annunciator-cool',
      'annunciator-qdrv',
      'annunciator-radr',
      'annunciator-prox',
      'annunciator-hit',
      'annunciator-misl',
    ],
    columns: 5,
    rows: 2,
  );
  final power = _grid(
    'power',
    'Power',
    dashboardPowerControlIds,
    columns: 5,
    rows: 2,
  );
  final weapons = DashboardPanel(
    id: 'weapons',
    title: 'Weapons',
    controlIds: const [
      'countermeasure-decoy',
      'countermeasure-noise',
      'weapon-settings-status',
      'weapon-status',
    ],
    controlPlacements: const {
      'countermeasure-decoy': DashboardGridPlacement(
        column: 0,
        row: 0,
        columnSpan: 12,
        rowSpan: 6,
      ),
      'countermeasure-noise': DashboardGridPlacement(
        column: 12,
        row: 0,
        columnSpan: 12,
        rowSpan: 6,
      ),
      'weapon-settings-status': DashboardGridPlacement(
        column: 0,
        row: 6,
        columnSpan: 24,
        rowSpan: 6,
      ),
      'weapon-status': DashboardGridPlacement(
        column: 0,
        row: 12,
        columnSpan: 24,
        rowSpan: 12,
      ),
    },
  );
  const horizontal = DashboardSplitAxis.horizontal;
  const vertical = DashboardSplitAxis.vertical;
  const root = DashboardDockSplit(
    axis: horizontal,
    fraction: 0.265,
    first: DashboardDockSplit(
      axis: vertical,
      fraction: 0.145,
      first: DashboardDockPanel('player-identity'),
      second: DashboardDockSplit(
        axis: vertical,
        fraction: 0.60,
        first: DashboardDockPanel('bio-env'),
        second: DashboardDockSplit(
          axis: vertical,
          fraction: 0.5,
          first: DashboardDockPanel('actor-location'),
          second: DashboardDockPanel('quantum-travel'),
        ),
      ),
    ),
    second: DashboardDockSplit(
      axis: horizontal,
      fraction: 0.625,
      first: DashboardDockSplit(
        axis: vertical,
        fraction: 0.375,
        first: DashboardDockPanel('vehicle-instruments'),
        second: DashboardDockSplit(
          axis: vertical,
          fraction: 0.4,
          first: DashboardDockPanel('flight-commands'),
          second: DashboardDockPanel('mission'),
        ),
      ),
      second: DashboardDockSplit(
        axis: vertical,
        fraction: 0.32,
        first: DashboardDockPanel('vehicle-systems'),
        second: DashboardDockSplit(
          axis: vertical,
          fraction: 0.20,
          first: DashboardDockPanel('subsystems'),
          second: DashboardDockSplit(
            axis: vertical,
            fraction: 0.29,
            first: DashboardDockPanel('power'),
            second: DashboardDockPanel('weapons'),
          ),
        ),
      ),
    ),
  );
  final header = DashboardPanel(
    id: dashboardHeaderId,
    title: 'Header',
    controlIds: const [
      'game-state',
      'game-mode',
      'debug-fps',
      'debug-server-fps',
      'debug-ping',
    ],
    controlPlacements: const {
      'game-state': DashboardGridPlacement(
        column: 0,
        row: 0,
        columnSpan: 5,
        rowSpan: 1,
      ),
      'game-mode': DashboardGridPlacement(
        column: 5,
        row: 0,
        columnSpan: 5,
        rowSpan: 1,
      ),
      'debug-fps': DashboardGridPlacement(
        column: 10,
        row: 0,
        columnSpan: 4,
        rowSpan: 1,
      ),
      'debug-server-fps': DashboardGridPlacement(
        column: 14,
        row: 0,
        columnSpan: 5,
        rowSpan: 1,
      ),
      'debug-ping': DashboardGridPlacement(
        column: 19,
        row: 0,
        columnSpan: 5,
        rowSpan: 1,
      ),
    },
  );
  return DashboardLayout(
    [
      player,
      bio,
      location,
      quantum,
      flight,
      commands,
      mission,
      systems,
      subsystems,
      power,
      weapons,
    ],
    dockRoot: root,
    header: header,
  );
}
