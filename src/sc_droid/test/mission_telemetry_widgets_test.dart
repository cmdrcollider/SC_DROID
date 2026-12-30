import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid/features/telemetry/widgets/first_person_dashboard.dart';
import 'package:sc_droid/features/telemetry/widgets/mission_telemetry_widgets.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/types.pb.dart';

ActorFrame actorWith(ContractDetails details) => ActorFrame(
  state: ActorState(trackedContract: ActorContract(details: details)),
);

Widget readings(ActorFrame? actor) => MaterialApp(
  home: Scaffold(
    body: ListView(
      children: [
        for (final id in MissionTelemetryIds.all)
          SizedBox(
            height: 95,
            width: 300,
            child: MissionTelemetryReading(controlId: id, actor: actor),
          ),
      ],
    ),
  ),
);

Widget panel(ActorFrame? actor) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 350,
        height: 300,
        child: MissionPanel(actor: actor),
      ),
    ),
  ),
);

void main() {
  testWidgets('individual readings show live values and update independently', (
    tester,
  ) async {
    final time = DateTime.utc(2025, 6, 12, 14, 30);
    final details = ContractDetails(
      title: 'Supply run',
      giverName: 'Tessa',
      currentObjective: ContractObjective(text: 'Deliver the cargo'),
      objectivesCompleted: 1,
      objectivesTotal: 3,
      endsAtUnixMs: Int64(time.millisecondsSinceEpoch),
    );
    final actor = actorWith(details);
    final local = time.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    final deadline =
        '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
    await tester.pumpWidget(readings(actor));
    for (final value in [
      'Supply run',
      'Tessa',
      'Deliver the cargo',
      '1 / 3',
      deadline,
    ]) {
      expect(find.text(value), findsOneWidget);
    }

    details.title = 'New assignment';
    details.currentObjective.text = 'Collect supplies';
    details.objectivesCompleted = 2;
    await tester.pumpWidget(readings(actorWith(details)));
    expect(find.text('Supply run'), findsNothing);
    expect(find.text('New assignment'), findsOneWidget);
    expect(find.text('Collect supplies'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('Tessa'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing and partial telemetry is not reported as progress', (
    tester,
  ) async {
    for (final actor in [
      null,
      ActorFrame(),
      ActorFrame(state: ActorState(trackedContract: ActorContract())),
    ]) {
      await tester.pumpWidget(readings(actor));
      expect(find.text('NO ACTIVE CONTRACT'), findsOneWidget);
      expect(find.text('NO ACTIVE OBJECTIVE'), findsOneWidget);
      expect(find.text('--'), findsNWidgets(2));
      expect(find.text('-- / --'), findsOneWidget);
    }
    await tester.pumpWidget(
      readings(
        actorWith(ContractDetails(currentObjective: ContractObjective())),
      ),
    );
    expect(find.text('NO ACTIVE OBJECTIVE'), findsOneWidget);
    expect(find.text('0 / 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MissionPanel retains its existing content and updates', (
    tester,
  ) async {
    await tester.pumpWidget(panel(null));
    for (final text in [
      'MISSION',
      'CONTRACT',
      'NO ACTIVE CONTRACT',
      'NO ACTIVE OBJECTIVE',
      'GIVER  --',
      '0 / 0',
      'DEADLINE  --',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    final actor = actorWith(
      ContractDetails(
        title: 'Rescue',
        giverName: 'Alex',
        currentObjective: ContractObjective(text: 'Find the crew'),
        objectivesCompleted: 2,
        objectivesTotal: 4,
      ),
    );
    await tester.pumpWidget(panel(actor));
    for (final text in [
      'Rescue',
      'Find the crew',
      'GIVER  Alex',
      '2 / 4',
      'DEADLINE  --',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    final title = tester.widget<Text>(find.text('Rescue'));
    expect(title.maxLines, 1);
    expect(title.overflow, TextOverflow.ellipsis);
    expect(tester.getSize(find.byType(MissionPanel)), const Size(350, 300));
    await tester.pumpWidget(panel(null));
    expect(find.text('Rescue'), findsNothing);
    expect(find.text('NO ACTIVE CONTRACT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('readings tolerate small placements and long objectives', (
    tester,
  ) async {
    final actor = actorWith(
      ContractDetails(
        currentObjective: ContractObjective(text: 'Deliver cargo ' * 30),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 25,
            height: 20,
            child: MissionTelemetryReading(
              controlId: MissionTelemetryIds.objective,
              actor: actor,
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  test('out-of-range deadlines are reported explicitly', () {
    final actor = actorWith(
      ContractDetails(endsAtUnixMs: Int64.parseInt('9223372036854775807')),
    );
    expect(MissionTelemetryData(actor).deadline, 'INVALID DEADLINE');
  });
}
