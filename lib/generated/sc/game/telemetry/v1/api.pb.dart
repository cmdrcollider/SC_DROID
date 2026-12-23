// This is a generated file - do not edit.
//
// Generated from sc/game/telemetry/v1/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

import 'api.pbenum.dart';
import 'types.pb.dart' as $1;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

export 'api.pbenum.dart';

class TelemetryStreamRequest extends $pb.GeneratedMessage {
  factory TelemetryStreamRequest() => TelemetryStreamRequest._();

  TelemetryStreamRequest._();

  factory TelemetryStreamRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TelemetryStreamRequest()..mergeFromBuffer(data, registry);
  factory TelemetryStreamRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TelemetryStreamRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TelemetryStreamRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sc.game.telemetry.v1'),
      createEmptyInstance: TelemetryStreamRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TelemetryStreamRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TelemetryStreamRequest copyWith(
          void Function(TelemetryStreamRequest) updates) =>
      super.copyWith((message) => updates(message as TelemetryStreamRequest))
          as TelemetryStreamRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use TelemetryStreamRequest() / TelemetryStreamRequest.new instead')
  static TelemetryStreamRequest create() => TelemetryStreamRequest._();
  static $pb.GeneratedMessage $_createMessage() => TelemetryStreamRequest._();
  @$core.override
  TelemetryStreamRequest createEmptyInstance() => TelemetryStreamRequest._();
  @$core.pragma('dart2js:noInline')
  static TelemetryStreamRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TelemetryStreamRequest>(
          TelemetryStreamRequest.$_createMessage);
  static TelemetryStreamRequest? _defaultInstance;
}

/// Telemetry frame streamed at ~20Hz (one frame every 50 ms by default) to connected clients
class TelemetryStreamResponse extends $pb.GeneratedMessage {
  factory TelemetryStreamResponse({
    $1.FrameHeader? header,
    $1.VehicleFrame? vehicle,
    $1.WeaponsFrame? weapons,
    $1.EventsFrame? events,
    $1.ActorFrame? actor,
    $1.ForceFeedbackFrame? forceFeedback,
    $1.TurretFrame? turret,
    $1.GameFrame? game,
  }) {
    final result = TelemetryStreamResponse._();
    if (header != null) result.header = header;
    if (vehicle != null) result.vehicle = vehicle;
    if (weapons != null) result.weapons = weapons;
    if (events != null) result.events = events;
    if (actor != null) result.actor = actor;
    if (forceFeedback != null) result.forceFeedback = forceFeedback;
    if (turret != null) result.turret = turret;
    if (game != null) result.game = game;
    return result;
  }

  TelemetryStreamResponse._();

  factory TelemetryStreamResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TelemetryStreamResponse()..mergeFromBuffer(data, registry);
  factory TelemetryStreamResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TelemetryStreamResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TelemetryStreamResponse',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sc.game.telemetry.v1'),
      createEmptyInstance: TelemetryStreamResponse.$_createMessage)
    ..aOM<$1.FrameHeader>(1, _omitFieldNames ? '' : 'header',
        subBuilder: $1.FrameHeader.$_createMessage)
    ..aOM<$1.VehicleFrame>(3, _omitFieldNames ? '' : 'vehicle',
        subBuilder: $1.VehicleFrame.$_createMessage)
    ..aOM<$1.WeaponsFrame>(4, _omitFieldNames ? '' : 'weapons',
        subBuilder: $1.WeaponsFrame.$_createMessage)
    ..aOM<$1.EventsFrame>(5, _omitFieldNames ? '' : 'events',
        subBuilder: $1.EventsFrame.$_createMessage)
    ..aOM<$1.ActorFrame>(6, _omitFieldNames ? '' : 'actor',
        subBuilder: $1.ActorFrame.$_createMessage)
    ..aOM<$1.ForceFeedbackFrame>(7, _omitFieldNames ? '' : 'forceFeedback',
        subBuilder: $1.ForceFeedbackFrame.$_createMessage)
    ..aOM<$1.TurretFrame>(8, _omitFieldNames ? '' : 'turret',
        subBuilder: $1.TurretFrame.$_createMessage)
    ..aOM<$1.GameFrame>(9, _omitFieldNames ? '' : 'game',
        subBuilder: $1.GameFrame.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TelemetryStreamResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TelemetryStreamResponse copyWith(
          void Function(TelemetryStreamResponse) updates) =>
      super.copyWith((message) => updates(message as TelemetryStreamResponse))
          as TelemetryStreamResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use TelemetryStreamResponse() / TelemetryStreamResponse.new instead')
  static TelemetryStreamResponse create() => TelemetryStreamResponse._();
  static $pb.GeneratedMessage $_createMessage() => TelemetryStreamResponse._();
  @$core.override
  TelemetryStreamResponse createEmptyInstance() => TelemetryStreamResponse._();
  @$core.pragma('dart2js:noInline')
  static TelemetryStreamResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TelemetryStreamResponse>(
          TelemetryStreamResponse.$_createMessage);
  static TelemetryStreamResponse? _defaultInstance;

  /// Sequence number and game time of this frame
  @$pb.TagNumber(1)
  $1.FrameHeader get header => $_getN(0);
  @$pb.TagNumber(1)
  set header($1.FrameHeader value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasHeader() => $_has(0);
  @$pb.TagNumber(1)
  void clearHeader() => $_clearField(1);
  @$pb.TagNumber(1)
  $1.FrameHeader ensureHeader() => $_ensure(0);

  /// Vehicle state, flight instruments, and settings — present when controlling a vehicle
  @$pb.TagNumber(3)
  $1.VehicleFrame get vehicle => $_getN(1);
  @$pb.TagNumber(3)
  set vehicle($1.VehicleFrame value) => $_setField(3, value);
  @$pb.TagNumber(3)
  $core.bool hasVehicle() => $_has(1);
  @$pb.TagNumber(3)
  void clearVehicle() => $_clearField(3);
  @$pb.TagNumber(3)
  $1.VehicleFrame ensureVehicle() => $_ensure(1);

  /// Weapon system state and settings — present when weapon controls are available
  @$pb.TagNumber(4)
  $1.WeaponsFrame get weapons => $_getN(2);
  @$pb.TagNumber(4)
  set weapons($1.WeaponsFrame value) => $_setField(4, value);
  @$pb.TagNumber(4)
  $core.bool hasWeapons() => $_has(2);
  @$pb.TagNumber(4)
  void clearWeapons() => $_clearField(4);
  @$pb.TagNumber(4)
  $1.WeaponsFrame ensureWeapons() => $_ensure(2);

  /// Discrete game events that occurred since the last frame
  @$pb.TagNumber(5)
  $1.EventsFrame get events => $_getN(3);
  @$pb.TagNumber(5)
  set events($1.EventsFrame value) => $_setField(5, value);
  @$pb.TagNumber(5)
  $core.bool hasEvents() => $_has(3);
  @$pb.TagNumber(5)
  void clearEvents() => $_clearField(5);
  @$pb.TagNumber(5)
  $1.EventsFrame ensureEvents() => $_ensure(3);

  /// Player character vitals, locomotion, and economy — present while a local player exists
  @$pb.TagNumber(6)
  $1.ActorFrame get actor => $_getN(4);
  @$pb.TagNumber(6)
  set actor($1.ActorFrame value) => $_setField(6, value);
  @$pb.TagNumber(6)
  $core.bool hasActor() => $_has(4);
  @$pb.TagNumber(6)
  void clearActor() => $_clearField(6);
  @$pb.TagNumber(6)
  $1.ActorFrame ensureActor() => $_ensure(4);

  /// Force feedback and haptic data for input devices
  @$pb.TagNumber(7)
  $1.ForceFeedbackFrame get forceFeedback => $_getN(5);
  @$pb.TagNumber(7)
  set forceFeedback($1.ForceFeedbackFrame value) => $_setField(7, value);
  @$pb.TagNumber(7)
  $core.bool hasForceFeedback() => $_has(5);
  @$pb.TagNumber(7)
  void clearForceFeedback() => $_clearField(7);
  @$pb.TagNumber(7)
  $1.ForceFeedbackFrame ensureForceFeedback() => $_ensure(5);

  /// Turret-specific state — present when operating a manned turret
  @$pb.TagNumber(8)
  $1.TurretFrame get turret => $_getN(6);
  @$pb.TagNumber(8)
  set turret($1.TurretFrame value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasTurret() => $_has(6);
  @$pb.TagNumber(8)
  void clearTurret() => $_clearField(8);
  @$pb.TagNumber(8)
  $1.TurretFrame ensureTurret() => $_ensure(6);

  /// Game state, game mode and frame performance — always present
  @$pb.TagNumber(9)
  $1.GameFrame get game => $_getN(7);
  @$pb.TagNumber(9)
  set game($1.GameFrame value) => $_setField(9, value);
  @$pb.TagNumber(9)
  $core.bool hasGame() => $_has(7);
  @$pb.TagNumber(9)
  void clearGame() => $_clearField(9);
  @$pb.TagNumber(9)
  $1.GameFrame ensureGame() => $_ensure(7);
}

class TriggerGameActionRequest extends $pb.GeneratedMessage {
  factory TriggerGameActionRequest({
    $core.String? actionName,
    $core.int? holdMs,
  }) {
    final result = TriggerGameActionRequest._();
    if (actionName != null) result.actionName = actionName;
    if (holdMs != null) result.holdMs = holdMs;
    return result;
  }

  TriggerGameActionRequest._();

  factory TriggerGameActionRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TriggerGameActionRequest()..mergeFromBuffer(data, registry);
  factory TriggerGameActionRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TriggerGameActionRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TriggerGameActionRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sc.game.telemetry.v1'),
      createEmptyInstance: TriggerGameActionRequest.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'actionName')
    ..aI(2, _omitFieldNames ? '' : 'holdMs', fieldType: $pb.PbFieldType.OU3)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TriggerGameActionRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TriggerGameActionRequest copyWith(
          void Function(TriggerGameActionRequest) updates) =>
      super.copyWith((message) => updates(message as TriggerGameActionRequest))
          as TriggerGameActionRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use TriggerGameActionRequest() / TriggerGameActionRequest.new instead')
  static TriggerGameActionRequest create() => TriggerGameActionRequest._();
  static $pb.GeneratedMessage $_createMessage() => TriggerGameActionRequest._();
  @$core.override
  TriggerGameActionRequest createEmptyInstance() =>
      TriggerGameActionRequest._();
  @$core.pragma('dart2js:noInline')
  static TriggerGameActionRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TriggerGameActionRequest>(
          TriggerGameActionRequest.$_createMessage);
  static TriggerGameActionRequest? _defaultInstance;

  /// Stable engine action id
  @$pb.TagNumber(1)
  $core.String get actionName => $_getSZ(0);
  @$pb.TagNumber(1)
  set actionName($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasActionName() => $_has(0);
  @$pb.TagNumber(1)
  void clearActionName() => $_clearField(1);

  /// Press now and release after this many real-time milliseconds (clamped to 10s), e.g. a charged v_invoke_ping.
  /// Only valid for actions listed as holdable; omit or 0 for a normal tap.
  /// The hold is dropped without a release if the action becomes unavailable (e.g. the player leaves the seat).
  @$pb.TagNumber(2)
  $core.int get holdMs => $_getIZ(1);
  @$pb.TagNumber(2)
  set holdMs($core.int value) => $_setUnsignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasHoldMs() => $_has(1);
  @$pb.TagNumber(2)
  void clearHoldMs() => $_clearField(2);
}

class TriggerGameActionResponse extends $pb.GeneratedMessage {
  factory TriggerGameActionResponse({
    TriggerGameActionStatus? status,
    $core.String? message,
  }) {
    final result = TriggerGameActionResponse._();
    if (status != null) result.status = status;
    if (message != null) result.message = message;
    return result;
  }

  TriggerGameActionResponse._();

  factory TriggerGameActionResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TriggerGameActionResponse()..mergeFromBuffer(data, registry);
  factory TriggerGameActionResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TriggerGameActionResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TriggerGameActionResponse',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sc.game.telemetry.v1'),
      createEmptyInstance: TriggerGameActionResponse.$_createMessage)
    ..aE<TriggerGameActionStatus>(1, _omitFieldNames ? '' : 'status',
        enumValues: TriggerGameActionStatus.values)
    ..aOS(2, _omitFieldNames ? '' : 'message')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TriggerGameActionResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TriggerGameActionResponse copyWith(
          void Function(TriggerGameActionResponse) updates) =>
      super.copyWith((message) => updates(message as TriggerGameActionResponse))
          as TriggerGameActionResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use TriggerGameActionResponse() / TriggerGameActionResponse.new instead')
  static TriggerGameActionResponse create() => TriggerGameActionResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      TriggerGameActionResponse._();
  @$core.override
  TriggerGameActionResponse createEmptyInstance() =>
      TriggerGameActionResponse._();
  @$core.pragma('dart2js:noInline')
  static TriggerGameActionResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<TriggerGameActionResponse>(
          TriggerGameActionResponse.$_createMessage);
  static TriggerGameActionResponse? _defaultInstance;

  @$pb.TagNumber(1)
  TriggerGameActionStatus get status => $_getN(0);
  @$pb.TagNumber(1)
  set status(TriggerGameActionStatus value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasStatus() => $_has(0);
  @$pb.TagNumber(1)
  void clearStatus() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get message => $_getSZ(1);
  @$pb.TagNumber(2)
  set message($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasMessage() => $_has(1);
  @$pb.TagNumber(2)
  void clearMessage() => $_clearField(2);
}

class ListTriggerableActionsRequest extends $pb.GeneratedMessage {
  factory ListTriggerableActionsRequest() => ListTriggerableActionsRequest._();

  ListTriggerableActionsRequest._();

  factory ListTriggerableActionsRequest.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListTriggerableActionsRequest()..mergeFromBuffer(data, registry);
  factory ListTriggerableActionsRequest.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListTriggerableActionsRequest()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListTriggerableActionsRequest',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sc.game.telemetry.v1'),
      createEmptyInstance: ListTriggerableActionsRequest.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListTriggerableActionsRequest clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListTriggerableActionsRequest copyWith(
          void Function(ListTriggerableActionsRequest) updates) =>
      super.copyWith(
              (message) => updates(message as ListTriggerableActionsRequest))
          as ListTriggerableActionsRequest;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListTriggerableActionsRequest() / ListTriggerableActionsRequest.new instead')
  static ListTriggerableActionsRequest create() =>
      ListTriggerableActionsRequest._();
  static $pb.GeneratedMessage $_createMessage() =>
      ListTriggerableActionsRequest._();
  @$core.override
  ListTriggerableActionsRequest createEmptyInstance() =>
      ListTriggerableActionsRequest._();
  @$core.pragma('dart2js:noInline')
  static ListTriggerableActionsRequest getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListTriggerableActionsRequest>(
          ListTriggerableActionsRequest.$_createMessage);
  static ListTriggerableActionsRequest? _defaultInstance;
}

class TriggerableAction extends $pb.GeneratedMessage {
  factory TriggerableAction({
    $core.String? actionName,
    $core.String? category,
    $core.bool? holdable,
  }) {
    final result = TriggerableAction._();
    if (actionName != null) result.actionName = actionName;
    if (category != null) result.category = category;
    if (holdable != null) result.holdable = holdable;
    return result;
  }

  TriggerableAction._();

  factory TriggerableAction.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TriggerableAction()..mergeFromBuffer(data, registry);
  factory TriggerableAction.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      TriggerableAction()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'TriggerableAction',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sc.game.telemetry.v1'),
      createEmptyInstance: TriggerableAction.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'actionName')
    ..aOS(2, _omitFieldNames ? '' : 'category')
    ..aOB(3, _omitFieldNames ? '' : 'holdable')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TriggerableAction clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  TriggerableAction copyWith(void Function(TriggerableAction) updates) =>
      super.copyWith((message) => updates(message as TriggerableAction))
          as TriggerableAction;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use TriggerableAction() / TriggerableAction.new instead')
  static TriggerableAction create() => TriggerableAction._();
  static $pb.GeneratedMessage $_createMessage() => TriggerableAction._();
  @$core.override
  TriggerableAction createEmptyInstance() => TriggerableAction._();
  @$core.pragma('dart2js:noInline')
  static TriggerableAction getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<TriggerableAction>(
          TriggerableAction.$_createMessage);
  static TriggerableAction? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get actionName => $_getSZ(0);
  @$pb.TagNumber(1)
  set actionName($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasActionName() => $_has(0);
  @$pb.TagNumber(1)
  void clearActionName() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get category => $_getSZ(1);
  @$pb.TagNumber(2)
  set category($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasCategory() => $_has(1);
  @$pb.TagNumber(2)
  void clearCategory() => $_clearField(2);

  /// Whether TriggerGameActionRequest.hold_ms may be used with this action
  @$pb.TagNumber(3)
  $core.bool get holdable => $_getBF(2);
  @$pb.TagNumber(3)
  set holdable($core.bool value) => $_setBool(2, value);
  @$pb.TagNumber(3)
  $core.bool hasHoldable() => $_has(2);
  @$pb.TagNumber(3)
  void clearHoldable() => $_clearField(3);
}

class ListTriggerableActionsResponse extends $pb.GeneratedMessage {
  factory ListTriggerableActionsResponse({
    $core.Iterable<TriggerableAction>? actions,
  }) {
    final result = ListTriggerableActionsResponse._();
    if (actions != null) result.actions.addAll(actions);
    return result;
  }

  ListTriggerableActionsResponse._();

  factory ListTriggerableActionsResponse.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListTriggerableActionsResponse()..mergeFromBuffer(data, registry);
  factory ListTriggerableActionsResponse.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      ListTriggerableActionsResponse()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'ListTriggerableActionsResponse',
      package: const $pb.PackageName(
          _omitMessageNames ? '' : 'sc.game.telemetry.v1'),
      createEmptyInstance: ListTriggerableActionsResponse.$_createMessage)
    ..pPM<TriggerableAction>(1, _omitFieldNames ? '' : 'actions',
        subBuilder: TriggerableAction.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListTriggerableActionsResponse clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  ListTriggerableActionsResponse copyWith(
          void Function(ListTriggerableActionsResponse) updates) =>
      super.copyWith(
              (message) => updates(message as ListTriggerableActionsResponse))
          as ListTriggerableActionsResponse;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated(
      'Use ListTriggerableActionsResponse() / ListTriggerableActionsResponse.new instead')
  static ListTriggerableActionsResponse create() =>
      ListTriggerableActionsResponse._();
  static $pb.GeneratedMessage $_createMessage() =>
      ListTriggerableActionsResponse._();
  @$core.override
  ListTriggerableActionsResponse createEmptyInstance() =>
      ListTriggerableActionsResponse._();
  @$core.pragma('dart2js:noInline')
  static ListTriggerableActionsResponse getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<ListTriggerableActionsResponse>(
          ListTriggerableActionsResponse.$_createMessage);
  static ListTriggerableActionsResponse? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<TriggerableAction> get actions => $_getList(0);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
