import 'package:material_ui/material_ui.dart';

import '../dashboard_layout.dart';

class DashboardGridBackground extends CustomPainter {
  const DashboardGridBackground(
    this.color, {
    this.columns = dashboardGridSize,
    this.rows = dashboardGridSize,
  });

  final Color color;
  final int columns;
  final int rows;

  @override
  void paint(Canvas canvas, Size size) {
    for (var index = 0; index <= columns; index++) {
      final major = index % (columns ~/ 3) == 0 || index % (columns ~/ 2) == 0;
      final paint = Paint()
        ..color = color.withValues(alpha: major ? 0.4 : 0.15)
        ..strokeWidth = major ? 1 : 0.5;
      final x = size.width * index / columns;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    final paint = Paint()
      ..color = color.withValues(alpha: 0.25)
      ..strokeWidth = 0.5;
    for (var index = 0; index <= rows; index++) {
      final y = size.height * index / rows;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(DashboardGridBackground oldDelegate) =>
      color != oldDelegate.color ||
      columns != oldDelegate.columns ||
      rows != oldDelegate.rows;
}
