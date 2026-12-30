import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

enum DashboardMode { auto, person, flight, designer }

class DashboardModeSwitch extends StatelessWidget {
  const DashboardModeSwitch({
    super.key,
    required this.selected,
    required this.onChanged,
    this.compact = false,
    this.dense = false,
    this.showDesigner = false,
  });

  final DashboardMode selected;
  final ValueChanged<DashboardMode> onChanged;
  final bool compact;
  final bool dense;
  final bool showDesigner;

  @override
  Widget build(BuildContext context) {
    final button = SegmentedButton<DashboardMode>(
      style: compact
          ? ButtonStyle(
              minimumSize: WidgetStatePropertyAll(Size(dense ? 28 : 36, 36)),
              padding: WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: dense ? 2 : 6),
              ),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            )
          : null,
      segments: [
        ButtonSegment(
          value: DashboardMode.auto,
          icon: const Icon(Icons.auto_awesome, size: 15),
          label: compact
              ? null
              : const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('ADAPT', maxLines: 1),
                ),
          tooltip: 'Adapt',
        ),
        ButtonSegment(
          value: DashboardMode.person,
          icon: const Icon(Icons.person, size: 15),
          label: compact ? null : const Text('PERSON'),
          tooltip: 'Person',
        ),
        ButtonSegment(
          value: DashboardMode.flight,
          icon: const Icon(Icons.flight, size: 15),
          label: compact ? null : const Text('PILOT'),
          tooltip: 'Pilot',
        ),
        if (showDesigner || selected == DashboardMode.designer)
          ButtonSegment(
            value: DashboardMode.designer,
            icon: const Icon(Icons.dashboard_customize, size: 15),
            label: compact ? null : const Text('DESIGNER'),
            tooltip: 'Dashboard designer',
          ),
      ],
      selected: {selected},
      showSelectedIcon: false,
      onSelectionChanged: (selection) {
        if (selection.isNotEmpty) onChanged(selection.first);
      },
    );
    final control = CockpitPalette.of(context).screenControls
        ? ClipPath(
            clipper: ShapeBorderClipper(
              shape: CockpitPalette.of(context).controlShape,
            ),
            child: CockpitScreenEffect(child: button),
          )
        : button;
    return compact
        ? SizedBox(
            width: dense
                ? (showDesigner || selected == DashboardMode.designer
                      ? 128
                      : 96)
                : (showDesigner || selected == DashboardMode.designer
                      ? 176
                      : 132),
            child: control,
          )
        : control;
  }
}
