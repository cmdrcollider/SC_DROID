import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppVersionTitle extends StatefulWidget {
  const AppVersionTitle({super.key, required this.title});

  final String title;

  @override
  State<AppVersionTitle> createState() => _AppVersionTitleState();
}

class _AppVersionTitleState extends State<AppVersionTitle> {
  late final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: _packageInfo,
      builder: (context, snapshot) {
        final version = snapshot.data?.version;
        final unavailable =
            snapshot.hasError || (version != null && version.isEmpty);
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (version != null || unavailable) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 100),
                child: Tooltip(
                  message: unavailable
                      ? 'Unable to read app version: ${snapshot.error ?? 'empty version'}'
                      : 'App version $version',
                  child: Text(
                    unavailable ? 'Version unavailable' : 'v$version',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
