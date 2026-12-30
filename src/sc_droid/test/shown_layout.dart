import 'package:flutter_test/flutter_test.dart';
import 'package:sc_droid/features/telemetry/dashboard_layout.dart';
import 'package:sc_droid/features/telemetry/dashboard_widget_sizing.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_control_grid.dart';

final canvasGridFinder = find.byWidgetPredicate(
  (widget) =>
      widget is DashboardControlGrid && widget.area == DashboardGridArea.canvas,
);

/// The layout currently shown on the dashboard canvas.
DashboardLayout shownLayout(WidgetTester tester) =>
    tester.widget<DashboardControlGrid>(canvasGridFinder).layout!;
