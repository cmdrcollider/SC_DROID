import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sc_droid/features/telemetry/dashboard_layout.dart';
import 'package:sc_droid/features/telemetry/widgets/dashboard_panel_grid.dart';

void main() {
  testWidgets('builds only panels near the viewport', (tester) async {
    final panels = List.generate(
      40,
      (index) => DashboardPanel(id: 'panel-$index', title: 'Panel $index'),
    );
    final builtPanels = <int>{};

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardPanelGrid(
            panels: panels,
            editing: false,
            panelBuilder: (panel, index) {
              builtPanels.add(index);
              return SizedBox(height: 180, child: Text(panel.title));
            },
            onMovePanel: (_, _) {},
            onAddCategory: (_, _) {},
          ),
        ),
      ),
    );

    expect(builtPanels.length, lessThan(panels.length));
    expect(builtPanels, isNot(contains(panels.length - 1)));
  });
}
