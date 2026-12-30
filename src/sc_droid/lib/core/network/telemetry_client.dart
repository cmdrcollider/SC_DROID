import 'dart:async';
import 'dart:developer' as developer;

import 'package:grpc/grpc.dart';

import '../../generated/sc/game/telemetry/v1/api.pbgrpc.dart';
import '../../generated/sc/game/telemetry/v1/types.pb.dart';

String describeTelemetryError(Object error, {String passphrase = ''}) {
  final String description;
  if (error is GrpcError) {
    final message = error.message;
    final detail = message == null || message.isEmpty ? '' : ': $message';
    final hint = switch (error.code) {
      StatusCode.unauthenticated =>
        'Authentication failed. Check the telemetry passphrase. ',
      StatusCode.permissionDenied =>
        'Access denied. Check the telemetry passphrase and permissions. ',
      _ => '',
    };
    description = '$hint${error.codeName}$detail';
  } else {
    description = error.toString();
  }
  return passphrase.isEmpty
      ? description
      : description.replaceAll(passphrase, '[redacted]');
}

class TelemetryClientService {
  ClientChannel? _channel;
  GameTelemetryServiceClient? _stub;
  String _passphrase = '';

  bool get isConnected => _stub != null;

  String describeError(Object error) =>
      describeTelemetryError(error, passphrase: _passphrase);

  Future<void> connect(
    String host,
    int port, {
    required String passphrase,
  }) async {
    await disconnect();

    _channel = ClientChannel(
      host,
      port: port,
      options: const ChannelOptions(
        credentials: ChannelCredentials.insecure(),
        connectionTimeout: Duration(seconds: 3),
        idleTimeout: Duration(minutes: 5),
      ),
    );

    _passphrase = passphrase;
    _stub = GameTelemetryServiceClient(_channel!);
  }

  Stream<TelemetryStreamResponse> subscribeTelemetry() {
    final stub = _stub;
    if (stub == null) {
      throw StateError('Not connected to telemetry host');
    }

    final contracts = _ContractDetailsCache();
    return stub
        .telemetryStream(
          TelemetryStreamRequest(),
          options: CallOptions(
            metadata: {'authorization': 'Bearer $_passphrase'},
          ),
        )
        .map(contracts.apply)
        .asBroadcastStream(onCancel: (subscription) => subscription.cancel());
  }

  Future<ListTriggerableActionsResponse> listTriggerableActions() {
    final stub = _stub;
    if (stub == null) {
      throw StateError('Not connected to telemetry host');
    }

    return stub.listTriggerableActions(
      ListTriggerableActionsRequest(),
      options: CallOptions(metadata: {'authorization': 'Bearer $_passphrase'}),
    );
  }

  Future<TriggerGameActionResponse> triggerGameAction(
    String actionName, {
    int holdMs = 0,
  }) {
    final stub = _stub;
    if (stub == null) {
      throw StateError('Not connected to telemetry host');
    }

    return stub.triggerGameAction(
      TriggerGameActionRequest(actionName: actionName, holdMs: holdMs),
      options: CallOptions(metadata: {'authorization': 'Bearer $_passphrase'}),
    );
  }

  Future<void> disconnect() async {
    final channel = _channel;
    _channel = null;
    _stub = null;
    _passphrase = '';
    await channel?.shutdown();
  }
}

class _ContractDetailsCache {
  ContractDetails? _details;
  int? _revision;

  TelemetryStreamResponse apply(TelemetryStreamResponse frame) {
    if (!frame.hasActor() ||
        !frame.actor.hasState() ||
        !frame.actor.state.hasTrackedContract()) {
      _details = null;
      _revision = null;
      return frame;
    }

    final contract = frame.actor.state.trackedContract;
    if (contract.hasDetails() &&
        (_details == null || _revision != contract.revision)) {
      _details = contract.details.deepCopy();
      _revision = contract.revision;
      return frame;
    }
    if (_details != null) {
      if (contract.hasDetails() && contract.details != _details) {
        developer.log(
          'Ignoring contract details that changed without a new revision.',
          name: 'TelemetryClientService',
          level: 900,
        );
      }
      contract.details = _details!.deepCopy();
    }
    return frame;
  }
}
