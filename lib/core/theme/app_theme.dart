import 'package:material_ui/material_ui.dart';

enum AppTheme {
  standard('Standard'),
  anvil('Anvil Aerospace'),
  drake('Drake Interplanetary'),
  anvilPremium('Anvil Aerospace [Premium]'),
  drakeInterplanetary('Drake Interplanetary [Premium]');

  const AppTheme(this.label);
  final String label;
}

enum ScreenLighting { none, amber, cyan }

class CockpitPalette extends ThemeExtension<CockpitPalette> {
  const CockpitPalette({
    required this.background,
    required this.header,
    required this.panel,
    required this.tile,
    required this.border,
    required this.accent,
    required this.muted,
    required this.radius,
    this.screenLighting = ScreenLighting.none,
    this.angledControls = false,
  });

  final Color background;
  final Color header;
  final Color panel;
  final Color tile;
  final Color border;
  final Color accent;
  final Color muted;
  final double radius;
  final ScreenLighting screenLighting;
  final bool angledControls;
  bool get screenControls => screenLighting != ScreenLighting.none;

  OutlinedBorder get controlShape => angledControls
      ? BeveledRectangleBorder(borderRadius: BorderRadius.circular(4))
      : RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));

  static const standard = CockpitPalette(
    background: Color(0xFF071015),
    header: Color(0xFF10212A),
    panel: Color(0xFF0D1A20),
    tile: Color(0xFF12252D),
    border: Color(0xFF1E3A46),
    accent: Color(0xFF6CE5C1),
    muted: Color(0xFF7F9AA5),
    radius: 12,
  );

  static const drake = CockpitPalette(
    background: Color(0xFF14120E),
    header: Color(0xFF30271B),
    panel: Color(0xFF211C14),
    tile: Color(0xFF302619),
    border: Color(0xFF795B2C),
    accent: Color(0xFFFFB33C),
    muted: Color(0xFFCCAC78),
    radius: 3,
  );

  static const anvil = CockpitPalette(
    background: Color(0xFF06100F),
    header: Color(0xFF0B2524),
    panel: Color(0xFF071B1A),
    tile: Color(0xFF103431),
    border: Color(0xFF48C9C1),
    accent: Color(0xFF68FFF0),
    muted: Color(0xFFA0D8D3),
    radius: 4,
  );

  static final anvilPremium = anvil.copyWith(
    screenLighting: ScreenLighting.cyan,
    angledControls: true,
  );

  static const drakeInterplanetary = CockpitPalette(
    background: Color(0xFF100F0D),
    header: Color(0xFF302B22),
    panel: Color(0xFF211F1A),
    tile: Color(0xFF373127),
    border: Color(0xFF92764A),
    accent: Color(0xFFFFC45B),
    muted: Color(0xFFD8C39C),
    radius: 3,
    screenLighting: ScreenLighting.amber,
  );

  static CockpitPalette of(BuildContext context) =>
      Theme.of(context).extension<CockpitPalette>() ?? standard;

  List<Shadow>? get screenGlow => screenControls
      ? [Shadow(color: accent.withValues(alpha: 0.55), blurRadius: 5)]
      : null;

  Widget screenTexture(Widget child) => screenControls
      ? ClipPath(
          clipper: ShapeBorderClipper(shape: controlShape),
          child: CockpitScreenEffect(background: false, child: child),
        )
      : child;

  Decoration commandDecoration({bool active = false}) {
    final fill = active ? accent.withValues(alpha: 0.18) : tile;
    final borderColor = active ? accent : border;
    final gradient = screenControls
        ? _screenGradient(lighting: screenLighting, active: active)
        : null;
    final shadows = screenControls && active
        ? [BoxShadow(color: accent.withValues(alpha: 0.22), blurRadius: 6)]
        : null;
    if (angledControls) {
      return ShapeDecoration(
        gradient: gradient,
        color: screenControls ? null : fill,
        shape: controlShape.copyWith(side: BorderSide(color: borderColor)),
        shadows: shadows,
      );
    }
    return BoxDecoration(
      color: screenControls ? null : fill,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor),
      boxShadow: shadows,
    );
  }

  @override
  CockpitPalette copyWith({
    Color? background,
    Color? header,
    Color? panel,
    Color? tile,
    Color? border,
    Color? accent,
    Color? muted,
    double? radius,
    ScreenLighting? screenLighting,
    bool? angledControls,
  }) => CockpitPalette(
    background: background ?? this.background,
    header: header ?? this.header,
    panel: panel ?? this.panel,
    tile: tile ?? this.tile,
    border: border ?? this.border,
    accent: accent ?? this.accent,
    muted: muted ?? this.muted,
    radius: radius ?? this.radius,
    screenLighting: screenLighting ?? this.screenLighting,
    angledControls: angledControls ?? this.angledControls,
  );

  @override
  CockpitPalette lerp(CockpitPalette? other, double t) {
    if (other == null) return this;
    return CockpitPalette(
      background: Color.lerp(background, other.background, t)!,
      header: Color.lerp(header, other.header, t)!,
      panel: Color.lerp(panel, other.panel, t)!,
      tile: Color.lerp(tile, other.tile, t)!,
      border: Color.lerp(border, other.border, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      radius: radius + (other.radius - radius) * t,
      screenLighting: t < 0.5 ? screenLighting : other.screenLighting,
      angledControls: t < 0.5 ? angledControls : other.angledControls,
    );
  }
}

RadialGradient _screenGradient({
  required ScreenLighting lighting,
  required bool active,
  bool enabled = true,
}) => RadialGradient(
  center: const Alignment(0, -0.3),
  radius: 1.2,
  colors: lighting == ScreenLighting.cyan
      ? !enabled
            ? const [Color(0xFF18312F), Color(0xFF0A1918)]
            : active
            ? const [Color(0xFF126A60), Color(0xFF092C29)]
            : const [Color(0xFF17463F), Color(0xFF0A211E)]
      : !enabled
      ? const [Color(0xFF30271B), Color(0xFF1A1712)]
      : active
      ? const [Color(0xFF8A570E), Color(0xFF30200A)]
      : const [Color(0xFF523713), Color(0xFF21180C)],
);

class CockpitScreenEffect extends StatelessWidget {
  const CockpitScreenEffect({
    super.key,
    required this.child,
    this.active = false,
    this.enabled = true,
    this.background = true,
  });

  final Widget child;
  final bool active;
  final bool enabled;
  final bool background;

  @override
  Widget build(BuildContext context) {
    final texture = CustomPaint(
      painter: _ScreenLinesPainter(enabled: enabled),
      child: child,
    );
    return background
        ? DecoratedBox(
            decoration: BoxDecoration(
              gradient: _screenGradient(
                lighting: CockpitPalette.of(context).screenLighting,
                active: active,
                enabled: enabled,
              ),
            ),
            child: texture,
          )
        : texture;
  }
}

class _ScreenLinesPainter extends CustomPainter {
  const _ScreenLinesPainter({required this.enabled});
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: enabled ? 0.13 : 0.08)
      ..strokeWidth = 1;
    for (double y = 1; y < size.height; y += 3) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_ScreenLinesPainter oldDelegate) =>
      enabled != oldDelegate.enabled;
}

ThemeData buildAppTheme(AppTheme theme) {
  if (theme == AppTheme.standard) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF00A7A7),
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
      extensions: const [CockpitPalette.standard],
    );
  }

  final palette = switch (theme) {
    AppTheme.standard => CockpitPalette.standard,
    AppTheme.drake => CockpitPalette.drake,
    AppTheme.anvil => CockpitPalette.anvil,
    AppTheme.anvilPremium => CockpitPalette.anvilPremium,
    AppTheme.drakeInterplanetary => CockpitPalette.drakeInterplanetary,
  };
  final anvil = theme == AppTheme.anvil;
  final premium = palette.screenControls;
  final baseScheme = ColorScheme.fromSeed(
    seedColor: palette.accent,
    brightness: Brightness.dark,
    surface: palette.panel,
  );
  final scheme = anvil || premium
      ? baseScheme.copyWith(
          primary: palette.accent,
          onPrimary: palette.background,
          primaryContainer: palette.tile,
          onPrimaryContainer: palette.accent,
        )
      : baseScheme;
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(palette.radius),
    side: BorderSide(color: palette.border),
  );
  final controlShape = palette.controlShape;
  Widget screenBackground(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) {
    final enabled = !states.contains(WidgetState.disabled);
    final focused = states.contains(WidgetState.focused);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: ShapeDecoration(
        shape: controlShape.copyWith(
          side: BorderSide(
            color: enabled
                ? palette.accent
                : palette.border.withValues(alpha: 0.3),
            width: focused ? 2 : 1,
          ),
        ),
      ),
      child: CockpitScreenEffect(
        enabled: enabled,
        active:
            enabled &&
            (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered) ||
                focused ||
                states.contains(WidgetState.selected)),
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }

  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: palette.background,
    fontFamily: 'monospace',
    appBarTheme: AppBarTheme(
      backgroundColor: palette.header,
      foregroundColor: palette.accent,
    ),
    cardTheme: CardThemeData(color: palette.panel, shape: shape),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.tile,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(anvil ? palette.radius : 3),
      ),
    ),
    filledButtonTheme: premium
        ? FilledButtonThemeData(
            style: ButtonStyle(
              shape: WidgetStatePropertyAll(controlShape),
              backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
              foregroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.disabled)
                    ? palette.muted.withValues(alpha: 0.45)
                    : palette.accent,
              ),
              side: WidgetStateProperty.resolveWith(
                (states) => BorderSide(
                  color: states.contains(WidgetState.disabled)
                      ? palette.border.withValues(alpha: 0.3)
                      : palette.accent,
                ),
              ),
              elevation: const WidgetStatePropertyAll(0),
              backgroundBuilder: screenBackground,
            ),
          )
        : null,
    outlinedButtonTheme: anvil || premium
        ? OutlinedButtonThemeData(
            style: ButtonStyle(
              shape: WidgetStatePropertyAll(controlShape),
              backgroundColor: premium
                  ? const WidgetStatePropertyAll(Colors.transparent)
                  : null,
              foregroundColor: premium
                  ? WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.disabled)
                          ? palette.muted.withValues(alpha: 0.45)
                          : palette.accent,
                    )
                  : null,
              elevation: premium ? const WidgetStatePropertyAll(0) : null,
              backgroundBuilder: premium ? screenBackground : null,
              side: WidgetStateProperty.resolveWith(
                (states) => BorderSide(
                  color: states.contains(WidgetState.disabled)
                      ? palette.border.withValues(alpha: 0.3)
                      : palette.border,
                ),
              ),
            ),
          )
        : null,
    segmentedButtonTheme: anvil || premium
        ? SegmentedButtonThemeData(
            style: ButtonStyle(
              shape: WidgetStatePropertyAll(controlShape),
              side: WidgetStatePropertyAll(BorderSide(color: palette.border)),
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) => premium
                    ? states.contains(WidgetState.selected)
                          ? palette.accent.withValues(alpha: 0.28)
                          : Colors.transparent
                    : states.contains(WidgetState.selected)
                    ? palette.accent
                    : palette.tile,
              ),
              foregroundColor: WidgetStateProperty.resolveWith(
                (states) => premium
                    ? states.contains(WidgetState.disabled)
                          ? palette.muted.withValues(alpha: 0.45)
                          : palette.accent
                    : states.contains(WidgetState.selected)
                    ? palette.background
                    : palette.accent,
              ),
            ),
          )
        : null,
    popupMenuTheme: anvil || premium
        ? PopupMenuThemeData(color: palette.panel, shape: shape)
        : null,
    dividerColor: palette.border,
    extensions: [palette],
  );
}

class ThemeSelection extends InheritedWidget {
  const ThemeSelection({
    super.key,
    required this.selected,
    required this.onChanged,
    required super.child,
  });

  final AppTheme selected;
  final ValueChanged<AppTheme> onChanged;

  static ThemeSelection of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ThemeSelection>()!;

  @override
  bool updateShouldNotify(ThemeSelection oldWidget) =>
      selected != oldWidget.selected || onChanged != oldWidget.onChanged;
}

class ThemeSelector extends StatelessWidget {
  const ThemeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final selection = ThemeSelection.of(context);
    return PopupMenuButton<AppTheme>(
      tooltip: 'Select theme',
      initialValue: selection.selected,
      onSelected: selection.onChanged,
      icon: const Icon(Icons.palette_outlined),
      itemBuilder: (context) => [
        for (final theme in AppTheme.values)
          PopupMenuItem(
            value: theme,
            child: Row(
              children: [
                Icon(
                  theme == selection.selected ? Icons.check : null,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Flexible(child: Text(theme.label)),
              ],
            ),
          ),
      ],
    );
  }
}
