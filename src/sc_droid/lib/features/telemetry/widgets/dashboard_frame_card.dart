import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

class DashboardFrameGeometry {
  DashboardFrameGeometry({
    required Size size,
    required double margin,
    required double horizontalPadding,
    required double verticalPadding,
    required bool showTitle,
  }) {
    final contentWidth = math.min(12.0, math.max(0.0, size.width - 2));
    final contentHeight = math.min(12.0, math.max(0.0, size.height - 2));
    final titleSpace = showTitle
        ? math.min(20.0, math.max(0.0, size.height - 2 - contentHeight))
        : 0.0;
    this.margin = math.min(
      margin,
      math.max(
        0.0,
        math.min(
          (size.width - 2 - contentWidth) / 2,
          (size.height - 2 - titleSpace - contentHeight) / 2,
        ),
      ),
    );
    final insideWidth = math.max(1.0, size.width - 2 * this.margin - 2);
    final insideHeight = math.max(1.0, size.height - 2 * this.margin - 2);
    this.horizontalPadding = math.min(
      horizontalPadding,
      (insideWidth - contentWidth) / 2,
    );
    this.verticalPadding = math.min(
      verticalPadding,
      (insideHeight - titleSpace - contentHeight) / 2,
    );
    titleHeight = titleSpace;
    content = Rect.fromLTRB(
      this.margin + 1 + this.horizontalPadding,
      this.margin + 1 + titleHeight + this.verticalPadding,
      size.width - this.margin - 1 - this.horizontalPadding,
      size.height - this.margin - 1 - this.verticalPadding,
    );
  }

  late final double margin;
  late final double horizontalPadding;
  late final double verticalPadding;
  late final double titleHeight;
  late final Rect content;
}

/// The decoration drawn behind a group of canvas widgets.
class DashboardFrameCard extends StatelessWidget {
  const DashboardFrameCard({
    super.key,
    required this.title,
    required this.icon,
    this.cockpitStyle = false,
    this.showTitle = true,
    this.padding = 6,
    this.verticalPadding = 4,
    this.margin = 1,
    this.leading,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final bool cockpitStyle;
  final bool showTitle;
  final double padding;
  final double verticalPadding;
  final double margin;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = CockpitPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final geometry = DashboardFrameGeometry(
          size: constraints.biggest,
          margin: margin,
          horizontalPadding: padding,
          verticalPadding: verticalPadding,
          showTitle: showTitle,
        );
        return Container(
          margin: EdgeInsets.all(geometry.margin),
          padding: EdgeInsets.symmetric(horizontal: geometry.horizontalPadding),
          alignment: Alignment.topCenter,
          decoration: BoxDecoration(
            color: palette.panel,
            borderRadius: BorderRadius.circular(palette.radius),
            border: Border.all(color: palette.border),
          ),
          child: !showTitle
              ? null
              : SizedBox(
                  height: geometry.titleHeight,
                  child: LayoutBuilder(
                    builder: (context, constraints) => FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                        width: math.max(constraints.maxWidth, 100),
                        height: 20,
                        child: Row(
                          children: [
                            ?leading,
                            Icon(icon, size: 14, color: palette.accent),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Tooltip(
                                message: title,
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.muted,
                                    fontSize: cockpitStyle ? 10 : 9,
                                    letterSpacing: cockpitStyle ? 1.4 : null,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            ?trailing,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}
