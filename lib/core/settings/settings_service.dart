import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const String _fileName = 'settings.ini';
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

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

    return File('${directory.path}${Platform.pathSeparator}$_fileName');
  }

  Future<String?> get(String section, String key) async {
    if (Platform.isAndroid) {
      if (section == 'Authentication' && key == 'Passphrase') {
        return _secureStorage.read(key: 'scdroid.passphrase');
      }
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('[$section].$key');
    }
    final values = await _read();
    return values['[$section].$key'];
  }

  Future<void> set(String section, String key, String value) async {
    if (Platform.isAndroid) {
      if (section == 'Authentication' && key == 'Passphrase') {
        await _secureStorage.write(key: 'scdroid.passphrase', value: value);
        return;
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('[$section].$key', value);
      return;
    }
    final settingsFile = file;
    await settingsFile.parent.create(recursive: true);

    final values = await _read();
    values['[$section].$key'] = value;
    await settingsFile.writeAsString(_serialize(values));
  }

  Future<Map<String, String>> _read() async {
    final settingsFile = file;
    if (!await settingsFile.exists()) {
      return {};
    }

    final values = <String, String>{};
    var section = '';

    for (var line in await settingsFile.readAsLines()) {
      line = line.trim();
      if (line.isEmpty || line.startsWith(';') || line.startsWith('#')) {
        continue;
      }
      if (line.startsWith('[') && line.endsWith(']')) {
        section = line.substring(1, line.length - 1).trim();
        continue;
      }

      final separator = line.indexOf('=');
      if (separator > 0) {
        final key = line.substring(0, separator).trim();
        final value = line.substring(separator + 1).trim();
        values['[$section].$key'] = value;
      }
    }

    return values;
  }

  String _serialize(Map<String, String> values) {
    final sections = <String, Map<String, String>>{};
    for (final entry in values.entries) {
      final match = RegExp(r'^\[(.+)\]\.(.+)$').firstMatch(entry.key);
      if (match == null) continue;
      sections
          .putIfAbsent(match.group(1)!, () => {})
          .putIfAbsent(match.group(2)!, () => entry.value);
    }

    final output = StringBuffer();
    for (final section in sections.entries) {
      output.writeln('[${section.key}]');
      for (final setting in section.value.entries) {
        output.writeln('${setting.key}=${setting.value}');
      }
      output.writeln();
    }
    return output.toString();
  }
}
