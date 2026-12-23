// This is a generated file - do not edit.
//
// Generated from sc/game/telemetry/v1/types.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

/// Deployment state of a mechanical vehicle component (gear, VTOL, etc.)
class VehicleComponentDeploymentState extends $pb.ProtobufEnum {
  static const VehicleComponentDeploymentState
      VEHICLE_COMPONENT_DEPLOYMENT_STATE_UNSPECIFIED =
      VehicleComponentDeploymentState._(
          0,
          _omitEnumNames
              ? ''
              : 'VEHICLE_COMPONENT_DEPLOYMENT_STATE_UNSPECIFIED');
  static const VehicleComponentDeploymentState
      VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTED =
      VehicleComponentDeploymentState._(1,
          _omitEnumNames ? '' : 'VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTED');
  static const VehicleComponentDeploymentState
      VEHICLE_COMPONENT_DEPLOYMENT_STATE_DEPLOYING =
      VehicleComponentDeploymentState._(2,
          _omitEnumNames ? '' : 'VEHICLE_COMPONENT_DEPLOYMENT_STATE_DEPLOYING');
  static const VehicleComponentDeploymentState
      VEHICLE_COMPONENT_DEPLOYMENT_STATE_DEPLOYED =
      VehicleComponentDeploymentState._(3,
          _omitEnumNames ? '' : 'VEHICLE_COMPONENT_DEPLOYMENT_STATE_DEPLOYED');
  static const VehicleComponentDeploymentState
      VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTING =
      VehicleComponentDeploymentState._(
          4,
          _omitEnumNames
              ? ''
              : 'VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTING');

  static const $core.List<VehicleComponentDeploymentState> values =
      <VehicleComponentDeploymentState>[
    VEHICLE_COMPONENT_DEPLOYMENT_STATE_UNSPECIFIED,
    VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTED,
    VEHICLE_COMPONENT_DEPLOYMENT_STATE_DEPLOYING,
    VEHICLE_COMPONENT_DEPLOYMENT_STATE_DEPLOYED,
    VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTING,
  ];

  static final $core.List<VehicleComponentDeploymentState?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static VehicleComponentDeploymentState? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const VehicleComponentDeploymentState._(super.value, super.name);
}

/// Classification of the vehicle
class VehicleType extends $pb.ProtobufEnum {
  static const VehicleType VEHICLE_TYPE_UNSPECIFIED =
      VehicleType._(0, _omitEnumNames ? '' : 'VEHICLE_TYPE_UNSPECIFIED');
  static const VehicleType VEHICLE_TYPE_SPACESHIP =
      VehicleType._(1, _omitEnumNames ? '' : 'VEHICLE_TYPE_SPACESHIP');
  static const VehicleType VEHICLE_TYPE_GROUND =
      VehicleType._(2, _omitEnumNames ? '' : 'VEHICLE_TYPE_GROUND');
  static const VehicleType VEHICLE_TYPE_GRAVLEV =
      VehicleType._(3, _omitEnumNames ? '' : 'VEHICLE_TYPE_GRAVLEV');
  static const VehicleType VEHICLE_TYPE_BOAT =
      VehicleType._(4, _omitEnumNames ? '' : 'VEHICLE_TYPE_BOAT');

  static const $core.List<VehicleType> values = <VehicleType>[
    VEHICLE_TYPE_UNSPECIFIED,
    VEHICLE_TYPE_SPACESHIP,
    VEHICLE_TYPE_GROUND,
    VEHICLE_TYPE_GRAVLEV,
    VEHICLE_TYPE_BOAT,
  ];

  static final $core.List<VehicleType?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 4);
  static VehicleType? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const VehicleType._(super.value, super.name);
}

/// Ship master mode
class VehicleMasterMode extends $pb.ProtobufEnum {
  static const VehicleMasterMode VEHICLE_MASTER_MODE_UNSPECIFIED =
      VehicleMasterMode._(
          0, _omitEnumNames ? '' : 'VEHICLE_MASTER_MODE_UNSPECIFIED');
  static const VehicleMasterMode VEHICLE_MASTER_MODE_NAVIGATION =
      VehicleMasterMode._(
          1, _omitEnumNames ? '' : 'VEHICLE_MASTER_MODE_NAVIGATION');
  static const VehicleMasterMode VEHICLE_MASTER_MODE_SCM =
      VehicleMasterMode._(2, _omitEnumNames ? '' : 'VEHICLE_MASTER_MODE_SCM');
  static const VehicleMasterMode VEHICLE_MASTER_MODE_STEALTH =
      VehicleMasterMode._(
          3, _omitEnumNames ? '' : 'VEHICLE_MASTER_MODE_STEALTH');

  static const $core.List<VehicleMasterMode> values = <VehicleMasterMode>[
    VEHICLE_MASTER_MODE_UNSPECIFIED,
    VEHICLE_MASTER_MODE_NAVIGATION,
    VEHICLE_MASTER_MODE_SCM,
    VEHICLE_MASTER_MODE_STEALTH,
  ];

  static final $core.List<VehicleMasterMode?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static VehicleMasterMode? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const VehicleMasterMode._(super.value, super.name);
}

/// Movement mode of the player character
class ActorLocomotionState extends $pb.ProtobufEnum {
  static const ActorLocomotionState ACTOR_LOCOMOTION_STATE_UNSPECIFIED =
      ActorLocomotionState._(
          0, _omitEnumNames ? '' : 'ACTOR_LOCOMOTION_STATE_UNSPECIFIED');

  /// Walking / running on a surface
  static const ActorLocomotionState ACTOR_LOCOMOTION_STATE_ON_FOOT =
      ActorLocomotionState._(
          1, _omitEnumNames ? '' : 'ACTOR_LOCOMOTION_STATE_ON_FOOT');

  /// Floating in zero-G / extravehicular activity
  static const ActorLocomotionState ACTOR_LOCOMOTION_STATE_EVA =
      ActorLocomotionState._(
          2, _omitEnumNames ? '' : 'ACTOR_LOCOMOTION_STATE_EVA');

  /// Seated in a vehicle, turret, or other seat
  static const ActorLocomotionState ACTOR_LOCOMOTION_STATE_SEATED =
      ActorLocomotionState._(
          3, _omitEnumNames ? '' : 'ACTOR_LOCOMOTION_STATE_SEATED');

  static const $core.List<ActorLocomotionState> values = <ActorLocomotionState>[
    ACTOR_LOCOMOTION_STATE_UNSPECIFIED,
    ACTOR_LOCOMOTION_STATE_ON_FOOT,
    ACTOR_LOCOMOTION_STATE_EVA,
    ACTOR_LOCOMOTION_STATE_SEATED,
  ];

  static final $core.List<ActorLocomotionState?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static ActorLocomotionState? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ActorLocomotionState._(super.value, super.name);
}

/// Role of the player within a vehicle crew (only set when seated)
class ActorCrewRole extends $pb.ProtobufEnum {
  static const ActorCrewRole ACTOR_CREW_ROLE_UNSPECIFIED =
      ActorCrewRole._(0, _omitEnumNames ? '' : 'ACTOR_CREW_ROLE_UNSPECIFIED');

  /// Pilot, driver, or helmsman — controls vehicle movement
  static const ActorCrewRole ACTOR_CREW_ROLE_PILOT =
      ActorCrewRole._(1, _omitEnumNames ? '' : 'ACTOR_CREW_ROLE_PILOT');

  /// Manned turret gunner — directly operating a turret weapon
  static const ActorCrewRole ACTOR_CREW_ROLE_GUNNER =
      ActorCrewRole._(2, _omitEnumNames ? '' : 'ACTOR_CREW_ROLE_GUNNER');

  /// Other crew station (co-pilot, engineer, remote operator, etc.)
  static const ActorCrewRole ACTOR_CREW_ROLE_CREW =
      ActorCrewRole._(3, _omitEnumNames ? '' : 'ACTOR_CREW_ROLE_CREW');

  static const $core.List<ActorCrewRole> values = <ActorCrewRole>[
    ACTOR_CREW_ROLE_UNSPECIFIED,
    ACTOR_CREW_ROLE_PILOT,
    ACTOR_CREW_ROLE_GUNNER,
    ACTOR_CREW_ROLE_CREW,
  ];

  static final $core.List<ActorCrewRole?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static ActorCrewRole? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ActorCrewRole._(super.value, super.name);
}

/// Operator mode of the seat the player occupies (only set when seated)
class ActorOperatorMode extends $pb.ProtobufEnum {
  static const ActorOperatorMode ACTOR_OPERATOR_MODE_UNSPECIFIED =
      ActorOperatorMode._(
          0, _omitEnumNames ? '' : 'ACTOR_OPERATOR_MODE_UNSPECIFIED');

  /// Seat is powered but no mode is selected
  static const ActorOperatorMode ACTOR_OPERATOR_MODE_INACTIVE =
      ActorOperatorMode._(
          1, _omitEnumNames ? '' : 'ACTOR_OPERATOR_MODE_INACTIVE');

  /// Navigation mode
  static const ActorOperatorMode ACTOR_OPERATOR_MODE_FLIGHT =
      ActorOperatorMode._(
          2, _omitEnumNames ? '' : 'ACTOR_OPERATOR_MODE_FLIGHT');

  /// Gunnery mode
  static const ActorOperatorMode ACTOR_OPERATOR_MODE_COMBAT =
      ActorOperatorMode._(
          3, _omitEnumNames ? '' : 'ACTOR_OPERATOR_MODE_COMBAT');

  /// Turret control
  static const ActorOperatorMode ACTOR_OPERATOR_MODE_TURRET =
      ActorOperatorMode._(
          4, _omitEnumNames ? '' : 'ACTOR_OPERATOR_MODE_TURRET');

  /// Missile operator mode
  static const ActorOperatorMode ACTOR_OPERATOR_MODE_MISSILE =
      ActorOperatorMode._(
          5, _omitEnumNames ? '' : 'ACTOR_OPERATOR_MODE_MISSILE');

  /// Scanning mode
  static const ActorOperatorMode ACTOR_OPERATOR_MODE_SCANNING =
      ActorOperatorMode._(
          6, _omitEnumNames ? '' : 'ACTOR_OPERATOR_MODE_SCANNING');

  /// Mining mode
  static const ActorOperatorMode ACTOR_OPERATOR_MODE_MINING =
      ActorOperatorMode._(
          7, _omitEnumNames ? '' : 'ACTOR_OPERATOR_MODE_MINING');

  /// Quantum travel navigation mode
  static const ActorOperatorMode ACTOR_OPERATOR_MODE_QUANTUM_NAVIGATION =
      ActorOperatorMode._(
          8, _omitEnumNames ? '' : 'ACTOR_OPERATOR_MODE_QUANTUM_NAVIGATION');

  /// Refueling mode
  static const ActorOperatorMode ACTOR_OPERATOR_MODE_REFUEL =
      ActorOperatorMode._(
          9, _omitEnumNames ? '' : 'ACTOR_OPERATOR_MODE_REFUEL');

  /// Salvage mode
  static const ActorOperatorMode ACTOR_OPERATOR_MODE_SALVAGE =
      ActorOperatorMode._(
          11, _omitEnumNames ? '' : 'ACTOR_OPERATOR_MODE_SALVAGE');

  static const $core.List<ActorOperatorMode> values = <ActorOperatorMode>[
    ACTOR_OPERATOR_MODE_UNSPECIFIED,
    ACTOR_OPERATOR_MODE_INACTIVE,
    ACTOR_OPERATOR_MODE_FLIGHT,
    ACTOR_OPERATOR_MODE_COMBAT,
    ACTOR_OPERATOR_MODE_TURRET,
    ACTOR_OPERATOR_MODE_MISSILE,
    ACTOR_OPERATOR_MODE_SCANNING,
    ACTOR_OPERATOR_MODE_MINING,
    ACTOR_OPERATOR_MODE_QUANTUM_NAVIGATION,
    ACTOR_OPERATOR_MODE_REFUEL,
    ACTOR_OPERATOR_MODE_SALVAGE,
  ];

  static final $core.List<ActorOperatorMode?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 11);
  static ActorOperatorMode? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const ActorOperatorMode._(super.value, super.name);
}

/// Quantum drive state, reduced to what the HUD shows
class QuantumTravelState extends $pb.ProtobufEnum {
  static const QuantumTravelState QUANTUM_TRAVEL_STATE_UNSPECIFIED =
      QuantumTravelState._(
          0, _omitEnumNames ? '' : 'QUANTUM_TRAVEL_STATE_UNSPECIFIED');

  /// Drive is powered off
  static const QuantumTravelState QUANTUM_TRAVEL_STATE_OFF =
      QuantumTravelState._(1, _omitEnumNames ? '' : 'QUANTUM_TRAVEL_STATE_OFF');

  /// Drive is ready, no travel in progress
  static const QuantumTravelState QUANTUM_TRAVEL_STATE_IDLE =
      QuantumTravelState._(
          2, _omitEnumNames ? '' : 'QUANTUM_TRAVEL_STATE_IDLE');

  /// Spooling and calibrating toward a target
  static const QuantumTravelState QUANTUM_TRAVEL_STATE_ALIGNING =
      QuantumTravelState._(
          3, _omitEnumNames ? '' : 'QUANTUM_TRAVEL_STATE_ALIGNING');

  /// Travel in progress, from ramp-up to arrival
  static const QuantumTravelState QUANTUM_TRAVEL_STATE_TRAVELING =
      QuantumTravelState._(
          4, _omitEnumNames ? '' : 'QUANTUM_TRAVEL_STATE_TRAVELING');

  /// Drive is cooling down after a travel
  static const QuantumTravelState QUANTUM_TRAVEL_STATE_COOLDOWN =
      QuantumTravelState._(
          5, _omitEnumNames ? '' : 'QUANTUM_TRAVEL_STATE_COOLDOWN');

  static const $core.List<QuantumTravelState> values = <QuantumTravelState>[
    QUANTUM_TRAVEL_STATE_UNSPECIFIED,
    QUANTUM_TRAVEL_STATE_OFF,
    QUANTUM_TRAVEL_STATE_IDLE,
    QUANTUM_TRAVEL_STATE_ALIGNING,
    QUANTUM_TRAVEL_STATE_TRAVELING,
    QUANTUM_TRAVEL_STATE_COOLDOWN,
  ];

  static final $core.List<QuantumTravelState?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 5);
  static QuantumTravelState? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const QuantumTravelState._(super.value, super.name);
}

/// Coarse game session state
class GameState extends $pb.ProtobufEnum {
  static const GameState GAME_STATE_UNSPECIFIED =
      GameState._(0, _omitEnumNames ? '' : 'GAME_STATE_UNSPECIFIED');

  /// Main menu, or no game session running
  static const GameState GAME_STATE_FRONT_END =
      GameState._(1, _omitEnumNames ? '' : 'GAME_STATE_FRONT_END');

  /// Loading screen or level load in progress
  static const GameState GAME_STATE_LOADING =
      GameState._(2, _omitEnumNames ? '' : 'GAME_STATE_LOADING');

  /// Level loaded and running
  static const GameState GAME_STATE_IN_GAME =
      GameState._(3, _omitEnumNames ? '' : 'GAME_STATE_IN_GAME');

  static const $core.List<GameState> values = <GameState>[
    GAME_STATE_UNSPECIFIED,
    GAME_STATE_FRONT_END,
    GAME_STATE_LOADING,
    GAME_STATE_IN_GAME,
  ];

  static final $core.List<GameState?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 3);
  static GameState? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const GameState._(super.value, super.name);
}

class VehicleDoorState_DoorOpenState extends $pb.ProtobufEnum {
  static const VehicleDoorState_DoorOpenState DOOR_OPEN_STATE_UNSPECIFIED =
      VehicleDoorState_DoorOpenState._(
          0, _omitEnumNames ? '' : 'DOOR_OPEN_STATE_UNSPECIFIED');
  static const VehicleDoorState_DoorOpenState DOOR_OPEN_STATE_OPENED =
      VehicleDoorState_DoorOpenState._(
          1, _omitEnumNames ? '' : 'DOOR_OPEN_STATE_OPENED');
  static const VehicleDoorState_DoorOpenState DOOR_OPEN_STATE_CLOSED =
      VehicleDoorState_DoorOpenState._(
          2, _omitEnumNames ? '' : 'DOOR_OPEN_STATE_CLOSED');

  static const $core.List<VehicleDoorState_DoorOpenState> values =
      <VehicleDoorState_DoorOpenState>[
    DOOR_OPEN_STATE_UNSPECIFIED,
    DOOR_OPEN_STATE_OPENED,
    DOOR_OPEN_STATE_CLOSED,
  ];

  static final $core.List<VehicleDoorState_DoorOpenState?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static VehicleDoorState_DoorOpenState? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const VehicleDoorState_DoorOpenState._(super.value, super.name);
}

class VehicleDoorState_DoorLockState extends $pb.ProtobufEnum {
  static const VehicleDoorState_DoorLockState DOOR_LOCK_STATE_UNSPECIFIED =
      VehicleDoorState_DoorLockState._(
          0, _omitEnumNames ? '' : 'DOOR_LOCK_STATE_UNSPECIFIED');
  static const VehicleDoorState_DoorLockState DOOR_LOCK_STATE_UNLOCKED =
      VehicleDoorState_DoorLockState._(
          1, _omitEnumNames ? '' : 'DOOR_LOCK_STATE_UNLOCKED');
  static const VehicleDoorState_DoorLockState DOOR_LOCK_STATE_LOCKED =
      VehicleDoorState_DoorLockState._(
          2, _omitEnumNames ? '' : 'DOOR_LOCK_STATE_LOCKED');

  static const $core.List<VehicleDoorState_DoorLockState> values =
      <VehicleDoorState_DoorLockState>[
    DOOR_LOCK_STATE_UNSPECIFIED,
    DOOR_LOCK_STATE_UNLOCKED,
    DOOR_LOCK_STATE_LOCKED,
  ];

  static final $core.List<VehicleDoorState_DoorLockState?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static VehicleDoorState_DoorLockState? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const VehicleDoorState_DoorLockState._(super.value, super.name);
}

class VehicleAnnunciator_AnnunciatorState extends $pb.ProtobufEnum {
  static const VehicleAnnunciator_AnnunciatorState
      ANNUNCIATOR_STATE_UNSPECIFIED = VehicleAnnunciator_AnnunciatorState._(
          0, _omitEnumNames ? '' : 'ANNUNCIATOR_STATE_UNSPECIFIED');

  /// System operating normally
  static const VehicleAnnunciator_AnnunciatorState ANNUNCIATOR_STATE_NOMINAL =
      VehicleAnnunciator_AnnunciatorState._(
          1, _omitEnumNames ? '' : 'ANNUNCIATOR_STATE_NOMINAL');

  /// System powered off
  static const VehicleAnnunciator_AnnunciatorState ANNUNCIATOR_STATE_OFF =
      VehicleAnnunciator_AnnunciatorState._(
          2, _omitEnumNames ? '' : 'ANNUNCIATOR_STATE_OFF');

  /// Minor issue — indicator flashing
  static const VehicleAnnunciator_AnnunciatorState
      ANNUNCIATOR_STATE_MINOR_FLASHING = VehicleAnnunciator_AnnunciatorState._(
          3, _omitEnumNames ? '' : 'ANNUNCIATOR_STATE_MINOR_FLASHING');

  /// Minor issue — indicator steady
  static const VehicleAnnunciator_AnnunciatorState ANNUNCIATOR_STATE_MINOR_ON =
      VehicleAnnunciator_AnnunciatorState._(
          4, _omitEnumNames ? '' : 'ANNUNCIATOR_STATE_MINOR_ON');

  /// Major issue — indicator flashing
  static const VehicleAnnunciator_AnnunciatorState
      ANNUNCIATOR_STATE_MAJOR_FLASHING = VehicleAnnunciator_AnnunciatorState._(
          5, _omitEnumNames ? '' : 'ANNUNCIATOR_STATE_MAJOR_FLASHING');

  /// Major issue — indicator steady
  static const VehicleAnnunciator_AnnunciatorState ANNUNCIATOR_STATE_MAJOR_ON =
      VehicleAnnunciator_AnnunciatorState._(
          6, _omitEnumNames ? '' : 'ANNUNCIATOR_STATE_MAJOR_ON');

  static const $core.List<VehicleAnnunciator_AnnunciatorState> values =
      <VehicleAnnunciator_AnnunciatorState>[
    ANNUNCIATOR_STATE_UNSPECIFIED,
    ANNUNCIATOR_STATE_NOMINAL,
    ANNUNCIATOR_STATE_OFF,
    ANNUNCIATOR_STATE_MINOR_FLASHING,
    ANNUNCIATOR_STATE_MINOR_ON,
    ANNUNCIATOR_STATE_MAJOR_FLASHING,
    ANNUNCIATOR_STATE_MAJOR_ON,
  ];

  static final $core.List<VehicleAnnunciator_AnnunciatorState?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static VehicleAnnunciator_AnnunciatorState? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const VehicleAnnunciator_AnnunciatorState._(super.value, super.name);
}

class Countermeasures_CountermeasureType extends $pb.ProtobufEnum {
  static const Countermeasures_CountermeasureType
      COUNTERMEASURE_TYPE_UNSPECIFIED = Countermeasures_CountermeasureType._(
          0, _omitEnumNames ? '' : 'COUNTERMEASURE_TYPE_UNSPECIFIED');

  /// Flare decoys — distract infrared-guided missiles
  static const Countermeasures_CountermeasureType COUNTERMEASURE_TYPE_DECOY =
      Countermeasures_CountermeasureType._(
          1, _omitEnumNames ? '' : 'COUNTERMEASURE_TYPE_DECOY');

  /// Chaff noise — disrupts radar-guided missiles
  static const Countermeasures_CountermeasureType COUNTERMEASURE_TYPE_NOISE =
      Countermeasures_CountermeasureType._(
          2, _omitEnumNames ? '' : 'COUNTERMEASURE_TYPE_NOISE');

  static const $core.List<Countermeasures_CountermeasureType> values =
      <Countermeasures_CountermeasureType>[
    COUNTERMEASURE_TYPE_UNSPECIFIED,
    COUNTERMEASURE_TYPE_DECOY,
    COUNTERMEASURE_TYPE_NOISE,
  ];

  static final $core.List<Countermeasures_CountermeasureType?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 2);
  static Countermeasures_CountermeasureType? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const Countermeasures_CountermeasureType._(super.value, super.name);
}

class GameEvent_GameEventType extends $pb.ProtobufEnum {
  static const GameEvent_GameEventType GAME_EVENT_TYPE_UNSPECIFIED =
      GameEvent_GameEventType._(
          0, _omitEnumNames ? '' : 'GAME_EVENT_TYPE_UNSPECIFIED');

  /// Player character spawned into the world
  static const GameEvent_GameEventType GAME_EVENT_TYPE_ACTOR_SPAWN =
      GameEvent_GameEventType._(
          1, _omitEnumNames ? '' : 'GAME_EVENT_TYPE_ACTOR_SPAWN');

  /// Player character died
  static const GameEvent_GameEventType GAME_EVENT_TYPE_ACTOR_DEAD =
      GameEvent_GameEventType._(
          2, _omitEnumNames ? '' : 'GAME_EVENT_TYPE_ACTOR_DEAD');

  /// Player entered a seat (vehicle, turret, or other)
  static const GameEvent_GameEventType GAME_EVENT_TYPE_ACTOR_ENTER_SEAT =
      GameEvent_GameEventType._(
          3, _omitEnumNames ? '' : 'GAME_EVENT_TYPE_ACTOR_ENTER_SEAT');

  /// Player left a seat
  static const GameEvent_GameEventType GAME_EVENT_TYPE_ACTOR_LEAVE_SEAT =
      GameEvent_GameEventType._(
          4, _omitEnumNames ? '' : 'GAME_EVENT_TYPE_ACTOR_LEAVE_SEAT');

  /// Player respawned after death
  static const GameEvent_GameEventType GAME_EVENT_TYPE_ACTOR_RESPAWN =
      GameEvent_GameEventType._(
          5, _omitEnumNames ? '' : 'GAME_EVENT_TYPE_ACTOR_RESPAWN');

  /// Player was incapacitated (downed but not yet dead)
  static const GameEvent_GameEventType GAME_EVENT_TYPE_ACTOR_DOWNED =
      GameEvent_GameEventType._(
          6, _omitEnumNames ? '' : 'GAME_EVENT_TYPE_ACTOR_DOWNED');

  static const $core.List<GameEvent_GameEventType> values =
      <GameEvent_GameEventType>[
    GAME_EVENT_TYPE_UNSPECIFIED,
    GAME_EVENT_TYPE_ACTOR_SPAWN,
    GAME_EVENT_TYPE_ACTOR_DEAD,
    GAME_EVENT_TYPE_ACTOR_ENTER_SEAT,
    GAME_EVENT_TYPE_ACTOR_LEAVE_SEAT,
    GAME_EVENT_TYPE_ACTOR_RESPAWN,
    GAME_EVENT_TYPE_ACTOR_DOWNED,
  ];

  static final $core.List<GameEvent_GameEventType?> _byValue =
      $pb.ProtobufEnum.$_initByValueList(values, 6);
  static GameEvent_GameEventType? valueOf($core.int value) =>
      value < 0 || value >= _byValue.length ? null : _byValue[value];

  const GameEvent_GameEventType._(super.value, super.name);
}

const $core.bool _omitEnumNames =
    $core.bool.fromEnvironment('protobuf.omit_enum_names');
