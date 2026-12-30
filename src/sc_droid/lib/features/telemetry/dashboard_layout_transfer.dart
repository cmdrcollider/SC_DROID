import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:xml/xml.dart';

import 'dashboard_layout.dart';
import 'dashboard_widget_sizing.dart';
import 'widgets/dashboard_control_catalog.dart';

class DashboardLayoutTransfer {
  Future<String?> pickLayout() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Import dashboard layout',
      type: FileType.custom,
      allowedExtensions: ['xml'],
    );
    if (file == null) return null;
    return utf8.decode(await file.readAsBytes());
  }

  Future<bool> exportLayout(String xml) async {
    final result = await FilePicker.saveFile(
      dialogTitle: 'Export dashboard layout',
      fileName: 'dashboard_layout.xml',
      bytes: Uint8List.fromList(utf8.encode(xml)),
      mimeType: 'application/xml',
      windowsOptions: const WindowsOptions(saveExtensions: ['xml']),
      linuxOptions: const LinuxOptions(saveExtensions: ['xml']),
    );
    return result != null;
  }
}

DashboardLayout parseImportedDashboardLayout(String source) {
  final root = XmlDocument.parse(source).rootElement;
  if (root.name.qualified != 'dashboard') {
    throw const FormatException('Expected a dashboard XML document.');
  }
  final panelIds = <String>{};
  final canvasLayout = root.findElements('canvas').isNotEmpty;
  final allowed = canvasLayout
      ? const {'header', 'canvas', 'frame'}
      : const {'header', 'panel', 'docking'};
  for (final element in root.childElements) {
    if (!allowed.contains(element.name.qualified)) {
      throw FormatException('Unknown dashboard element: ${element.name}.');
    }
    if (element.name.qualified == 'docking') continue;
    if (element.name.qualified == 'panel') {
      final id = element.getAttribute('id');
      if (id == null ||
          id.trim().isEmpty ||
          id == dashboardHeaderId ||
          !panelIds.add(id)) {
        throw const FormatException('Panel IDs must be present and unique.');
      }
    }
    for (final control in element.childElements) {
      if (control.name.qualified != 'control' ||
          control.childElements.isNotEmpty) {
        throw const FormatException('Invalid dashboard control element.');
      }
      final id = control.getAttribute('id');
      if (id == null || findDashboardControlSpec(id) == null) {
        throw FormatException(
          'Unknown dashboard widget: ${id ?? '(missing)'}.',
        );
      }
    }
  }
  final layout = DashboardLayout.fromXml(source);
  layout.header.resolveControlPlacements(4, area: DashboardGridArea.header);
  return layout;
}
