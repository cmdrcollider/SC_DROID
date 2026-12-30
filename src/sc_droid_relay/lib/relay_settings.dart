import 'dart:io';

class RelaySettings {
  const RelaySettings({
    required this.listenAddress,
    required this.listenPort,
    required this.gameAddress,
    required this.gamePort,
  });

  static const defaults = RelaySettings(
    listenAddress: '0.0.0.0',
    listenPort: 2943,
    gameAddress: '127.0.0.1',
    gamePort: 2942,
  );

  final String listenAddress;
  final int listenPort;
  final String gameAddress;
  final int gamePort;

  static String? validateAddress(String value, {bool game = false}) {
    final address = InternetAddress.tryParse(value);
    if (address == null || address.type != InternetAddressType.IPv4) {
      return 'Enter a valid IPv4 address.';
    }
    if (game && address.address == '0.0.0.0') {
      return 'Enter a specific game address.';
    }
    return null;
  }

  static String? validatePort(String value) {
    final port = int.tryParse(value);
    return port == null || port < 1 || port > 65535
        ? 'Enter a port from 1 to 65535.'
        : null;
  }

  factory RelaySettings.parse(String source) {
    final values = <String, String>{};
    for (final line in source.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#') || trimmed.startsWith(';')) {
        continue;
      }
      final separator = trimmed.indexOf('=');
      if (separator <= 0) throw const FormatException('Invalid settings line.');
      final key = trimmed.substring(0, separator).trim();
      final value = trimmed.substring(separator + 1).trim();
      if (!{'listen_ip', 'listen_port', 'game_ip', 'game_port'}.contains(key) ||
          values.containsKey(key)) {
        throw FormatException('Unknown or duplicate setting: $key.');
      }
      values[key] = value;
    }
    final listenAddress = values['listen_ip'] ?? '';
    final listenPort = values['listen_port'] ?? '';
    final gameAddress = values['game_ip'] ?? '';
    final gamePort = values['game_port'] ?? '';
    final errors = [
      validateAddress(listenAddress),
      validatePort(listenPort),
      validateAddress(gameAddress, game: true),
      validatePort(gamePort),
    ];
    if (errors.any((error) => error != null)) {
      throw const FormatException('Settings contain missing or invalid endpoints.');
    }
    return RelaySettings(
      listenAddress: listenAddress,
      listenPort: int.parse(listenPort),
      gameAddress: gameAddress,
      gamePort: int.parse(gamePort),
    );
  }

  String toIni() =>
      'listen_ip=$listenAddress\n'
      'listen_port=$listenPort\n'
      'game_ip=$gameAddress\n'
      'game_port=$gamePort\n';
}

class RelaySettingsFile {
  // Keep the injectable path private while exposing a named constructor argument.
  // ignore: prefer_initializing_formals
  RelaySettingsFile({File? file}) : _file = file;

  final File? _file;

  File get file {
    if (_file != null) return _file;
    final root = Platform.environment['LOCALAPPDATA'];
    if (root == null || root.isEmpty) {
      throw StateError('LOCALAPPDATA is not available.');
    }
    return File(
      '$root${Platform.pathSeparator}sc_droid_relay'
      '${Platform.pathSeparator}settings.ini',
    );
  }

  Future<RelaySettings?> load() async {
    final settingsFile = file;
    if (!await settingsFile.exists()) return null;
    return RelaySettings.parse(await settingsFile.readAsString());
  }

  Future<void> save(RelaySettings settings) async {
    final settingsFile = file;
    await settingsFile.parent.create(recursive: true);
    await settingsFile.writeAsString(settings.toIni(), flush: true);
  }
}
