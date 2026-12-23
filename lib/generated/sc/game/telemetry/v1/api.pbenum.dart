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

class TriggerGameActionStatus extends $pb.ProtobufEnum {
  static const TriggerGameActionStatus TRIGGER_GAME_ACTION_STATUS_UNSPECIFIED =
      TriggerGameActionStatus._(
          0, _omitEnumNames ? '' : 'TRIGGER_GAME_ACTION_STATUS_UNSPECIFIED');
  static const TriggerGameActionStatus TRIGGER_GAME_ACTION_STATUS_OK =
      TriggerGameActionStatus._(
          1, _omitEnumNames ? '' : 'TRIGGER_GAME_ACTION_STATUS_OK');
  static const TriggerGameActionStatus
      TRIGGER_GAME_ACTION_STATUS_UNKNOWN_ACTION = TriggerGameActionStatus._(
          2, _omitEnumNames ? '' : 'TRIGGER_GAME_ACTION_STATUS_UNKNOWN_ACTION');
  static const TriggerGameActionStatus TRIGGER_GAME_ACTION_STATUS_MAP_INACTIVE =
      TriggerGameActionStatus._(
          3, _omitEnumNames ? '' : 'TRIGGER_GAME_ACTION_STATUS_MAP_INACTIVE');

  /// Triggered too recently, or a hold of this action is still pending
  static const TriggerGameActionStatus TRIGGER_GAME_ACTION_STATUS_RATE_LIMITED =
      TriggerGameActionStatus._(
          4, _omitEnumNames ? '' : 'TRIGGER_GAME_ACTION_STATUS_RATE_LIMITED');
  static const TriggerGameActionStatus TRIGGER_GAME_ACTION_STATUS_FAILED =
      TriggerGameActionStatus._(
          5, _omitEnumNames ? '' : 'TRIGGER_GAME_ACTION_STATUS_FAILED');

  /// hold_ms was set for an action that is not holdable
  static const TriggerGameActionStatus
      TRIGGER_GAME_ACTION_STATUS_HOLD_NOT_ALLOWED = TriggerGameActionStatus._(6,
          _omitEnumNames ? '' : 'TRIGGER_GAME_ACTION_STATUS_HOLD_NOT_ALLOWED');

  /// The game is currently blocking this action (e.g. cutscene, menu, pilot incapacitated)
  static const TriggerGameActionStatus TRIGGER_GAME_ACTION_STATUS_FILTERED =
      TriggerGameActionStatus._(
          7, _omitEnumNames ? '' : 'TRIGGER_GAME_ACTION_STATUS_FILTERED');

  static const $core.List<TriggerGameActionStatus> values =
      <TriggerGameActionStatus>[
    TRIGGER_GAME_ACTION_STATUS_UNSPECIFIED,
    TRIGGER_GAME_ACTION_STATUS_OK,
    TRIGGER_GAME_ACTION_STATUS_UNKNOWN_ACTION,
    TRIGGER_GAME_ACTION_STATUS_MAP_INACTIVE,
    TRIGGER_GAME_ACTION_STATUS_RATE_LIMITED,
    TRIGGER_GAME_ACTION_STATUS_FAILED,
    TRIGGER_GAME_ACTION_STATUS_HOLD_NOT_ALLOWED,
    TRIGGER_GAME_ACTION_STATUS_FILTERED,
  ];

  static final $core.List<TriggerGameActionStatus?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 7);
  static TriggerGameActionStatus? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const TriggerGameActionStatus._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
