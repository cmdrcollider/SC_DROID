import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:xml/xml.dart';

class DashboardPanel {
  DashboardPanel({
    required this.id,
    required this.title,
    List<String>? controlIds,
  }) : controlIds = List<String>.from(controlIds ?? const []);

  final String id;
  String title;
  final List<String> controlIds;
}

class DashboardLayout {
  DashboardLayout(List<DashboardPanel>? panels) : panels = panels ?? [];

  final List<DashboardPanel> panels;

  void moveControl(
    String controlId,
    String? sourcePanelId,
    DashboardPanel targetPanel,
    int targetIndex,
  ) {
    DashboardPanel? sourcePanel;
    if (sourcePanelId != null) {
      for (final panel in panels) {
        if (panel.id == sourcePanelId) {
          sourcePanel = panel;
          break;
        }
      }
    }

    var adjustedIndex = targetIndex;
    if (sourcePanel != null) {
      final sourceIndex = sourcePanel.controlIds.indexOf(controlId);
      if (identical(sourcePanel, targetPanel) &&
          sourceIndex >= 0 &&
          sourceIndex < adjustedIndex) {
        adjustedIndex--;
      }
      sourcePanel.controlIds.remove(controlId);
    }

    targetPanel.controlIds.remove(controlId);
    adjustedIndex = adjustedIndex.clamp(0, targetPanel.controlIds.length);
    targetPanel.controlIds.insert(adjustedIndex, controlId);
  }

  void movePanel(DashboardPanel panel, int targetIndex) {
    final sourceIndex = panels.indexOf(panel);
    if (sourceIndex < 0) return;

    panels.removeAt(sourceIndex);
    var adjustedIndex = targetIndex;
    if (sourceIndex < adjustedIndex) {
      adjustedIndex--;
    }
    adjustedIndex = adjustedIndex.clamp(0, panels.length);
    panels.insert(adjustedIndex, panel);
  }

  String toXml() {
    final builder = XmlBuilder();
    builder.processing('xml', 'version="1.0"');
    builder.element(
      'dashboard',
      nest: () {
        for (final panel in panels) {
          builder.element(
            'panel',
            attributes: {'id': panel.id, 'title': panel.title},
            nest: () {
              for (final controlId in panel.controlIds) {
                builder.element('control', attributes: {'id': controlId});
              }
            },
          );
        }
      },
    );
    return '${builder.buildDocument().toXmlString(pretty: true, indent: '  ')}\n';
  }

  static DashboardLayout fromXml(String source) {
    final document = XmlDocument.parse(source);
    final panels = <DashboardPanel>[];
    for (final panelElement in document.rootElement.findElements('panel')) {
      final id = panelElement.getAttribute('id') ?? 'panel';
      final title = panelElement.getAttribute('title') ?? 'Panel';
      final controlIds = panelElement
          .findElements('control')
          .map((element) => element.getAttribute('id'))
          .whereType<String>()
          .toList();
      panels.add(DashboardPanel(id: id, title: title, controlIds: controlIds));
    }
    return DashboardLayout(panels);
  }
}

class DashboardLayoutFile {
  DashboardLayoutFile();
  static const String _androidLayoutKey = 'scdroid.dashboard_layout.xml';

  File get file {
    final root = Platform.isWindows
        ? Platform.environment['LOCALAPPDATA']
        : Platform.environment['APPDATA'];

    late final Directory directory;
    if (root != null && root.isNotEmpty) {
      directory = Directory('$root${Platform.pathSeparator}scdroid');
    } else {
      final home = Platform.environment['HOME'] ?? '.';
      directory = Directory(
        '$home${Platform.pathSeparator}.config${Platform.pathSeparator}scdroid',
      );
    }
    return File(
      '${directory.path}${Platform.pathSeparator}dashboard_layout.xml',
    );
  }

  Future<DashboardLayout?> load() async {
    if (Platform.isAndroid) {
      final prefs = await SharedPreferences.getInstance();
      final source = prefs.getString(_androidLayoutKey);
      if (source == null || source.isEmpty) return null;
      return DashboardLayout.fromXml(source);
    }
    final layoutFile = file;
    if (!await layoutFile.exists()) return null;
    return DashboardLayout.fromXml(await layoutFile.readAsString());
  }

  Future<void> save(DashboardLayout layout) async {
    if (Platform.isAndroid) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_androidLayoutKey, layout.toXml());
      return;
    }
    final layoutFile = file;
    await layoutFile.parent.create(recursive: true);
    await layoutFile.writeAsString(layout.toXml());
  }
}
