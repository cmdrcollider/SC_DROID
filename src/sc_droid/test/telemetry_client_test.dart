import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:sc_droid/core/network/telemetry_client.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/api.pbgrpc.dart';
import 'package:sc_droid/generated/sc/game/telemetry/v1/types.pb.dart';

class _TelemetryService extends GameTelemetryServiceBase {
  _TelemetryService(this.streams);

  final List<List<TelemetryStreamResponse>> streams;
  var _subscription = 0;

  @override
  Stream<TelemetryStreamResponse> telemetryStream(
    ServiceCall call,
    TelemetryStreamRequest request,
  ) => Stream.fromIterable(streams[_subscription++]);

  @override
  Future<TriggerGameActionResponse> triggerGameAction(
    ServiceCall call,
    TriggerGameActionRequest request,
  ) => throw UnimplementedError();

  @override
  Future<ListTriggerableActionsResponse> listTriggerableActions(
    ServiceCall call,
    ListTriggerableActionsRequest request,
  ) => throw UnimplementedError();
}

class _AuthenticationFailureService extends _TelemetryService {
  _AuthenticationFailureService() : super([]);

  @override
  Stream<TelemetryStreamResponse> telemetryStream(
    ServiceCall call,
    TelemetryStreamRequest request,
  ) => Stream.error(GrpcError.unauthenticated('Invalid test-secret'));
}

class _OpenStreamService extends _TelemetryService {
  _OpenStreamService() : super([]);

  final listening = Completer<void>();
  final cancelled = Completer<void>();

  @override
  Stream<TelemetryStreamResponse> telemetryStream(
    ServiceCall call,
    TelemetryStreamRequest request,
  ) => StreamController<TelemetryStreamResponse>(
    onListen: listening.complete,
    onCancel: cancelled.complete,
  ).stream;
}

TelemetryStreamResponse _frame(
  int revision, {
  String? title,
  String? objective,
  String playerName = '',
}) => TelemetryStreamResponse(
  actor: ActorFrame(
    state: ActorState(
      playerName: playerName,
      trackedContract: ActorContract(
        revision: revision,
        details: title == null
            ? null
            : ContractDetails(
                title: title,
                currentObjective: ContractObjective(text: objective),
              ),
      ),
    ),
  ),
);

Future<TelemetryClientService> _clientFor(
  List<List<TelemetryStreamResponse>> streams,
) async {
  final server = Server.create(services: [_TelemetryService(streams)]);
  await server.serve(address: InternetAddress.loopbackIPv4, port: 0);
  addTearDown(server.shutdown);
  final client = TelemetryClientService();
  await client.connect('127.0.0.1', server.port!, passphrase: 'test');
  addTearDown(client.disconnect);
  return client;
}

void main() {
  test(
    'reports real authentication errors without exposing the secret',
    () async {
      final server = Server.create(services: [_AuthenticationFailureService()]);
      await server.serve(address: InternetAddress.loopbackIPv4, port: 0);
      addTearDown(server.shutdown);
      final client = TelemetryClientService();
      await client.connect(
        '127.0.0.1',
        server.port!,
        passphrase: 'test-secret',
      );
      addTearDown(client.disconnect);

      await expectLater(
        client.subscribeTelemetry(),
        emitsError(
          predicate<GrpcError>((error) {
            final description = client.describeError(error);
            return description.contains('Check the telemetry passphrase') &&
                description.contains('[redacted]') &&
                !description.contains('test-secret');
          }),
        ),
      );
    },
  );

  test('cancelling telemetry stops the upstream gRPC stream', () async {
    final service = _OpenStreamService();
    final server = Server.create(services: [service]);
    await server.serve(address: InternetAddress.loopbackIPv4, port: 0);
    addTearDown(server.shutdown);
    final client = TelemetryClientService();
    await client.connect('127.0.0.1', server.port!, passphrase: 'test');
    addTearDown(client.disconnect);

    final subscription = client.subscribeTelemetry().listen((_) {});
    await service.listening.future.timeout(const Duration(seconds: 5));
    await subscription.cancel();
    await service.cancelled.future.timeout(const Duration(seconds: 5));
  });

  test('retains contract details until a new revision supplies them', () async {
    final client = await _clientFor([
      [
        _frame(1),
        _frame(1, title: 'Delivery', objective: 'Collect cargo'),
        _frame(1, playerName: 'Latest player'),
        _frame(2),
        _frame(2, title: 'Delivery', objective: 'Deliver cargo'),
        _frame(2),
        _frame(2, title: 'Unexpected same revision'),
        TelemetryStreamResponse(actor: ActorFrame(state: ActorState())),
        _frame(2),
        _frame(2, title: 'New contract'),
        TelemetryStreamResponse(actor: ActorFrame()),
        _frame(2),
        _frame(2, title: 'Another contract'),
        TelemetryStreamResponse(),
        _frame(2),
      ],
    ]);

    final frames = <TelemetryStreamResponse>[];
    await for (final frame in client.subscribeTelemetry()) {
      if (frames.length == 1) {
        frame.actor.state.trackedContract.details.title = 'Mutated by consumer';
        frame.actor.state.trackedContract.details.currentObjective.text =
            'Mutated objective';
      }
      frames.add(frame);
    }

    expect(frames, hasLength(15));
    expect(frames[0].actor.state.trackedContract.hasDetails(), isFalse);
    expect(frames[2].actor.state.playerName, 'Latest player');
    expect(frames[2].actor.state.trackedContract.details.title, 'Delivery');
    expect(
      frames[2].actor.state.trackedContract.details.currentObjective.text,
      'Collect cargo',
    );
    expect(frames[3].actor.state.trackedContract.revision, 2);
    expect(
      frames[3].actor.state.trackedContract.details.currentObjective.text,
      'Collect cargo',
    );
    expect(
      frames[5].actor.state.trackedContract.details.currentObjective.text,
      'Deliver cargo',
    );
    expect(
      frames[6].actor.state.trackedContract.details.currentObjective.text,
      'Deliver cargo',
    );
    for (final index in [8, 11, 14]) {
      expect(frames[index].actor.state.trackedContract.hasDetails(), isFalse);
    }

    frames[2].actor.state.trackedContract.details.title = 'Changed later';
    expect(frames[3].actor.state.trackedContract.details.title, 'Delivery');
  });

  test('starts each telemetry subscription with an empty cache', () async {
    final client = await _clientFor([
      [_frame(1, title: 'Previous subscription')],
      [_frame(1), _frame(1, title: 'Current subscription'), _frame(1)],
    ]);

    await client.subscribeTelemetry().toList();
    final frames = await client.subscribeTelemetry().toList();

    expect(frames[0].actor.state.trackedContract.hasDetails(), isFalse);
    expect(
      frames[2].actor.state.trackedContract.details.title,
      'Current subscription',
    );
  });
}
