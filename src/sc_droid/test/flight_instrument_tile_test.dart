import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid/features/telemetry/widgets/flight_instrument_tile.dart';
import 'package:sc_droid/features/telemetry/widgets/telemetry_vitals_widgets.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/api.pb.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/types.pb.dart';

TelemetryStreamResponse frameWith(VehicleFlight flight) =>
    TelemetryStreamResponse(
      vehicle: VehicleFrame(state: VehicleState(flight: flight)),
    );

Future<Map<String, String>> values(
  WidgetTester tester,
  TelemetryStreamResponse frame,
) async {
  final result = <String, String>{};
  for (final id in FlightInstrumentTile.controlIds) {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 120,
              child: FlightInstrumentTile(controlId: id, frame: frame),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull, reason: id);
    result[id] = tester
        .widget<TelemetryMetricTile>(find.byType(TelemetryMetricTile))
        .value;
  }
  return result;
}

Map<String, String> missing() => {
  for (final id in FlightInstrumentTile.controlIds) id: '--',
};

void main() {
  testWidgets('each instrument shows its live value', (tester) async {
    final frame = frameWith(
      VehicleFlight(
        instruments: VehicleFlightInstruments(
          heading: 7,
          altitude: 12640,
          radarAltitude: 82,
          verticalSpeedIndicator: -3.25,
          speed: 184,
          gMeter: Gauge(current: 1.25),
          boost: VehicleThrusterBoost(engaged: true, output: 0.5),
          atmosphericDensity: 1.225,
        ),
        state: VehicleFlightState(isLanded: true),
        settings: VehicleFlightSettings(
          ifcsCoupled: Availability(active: true),
        ),
      ),
    );

    expect(await values(tester, frame), {
      'heading': '007',
      'altitude': '12640 m',
      'radar-altitude': '82 m',
      'vertical-speed': '-3.3 m/s',
      'speed': '184 m/s',
      'g-meter': '1.3 G',
      'boost-engaged': '50%',
      'atmospheric-density': '1.225 kg/m3',
      'flight-landed': 'LANDED',
      'flight-coupled': 'COUPLED',
    });
  });

  testWidgets('false and zero readings are not treated as missing', (
    tester,
  ) async {
    final frame = frameWith(
      VehicleFlight(
        instruments: VehicleFlightInstruments(
          speed: 0,
          boost: VehicleThrusterBoost(engaged: false),
        ),
        state: VehicleFlightState(isLanded: false),
        settings: VehicleFlightSettings(
          ifcsCoupled: Availability(active: false),
        ),
      ),
    );

    expect(await values(tester, frame), {
      ...missing(),
      'speed': '0 m/s',
      'boost-engaged': 'IDLE',
      'flight-landed': 'IN FLIGHT',
      'flight-coupled': 'DECOUPLED',
    });
  });

  testWidgets('absent telemetry shows placeholders', (tester) async {
    for (final frame in [
      TelemetryStreamResponse(),
      frameWith(VehicleFlight()),
      frameWith(
        VehicleFlight(
          instruments: VehicleFlightInstruments(),
          settings: VehicleFlightSettings(),
        ),
      ),
    ]) {
      expect(await values(tester, frame), missing());
    }
  });
}
