import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid/features/telemetry/telemetry_demo.dart';
import 'package:sc_droid/features/telemetry/widgets/vehicle_controls.dart';

void main() {
  testWidgets('quantum travel controls are live independent rows', (
    tester,
  ) async {
    final frame = TelemetryDemoFrame.create();
    Widget showFrame({double width = 350}) => MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            for (final id in [
              'quantum-destination',
              'quantum-eta',
              'quantum-distance',
            ])
              SizedBox(
                width: width,
                child: VehicleControlCard(controlId: id, frame: frame),
              ),
          ],
        ),
      ),
    );

    await tester.pumpWidget(showFrame());
    for (final (label, value) in [
      ('DESTINATION', 'MicroTech'),
      ('ETA', '18.0 s'),
      ('DISTANCE', '124000 m'),
    ]) {
      expect(find.text(label), findsOneWidget);
      expect(find.text(value), findsOneWidget);
      final labelRect = tester.getRect(find.text(label));
      final valueRect = tester.getRect(find.text(value));
      expect(valueRect.left, greaterThan(labelRect.left));
      expect(valueRect.center.dy, closeTo(labelRect.center.dy, 1));
    }

    frame.vehicle.state.quantumTravel.clearEtaSeconds();
    await tester.pumpWidget(showFrame(width: 60));
    expect(find.text('--'), findsOneWidget);
    expect(tester.takeException(), isNull);
    frame.clearVehicle();
    await tester.pumpWidget(showFrame());
    expect(find.text('--'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });
}
