import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sc_droid_relay/main.dart';
import 'package:sc_droid_relay/relay_settings.dart';
import 'package:sc_droid_relay/relay_tray.dart';
import 'package:sc_droid_relay/telemetry_relay.dart';

class UnavailableRelay extends TelemetryRelay {
  UnavailableRelay() : super(onError: (_) {}, onConnectionError: (_) {});

  @override
  Future<void> start() async => throw StateError('Test relay unavailable');

  @override
  Future<void> stop() async {}
}

class PendingRelay extends TelemetryRelay {
  PendingRelay() : super(onError: (_) {}, onConnectionError: (_) {});

  final started = Completer<void>();

  @override
  Future<void> start() => started.future;

  @override
  Future<void> stop() async {}
}

class ReadyRelay extends TelemetryRelay {
  ReadyRelay()
    : super(
        onError: (_) {},
        onConnectionError: (_) {},
        listenAddress: InternetAddress.loopbackIPv4,
      );

  bool running = false;

  @override
  int? get port => running ? listenPort : null;

  @override
  Future<void> start() async => running = true;

  @override
  Future<void> stop() async => running = false;
}

class MemorySettingsFile extends RelaySettingsFile {
  RelaySettings? settings;
  Object? loadError;
  Object? saveError;

  @override
  Future<RelaySettings?> load() async {
    if (loadError != null) throw loadError!;
    return settings;
  }

  @override
  Future<void> save(RelaySettings value) async {
    if (saveError != null) throw saveError!;
    settings = value;
  }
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

  testWidgets('relay uses the standard theme corner radius', (tester) async {
    late ThemeData theme;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          final app = const RelayApp().build(context) as MaterialApp;
          theme = app.theme!;
          return const SizedBox();
        },
      ),
    );
    final card = theme.cardTheme.shape! as RoundedRectangleBorder;
    final button =
        theme.filledButtonTheme.style!.shape!.resolve({})!
            as RoundedRectangleBorder;
    expect(card.borderRadius, BorderRadius.circular(3));
    expect(button.borderRadius, BorderRadius.circular(3));
  });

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
    await tray.setClientAddresses(['192.168.1.12']);
    await tray.quit();
    expect(calls, [
      'initialize',
      'show',
      'minimize',
      'setClientAddresses',
      'quit',
    ]);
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
      MaterialApp(
        home: RelayScreen(
          relay: UnavailableRelay(),
          settingsFile: MemorySettingsFile(),
        ),
      ),
    );

    final button = find.widgetWithText(OutlinedButton, 'Minimize to Tray');
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);

    initialized.complete();
    await tester.pump();
    expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
    expect(calls, [
      'initialize',
      'setIconState',
      'setClientAddresses',
      'minimize',
    ]);

    failMinimize = true;
    await tester.tap(button);
    await tester.pump();
    expect(find.textContaining('Could not minimize to tray'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'tray client addresses follow connection changes and initialization',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final initialized = Completer<void>();
      final updates = <List<String>>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'initialize') await initialized.future;
        if (call.method == 'setClientAddresses') {
          updates.add(List<String>.from(call.arguments as List));
        }
        return null;
      });
      final relay = PendingRelay();
      await tester.pumpWidget(
        MaterialApp(
          home: RelayScreen(relay: relay, settingsFile: MemorySettingsFile()),
        ),
      );
      relay.onClientsChanged!([
        const RelayClient(address: '192.168.1.10', port: 40000),
        const RelayClient(address: '192.168.1.10', port: 40001),
      ]);
      await tester.pump();
      expect(updates, isEmpty);
      initialized.complete();
      await tester.pump();
      expect(updates, [
        ['192.168.1.10'],
      ]);
      relay.onClientsChanged!([
        const RelayClient(address: '192.168.1.10', port: 40001),
        const RelayClient(address: '192.168.1.20', port: 40002),
      ]);
      await tester.pump();
      relay.onClientsChanged!([
        const RelayClient(address: '192.168.1.20', port: 40002),
      ]);
      await tester.pump();
      relay.onClientsChanged!([]);
      await tester.pump();
      expect(updates, [
        ['192.168.1.10'],
        ['192.168.1.10', '192.168.1.20'],
        ['192.168.1.20'],
        <String>[],
      ]);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('tray client update failures are reported', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setClientAddresses') {
        throw PlatformException(code: 'tray_unavailable');
      }
      return null;
    });
    await tester.pumpWidget(
      MaterialApp(
        home: RelayScreen(
          relay: PendingRelay(),
          settingsFile: MemorySettingsFile(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Could not update the system tray clients:'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('saved configuration is loaded before starting', (tester) async {
    final relay = ReadyRelay();
    final file = MemorySettingsFile()
      ..settings = const RelaySettings(
        listenAddress: '127.0.0.1',
        listenPort: 31234,
        gameAddress: '127.0.0.2',
        gamePort: 31235,
      );
    await tester.pumpWidget(
      MaterialApp(
        home: RelayScreen(relay: relay, settingsFile: file),
      ),
    );
    await tester.pumpAndSettle();
    expect(relay.running, isTrue);
    expect(relay.listenPort, 31234);
    expect(relay.targetAddress.address, '127.0.0.2');
    expect(relay.targetPort, 31235);
    expect(find.text('Game: 127.0.0.2:31235'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('unreadable settings prevent startup and allow correction', (
    tester,
  ) async {
    final relay = ReadyRelay();
    final file = MemorySettingsFile()
      ..loadError = const FormatException('bad settings');
    await tester.pumpWidget(
      MaterialApp(
        home: RelayScreen(relay: relay, settingsFile: file),
      ),
    );
    await tester.pumpAndSettle();
    expect(relay.running, isFalse);
    expect(find.textContaining('bad settings'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Configure'),
          )
          .onPressed,
      isNotNull,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('dashboard panels grow with the window and clients scroll', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final relay = PendingRelay();
    await tester.pumpWidget(
      MaterialApp(
        home: RelayScreen(relay: relay, settingsFile: MemorySettingsFile()),
      ),
    );
    await tester.pump();
    final card = find
        .ancestor(
          of: find.text('Connected clients'),
          matching: find.byType(Card),
        )
        .first;
    final height = tester.getSize(card).height;
    tester.view.physicalSize = const Size(1000, 1000);
    await tester.pump();
    expect(tester.getSize(card).height, greaterThan(height));
    relay.onClientsChanged!([
      for (var i = 1; i <= 30; i++)
        RelayClient(address: '192.168.1.$i', port: 40000 + i),
    ]);
    await tester.pump();
    final scroll = find
        .descendant(
          of: find.byKey(const ValueKey('relay-panel-Connected clients')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('192.168.1.30:40030'),
      100,
      scrollable: scroll,
    );
    expect(
      tester.getRect(find.text('192.168.1.30:40030')).bottom,
      lessThanOrEqualTo(tester.getRect(card).bottom),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('tray icon follows connections and prioritizes errors', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final states = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setIconState') states.add(call.arguments as String);
      return null;
    });
    final relay = PendingRelay();
    await tester.pumpWidget(
      MaterialApp(
        home: RelayScreen(relay: relay, settingsFile: MemorySettingsFile()),
      ),
    );
    await tester.pump();
    expect(states, ['normal']);

    relay.onConnectionChanged!(true);
    await tester.pump();
    relay.onConnectionChanged!(false);
    await tester.pump();
    relay.onConnectionChanged!(true);
    await tester.pump();
    relay.started.completeError(StateError('unavailable'));
    await tester.pump();
    relay.onConnectionChanged!(false);
    await tester.pump();
    expect(states, [
      'normal',
      'connected',
      'normal',
      'connected',
      'error',
      'error',
    ]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('relay sections show live client endpoints', (tester) async {
    final relay = PendingRelay();
    await tester.pumpWidget(
      MaterialApp(
        home: RelayScreen(relay: relay, settingsFile: MemorySettingsFile()),
      ),
    );
    await tester.pump();
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('General information'), findsOneWidget);
    expect(find.text('Configured connection'), findsOneWidget);
    expect(find.text('Connected clients'), findsOneWidget);
    expect(find.text('No connected clients.'), findsOneWidget);
    expect(find.text('Game: 127.0.0.1:2942'), findsOneWidget);

    relay.onClientsChanged!([
      const RelayClient(address: '192.168.1.25', port: 49152),
      const RelayClient(address: '192.168.1.26', port: 49153),
    ]);
    await tester.pump();
    expect(find.text('2 active connections'), findsOneWidget);
    expect(find.text('192.168.1.25:49152'), findsOneWidget);
    expect(find.text('192.168.1.26:49153'), findsOneWidget);
    relay.onClientsChanged!([]);
    await tester.pump();
    expect(find.text('No connected clients.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('relay sections remain reachable in a narrow window', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: RelayScreen(
          relay: PendingRelay(),
          settingsFile: MemorySettingsFile(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Status'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Connected clients'),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('relay-dashboard-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Connected clients'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('configuration is available only when stopped and persists', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final relay = ReadyRelay();
    final file = MemorySettingsFile();
    await tester.pumpWidget(
      MaterialApp(
        home: RelayScreen(relay: relay, settingsFile: file),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Configure'),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Stop relay'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Configure'),
          )
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.text('Configure'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('listen-ip')),
      '127.0.0.1',
    );
    await tester.enterText(find.byKey(const ValueKey('listen-port')), '31000');
    await tester.enterText(find.byKey(const ValueKey('game-ip')), '127.0.0.2');
    await tester.enterText(find.byKey(const ValueKey('game-port')), '31001');
    await tester.tap(find.text('Save configuration'));
    await tester.pumpAndSettle();
    expect(file.settings!.listenPort, 31000);
    expect(file.settings!.gameAddress, '127.0.0.2');
    expect(relay.targetAddress.address, '127.0.0.2');
    expect(relay.targetPort, 31001);
    expect(find.text('Game: 127.0.0.2:31001'), findsOneWidget);
    await tester.tap(find.text('Start relay'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Configure'),
          )
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('configuration validates inputs and reports save failures', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final relay = ReadyRelay();
    final file = MemorySettingsFile();
    await tester.pumpWidget(
      MaterialApp(
        home: RelayScreen(relay: relay, settingsFile: file),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stop relay'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configure'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('game-ip')), 'invalid');
    await tester.enterText(find.byKey(const ValueKey('game-port')), '65536');
    await tester.tap(find.text('Save configuration'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid IPv4 address.'), findsOneWidget);
    expect(find.text('Enter a port from 1 to 65535.'), findsOneWidget);
    expect(file.settings, isNull);

    await tester.enterText(find.byKey(const ValueKey('game-ip')), '127.0.0.1');
    await tester.enterText(find.byKey(const ValueKey('game-port')), '2943');
    await tester.tap(find.text('Save configuration'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('points back to the relay listener'),
      findsOneWidget,
    );
    expect(file.settings, isNull);

    await tester.enterText(find.byKey(const ValueKey('game-port')), '2942');
    file.saveError = StateError('disk error');
    await tester.tap(find.text('Save configuration'));
    await tester.pumpAndSettle();
    expect(find.textContaining('disk error'), findsOneWidget);
    expect(relay.targetPort, 2942);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('relay log is collapsed by default and includes startup errors', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: RelayScreen(
          relay: UnavailableRelay(),
          settingsFile: MemorySettingsFile(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('relay-log')), findsNothing);
    await tester.tap(find.text('Relay log'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('relay-log')), findsOneWidget);
    expect(find.textContaining('Relay startup error:'), findsOneWidget);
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
