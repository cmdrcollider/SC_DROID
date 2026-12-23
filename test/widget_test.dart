import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sc_droid/core/theme/app_theme.dart';
import 'package:sc_droid/core/widgets/app_version_title.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_mode_switch.dart';
import 'package:sc_droid/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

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
    await tester.tap(find.text('Drake Interplanetary'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byTooltip('Dashboard preview'));
    await tester.pump();
    await tester.pump();
    expect(find.text('SC_DROID // TELEMETRY'), findsOneWidget);
    expect(
      CockpitPalette.of(tester.element(find.byType(Scaffold).first)).accent,
      CockpitPalette.drake.accent,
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
    await tester.tap(find.text('Drake Interplanetary'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    BuildContext appContext() => tester.element(find.byType(Scaffold).first);
    expect(CockpitPalette.of(appContext()).accent, CockpitPalette.drake.accent);
    expect(
      (await SharedPreferences.getInstance()).getString('appearance.theme'),
      'drake',
    );

    await tester.tap(find.text('Dashboard preview'));
    await tester.pump();
    await tester.pump();
    expect(find.byTooltip('Select theme'), findsOneWidget);
    expect(CockpitPalette.of(appContext()).panel, CockpitPalette.drake.panel);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).color ==
                CockpitPalette.drake.tile,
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
    await tester.tap(find.text('Drake Interplanetary'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(CockpitPalette.of(appContext()).accent, CockpitPalette.drake.accent);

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

  testWidgets('Anvil theme styles dashboards and is restored after restart', (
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
    await tester.tap(find.text('Anvil Aerospace'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    BuildContext appContext() => tester.element(find.byType(Scaffold).first);
    expect(CockpitPalette.of(appContext()).accent, CockpitPalette.anvil.accent);
    expect(
      (await SharedPreferences.getInstance()).getString('appearance.theme'),
      'anvil',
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
                CockpitPalette.anvil.tile,
      ),
      findsWidgets,
    );

    await tester.tap(find.byTooltip('Flight'));
    await tester.pump();
    expect(find.text('FLIGHT CORE'), findsOneWidget);
    expect(CockpitPalette.of(appContext()).panel, CockpitPalette.anvil.panel);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(CockpitPalette.of(appContext()).accent, CockpitPalette.anvil.accent);

    await tester.tap(find.byTooltip('Select theme'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Drake Interplanetary'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(CockpitPalette.of(appContext()).accent, CockpitPalette.drake.accent);
  });

  testWidgets('Drake Interplanetary styles working controls and persists', (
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
    await tester.tap(find.text('Drake Interplanetary [Premium]'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    BuildContext appContext() => tester.element(find.byType(Scaffold).first);
    expect(
      CockpitPalette.of(appContext()).accent,
      CockpitPalette.drakeInterplanetary.accent,
    );
    expect(
      (await SharedPreferences.getInstance()).getString('appearance.theme'),
      'drakeInterplanetary',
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
      CockpitPalette.drakeInterplanetary.accent,
    );
  });

  for (final theme in [AppTheme.drakeInterplanetary, AppTheme.anvilPremium]) {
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

  testWidgets('Theme menu order and Anvil premium selection persist', (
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

    final labels = [
      'Standard',
      'Anvil Aerospace',
      'Drake Interplanetary',
      'Anvil Aerospace [Premium]',
      'Drake Interplanetary [Premium]',
    ];
    for (var index = 1; index < labels.length; index++) {
      expect(
        tester.getTopLeft(find.text(labels[index])).dy,
        greaterThan(tester.getTopLeft(find.text(labels[index - 1])).dy),
      );
    }

    await tester.tap(find.text('Anvil Aerospace [Premium]'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    BuildContext appContext() => tester.element(find.byType(Scaffold).first);
    expect(CockpitPalette.of(appContext()).accent, CockpitPalette.anvil.accent);
    expect(CockpitPalette.of(appContext()).screenLighting, ScreenLighting.cyan);
    expect(
      (await SharedPreferences.getInstance()).getString('appearance.theme'),
      'anvilPremium',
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
