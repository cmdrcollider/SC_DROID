import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:grpc/grpc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sc_droid/core/network/host_discovery.dart';
import 'package:sc_droid/core/network/telemetry_client.dart';
import 'package:sc_droid/core/theme/app_theme.dart';
import 'package:sc_droid/core/settings/settings_service.dart';
import 'package:sc_droid/core/widgets/app_version_title.dart';
import 'package:sc_droid/features/connection/connection_screen.dart';
import 'package:sc_droid/features/telemetry/telemetry_app.dart';
import 'package:sc_droid/features/telemetry/widgets/auto_dashboard_panels.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_mode_switch.dart';
import 'package:sc_droid/features/telemetry/widgets/telemetry_vitals_widgets.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/api.pb.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/types.pb.dart';
import 'package:sc_droid/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class FakeWakelock extends WakelockPlusWindowsPlugin {
  final calls = <bool>[];
  Completer<void>? pendingEnable;
  bool ignoreEnable = false;
  bool _enabled = false;

  @override
  Future<void> toggle({required bool enable}) async {
    calls.add(enable);
    if (enable && pendingEnable != null) await pendingEnable!.future;
    if (enable && ignoreEnable) return;
    _enabled = enable;
  }

  @override
  Future<bool> get enabled async => _enabled;
}

class FakeTelemetryClient extends TelemetryClientService {
  final streams = <StreamController<TelemetryStreamResponse>>[];
  String passphrase = '';
  int disconnects = 0;

  @override
  Future<void> connect(
    String host,
    int port, {
    required String passphrase,
  }) async {
    this.passphrase = passphrase;
  }

  @override
  Stream<TelemetryStreamResponse> subscribeTelemetry() {
    final controller = StreamController<TelemetryStreamResponse>.broadcast();
    streams.add(controller);
    return controller.stream;
  }

  @override
  String describeError(Object error) =>
      describeTelemetryError(error, passphrase: passphrase);

  @override
  Future<ListTriggerableActionsResponse> listTriggerableActions() async =>
      ListTriggerableActionsResponse();

  @override
  Future<void> disconnect() async {
    disconnects++;
  }
}

void main() {
  late FakeWakelock wakeLock;
  late Directory settingsDirectory;
  setUpAll(() {
    settingsDirectory = Directory.systemTemp.createTempSync(
      'scdroid-widget-test-',
    );
    SettingsService.debugSettingsFile = File(
      '${settingsDirectory.path}${Platform.pathSeparator}settings.ini',
    );
  });
  tearDownAll(() {
    SettingsService.debugSettingsFile = null;
    settingsDirectory.deleteSync(recursive: true);
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    wakeLock = FakeWakelock();
    wakelockPlusPlatformInstance = wakeLock;
  });

  testWidgets(
    'stream errors and closure return to a persistent connection log',
    (tester) async {
      final client = FakeTelemetryClient();
      addTearDown(() async {
        for (final stream in client.streams) {
          await stream.close();
        }
      });

      await tester.runAsync(() async {
        await tester.pumpWidget(
          ThemeSelection(
            selected: AppTheme.standard,
            onChanged: (_) {},
            child: MaterialApp(home: TelemetryApp(telemetryClient: client)),
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await tester.pump();

        final passphrase = find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == 'Telemetry passphrase',
        );
        final host = find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.labelText == 'Host IP (e.g. 192.168.1.42)',
        );
        await tester.enterText(passphrase, 'secret-typo');
        await tester.enterText(host, '127.0.0.1');

        Future<void> connect() async {
          await tester.ensureVisible(find.text('Link'));
          for (var i = 0; i < 50; i++) {
            final button = tester.widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Link'),
            );
            if (button.onPressed != null) break;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            await tester.pump();
          }
          await tester.tap(find.text('Link'));
          for (
            var i = 0;
            i < 50 && find.byTooltip('Disconnect').evaluate().isEmpty;
            i++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            await tester.pump();
          }
          expect(find.byTooltip('Disconnect'), findsOneWidget);
        }

        String logText() => tester
            .widget<SelectableText>(
              find.descendant(
                of: find.byKey(const ValueKey('connection-log')),
                matching: find.byType(SelectableText),
              ),
            )
            .data!;

        Future<void> showLog() async {
          final title = find.text('Connection log');
          await tester.ensureVisible(title);
          await tester.tap(title);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
        }

        await connect();
        client.streams.last.add(TelemetryStreamResponse());
        await tester.pump();
        await tester.pump();
        client.streams.last.addError(
          GrpcError.unauthenticated('Invalid secret-typo'),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('Connection log'), findsOneWidget);
        await showLog();
        expect(logText(), contains('Check the telemetry passphrase'));
        expect(logText(), contains('Invalid [redacted]'));
        expect(logText(), isNot(contains('secret-typo')));
        expect(logText(), isNot(contains('connection closed by the host')));
        expect(client.disconnects, 1);

        await connect();
        await client.streams.last.close();
        await tester.pump();
        await tester.pump();
        expect(find.text('Connection log'), findsOneWidget);
        await showLog();
        expect(logText(), contains('Check the telemetry passphrase'));
        expect(logText(), contains('Telemetry connection closed by the host'));
        expect(client.disconnects, 2);

        await connect();
        client.streams.last.addError(
          GrpcError.unavailable('Connection forcibly closed by peer'),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('Connection log'), findsOneWidget);
        await showLog();
        expect(logText(), contains('UNAVAILABLE'));
        expect(logText(), contains('Connection forcibly closed by peer'));
        expect(client.disconnects, 3);

        await tester.pumpWidget(const SizedBox());
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await tester.pump();
      });
    },
  );

  testWidgets('connection log is below controls, collapsible and scrollable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final client = FakeTelemetryClient();
    await tester.pumpWidget(
      ThemeSelection(
        selected: AppTheme.standard,
        onChanged: (_) {},
        child: MaterialApp(
          home: ConnectionScreen(
            telemetryClient: client,
            onConnected: () {},
            onPreviewDemo: () {},
            log: List.generate(20, (index) => 'Connection error $index'),
            onLog: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    final log = find.byKey(const ValueKey('connection-log'));
    final title = find.text('Connection log');
    expect(
      tester.getTopLeft(title).dy,
      greaterThan(tester.getBottomLeft(find.text('Link')).dy),
    );
    expect(log, findsNothing);
    await tester.ensureVisible(title);
    await tester.tap(title);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(log);
    await tester.pump();
    final scroll = tester.widget<SingleChildScrollView>(log).controller!;
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    expect(scroll.offset, scroll.position.maxScrollExtent);
    await tester.drag(log, const Offset(0, 70));
    await tester.pump();
    expect(scroll.offset, lessThan(scroll.position.maxScrollExtent));

    await tester.ensureVisible(title);
    await tester.tap(title);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(log, findsNothing);
    await tester.tap(title);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(log, findsOneWidget);
    expect(scroll.offset, scroll.position.maxScrollExtent);
    expect(tester.takeException(), isNull);
  });

  testWidgets('connection layout fills height and log fills width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1264, 711);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ThemeSelection(
        selected: AppTheme.standard,
        onChanged: (_) {},
        child: MaterialApp(
          home: ConnectionScreen(
            telemetryClient: FakeTelemetryClient(),
            onConnected: () {},
            onPreviewDemo: () {},
            log: const [],
            onLog: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    final tile = find.byType(ExpansionTile);
    expect(tester.getBottomLeft(tile).dy, closeTo(691, 1));
    expect(find.byKey(const ValueKey('connection-log')), findsNothing);

    await tester.tap(find.text('Connection log'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final panel = find.byKey(const ValueKey('connection-log-panel'));
    expect(tester.getSize(panel).width, closeTo(tester.getSize(tile).width, 1));
    final message = find.descendant(
      of: panel,
      matching: find.byType(SelectableText),
    );
    expect(
      tester.getSize(message).width,
      closeTo(tester.getSize(panel).width - 22, 1),
    );
    expect(tester.getBottomLeft(tile).dy, closeTo(691, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('host list fills remaining height and responds to resizing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1208, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final hosts = List.generate(
      6,
      (index) => TelemetryHost(
        name: 'Host $index',
        ip: '192.168.1.${index + 1}',
        port: 2943,
      ),
    );
    await tester.pumpWidget(
      ThemeSelection(
        selected: AppTheme.milspec,
        onChanged: (_) {},
        child: MaterialApp(
          theme: buildAppTheme(AppTheme.milspec),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.25)),
            child: child!,
          ),
          home: ConnectionScreen(
            telemetryClient: FakeTelemetryClient(),
            onConnected: () {},
            onPreviewDemo: () {},
            log: const [],
            onLog: (_) {},
            hostsStream: Stream.value(hosts),
          ),
        ),
      ),
    );
    await tester.pump();
    final hostArea = find.byKey(const ValueKey('discovered-hosts'));
    final divider = find.byKey(const ValueKey('connection-controls-divider'));
    final initialHeight = tester.getSize(hostArea).height;
    expect(initialHeight, greaterThan(200));
    expect(
      tester.getBottomLeft(hostArea).dy,
      closeTo(tester.getTopLeft(divider).dy, 1),
    );
    expect(
      tester.getBottomLeft(find.text('Host 1')).dy,
      lessThan(tester.getBottomLeft(hostArea).dy),
    );

    final list = find.descendant(of: hostArea, matching: find.byType(ListView));
    await tester.drag(list, const Offset(0, -1000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Host 5'), findsOneWidget);

    await tester.tap(find.text('Connection log'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getSize(hostArea).height, closeTo(initialHeight - 110, 2));
    expect(
      tester.getBottomLeft(hostArea).dy,
      closeTo(tester.getTopLeft(divider).dy, 1),
    );

    tester.view.physicalSize = const Size(1208, 920);
    await tester.pump();
    expect(tester.getSize(hostArea).height, closeTo(initialHeight + 42, 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'passphrase visibility can be toggled without changing its text',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pump();

      final passphrase = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.labelText == 'Telemetry passphrase',
      );
      await tester.ensureVisible(passphrase);
      await tester.enterText(passphrase, 'example-passphrase');
      expect(tester.widget<TextField>(passphrase).obscureText, isTrue);

      await tester.tap(find.byTooltip('Show passphrase'));
      await tester.pump();
      expect(tester.widget<TextField>(passphrase).obscureText, isFalse);
      expect(
        tester.widget<TextField>(passphrase).controller!.text,
        'example-passphrase',
      );

      await tester.tap(find.byTooltip('Hide passphrase'));
      await tester.pump();
      expect(tester.widget<TextField>(passphrase).obscureText, isTrue);
      expect(
        tester.widget<TextField>(passphrase).controller!.text,
        'example-passphrase',
      );
    },
  );

  testWidgets('dashboard keeps the screen awake only in the foreground', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    expect(wakeLock.calls, isEmpty);

    await tester.tap(find.text('Dashboard preview'));
    await tester.pump();
    await tester.pump();
    expect(wakeLock.calls, [true]);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(wakeLock.calls, [true, false]);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(wakeLock.calls, [true, false, true]);

    await tester.tap(find.byTooltip('Disconnect'));
    await tester.pump();
    await tester.pump();
    expect(wakeLock.calls, [true, false, true, false]);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(wakeLock.calls, [true, false, true, false]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('pending wake requests are released after leaving', (
    tester,
  ) async {
    wakeLock.pendingEnable = Completer<void>();
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.tap(find.text('Dashboard preview'));
    await tester.pump();
    expect(wakeLock.calls, [true]);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(wakeLock.calls, [true]);

    wakeLock.pendingEnable!.complete();
    await tester.pump();
    await tester.pump();
    expect(wakeLock.calls, [true, false, false]);
    expect(await wakeLock.enabled, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('dashboard started in the background waits for resume', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.tap(find.text('Dashboard preview'));
    await tester.pump();
    expect(wakeLock.calls, isEmpty);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(wakeLock.calls, [true]);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(wakeLock.calls, [true, false]);
  });

  testWidgets('a failed screen wake request is reported', (tester) async {
    wakeLock.ignoreEnable = true;
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.tap(find.text('Dashboard preview'));
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isA<StateError>());

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(wakeLock.calls, [true, false]);
  });

  testWidgets('Windows uses the native display and sleep request', (
    tester,
  ) async {
    const channel = MethodChannel('sc_droid/screen_wake');
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      debugDefaultTargetPlatformOverride = null;
    });

    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.tap(find.text('Dashboard preview'));
    await tester.pump();
    expect(calls.map((call) => (call.method, call.arguments)), [
      ('toggle', true),
    ]);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(calls.map((call) => (call.method, call.arguments)), [
      ('toggle', true),
      ('toggle', false),
    ]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  test('legacy theme selections map to their successor palettes', () {
    for (final name in ['anvil', 'anvilPremium', 'milspec']) {
      expect(AppTheme.fromStorage(name), AppTheme.milspec);
    }
    for (final name in ['drake', 'drakeInterplanetary', 'industrial']) {
      expect(AppTheme.fromStorage(name), AppTheme.industrial);
    }
    expect(AppTheme.fromStorage('unknown'), AppTheme.standard);
  });

  for (final (name, palette) in [
    ('anvil', CockpitPalette.milspec),
    ('anvilPremium', CockpitPalette.milspec),
    ('drake', CockpitPalette.industrial),
    ('drakeInterplanetary', CockpitPalette.industrial),
  ]) {
    testWidgets('restores legacy $name selection', (tester) async {
      SharedPreferences.setMockInitialValues({'appearance.theme': name});
      await tester.pumpWidget(const MyApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        CockpitPalette.of(tester.element(find.byType(Scaffold).first)).accent,
        palette.accent,
      );
      expect(
        tester
            .widget<CockpitCrtOverlay>(find.byType(CockpitCrtOverlay))
            .enabled,
        isTrue,
      );
    });
  }

  for (final (theme, palette) in [
    (AppTheme.milspec, CockpitPalette.milspec),
    (AppTheme.industrial, CockpitPalette.industrial),
  ]) {
    testWidgets(
      '${theme.label} harmonizes telemetry but keeps alerts distinct',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(theme),
            home: Scaffold(
              body: CompactVitalsGrid(
                vitals: ActorVitals(intoxicationLevel: 2),
                environment: ActorEnvironment(breathableAtmosphere: false),
              ),
            ),
          ),
        );

        Color? iconColor(String label) {
          final tile = find.ancestor(
            of: find.text(label),
            matching: find.byType(CompactTelemetryTile),
          );
          return tester
              .widget<Icon>(
                find.descendant(of: tile, matching: find.byType(Icon)),
              )
              .color;
        }

        expect(iconColor('HEALTH'), palette.accent);
        expect(iconColor('OXYGEN'), palette.accent);
        expect(iconColor('INTOXICATION'), Colors.orange);
        expect(iconColor('ATMOS'), const Color(0xFFEF5A67));
      },
    );

    testWidgets('${theme.label} CRT scanlines leave controls usable', (
      tester,
    ) async {
      final boundaryKey = GlobalKey();
      var presses = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(theme),
          home: Center(
            child: RepaintBoundary(
              key: boundaryKey,
              child: SizedBox(
                width: 100,
                height: 100,
                child: CockpitCrtOverlay(
                  enabled: true,
                  child: ColoredBox(
                    color: Colors.white,
                    child: TextButton(
                      onPressed: () => presses++,
                      child: const Text('Press'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final boundary =
          boundaryKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final pixels = (await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        image.dispose();
        return data;
      }))!;
      int redAt(int y) => pixels.getUint8((y * 100 + 5) * 4);
      expect(redAt(20), lessThan(redAt(22)));
      await tester.tap(find.text('Press'));
      expect(presses, 1);
    });
  }

  testWidgets('Version lookup errors are visible', (tester) async {
    const channel = MethodChannel('dev.fluttercommunity.plus/package_info');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'version-unavailable');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AppVersionTitle(title: 'SC_DROID')),
      ),
    );
    await tester.pump();

    expect(find.text('SC_DROID'), findsOneWidget);
    expect(find.text('Version unavailable'), findsOneWidget);
  });

  testWidgets('App version appears on connection and dashboard screens', (
    tester,
  ) async {
    void expectAligned(String title) {
      double baseline(String text) {
        final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
        return paragraph
            .localToGlobal(
              Offset(
                0,
                paragraph.getDryBaseline(
                  paragraph.constraints,
                  TextBaseline.alphabetic,
                )!,
              ),
            )
            .dy;
      }

      expect(baseline('v9.8.7'), closeTo(baseline(title), 0.1));
    }

    PackageInfo.setMockInitialValues(
      appName: 'SC_DROID',
      packageName: 'sc_droid',
      version: '9.8.7',
      buildNumber: '42',
      buildSignature: '',
    );
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.text('[SC_DROID]'), findsOneWidget);
    expect(find.text('LINK'), findsOneWidget);
    expect(find.text('v9.8.7'), findsOneWidget);
    expectAligned('[SC_DROID]');
    expect(
      tester.getRect(find.text('v9.8.7')).right,
      lessThanOrEqualTo(
        tester.getRect(find.byTooltip('Select theme')).left + 0.01,
      ),
    );
    expect(
      tester.getRect(find.byTooltip('Select theme')).right,
      lessThanOrEqualTo(tester.getRect(find.text('LINK')).left + 0.01),
    );
    expect(find.text('Telemetry passphrase'), findsOneWidget);

    await tester.tap(find.text('Dashboard preview'));
    await tester.pump();
    await tester.pump();
    expect(find.text('[SC_DROID]'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Adapt'),
      ),
      findsNothing,
    );
    expect(find.text('v9.8.7'), findsOneWidget);
    expectAligned('[SC_DROID]');
  });

  testWidgets('App version remains readable in a narrow header', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    PackageInfo.setMockInitialValues(
      appName: 'SC_DROID',
      packageName: 'sc_droid',
      version: '0.0.1',
      buildNumber: '1',
      buildSignature: '',
    );

    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(
      tester
          .renderObject<RenderParagraph>(find.text('v0.0.1'))
          .didExceedMaxLines,
      isFalse,
    );
    await tester.tap(find.byTooltip('Select theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Industrial'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byTooltip('Dashboard preview'));
    await tester.pump();
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Adapt'),
      ),
      findsNothing,
    );
    expect(
      CockpitPalette.of(tester.element(find.byType(Scaffold).first)).accent,
      CockpitPalette.industrial.accent,
    );
    expect(
      tester
          .renderObject<RenderParagraph>(find.text('v0.0.1'))
          .didExceedMaxLines,
      isFalse,
    );
  });

  for (final width in [320.0, 500.0, 700.0, 800.0, 1100.0, 1200.0]) {
    testWidgets(
      'app bar navigates dashboards without a redundant title at $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        PackageInfo.setMockInitialValues(
          appName: 'SC_DROID',
          packageName: 'sc_droid',
          version: '0.0.1',
          buildNumber: '1',
          buildSignature: '',
        );
        final client = FakeTelemetryClient();
        await tester.pumpWidget(
          ThemeSelection(
            selected: AppTheme.standard,
            onChanged: (_) {},
            child: MaterialApp(home: TelemetryApp(telemetryClient: client)),
          ),
        );
        await tester.pump();
        await tester.tap(
          width < 700
              ? find.byTooltip('Dashboard preview')
              : find.text('Dashboard preview'),
        );
        await tester.pumpAndSettle();

        final appBar = find.byType(AppBar);
        final navigation = find.descendant(
          of: appBar,
          matching: find.byType(DashboardModeSwitch),
        );
        expect(navigation, findsOneWidget);
        expect(find.byType(DashboardModeSwitch), findsOneWidget);
        expect(
          tester.getRect(navigation).right,
          lessThanOrEqualTo(tester.getRect(find.byTooltip('Disconnect')).left),
        );
        if (width >= 1100) {
          final label = tester.renderObject<RenderParagraph>(
            find.text('ADAPT'),
          );
          expect(
            label.size.height,
            lessThanOrEqualTo(label.preferredLineHeight + 1),
          );
        }
        for (final entry in [
          (DashboardMode.auto, 'Adapt', 'Adapt'),
          (DashboardMode.person, 'Person', 'Person'),
          (DashboardMode.flight, 'Pilot', 'Pilot'),
          (DashboardMode.designer, 'Dashboard designer', 'Dashboard Designer'),
        ]) {
          await tester.tap(find.byTooltip(entry.$2));
          await tester.pumpAndSettle();
          expect(
            find.descendant(of: appBar, matching: find.text(entry.$3)),
            findsNothing,
          );
          expect(
            tester.getSize(find.byType(AppVersionTitle)).width,
            greaterThan(40),
          );
          final appTitle = tester.getRect(find.text('[SC_DROID]'));
          final version = tester.getRect(find.text('v0.0.1'));
          final theme = tester.getRect(find.byTooltip('Select theme'));
          expect(appTitle.right, lessThanOrEqualTo(version.left));
          expect(version.right, lessThanOrEqualTo(theme.left));
          expect(
            theme.right,
            lessThanOrEqualTo(tester.getRect(navigation).left),
          );
          expect(
            tester.widget<DashboardModeSwitch>(navigation).selected,
            entry.$1,
          );
          expect(find.byType(DashboardModeSwitch), findsOneWidget);
          expect(find.byTooltip('Open dashboard designer'), findsNothing);
          expect(tester.takeException(), isNull);
        }
        expect(find.byTooltip('Edit dashboard'), findsOneWidget);
        await tester.tap(find.byTooltip('Edit dashboard'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Adapt'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Dashboard designer'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Edit dashboard'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('panel shell spacing is uniform across styles', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 200,
                child: AutoPanel(
                  key: ValueKey('regular-panel'),
                  title: 'Commands',
                  icon: Icons.gamepad,
                  shrinkWrap: true,
                  child: SizedBox(key: ValueKey('regular-content'), height: 20),
                ),
              ),
              SizedBox(
                width: 200,
                child: AutoPanel(
                  key: ValueKey('cockpit-panel'),
                  title: 'Vitals',
                  icon: Icons.favorite,
                  shrinkWrap: true,
                  cockpitStyle: true,
                  child: SizedBox(key: ValueKey('cockpit-content'), height: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final regularPanel = tester.getRect(
      find.byKey(const ValueKey('regular-panel')),
    );
    final cockpitPanel = tester.getRect(
      find.byKey(const ValueKey('cockpit-panel')),
    );
    final regularContent = tester.getRect(
      find.byKey(const ValueKey('regular-content')),
    );
    final cockpitContent = tester.getRect(
      find.byKey(const ValueKey('cockpit-content')),
    );
    expect(regularContent.left - regularPanel.left, 9);
    expect(cockpitContent.left - cockpitPanel.left, 9);
    expect(regularContent.top - regularPanel.top, 31);
    expect(cockpitContent.top - cockpitPanel.top, 31);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Standard buttons and panels use tight rounded corners', (
    tester,
  ) async {
    final theme = buildAppTheme(AppTheme.standard);
    final expected = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(CockpitPalette.industrial.radius),
    );
    for (final style in [
      theme.filledButtonTheme.style,
      theme.elevatedButtonTheme.style,
      theme.outlinedButtonTheme.style,
      theme.textButtonTheme.style,
      theme.segmentedButtonTheme.style,
    ]) {
      expect(style?.shape?.resolve({}), expected);
    }
    expect(theme.cardTheme.shape, expected);

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: AutoPanel(
            title: 'Panel',
            icon: Icons.dashboard,
            shrinkWrap: true,
            child: SizedBox(height: 20),
          ),
        ),
      ),
    );
    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(AutoPanel),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      (container.decoration! as BoxDecoration).borderRadius,
      BorderRadius.circular(CockpitPalette.industrial.radius),
    );
  });

  testWidgets('Standard cockpit panels match the relay surface palette', (
    tester,
  ) async {
    final theme = buildAppTheme(AppTheme.standard);
    final relayColors = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00A7A7),
      brightness: Brightness.dark,
    );
    final palette = theme.extension<CockpitPalette>()!;
    expect(palette.background, relayColors.surface);
    expect(palette.header, relayColors.surfaceContainerHigh);
    expect(palette.tile, relayColors.surfaceContainerHigh);
    expect(palette.border, relayColors.outlineVariant);

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: AutoPanel(
            title: 'Panel',
            icon: Icons.dashboard,
            shrinkWrap: true,
            child: SizedBox(height: 20),
          ),
        ),
      ),
    );
    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(AutoPanel),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(
      (container.decoration! as BoxDecoration).color,
      relayColors.surfaceContainerLow,
    );
  });

  testWidgets('theme selector remains icon-only across themes', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    void expectIconOnly() {
      final selector = find.byType(ThemeSelector);
      final button = tester.widget<IconButton>(
        find.descendant(of: selector, matching: find.byType(IconButton)),
      );
      expect(button.style, isNull);
      expect(
        find.descendant(
          of: selector,
          matching: find.byType(CockpitScreenEffect),
        ),
        findsNothing,
      );
    }

    Future<void> select(String name) async {
      await tester.tap(find.byTooltip('Select theme'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text(name));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    expectIconOnly();
    await select('Milspec');
    expectIconOnly();
    await tester.tap(find.byTooltip('Dashboard preview'));
    await tester.pump();
    await tester.pump();
    expectIconOnly();
    await select('Industrial');
    expectIconOnly();
    await select('Standard');
    expectIconOnly();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Theme selection applies to both screens and survives restart', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    await tester.tap(find.byTooltip('Select theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Industrial'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    BuildContext appContext() => tester.element(find.byType(Scaffold).first);
    expect(
      CockpitPalette.of(appContext()).accent,
      CockpitPalette.industrial.accent,
    );
    expect(
      (await SharedPreferences.getInstance()).getString('appearance.theme'),
      'industrial',
    );

    await tester.tap(find.text('Dashboard preview'));
    await tester.pump();
    await tester.pump();
    expect(find.byTooltip('Select theme'), findsOneWidget);
    expect(
      CockpitPalette.of(appContext()).panel,
      CockpitPalette.industrial.panel,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).color ==
                CockpitPalette.industrial.tile,
      ),
      findsWidgets,
    );

    await tester.tap(find.byTooltip('Select theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Standard'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byTooltip('Adapt'), findsOneWidget);
    expect(
      CockpitPalette.of(appContext()).accent,
      CockpitPalette.standard.accent,
    );

    await tester.tap(find.byTooltip('Select theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Industrial'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      CockpitPalette.of(appContext()).accent,
      CockpitPalette.industrial.accent,
    );

    await tester.tap(find.byTooltip('Select theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Standard'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      CockpitPalette.of(appContext()).accent,
      CockpitPalette.standard.accent,
    );
  });

  testWidgets('Milspec styles dashboards and is restored after restart', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.tap(find.byTooltip('Select theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Milspec'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    BuildContext appContext() => tester.element(find.byType(Scaffold).first);
    expect(
      CockpitPalette.of(appContext()).accent,
      CockpitPalette.milspec.accent,
    );
    expect(
      (await SharedPreferences.getInstance()).getString('appearance.theme'),
      'milspec',
    );

    await tester.tap(find.byTooltip('Dashboard preview'));
    await tester.pump();
    await tester.pump();
    expect(find.byTooltip('Adapt'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).color ==
                CockpitPalette.milspec.tile,
      ),
      findsWidgets,
    );

    await tester.tap(find.byTooltip('Pilot'));
    await tester.pump();
    expect(find.text('FLIGHT CORE'), findsOneWidget);
    expect(CockpitPalette.of(appContext()).panel, CockpitPalette.milspec.panel);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      CockpitPalette.of(appContext()).accent,
      CockpitPalette.milspec.accent,
    );

    await tester.tap(find.byTooltip('Select theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Industrial'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      CockpitPalette.of(appContext()).accent,
      CockpitPalette.industrial.accent,
    );
  });

  testWidgets('Industrial styles working controls and persists', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.tap(find.byTooltip('Select theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Industrial'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    BuildContext appContext() => tester.element(find.byType(Scaffold).first);
    expect(
      CockpitPalette.of(appContext()).accent,
      CockpitPalette.industrial.accent,
    );
    expect(
      (await SharedPreferences.getInstance()).getString('appearance.theme'),
      'industrial',
    );

    await tester.tap(find.byTooltip('Dashboard preview'));
    await tester.pump();
    await tester.pump();
    tester.view.physicalSize = const Size(800, 600);
    await tester.pump();
    await tester.tap(find.byTooltip('Pilot'));
    await tester.pump();
    expect(
      tester
          .widget<SegmentedButton<DashboardMode>>(
            find.byType(SegmentedButton<DashboardMode>),
          )
          .selected,
      {DashboardMode.flight},
    );
    expect(
      find.ancestor(
        of: find.byTooltip('Pilot'),
        matching: find.byType(CockpitScreenEffect),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Person'));
    await tester.pump();
    final command = find.text('WAVE');
    final button = find.ancestor(
      of: command,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).gradient != null,
      ),
    );
    expect(button, findsOneWidget);
    expect(
      find.ancestor(of: command, matching: find.byType(CockpitScreenEffect)),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      CockpitPalette.of(appContext()).accent,
      CockpitPalette.industrial.accent,
    );
  });

  for (final theme in [AppTheme.industrial, AppTheme.milspec]) {
    testWidgets(
      '${theme.label} controls respond to press and disabled states',
      (tester) async {
        var presses = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(theme),
            home: Scaffold(
              body: Column(
                children: [
                  OutlinedButton(
                    onPressed: () => presses++,
                    child: const Text('Enabled control'),
                  ),
                  const OutlinedButton(
                    onPressed: null,
                    child: Text('Disabled control'),
                  ),
                  FilledButton(onPressed: () {}, child: const Text('Filled')),
                ],
              ),
            ),
          ),
        );

        Finder effectFor(String label) => find.ancestor(
          of: find.text(label),
          matching: find.byType(CockpitScreenEffect),
        );

        expect(
          tester
              .widget<CockpitScreenEffect>(effectFor('Enabled control'))
              .enabled,
          isTrue,
        );
        expect(
          tester
              .widget<CockpitScreenEffect>(effectFor('Disabled control'))
              .enabled,
          isFalse,
        );
        expect(effectFor('Filled'), findsOneWidget);
        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Enabled control')),
        );
        await tester.pump();
        expect(
          tester
              .widget<CockpitScreenEffect>(effectFor('Enabled control'))
              .active,
          isTrue,
        );
        await gesture.up();
        await tester.pump();
        expect(presses, 1);
        expect(
          tester
              .widget<CockpitScreenEffect>(effectFor('Enabled control'))
              .active,
          isFalse,
        );
      },
    );
  }

  testWidgets('Theme menu order and Milspec selection persist', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.tap(find.byTooltip('Select theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final labels = ['Standard', 'Milspec', 'Industrial'];
    expect(find.text('Anvil Aerospace'), findsNothing);
    expect(find.text('Drake Interplanetary'), findsNothing);
    for (var index = 1; index < labels.length; index++) {
      expect(
        tester.getTopLeft(find.text(labels[index])).dy,
        greaterThan(tester.getTopLeft(find.text(labels[index - 1])).dy),
      );
    }

    await tester.tap(find.text('Milspec'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    BuildContext appContext() => tester.element(find.byType(Scaffold).first);
    expect(
      CockpitPalette.of(appContext()).accent,
      CockpitPalette.milspec.accent,
    );
    expect(CockpitPalette.of(appContext()).screenLighting, ScreenLighting.cyan);
    expect(
      tester.widget<CockpitCrtOverlay>(find.byType(CockpitCrtOverlay)).enabled,
      isTrue,
    );
    expect(
      (await SharedPreferences.getInstance()).getString('appearance.theme'),
      'milspec',
    );

    await tester.tap(find.byTooltip('Dashboard preview'));
    await tester.pump();
    await tester.pump();
    tester.view.physicalSize = const Size(800, 600);
    await tester.pump();
    await tester.tap(find.byTooltip('Person'));
    await tester.pump();
    final command = find.text('WAVE');
    final button = find.ancestor(
      of: command,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is ShapeDecoration &&
            (widget.decoration! as ShapeDecoration).shape
                is BeveledRectangleBorder,
      ),
    );
    expect(button, findsOneWidget);
    expect(
      find.ancestor(of: command, matching: find.byType(CockpitScreenEffect)),
      findsOneWidget,
    );
    final before =
        tester.widget<Container>(button).decoration! as ShapeDecoration;
    final gradient = before.gradient! as RadialGradient;
    expect(gradient.colors.first.g, greaterThan(gradient.colors.first.r));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(CockpitPalette.of(appContext()).screenLighting, ScreenLighting.cyan);
  });
}
