import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  SettingsService()
    : this._(null, null, Platform.isWindows, const FlutterSecureStorage());

  @visibleForTesting
  SettingsService.forTesting({
    required File file,
    required FlutterSecureStorage secureStorage,
  }) : this._(file, null, true, secureStorage);

  @visibleForTesting
  SettingsService.forTestingLocalAppData({
    required String localAppData,
    required FlutterSecureStorage secureStorage,
  }) : this._(null, localAppData, true, secureStorage);

  SettingsService._(
    this._fileOverride,
    this._localAppDataOverride,
    this._isWindows,
    this._secureStorage,
  );

  static const String _fileName = 'settings.ini';
  static const String _passphraseKey = 'scdroid.passphrase';
  static const String _legacyPassphraseKey = '[Authentication].Passphrase';
  @visibleForTesting
  static File? debugSettingsFile;

  final File? _fileOverride;
  final String? _localAppDataOverride;
  final bool _isWindows;
  final FlutterSecureStorage _secureStorage;

  File get file {
    final override = _fileOverride ?? debugSettingsFile;
    if (override != null) return override;
    return _fileInFolder(_isWindows ? 'sc_droid' : 'scdroid');
  }

  File _fileInFolder(String folder) {
    final root = _isWindows
        ? _localAppDataOverride ?? Platform.environment['LOCALAPPDATA']
        : Platform.environment['APPDATA'];

    late final Directory directory;
    if (root != null && root.isNotEmpty) {
      directory = Directory('$root${Platform.pathSeparator}$folder');
    } else {
      final home = Platform.environment['HOME'] ?? '.';
      directory = Directory(
        '$home${Platform.pathSeparator}.config${Platform.pathSeparator}$folder',
      );
    }

    return File('${directory.path}${Platform.pathSeparator}$_fileName');
  }

  Future<String?> get(String section, String key) async {
    final isPassphrase = section == 'Authentication' && key == 'Passphrase';
    if (_isWindows && isPassphrase) {
      var passphrase = await _secureStorage.read(key: _passphraseKey);
      final legacy = (await _read())[_legacyPassphraseKey];
      if (passphrase == null && legacy != null) {
        await _writeWindowsPassphrase(legacy);
        passphrase = legacy;
      }
      if (passphrase != null && legacy != null) {
        await _removeLegacyPassphrase();
      }
      return passphrase;
    }
    if (Platform.isAndroid) {
      if (isPassphrase) {
        return _secureStorage.read(key: _passphraseKey);
      }
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('[$section].$key');
    }
    final values = await _read();
    return values['[$section].$key'];
  }

  Future<void> set(String section, String key, String value) async {
    final isPassphrase = section == 'Authentication' && key == 'Passphrase';
    if (_isWindows && isPassphrase) {
      await _writeWindowsPassphrase(value);
      await _removeLegacyPassphrase();
      return;
    }
    if (Platform.isAndroid) {
      if (isPassphrase) {
        await _secureStorage.write(key: _passphraseKey, value: value);
        return;
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('[$section].$key', value);
      return;
    }
    final settingsFile = file;
    await settingsFile.parent.create(recursive: true);

    var values = await _read();
    if (_isWindows && values.containsKey(_legacyPassphraseKey)) {
      await get('Authentication', 'Passphrase');
      values = await _read();
    }
    values['[$section].$key'] = value;
    await settingsFile.writeAsString(_serialize(values));
  }

  Future<void> _writeWindowsPassphrase(String value) async {
    await _secureStorage.write(key: _passphraseKey, value: value);
    if (await _secureStorage.read(key: _passphraseKey) != value) {
      throw StateError('Could not verify the saved passphrase');
    }
  }

  Future<void> _removeLegacyPassphrase() async {
    final settingsFile = file;
    if (!await settingsFile.exists()) return;
    final contents = await settingsFile.readAsString();
    final lines = contents.split('\n');
    final retained = <String>[];
    var section = '';
    var removed = false;
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
        section = trimmed.substring(1, trimmed.length - 1).trim();
      } else if (!trimmed.startsWith(';') && !trimmed.startsWith('#')) {
        final separator = trimmed.indexOf('=');
        if (section == 'Authentication' &&
            separator > 0 &&
            trimmed.substring(0, separator).trim() == 'Passphrase') {
          removed = true;
          continue;
        }
      }
      retained.add(line);
    }
    if (removed) {
      await settingsFile.writeAsString(retained.join('\n'));
    }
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
