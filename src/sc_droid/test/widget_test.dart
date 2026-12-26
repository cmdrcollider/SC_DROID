import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sc_droid/core/theme/app_theme.dart';
import 'package:sc_droid/core/settings/settings_service.dart';
import 'package:sc_droid/core/widgets/app_version_title.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_mode_switch.dart';
import 'package:sc_droid/features/telemetry/widgets/telemetry_vitals_widgets.dart';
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
        return tester.getTopLeft(find.text(text)).dy +
            paragraph.getDryBaseline(
              paragraph.constraints,
              TextBaseline.alphabetic,
            )!;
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

    expect(find.text('SC_DROID // LINK'), findsOneWidget);
    expect(find.text('v9.8.7'), findsOneWidget);
    expectAligned('SC_DROID // LINK');
    expect(find.text('Telemetry passphrase'), findsOneWidget);

    await tester.tap(find.text('Dashboard preview'));
    await tester.pump();
    await tester.pump();
    expect(find.text('SC_DROID // TELEMETRY'), findsOneWidget);
    expect(find.text('v9.8.7'), findsOneWidget);
    expectAligned('SC_DROID // TELEMETRY');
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
    expect(find.text('SC_DROID // TELEMETRY'), findsOneWidget);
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
    expect(find.text('SC_DROID // TELEMETRY'), findsOneWidget);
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
    expect(find.text('SC_DROID // TELEMETRY'), findsOneWidget);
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

    await tester.tap(find.byTooltip('Flight'));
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
    await tester.tap(find.byTooltip('Flight'));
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
        of: find.byTooltip('Flight'),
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
