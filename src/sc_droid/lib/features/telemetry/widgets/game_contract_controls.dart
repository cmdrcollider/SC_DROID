import 'package:material_ui/material_ui.dart';

import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../telemetry_formatters.dart';
import 'dashboard_info_card.dart';
import 'dashboard_control_metadata.dart';
import 'telemetry_shared_widgets.dart';

class GameContractControlCard extends StatelessWidget {
  const GameContractControlCard({
    super.key,
    required this.controlId,
    required this.frame,
  });

  final String controlId;
  final TelemetryStreamResponse frame;

  @override
  Widget build(BuildContext context) {
    final metadata = metadataFor(controlId);
    final title = metadata.name;
    final icon = metadata.icon;

    if (controlId.startsWith('contract-') &&
        frame.hasActor() &&
        frame.actor.hasState() &&
        frame.actor.state.hasTrackedContract()) {
      final contract = frame.actor.state.trackedContract;
      if (controlId == 'contract-revision') {
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: contract.revision.toString(),
        );
      }
      if (contract.hasDetails()) {
        switch (controlId) {
          case 'contract-title':
            return DashboardInfoCard(
              title: title,
              icon: icon,
              value: contract.details.title,
            );
          case 'contract-giver':
            return DashboardInfoCard(
              title: title,
              icon: icon,
              value: contract.details.giverName,
            );
          case 'contract-completed':
            return DashboardInfoCard(
              title: title,
              icon: icon,
              value: contract.details.objectivesCompleted.toString(),
            );
          case 'contract-total':
            return DashboardInfoCard(
              title: title,
              icon: icon,
              value: contract.details.objectivesTotal.toString(),
            );
          case 'contract-objective':
            return DashboardInfoCard(
              title: title,
              icon: icon,
              value: contract.details.hasCurrentObjective()
                  ? contract.details.currentObjective.text
                  : 'Unavailable',
            );
        }
      }
    }

    if (frame.hasGame()) {
      switch (controlId) {
        case 'game-state':
        case 'game':
          return DashboardInfoCard(
            title: title,
            icon: icon,
            value: telemetryEnumName(frame.game.state),
          );
        case 'game-menu':
          return DashboardStatusCard(
            title: title,
            icon: icon,
            value: frame.game.menuOpen ? 'Open' : 'Closed',
            tone: frame.game.menuOpen
                ? DashboardStatusTone.warning
                : DashboardStatusTone.positive,
          );
        case 'game-mode':
          return DashboardInfoCard(
            title: title,
            icon: icon,
            value: frame.game.gameMode.isEmpty
                ? 'Unavailable'
                : frame.game.gameMode,
          );
        case 'debug-fps':
          if (frame.game.hasDebug()) {
            return TelemetryGaugeCard(
              title: title,
              value: frame.game.debug.fps,
              unit: 'fps',
              progress: frame.game.debug.fps / 144,
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'debug-server-fps':
          if (frame.game.hasDebug() &&
              frame.game.debug.hasServer() &&
              frame.game.debug.server.hasFps()) {
            return DashboardInfoCard(
              title: title,
              icon: icon,
              value: '${frame.game.debug.server.fps.toStringAsFixed(1)} fps',
            );
          }
          break;
        case 'debug-frame-time':
          if (frame.game.hasDebug()) {
            return TelemetryGaugeCard(
              title: title,
              value: frame.game.debug.frameTimeMs,
              unit: 'ms',
              progress: frame.game.debug.frameTimeMs / 20,
              icon: icon,
              compact: true,
            );
          }
          break;
        case 'debug-vram':
          if (frame.game.hasDebug() && frame.game.debug.hasVram()) {
            return DashboardInfoCard(
              title: title,
              icon: icon,
              value:
                  '${frame.game.debug.vram.usedMb} / ${frame.game.debug.vram.budgetMb} MiB',
            );
          }
          break;
        case 'debug-ping':
          if (frame.game.hasDebug() && frame.game.debug.hasNetwork()) {
            return DashboardInfoCard(
              title: title,
              icon: icon,
              value: '${frame.game.debug.network.pingMs.toStringAsFixed(1)} ms',
            );
          }
          break;
      }
    }

    if (controlId == 'weapon-preset-index' && frame.hasWeapons()) {
      return DashboardInfoCard(
        title: title,
        icon: icon,
        value: frame.weapons.presetIndex.toString(),
      );
    }
    if (controlId == 'weapon-preset-name' && frame.hasWeapons()) {
      return DashboardInfoCard(
        title: title,
        icon: icon,
        value: frame.weapons.presetName.isEmpty
            ? 'Unavailable'
            : frame.weapons.presetName,
      );
    }
    if (controlId.startsWith('weapon-') && frame.hasWeapons()) {
      final settings = frame.weapons.settings;
      final value = switch (controlId) {
        'weapon-fallback-convergence' => settings.fallbackConvergenceDistance,
        'weapon-magnified-ui' => settings.magnifiedUi,
        'weapon-precision-lines' => settings.precisionLines,
        'weapon-staggered' => settings.staggeredFire,
        'weapon-lag-pips' => settings.useLagPips,
        'weapon-single-pips' => settings.useSinglePips,
        'weapon-fading-pips' => settings.useFadingPips,
        'weapon-gimbals' => settings.gimbalsLocked,
        _ => false,
      };
      if (controlId != 'weapon-preset-index' &&
          controlId != 'weapon-preset-name' &&
          controlId != 'weapon-status') {
        return DashboardInfoCard(
          title: title,
          icon: icon,
          value: value ? 'Enabled' : 'Disabled',
        );
      }
    }
    if (controlId == 'weapon-status' && frame.hasWeapons()) {
      return DashboardInfoCard(
        title: title,
        icon: icon,
        value: '${frame.weapons.weapons.length} weapons',
      );
    }
    if (controlId == 'countermeasures-status' && frame.hasWeapons()) {
      return DashboardInfoCard(
        title: title,
        icon: icon,
        value: '${frame.weapons.countermeasures.length} pods',
      );
    }
    if (controlId == 'events' && frame.hasEvents()) {
      return DashboardInfoCard(
        title: title,
        icon: icon,
        value: '${frame.events.events.length} events',
      );
    }
    if (controlId == 'turret-light' && frame.hasTurret()) {
      return DashboardStatusCard(
        title: title,
        icon: icon,
        value: frame.turret.lightAmplification ? 'Enabled' : 'Disabled',
        tone: frame.turret.lightAmplification
            ? DashboardStatusTone.positive
            : DashboardStatusTone.inactive,
      );
    }
    if (controlId.startsWith('gunfire') || controlId == 'stick-shaker') {
      if (frame.hasForceFeedback()) {
        final feedback = frame.forceFeedback;
        final value = controlId == 'stick-shaker'
            ? feedback.stickShaker
            : feedback.gunfire;
        return TelemetryGaugeCard(
          title: title,
          value: value,
          unit: '',
          progress: value,
          icon: icon,
          compact: true,
        );
      }
    }
    if ((controlId == 'feedback-angular' || controlId == 'feedback-linear') &&
        frame.hasForceFeedback()) {
      final feedback = frame.forceFeedback;
      final axes = controlId == 'feedback-angular'
          ? feedback.angular
          : feedback.linear;
      final value =
          'X ${axes.x.resistance.toStringAsFixed(2)} / ${axes.x.damping.toStringAsFixed(2)}, '
          'Y ${axes.y.resistance.toStringAsFixed(2)} / ${axes.y.damping.toStringAsFixed(2)}, '
          'Z ${axes.z.resistance.toStringAsFixed(2)} / ${axes.z.damping.toStringAsFixed(2)}';
      return DashboardInfoCard(title: title, icon: icon, value: value);
    }

    return TelemetryGaugeCard(
      title: title,
      value: 0,
      unit: '',
      progress: 0,
      icon: icon,
      enabled: false,
      compact: true,
    );
  }
}
