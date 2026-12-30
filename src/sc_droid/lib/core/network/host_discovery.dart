import 'dart:async';
import 'dart:io';

import 'package:bonsoir/bonsoir.dart';

import '../settings/settings_service.dart';

class TelemetryHost {
  final String name;
  final String ip;
  final int port;
  final bool isLocalhost;
  final bool isSaved;

  const TelemetryHost({
    required this.name,
    required this.ip,
    required this.port,
    this.isLocalhost = false,
    this.isSaved = false,
  });

  String get address => '$ip:$port';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TelemetryHost && ip == other.ip && port == other.port;

  @override
  int get hashCode => Object.hash(ip, port);
}

class HostDiscoveryService {
  static const String serviceType = '_sc-telemetry._tcp';
  static const int defaultTelemetryPort = 2942;
  static const String _sectionConnection = 'Connection';
  static const String _keyLastIp = 'LastHostIp';
  static const String _keyLastPort = 'LastHostPort';
  static const String _keyLastName = 'LastHostName';

  BonsoirDiscovery? _discovery;
  StreamSubscription? _subscription;
  final _settings = SettingsService();
  int _generation = 0;
  bool _disposed = false;

  final _hostsController = StreamController<List<TelemetryHost>>.broadcast();
  final List<TelemetryHost> _discoveredHosts = [];

  Stream<List<TelemetryHost>> get hostsStream => _hostsController.stream;

  Future<void> startDiscovery() async {
    if (_disposed) return;
    final generation = ++_generation;
    _discoveredHosts.clear();

    if (Platform.isWindows) {
      _addOrUpdateHost(
        const TelemetryHost(
          name: 'Local Star Citizen Instance',
          ip: '127.0.0.1',
          port: defaultTelemetryPort,
          isLocalhost: true,
        ),
      );
    }

    final savedHost = await getLastSavedHost();
    if (generation != _generation) return;
    if (savedHost != null) {
      _addOrUpdateHost(savedHost);
    }

    await _stopDiscovery();
    if (generation != _generation) return;
    _discovery = BonsoirDiscovery(type: serviceType);
    await _discovery!.initialize();
    if (generation != _generation) return;

    _subscription = _discovery!.eventStream?.listen((event) {
      switch (event) {
        case BonsoirDiscoveryServiceFoundEvent():
          event.service.resolve(_discovery!.serviceResolver);
        case BonsoirDiscoveryServiceResolvedEvent():
          final service = event.service;
          final ipv4 = _pickPreferredIp(service);
          if (ipv4 != null) {
            final pcName = service.attributes['pc_name'] ?? service.name;
            _addOrUpdateHost(
              TelemetryHost(name: pcName, ip: ipv4, port: service.port),
            );
          }
        case BonsoirDiscoveryServiceLostEvent():
          final lostIp = _pickPreferredIp(event.service);
          if (lostIp != null) {
            _discoveredHosts.removeWhere(
              (h) => h.ip == lostIp && !h.isSaved && !h.isLocalhost,
            );
            _emit();
          }
        default:
          break;
      }
    });

    await _discovery!.start();
  }

  String? _pickPreferredIp(BonsoirService service) {
    final addresses = service.hostAddresses;
    if (addresses.isEmpty) {
      return service.hostname;
    }
    // Prefer IPv4 over IPv6 link-local addresses
    return addresses.firstWhere(
      (addr) =>
          InternetAddress.tryParse(addr)?.type == InternetAddressType.IPv4,
      orElse: () => addresses.first,
    );
  }

  void _addOrUpdateHost(TelemetryHost host) {
    final index = _discoveredHosts.indexOf(host);
    if (index >= 0) {
      final existing = _discoveredHosts[index];
      _discoveredHosts[index] = TelemetryHost(
        name: host.name,
        ip: host.ip,
        port: host.port,
        isLocalhost: existing.isLocalhost || host.isLocalhost,
        isSaved: existing.isSaved || host.isSaved,
      );
    } else {
      _discoveredHosts.add(host);
    }
    _emit();
  }

  void _emit() {
    if (!_hostsController.isClosed) {
      _hostsController.add(List.unmodifiable(_discoveredHosts));
    }
  }

  Future<void> saveLastHost(TelemetryHost host) async {
    await _settings.set(_sectionConnection, _keyLastIp, host.ip);
    await _settings.set(_sectionConnection, _keyLastPort, host.port.toString());
    await _settings.set(_sectionConnection, _keyLastName, host.name);
  }

  Future<TelemetryHost?> getLastSavedHost() async {
    final ip = await _settings.get(_sectionConnection, _keyLastIp);
    final portText = await _settings.get(_sectionConnection, _keyLastPort);
    final name = await _settings.get(_sectionConnection, _keyLastName);
    final port = int.tryParse(portText ?? '');
    if (ip != null && ip.isNotEmpty && port != null) {
      return TelemetryHost(
        name: name ?? 'Saved Cockpit PC',
        ip: ip,
        port: port,
        isSaved: true,
      );
    }
    return null;
  }

  Future<void> stopDiscovery() async {
    _generation++;
    await _stopDiscovery();
  }

  Future<void> _stopDiscovery() async {
    final subscription = _subscription;
    final discovery = _discovery;
    _subscription = null;
    _discovery = null;
    await subscription?.cancel();
    await discovery?.stop();
  }

  Future<void> dispose() async {
    _disposed = true;
    try {
      await stopDiscovery();
    } finally {
      await _hostsController.close();
    }
  }
}
