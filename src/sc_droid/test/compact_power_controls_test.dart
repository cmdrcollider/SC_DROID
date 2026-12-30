import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid/features/telemetry/telemetry_demo.dart';
import 'package:sc_droid/features/telemetry/widgets/compact_power_controls.dart';
import 'package:sc_droid/features/telemetry/widgets/vehicle_controls.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/api.pb.dart';

final _ok = TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK;

Finder _button(String id) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is VehicleControlCard && widget.controlId == id,
  ),
  matching: find.byType(InkWell),
);

bool _enabled(WidgetTester tester, String id) =>
    tester.widget<InkWell>(_button(id)).onTap != null;

void main() {
  testWidgets('separately positioned controls share a lock across moves', (
    tester,
  ) async {
    final frame = TelemetryDemoFrame.create();
    final pending = Completer<TriggerGameActionResponse>();
    final sent = <String>[];
    var reverse = false;
    var pilot = true;
    var loading = false;
    String? error;
    final actions = [
      TriggerableAction(actionName: 'v_power_set_off'),
      TriggerableAction(actionName: 'v_power_set_weapons_off'),
    ];
    Widget build() => MaterialApp(
      home: Scaffold(
        body: CompactPowerScope(
          frame: frame.deepCopy(),
          pilot: pilot,
          actions: actions,
          loading: loading,
          error: error,
          onTrigger: (action, holdMs) {
            expect(holdMs, 0);
            sent.add(action.actionName);
            return pending.future;
          },
          builder: (context, power) => Column(
            children: [
              for (final id
                  in reverse
                      ? ['power-weapons', 'powerplants']
                      : ['powerplants', 'power-weapons'])
                SizedBox(
                  key: ValueKey(id),
                  width: 140,
                  height: 26,
                  child: CompactPowerButton(controlId: id, power: power),
                ),
              CompactPowerStatus(power: power),
            ],
          ),
        ),
      ),
    );

    await tester.pumpWidget(build());
    expect(_enabled(tester, 'powerplants'), isTrue);
    expect(_enabled(tester, 'power-weapons'), isTrue);
    await tester.tap(_button('powerplants'));
    await tester.pump();
    expect(sent, ['v_power_set_off']);
    expect(_enabled(tester, 'powerplants'), isFalse);
    expect(_enabled(tester, 'power-weapons'), isFalse);
    expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);

    reverse = true;
    await tester.pumpWidget(build());
    expect(_enabled(tester, 'power-weapons'), isFalse);
    pending.complete(TriggerGameActionResponse(status: _ok));
    await tester.pump();
    expect(_enabled(tester, 'power-weapons'), isTrue);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);

    pilot = false;
    await tester.pumpWidget(build());
    expect(_enabled(tester, 'powerplants'), isFalse);
    pilot = true;
    loading = true;
    await tester.pumpWidget(build());
    expect(_enabled(tester, 'powerplants'), isFalse);
    loading = false;
    error = 'offline';
    await tester.pumpWidget(build());
    expect(_enabled(tester, 'powerplants'), isFalse);
    error = null;
    actions.clear();
    await tester.pumpWidget(build());
    expect(_enabled(tester, 'powerplants'), isFalse);
  });

  testWidgets('thruster pending survives moves until telemetry or timeout', (
    tester,
  ) async {
    final frame = TelemetryDemoFrame.create();
    var reverse = false;
    var calls = 0;
    Widget build() => MaterialApp(
      home: Scaffold(
        body: CompactPowerScope(
          frame: frame.deepCopy(),
          pilot: true,
          actions: [
            TriggerableAction(actionName: 'v_power_toggle_thrusters'),
            TriggerableAction(actionName: 'v_power_set_weapons_off'),
          ],
          onTrigger: (action, holdMs) async {
            calls++;
            return TriggerGameActionResponse(status: _ok);
          },
          builder: (context, power) => Column(
            children: [
              for (final id
                  in reverse
                      ? ['power-weapons', 'engines']
                      : ['engines', 'power-weapons'])
                SizedBox(
                  key: ValueKey(id),
                  width: 140,
                  height: 26,
                  child: CompactPowerButton(controlId: id, power: power),
                ),
              CompactPowerStatus(power: power),
            ],
          ),
        ),
      ),
    );

    await tester.pumpWidget(build());
    final initial = frame.vehicle.state.power.engines;
    await tester.tap(_button('engines'));
    await tester.pump();
    expect(calls, 1);
    expect(_enabled(tester, 'engines'), isFalse);
    expect(_enabled(tester, 'power-weapons'), isTrue);
    reverse = true;
    await tester.pumpWidget(build());
    expect(_enabled(tester, 'engines'), isFalse);
    frame.vehicle.state.power.engines = !initial;
    await tester.pumpWidget(build());
    expect(_enabled(tester, 'engines'), isTrue);
    expect(find.byTooltip('Thruster power updated'), findsOneWidget);
    await tester.tap(_button('engines'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 20));
    expect(_enabled(tester, 'engines'), isTrue);
    expect(
      find.text('Thruster state did not update; check telemetry.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('failed responses and exceptions report and release engine', (
    tester,
  ) async {
    final frame = TelemetryDemoFrame.create();
    var throws = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompactPowerScope(
            frame: frame,
            pilot: true,
            actions: [
              TriggerableAction(actionName: 'v_power_toggle_thrusters'),
            ],
            onTrigger: (action, holdMs) async {
              if (throws) throw StateError('link down');
              return TriggerGameActionResponse(
                status:
                    TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_FILTERED,
              );
            },
            builder: (context, power) => Column(
              children: [
                SizedBox(
                  width: 140,
                  height: 26,
                  child: CompactPowerButton(controlId: 'engines', power: power),
                ),
                CompactPowerStatus(power: power),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(_button('engines'));
    await tester.pump();
    expect(_enabled(tester, 'engines'), isTrue);
    expect(find.textContaining('FILTERED'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(_button('engines'))).clearSnackBars();
    await tester.pumpAndSettle();
    throws = true;
    await tester.tap(_button('engines'));
    await tester.pump();
    expect(_enabled(tester, 'engines'), isTrue);
    expect(
      find.textContaining('Power action failed: Bad state: link down'),
      findsOneWidget,
    );
  });
}
