import 'package:material_ui/material_ui.dart';

import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../../../core/network/telemetry_client.dart';
import 'actor_controls.dart';
import 'dashboard_control_catalog.dart';
import 'dashboard_trigger_actions_panel.dart';
import 'game_contract_controls.dart';
import 'vehicle_controls.dart';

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
  });

  final String controlId;
  final TelemetryStreamResponse frame;
  final List<TriggerableAction> actions;
  final bool loadingActions;
  final String? actionError;
  final Future<void> Function() onRefreshActions;
  final TelemetryClientService telemetryClient;

  @override
  Widget build(BuildContext context) {
    if (controlId == 'actions') {
      return SizedBox(
        height: 220,
        child: TriggerActionsControlPanel(
          actions: actions,
          loading: loadingActions,
          error: actionError,
          onRefresh: onRefreshActions,
          onTrigger: (action, holdMs) => telemetryClient.triggerGameAction(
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
