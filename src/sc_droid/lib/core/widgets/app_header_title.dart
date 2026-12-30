import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_version_title.dart';

class AppHeaderTitle extends StatelessWidget {
  const AppHeaderTitle({super.key, this.section});

  final String? section;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 300;
      final brand = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: const AppVersionTitle(title: '[SC_DROID]'),
      );
      final selector = SizedBox(
        width: compact ? 36 : 48,
        height: compact ? 32 : null,
        child: const ThemeSelector(),
      );

      if (section == null) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: brand),
            selector,
          ],
        );
      }
      final name = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          section!,
          maxLines: 1,
          style: compact ? Theme.of(context).textTheme.titleSmall : null,
        ),
      );
      if (compact) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: brand),
                selector,
              ],
            ),
            Flexible(child: name),
          ],
        );
      }
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: brand),
          selector,
          Flexible(child: name),
        ],
      );
    },
  );
}
