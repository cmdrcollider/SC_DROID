import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid_relay/main.dart';
import 'package:sc_droid_relay/relay_tray.dart';
import 'package:sc_droid_relay/telemetry_relay.dart';

class UnavailableRelay extends TelemetryRelay {
  UnavailableRelay() : super(onError: (_) {});

  @override
  Future<void> start() async => throw StateError('Test relay unavailable');

  @override
  Future<void> stop() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('sc_droid/relay_tray');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <String>[];

  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('forwards tray events and waits for exit cleanup', () async {
    final exit = Completer<void>();
    final errors = <String>[];
    var exitRequested = false;
    final tray = RelayTray(
      onExitRequested: () {
        exitRequested = true;
        return exit.future;
      },
      onError: errors.add,
    );
    addTearDown(tray.dispose);
    await tray.initialize();
    expect(calls, ['initialize']);

    final response = messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(const MethodCall('exitRequested')),
      null,
    );
    await Future<void>.delayed(Duration.zero);
    expect(exitRequested, isTrue);
    var completed = false;
    unawaited(response.then((_) => completed = true));
    await Future<void>.delayed(Duration.zero);
    expect(completed, isFalse);
    exit.complete();
    await response;

    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(
        const MethodCall('trayError', 'Tray unavailable'),
      ),
      null,
    );
    expect(errors, ['Tray unavailable']);

    await tray.show();
    await tray.minimize();
    await tray.quit();
    expect(calls, ['initialize', 'show', 'minimize', 'quit']);
  });

  test('minimize failures are propagated', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'minimize') {
        throw PlatformException(code: 'tray_unavailable');
      }
      return null;
    });
    final tray = RelayTray(onExitRequested: () async {}, onError: (_) {});
    addTearDown(tray.dispose);
    await tray.initialize();
    await expectLater(tray.minimize(), throwsA(isA<PlatformException>()));
  });

  testWidgets('minimize button uses the tray and reports errors', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final initialized = Completer<void>();
    var failMinimize = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'initialize') await initialized.future;
      if (call.method == 'minimize' && failMinimize) {
        throw PlatformException(code: 'tray_unavailable');
      }
      return null;
    });

    await tester.pumpWidget(
      MaterialApp(home: RelayScreen(relay: UnavailableRelay())),
    );
    final button = find.widgetWithText(OutlinedButton, 'Minimize to Tray');
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);

    initialized.complete();
    await tester.pump();
    expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
    await tester.tap(button);
    await tester.pump();
    expect(calls, ['initialize', 'minimize']);

    failMinimize = true;
    await tester.tap(button);
    await tester.pump();
    expect(find.textContaining('Could not minimize to tray'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test(
    'initialization errors are propagated and unregister the handler',
    () async {
      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: 'tray_unavailable');
      });
      final tray = RelayTray(onExitRequested: () async {}, onError: (_) {});
      await expectLater(tray.initialize(), throwsA(isA<PlatformException>()));
      final reply = await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(const MethodCall('exitRequested')),
        null,
      );
      expect(reply, isNull);
    },
  );
}
