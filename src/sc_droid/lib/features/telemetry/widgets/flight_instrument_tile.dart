import 'package:material_ui/material_ui.dart';

import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../dashboard_widget_sizing.dart';
import 'telemetry_vitals_widgets.dart';

/// One individually placeable Adapt flight instrument information box.
///
/// Missing telemetry is shown as `--`.
class FlightInstrumentTile extends StatelessWidget {
  const FlightInstrumentTile({
    super.key,
    required this.controlId,
    required this.frame,
  });

  /// Supported dashboard designer control IDs, in Adapt display order.
  static const controlIds = dashboardFlightInstrumentControlIds;

  final String controlId;
  final TelemetryStreamResponse frame;

  @override
  Widget build(BuildContext context) {
    final vehicle = frame.hasVehicle() && frame.vehicle.hasState()
        ? frame.vehicle.state
        : null;
    final flight = vehicle?.hasFlight() == true ? vehicle!.flight : null;
    final instruments = flight?.hasInstruments() == true
        ? flight!.instruments
        : null;

    final (IconData icon, String label, String? value) = switch (controlId) {
      'heading' => (
        Icons.navigation,
        'HEADING',
        instruments?.hasHeading() == true
            ? instruments!.heading.toStringAsFixed(0).padLeft(3, '0')
            : null,
      ),
      'altitude' => (
        Icons.flight,
        'ALTITUDE',
        instruments?.hasAltitude() == true
            ? '${instruments!.altitude.toStringAsFixed(0)} m'
            : null,
      ),
      'radar-altitude' => (
        Icons.height,
        'RADAR',
        instruments?.hasRadarAltitude() == true
            ? '${instruments!.radarAltitude.toStringAsFixed(0)} m'
            : null,
      ),
      'vertical-speed' => (
        Icons.vertical_align_center,
        'V/SPEED',
        instruments?.hasVerticalSpeedIndicator() == true
            ? '${instruments!.verticalSpeedIndicator.toStringAsFixed(1)} m/s'
            : null,
      ),
      'speed' => (
        Icons.speed,
        'VELOCITY',
        instruments?.hasSpeed() == true
            ? '${instruments!.speed.toStringAsFixed(0)} m/s'
            : null,
      ),
      'g-meter' => (
        Icons.speed,
        'G-METER',
        instruments?.hasGMeter() == true
            ? '${instruments!.gMeter.current.toStringAsFixed(1)} G'
            : null,
      ),
      'boost-engaged' => (
        Icons.rocket_launch,
        'BOOST',
        instruments?.hasBoost() != true
            ? null
            : instruments!.boost.engaged
            ? '${(instruments.boost.output * 100).toStringAsFixed(0)}%'
            : 'IDLE',
      ),
      'atmospheric-density' => (
        Icons.cloud,
        'ATMOS',
        instruments?.hasAtmosphericDensity() == true
            ? '${instruments!.atmosphericDensity.toStringAsFixed(3)} kg/m3'
            : null,
      ),
      'flight-landed' => (
        Icons.flight_land,
        'LANDING',
        flight?.hasState() != true
            ? null
            : flight!.state.isLanded
            ? 'LANDED'
            : 'IN FLIGHT',
      ),
      'flight-coupled' => (
        Icons.sync,
        'FLIGHT MODE',
        flight?.hasSettings() != true || !flight!.settings.hasIfcsCoupled()
            ? null
            : flight.settings.ifcsCoupled.active
            ? 'COUPLED'
            : 'DECOUPLED',
      ),
      _ => throw ArgumentError.value(controlId, 'controlId', 'Unsupported'),
    };

    return TelemetryMetricTile(
      height: dashboardFlightInstrumentHeight,
      icon: icon,
      label: label,
      value: value ?? '--',
      fitText: controlId == 'flight-landed' || controlId == 'flight-coupled',
    );
  }
}
