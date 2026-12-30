import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sc_droid_relay/relay_settings.dart';

void main() {
  test('settings validate endpoints and reject malformed files', () {
    final settings = RelaySettings.parse(RelaySettings.defaults.toIni());
    expect(settings.listenAddress, '0.0.0.0');
    expect(settings.listenPort, 2943);
    expect(settings.gameAddress, '127.0.0.1');
    expect(settings.gamePort, 2942);
    for (final source in [
      '',
      'listen_ip=not-an-ip\nlisten_port=2943\ngame_ip=127.0.0.1\ngame_port=2942',
      'listen_ip=0.0.0.0\nlisten_port=0\ngame_ip=127.0.0.1\ngame_port=2942',
      'listen_ip=0.0.0.0\nlisten_port=2943\ngame_ip=0.0.0.0\ngame_port=2942',
      '${RelaySettings.defaults.toIni()}listen_port=2943',
      '${RelaySettings.defaults.toIni()}unexpected=value',
    ]) {
      expect(() => RelaySettings.parse(source), throwsFormatException, reason: source);
    }
  });

  test('settings persist in a per-user file and load again', () async {
    final directory = await Directory.systemTemp.createTemp('relay_settings_test_');
    final file = File('${directory.path}${Platform.pathSeparator}settings.ini');
    addTearDown(() async {
      if (await file.exists()) await file.delete();
      await directory.delete();
    });
    final store = RelaySettingsFile(file: file);
    expect(await store.load(), isNull);
    await store.save(RelaySettings.defaults);
    expect((await store.load())!.toIni(), RelaySettings.defaults.toIni());
    await file.writeAsString('invalid');
    await expectLater(store.load(), throwsFormatException);
  });
}
