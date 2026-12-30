import 'package:material_ui/material_ui.dart';

import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../../../generated/sc/game/telemetry/v1/types.pb.dart';
import '../../../core/network/telemetry_client.dart';
import '../dashboard_widget_sizing.dart';
import '../dashboard_emotes.dart';
import '../dashboard_weapon_settings.dart';
import 'actor_controls.dart';
import 'auto_dashboard_panels.dart';
import 'compact_dashboard.dart'
    show CompactSubsystemControl, CompactSystemControl;
import 'compact_power_controls.dart';
import 'dashboard_control_catalog.dart';
import 'dashboard_trigger_actions_panel.dart';
import 'dashboard_emote_control.dart';
import 'game_contract_controls.dart';
import 'flight_instrument_tile.dart';
import 'mission_telemetry_widgets.dart';
import 'telemetry_vitals_widgets.dart';
import 'vehicle_controls.dart';
import 'systems_dashboard_panel.dart';

class DashboardControlCard extends StatelessWidget {
  const DashboardControlCard({
    super.key,
    required this.controlId,
    required this.frame,
    required this.actions,
    required this.loadingActions,
    required this.actionError,
    required this.onRefreshActions,
    required this.telemetryClient,
    this.onTriggerFlightCommand,
    this.flightCommandBusy = false,
    this.weaponSettingsController,
    this.powerState,
  });

  final String controlId;
  final TelemetryStreamResponse frame;
  final List<TriggerableAction> actions;
  final bool loadingActions;
  final String? actionError;
  final Future<void> Function() onRefreshActions;
  final TelemetryClientService telemetryClient;
  final AutoActionCallback? onTriggerFlightCommand;
  final bool flightCommandBusy;
  final WeaponSettingsController? weaponSettingsController;
  final CompactPowerState? powerState;

  @override
  Widget build(BuildContext context) {
    final emoteName = dashboardEmoteActionName(controlId);
    if (emoteName != null || controlId == dashboardEmoteCollectionId) {
      return DashboardEmoteControl(
        actionName: emoteName,
        actions: actions,
        loading: loadingActions,
        busy: flightCommandBusy,
        error: actionError,
        onRefresh: onRefreshActions,
        onTrigger: onTriggerFlightCommand,
      );
    }
    if (dashboardWeaponSettings.containsKey(controlId) &&
        weaponSettingsController != null) {
      final pilot =
          frame.hasActor() &&
          frame.actor.hasState() &&
          frame.actor.state.locomotion ==
              ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED &&
          frame.actor.state.crewRole == ActorCrewRole.ACTOR_CREW_ROLE_PILOT;
      return WeaponSettingControl(
        controlId: controlId,
        controller: weaponSettingsController!,
        actions: actions,
        loading: loadingActions || flightCommandBusy,
        error: actionError,
        onTrigger: pilot ? onTriggerFlightCommand : null,
      );
    }
    if (controlId == 'countermeasure-decoy' ||
        controlId == 'countermeasure-noise' ||
        controlId == 'weapon-settings-status') {
      return AutoWeaponSummaryControl(
        controlId: controlId,
        weapons: frame.hasWeapons() ? frame.weapons : null,
      );
    }
    if (FlightInstrumentTile.controlIds.contains(controlId)) {
      return FlightInstrumentTile(controlId: controlId, frame: frame);
    }
    if (controlId.startsWith('annunciator-')) {
      return SizedBox(
        height: dashboardCompactSubsystemHeight,
        child: CompactSubsystemControl(
          controlId: controlId,
          vehicle: frame.hasVehicle() && frame.vehicle.hasState()
              ? frame.vehicle.state
              : null,
        ),
      );
    }
    if (dashboardPowerControlIds.contains(controlId)) {
      return SizedBox(
        height: dashboardCompactPowerHeight,
        child: powerState == null
            ? VehicleControlCard(
                controlId: controlId,
                frame: frame,
                compactPower: true,
              )
            : CompactPowerButton(controlId: controlId, power: powerState!),
      );
    }
    if (MissionTelemetryIds.all.contains(controlId)) {
      return MissionTelemetryReading(
        controlId: controlId,
        actor: frame.hasActor() ? frame.actor : null,
      );
    }
    if (systemsDashboardControls.containsKey(controlId)) {
      return CompactSystemControl(
        controlId: controlId,
        vehicle: frame.hasVehicle() && frame.vehicle.hasState()
            ? frame.vehicle.state
            : null,
      );
    }
    final commandIndex = dashboardFlightCommands.keys.toList().indexOf(
      controlId,
    );
    if (commandIndex >= 0) {
      return AutoFlightCommandsPanel(
        vehicle: frame.hasVehicle() && frame.vehicle.hasState()
            ? frame.vehicle.state
            : null,
        actions: actions,
        loading: loadingActions || flightCommandBusy,
        error: actionError,
        onRefresh: onRefreshActions,
        onTrigger: onTriggerFlightCommand,
        commandIndex: commandIndex,
      );
    }
    if (CompactVitalTile.controlIds.contains(controlId)) {
      final actor = frame.hasActor() ? frame.actor : null;
      return SizedBox(
        height: dashboardVitalTileHeight,
        child: CompactVitalTile(
          controlId: controlId,
          vitals: actor?.hasVitals() == true ? actor!.vitals : null,
          environment: actor?.hasEnvironment() == true
              ? actor!.environment
              : null,
        ),
      );
    }

    if (controlId == 'actions') {
      return SizedBox(
        height: 220,
        child: TriggerActionsControlPanel(
          actions: actions,
          loading: loadingActions,
          error: actionError,
          onRefresh: onRefreshActions,
          onTrigger: onTriggerFlightCommand == null
              ? null
              : (action, holdMs) => telemetryClient.triggerGameAction(
                  action.actionName,
                  holdMs: holdMs,
                ),
        ),
      );
    }

    final spec = findDashboardControlSpec(controlId);
    final group = spec?.group;
    if (group != null &&
        (group == 'ActorVitals' ||
            group == 'ActorEnvironment' ||
            group == 'ActorState' ||
            group == 'ActorLocation')) {
      return ActorControlCard(controlId: controlId, frame: frame);
    }
    if (group != null && group.startsWith('Vehicle')) {
      return VehicleControlCard(controlId: controlId, frame: frame);
    }
    if (group != null &&
        (group == 'ActorContract' ||
            group == 'WeaponsFrame' ||
            group == 'WeaponsSettings' ||
            group == 'WeaponState' ||
            group == 'Countermeasures' ||
            group == 'EventsFrame' ||
            group == 'ForceFeedbackFrame' ||
            group == 'TurretFrame' ||
            group == 'GameFrame' ||
            group == 'GameDebugInfo')) {
      return GameContractControlCard(controlId: controlId, frame: frame);
    }
    return const SizedBox.shrink();
  }
}
