import 'dashboard_weapon_settings.dart';
import 'dashboard_emotes.dart';

enum DashboardGridArea {
  body(24, 24),
  header(24, 2),

  /// The free-form dashboard. Rows beyond the visible ones scroll.
  canvas(48, 240);

  const DashboardGridArea(this.columns, this.rows);
  final int columns;
  final int rows;
}

/// Canvas rows that fill the viewport before it starts scrolling.
const dashboardCanvasRows = 32;

/// Smallest rendered width of a canvas cell, in logical pixels, and the cell
/// size used to derive recommended widget sizes.
const dashboardCanvasCellSize = 24.0;

/// Rows shrink to this height so the base rows fit short desktop windows.
const dashboardCanvasMinimumRowHeight = 18.0;

const dashboardVitalTileHeight = 64.0;
const dashboardFlightInstrumentHeight = 54.0;
const dashboardCompactSubsystemHeight = 20.0;
const dashboardCompactPowerHeight = 26.0;
const dashboardCompactSystemHeight = 28.0;
const dashboardWeaponSettingHeight = 32.0;
const dashboardLocationRowHeight = 25.0;

const dashboardFlightInstrumentControlIds = <String>{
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
};

const dashboardBioEnvControlIds = [
  'health',
  'oxygen',
  'heart_rate',
  'thirst',
  'hunger',
  'intoxication_level',
  'body_temperature',
  'external_temperature',
  'ambient_radiation_rate',
  'breathable_atmosphere',
  'gravity',
  'pressure',
];

const dashboardPowerControlIds = [
  'powerplants',
  'power-weapons',
  'engines',
  'shield-generators',
  'coolers',
  'gravity-generators',
  'power-sensors',
  'life-support',
  'shield-emitter',
];

double? dashboardFixedWidgetHeight(String id) {
  if (dashboardBioEnvControlIds.contains(id)) return dashboardVitalTileHeight;
  if (dashboardFlightInstrumentControlIds.contains(id)) {
    return dashboardFlightInstrumentHeight;
  }
  return null;
}

double? dashboardCompactFitHeight(String id) {
  if (id.startsWith('annunciator-')) return dashboardCompactSubsystemHeight;
  if (dashboardPowerControlIds.contains(id)) return dashboardCompactPowerHeight;
  if (id.startsWith('system-') && id != 'system-shield-graphic') {
    return dashboardCompactSystemHeight;
  }
  if (dashboardWeaponSettings.containsKey(id)) {
    return dashboardWeaponSettingHeight;
  }
  return switch (id) {
    'location' ||
    'jurisdiction' ||
    'armistice_zone' ||
    'quantum-destination' ||
    'quantum-eta' ||
    'quantum-distance' ||
    'countermeasure-decoy' ||
    'countermeasure-noise' ||
    'weapon-settings-status' => dashboardLocationRowHeight,
    _ => null,
  };
}

double dashboardWidgetMinimumWidth(String id) =>
    id.startsWith('annunciator-') || dashboardPowerControlIds.contains(id)
    ? 36
    : 64;

double dashboardWidgetMinimumHeight(String id) => switch (id) {
  'system-shield-graphic' => 72,
  String id when id.startsWith('system-') => 34,
  String id when id.startsWith('command-') => 42,
  String id when dashboardEmoteActionName(id) != null => 42,
  String id when dashboardWeaponSettings.containsKey(id) => 38,
  String id when id.startsWith('annunciator-') => 26,
  String id when dashboardPowerControlIds.contains(id) => 32,
  'location' ||
  'jurisdiction' ||
  'armistice_zone' ||
  'quantum-destination' ||
  'quantum-eta' ||
  'quantum-distance' ||
  'countermeasure-decoy' ||
  'countermeasure-noise' ||
  'weapon-settings-status' => 31,
  'contract-objective' => 56,
  'contract-title' => 34,
  'contract-giver' || 'contract-deadline' || 'contract-progress' => 30,
  'actor-uec' ||
  'actor-crime-stat' ||
  'heading' ||
  'altitude' ||
  'radar-altitude' ||
  'vertical-speed' ||
  'speed' ||
  'g-meter' ||
  'boost-engaged' ||
  'atmospheric-density' ||
  'flight-landed' ||
  'flight-coupled' => 60,
  _ => 72,
};

class DashboardWidgetSizing {
  const DashboardWidgetSizing({
    this.bodyColumns = 4,
    this.bodyRows = 4,
    this.headerColumns,
    this.canvasColumns = 3,
    this.canvasRows = 3,
  });

  final int bodyColumns;
  final int bodyRows;
  final int? headerColumns;
  final int canvasColumns;
  final int canvasRows;

  int preferredColumns(DashboardGridArea area) => switch (area) {
    DashboardGridArea.body => bodyColumns,
    DashboardGridArea.header => headerColumns ?? 2,
    DashboardGridArea.canvas => canvasColumns,
  };

  int preferredRows(DashboardGridArea area) => switch (area) {
    DashboardGridArea.body => bodyRows,
    DashboardGridArea.header => 1,
    DashboardGridArea.canvas => canvasRows,
  };
}

DashboardWidgetSizing dashboardWidgetSizing(String id) {
  final sizing = _panelWidgetSizing(id);
  int cells(double pixels) => (pixels / dashboardCanvasCellSize).ceil();
  final (columns, rows) = switch (id) {
    'actions' => (8, 8),
    dashboardEmoteCollectionId => (6, 6),
    _ => (
      cells(dashboardWidgetMinimumWidth(id)),
      cells(dashboardWidgetMinimumHeight(id)),
    ),
  };
  return DashboardWidgetSizing(
    bodyColumns: sizing.bodyColumns,
    bodyRows: sizing.bodyRows,
    headerColumns: sizing.headerColumns,
    canvasColumns: columns,
    canvasRows: rows,
  );
}

DashboardWidgetSizing _panelWidgetSizing(String id) => switch (id) {
  'system-shield-graphic' => const DashboardWidgetSizing(
    bodyColumns: 4,
    bodyRows: 4,
  ),
  String id when id.startsWith('system-') => const DashboardWidgetSizing(
    bodyColumns: 4,
    bodyRows: 2,
  ),
  String id when id.startsWith('command-') => const DashboardWidgetSizing(
    bodyColumns: 4,
    bodyRows: 2,
  ),
  String id when dashboardEmoteActionName(id) != null =>
    const DashboardWidgetSizing(bodyColumns: 4, bodyRows: 2),
  dashboardEmoteCollectionId => const DashboardWidgetSizing(
    bodyColumns: 8,
    bodyRows: 8,
  ),
  String id when dashboardWeaponSettings.containsKey(id) =>
    const DashboardWidgetSizing(bodyColumns: 4, bodyRows: 2),
  String id when dashboardBioEnvControlIds.contains(id) =>
    const DashboardWidgetSizing(bodyColumns: 2, bodyRows: 2),
  'actor-uec' => const DashboardWidgetSizing(
    bodyColumns: 8,
    bodyRows: 2,
    headerColumns: 2,
  ),
  'actor-crime-stat' => const DashboardWidgetSizing(
    bodyColumns: 8,
    bodyRows: 2,
  ),
  'debug-fps' ||
  'debug-server-fps' ||
  'debug-ping' ||
  'debug-frame-time' ||
  'game-state' ||
  'game-mode' => const DashboardWidgetSizing(headerColumns: 2),
  'actor-player-name' => const DashboardWidgetSizing(
    bodyColumns: 8,
    headerColumns: 2,
  ),
  'jurisdiction' ||
  'location' ||
  'armistice_zone' ||
  'quantum-destination' ||
  'quantum-eta' ||
  'quantum-distance' => const DashboardWidgetSizing(
    bodyColumns: 8,
    bodyRows: 1,
  ),
  'actions' => const DashboardWidgetSizing(bodyColumns: 12, bodyRows: 12),
  _ => const DashboardWidgetSizing(),
};
