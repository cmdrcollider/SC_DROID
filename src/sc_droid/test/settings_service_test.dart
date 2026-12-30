import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sc_droid/core/settings/settings_service.dart';

class FakeSecureStorage extends FlutterSecureStorage {
  String? value;
  bool failWrite = false;
  bool failRead = false;
  bool mismatchAfterWrite = false;
  int writes = 0;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (failRead) throw StateError('Secure read failed');
    return mismatchAfterWrite && writes > 0 ? null : value;
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (failWrite) throw StateError('Secure write failed');
    writes++;
    this.value = value;
  }
}

void main() {
  late Directory directory;
  late File file;
  late FakeSecureStorage storage;
  late SettingsService settings;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('scdroid-settings-test-');
    file = File('${directory.path}${Platform.pathSeparator}settings.ini');
    storage = FakeSecureStorage();
    settings = SettingsService.forTesting(file: file, secureStorage: storage);
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test(
    'clean install starts empty and saves the passphrase securely',
    () async {
      expect(await settings.get('Authentication', 'Passphrase'), isNull);
      expect(await file.exists(), isFalse);

      await settings.set('Authentication', 'Passphrase', 'new-secret');
      await settings.set('Connection', 'ManualHostIp', '127.0.0.1');

      expect(await settings.get('Authentication', 'Passphrase'), 'new-secret');
      expect(storage.value, 'new-secret');
      expect(await file.readAsString(), isNot(contains('new-secret')));
      expect(await settings.get('Connection', 'ManualHostIp'), '127.0.0.1');
    },
  );

  test('ignores and does not modify settings in the deprecated folder', () async {
    final oldFile = File(
      '${directory.path}${Platform.pathSeparator}scdroid'
      '${Platform.pathSeparator}settings.ini',
    );
    const original = '[Connection]\nManualHostIp=192.168.1.12\n'
        '[Authentication]\nPassphrase=old-secret\n';
    await oldFile.parent.create();
    await oldFile.writeAsString(original);
    final current = SettingsService.forTestingLocalAppData(
      localAppData: directory.path,
      secureStorage: storage,
    );
    expect(await current.get('Connection', 'ManualHostIp'), isNull);
    expect(await current.get('Authentication', 'Passphrase'), isNull);
    expect(await current.file.exists(), isFalse);
    await current.set('Connection', 'ManualHostPort', '2943');
    expect(
      current.file.path,
      '${directory.path}${Platform.pathSeparator}sc_droid'
      '${Platform.pathSeparator}settings.ini',
    );
    expect(await current.get('Connection', 'ManualHostPort'), '2943');
    expect(await current.get('Connection', 'ManualHostIp'), isNull);
    expect(storage.value, isNull);
    expect(await oldFile.readAsString(), original);
  });

  test('default Windows settings path uses sc_droid', () {
    if (!Platform.isWindows) return;
    final root = Platform.environment['LOCALAPPDATA'];
    if (root == null || root.isEmpty) return;
    expect(
      SettingsService().file.path,
      '$root${Platform.pathSeparator}sc_droid'
      '${Platform.pathSeparator}settings.ini',
    );
  });

  test('migrates the plaintext without changing other settings', () async {
    await file.writeAsString(
      '; keep this comment\r\n'
      '[Connection]\r\nManualHostIp=127.0.0.1\r\n'
      '[Authentication]\r\nPassphrase=old-secret\r\nOther=keep\r\n'
      '[Other]\r\nPassphrase=not-auth\r\n',
    );

    expect(await settings.get('Authentication', 'Passphrase'), 'old-secret');
    expect(storage.value, 'old-secret');
    expect(
      await file.readAsString(),
      '; keep this comment\r\n'
      '[Connection]\r\nManualHostIp=127.0.0.1\r\n'
      '[Authentication]\r\nOther=keep\r\n'
      '[Other]\r\nPassphrase=not-auth\r\n',
    );
  });

  test('keeps secure value and removes a stale plaintext copy', () async {
    storage.value = 'current-secret';
    await file.writeAsString('[Authentication]\nPassphrase=old-secret\n');

    expect(
      await settings.get('Authentication', 'Passphrase'),
      'current-secret',
    );
    expect(storage.writes, 0);
    expect(await file.readAsString(), isNot(contains('old-secret')));
  });

  test('keeps plaintext if secure write or verification fails', () async {
    const original = '[Authentication]\nPassphrase=old-secret\n';
    await file.writeAsString(original);
    storage.failWrite = true;
    await expectLater(
      settings.get('Authentication', 'Passphrase'),
      throwsStateError,
    );
    expect(await file.readAsString(), original);

    storage.failWrite = false;
    storage.mismatchAfterWrite = true;
    await expectLater(
      settings.get('Authentication', 'Passphrase'),
      throwsStateError,
    );
    expect(await file.readAsString(), original);

    storage.mismatchAfterWrite = false;
    expect(await settings.get('Authentication', 'Passphrase'), 'old-secret');
    expect(await file.readAsString(), isNot(contains('old-secret')));
  });

  test('reports secure read failures without deleting plaintext', () async {
    const original = '[Authentication]\nPassphrase=old-secret\n';
    await file.writeAsString(original);
    storage.failRead = true;
    await expectLater(
      settings.get('Authentication', 'Passphrase'),
      throwsStateError,
    );
    expect(await file.readAsString(), original);
  });

  test(
    'saving a new passphrase retains plaintext if secure storage fails',
    () async {
      const original = '[Authentication]\nPassphrase=old-secret\n';
      await file.writeAsString(original);
      storage.failWrite = true;
      await expectLater(
        settings.set('Authentication', 'Passphrase', 'new-secret'),
        throwsStateError,
      );
      expect(await file.readAsString(), original);

      storage.failWrite = false;
      await settings.set('Authentication', 'Passphrase', 'new-secret');
      expect(storage.value, 'new-secret');
      expect(await file.readAsString(), isNot(contains('old-secret')));
    },
  );
}
