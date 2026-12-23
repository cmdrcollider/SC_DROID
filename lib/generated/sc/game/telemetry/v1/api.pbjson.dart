// This is a generated file - do not edit.
//
// Generated from sc/game/telemetry/v1/api.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports
// ignore_for_file: unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use triggerGameActionStatusDescriptor instead')
const TriggerGameActionStatus$json = {
  '1': 'TriggerGameActionStatus',
  '2': [
    {'1': 'TRIGGER_GAME_ACTION_STATUS_UNSPECIFIED', '2': 0},
    {'1': 'TRIGGER_GAME_ACTION_STATUS_OK', '2': 1},
    {'1': 'TRIGGER_GAME_ACTION_STATUS_UNKNOWN_ACTION', '2': 2},
    {'1': 'TRIGGER_GAME_ACTION_STATUS_MAP_INACTIVE', '2': 3},
    {'1': 'TRIGGER_GAME_ACTION_STATUS_RATE_LIMITED', '2': 4},
    {'1': 'TRIGGER_GAME_ACTION_STATUS_FAILED', '2': 5},
    {'1': 'TRIGGER_GAME_ACTION_STATUS_HOLD_NOT_ALLOWED', '2': 6},
    {'1': 'TRIGGER_GAME_ACTION_STATUS_FILTERED', '2': 7},
  ],
};

/// Descriptor for `TriggerGameActionStatus`. Decode as a `google.protobuf.EnumDescriptorProto`.
final $typed_data.Uint8List triggerGameActionStatusDescriptor = $convert.base64Decode(
    'ChdUcmlnZ2VyR2FtZUFjdGlvblN0YXR1cxIqCiZUUklHR0VSX0dBTUVfQUNUSU9OX1NUQVRVU1'
    '9VTlNQRUNJRklFRBAAEiEKHVRSSUdHRVJfR0FNRV9BQ1RJT05fU1RBVFVTX09LEAESLQopVFJJ'
    'R0dFUl9HQU1FX0FDVElPTl9TVEFUVVNfVU5LTk9XTl9BQ1RJT04QAhIrCidUUklHR0VSX0dBTU'
    'VfQUNUSU9OX1NUQVRVU19NQVBfSU5BQ1RJVkUQAxIrCidUUklHR0VSX0dBTUVfQUNUSU9OX1NU'
    'QVRVU19SQVRFX0xJTUlURUQQBBIlCiFUUklHR0VSX0dBTUVfQUNUSU9OX1NUQVRVU19GQUlMRU'
    'QQBRIvCitUUklHR0VSX0dBTUVfQUNUSU9OX1NUQVRVU19IT0xEX05PVF9BTExPV0VEEAYSJwoj'
    'VFJJR0dFUl9HQU1FX0FDVElPTl9TVEFUVVNfRklMVEVSRUQQBw==');

@$core.Deprecated('Use telemetryStreamRequestDescriptor instead')
const TelemetryStreamRequest$json = {
  '1': 'TelemetryStreamRequest',
};

/// Descriptor for `TelemetryStreamRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List telemetryStreamRequestDescriptor =
    $convert.base64Decode('ChZUZWxlbWV0cnlTdHJlYW1SZXF1ZXN0');

@$core.Deprecated('Use telemetryStreamResponseDescriptor instead')
const TelemetryStreamResponse$json = {
  '1': 'TelemetryStreamResponse',
  '2': [
    {
      '1': 'header',
      '3': 1,
      '4': 1,
      '5': 11,
      '6': '.sc.game.telemetry.v1.FrameHeader',
      '10': 'header'
    },
    {
      '1': 'vehicle',
      '3': 3,
      '4': 1,
      '5': 11,
      '6': '.sc.game.telemetry.v1.VehicleFrame',
      '10': 'vehicle'
    },
    {
      '1': 'weapons',
      '3': 4,
      '4': 1,
      '5': 11,
      '6': '.sc.game.telemetry.v1.WeaponsFrame',
      '10': 'weapons'
    },
    {
      '1': 'events',
      '3': 5,
      '4': 1,
      '5': 11,
      '6': '.sc.game.telemetry.v1.EventsFrame',
      '10': 'events'
    },
    {
      '1': 'actor',
      '3': 6,
      '4': 1,
      '5': 11,
      '6': '.sc.game.telemetry.v1.ActorFrame',
      '10': 'actor'
    },
    {
      '1': 'force_feedback',
      '3': 7,
      '4': 1,
      '5': 11,
      '6': '.sc.game.telemetry.v1.ForceFeedbackFrame',
      '10': 'forceFeedback'
    },
    {
      '1': 'turret',
      '3': 8,
      '4': 1,
      '5': 11,
      '6': '.sc.game.telemetry.v1.TurretFrame',
      '10': 'turret'
    },
    {
      '1': 'game',
      '3': 9,
      '4': 1,
      '5': 11,
      '6': '.sc.game.telemetry.v1.GameFrame',
      '10': 'game'
    },
  ],
  '9': [
    {'1': 2, '2': 3},
  ],
};

/// Descriptor for `TelemetryStreamResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List telemetryStreamResponseDescriptor = $convert.base64Decode(
    'ChdUZWxlbWV0cnlTdHJlYW1SZXNwb25zZRI5CgZoZWFkZXIYASABKAsyIS5zYy5nYW1lLnRlbG'
    'VtZXRyeS52MS5GcmFtZUhlYWRlclIGaGVhZGVyEjwKB3ZlaGljbGUYAyABKAsyIi5zYy5nYW1l'
    'LnRlbGVtZXRyeS52MS5WZWhpY2xlRnJhbWVSB3ZlaGljbGUSPAoHd2VhcG9ucxgEIAEoCzIiLn'
    'NjLmdhbWUudGVsZW1ldHJ5LnYxLldlYXBvbnNGcmFtZVIHd2VhcG9ucxI5CgZldmVudHMYBSAB'
    'KAsyIS5zYy5nYW1lLnRlbGVtZXRyeS52MS5FdmVudHNGcmFtZVIGZXZlbnRzEjYKBWFjdG9yGA'
    'YgASgLMiAuc2MuZ2FtZS50ZWxlbWV0cnkudjEuQWN0b3JGcmFtZVIFYWN0b3ISTwoOZm9yY2Vf'
    'ZmVlZGJhY2sYByABKAsyKC5zYy5nYW1lLnRlbGVtZXRyeS52MS5Gb3JjZUZlZWRiYWNrRnJhbW'
    'VSDWZvcmNlRmVlZGJhY2sSOQoGdHVycmV0GAggASgLMiEuc2MuZ2FtZS50ZWxlbWV0cnkudjEu'
    'VHVycmV0RnJhbWVSBnR1cnJldBIzCgRnYW1lGAkgASgLMh8uc2MuZ2FtZS50ZWxlbWV0cnkudj'
    'EuR2FtZUZyYW1lUgRnYW1lSgQIAhAD');

@$core.Deprecated('Use triggerGameActionRequestDescriptor instead')
const TriggerGameActionRequest$json = {
  '1': 'TriggerGameActionRequest',
  '2': [
    {'1': 'action_name', '3': 1, '4': 1, '5': 9, '10': 'actionName'},
    {
      '1': 'hold_ms',
      '3': 2,
      '4': 1,
      '5': 13,
      '9': 0,
      '10': 'holdMs',
      '17': true
    },
  ],
  '8': [
    {'1': '_hold_ms'},
  ],
};

/// Descriptor for `TriggerGameActionRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List triggerGameActionRequestDescriptor =
    $convert.base64Decode(
        'ChhUcmlnZ2VyR2FtZUFjdGlvblJlcXVlc3QSHwoLYWN0aW9uX25hbWUYASABKAlSCmFjdGlvbk'
        '5hbWUSHAoHaG9sZF9tcxgCIAEoDUgAUgZob2xkTXOIAQFCCgoIX2hvbGRfbXM=');

@$core.Deprecated('Use triggerGameActionResponseDescriptor instead')
const TriggerGameActionResponse$json = {
  '1': 'TriggerGameActionResponse',
  '2': [
    {
      '1': 'status',
      '3': 1,
      '4': 1,
      '5': 14,
      '6': '.sc.game.telemetry.v1.TriggerGameActionStatus',
      '10': 'status'
    },
    {'1': 'message', '3': 2, '4': 1, '5': 9, '10': 'message'},
  ],
};

/// Descriptor for `TriggerGameActionResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List triggerGameActionResponseDescriptor = $convert.base64Decode(
    'ChlUcmlnZ2VyR2FtZUFjdGlvblJlc3BvbnNlEkUKBnN0YXR1cxgBIAEoDjItLnNjLmdhbWUudG'
    'VsZW1ldHJ5LnYxLlRyaWdnZXJHYW1lQWN0aW9uU3RhdHVzUgZzdGF0dXMSGAoHbWVzc2FnZRgC'
    'IAEoCVIHbWVzc2FnZQ==');

@$core.Deprecated('Use listTriggerableActionsRequestDescriptor instead')
const ListTriggerableActionsRequest$json = {
  '1': 'ListTriggerableActionsRequest',
};

/// Descriptor for `ListTriggerableActionsRequest`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listTriggerableActionsRequestDescriptor =
    $convert.base64Decode('Ch1MaXN0VHJpZ2dlcmFibGVBY3Rpb25zUmVxdWVzdA==');

@$core.Deprecated('Use triggerableActionDescriptor instead')
const TriggerableAction$json = {
  '1': 'TriggerableAction',
  '2': [
    {'1': 'action_name', '3': 1, '4': 1, '5': 9, '10': 'actionName'},
    {'1': 'category', '3': 2, '4': 1, '5': 9, '10': 'category'},
    {'1': 'holdable', '3': 3, '4': 1, '5': 8, '10': 'holdable'},
  ],
};

/// Descriptor for `TriggerableAction`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List triggerableActionDescriptor = $convert.base64Decode(
    'ChFUcmlnZ2VyYWJsZUFjdGlvbhIfCgthY3Rpb25fbmFtZRgBIAEoCVIKYWN0aW9uTmFtZRIaCg'
    'hjYXRlZ29yeRgCIAEoCVIIY2F0ZWdvcnkSGgoIaG9sZGFibGUYAyABKAhSCGhvbGRhYmxl');

@$core.Deprecated('Use listTriggerableActionsResponseDescriptor instead')
const ListTriggerableActionsResponse$json = {
  '1': 'ListTriggerableActionsResponse',
  '2': [
    {
      '1': 'actions',
      '3': 1,
      '4': 3,
      '5': 11,
      '6': '.sc.game.telemetry.v1.TriggerableAction',
      '10': 'actions'
    },
  ],
};

/// Descriptor for `ListTriggerableActionsResponse`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List listTriggerableActionsResponseDescriptor =
    $convert.base64Decode(
        'Ch5MaXN0VHJpZ2dlcmFibGVBY3Rpb25zUmVzcG9uc2USQQoHYWN0aW9ucxgBIAMoCzInLnNjLm'
        'dhbWUudGVsZW1ldHJ5LnYxLlRyaWdnZXJhYmxlQWN0aW9uUgdhY3Rpb25z');
