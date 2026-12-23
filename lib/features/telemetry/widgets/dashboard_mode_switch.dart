import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

enum DashboardMode { auto, person, flight }

class DashboardModeSwitch extends StatelessWidget {
  const DashboardModeSwitch({
    super.key,
    required this.selected,
    required this.onChanged,
    this.compact = false,
  });

  final DashboardMode selected;
  final ValueChanged<DashboardMode> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final button = SegmentedButton<DashboardMode>(
      style: compact
          ? ButtonStyle(
              minimumSize: const WidgetStatePropertyAll(Size(36, 36)),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 6),
              ),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            )
          : null,
      segments: [
        ButtonSegment(
          value: DashboardMode.auto,
          icon: const Icon(Icons.auto_awesome, size: 15),
          label: compact ? null : const Text('AUTO'),
          tooltip: 'Auto',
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
          label: compact ? null : const Text('FLIGHT'),
          tooltip: 'Flight',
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
    return compact ? SizedBox(width: 132, child: control) : control;
  }
}
