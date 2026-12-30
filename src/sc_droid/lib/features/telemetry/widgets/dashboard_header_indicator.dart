import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../telemetry_formatters.dart';
import 'dashboard_control_metadata.dart';

class DashboardHeaderIndicator extends StatelessWidget {
  const DashboardHeaderIndicator({
    super.key,
    required this.controlId,
    required this.frame,
  });

  final String controlId;
  final TelemetryStreamResponse frame;

  @override
  Widget build(BuildContext context) {
    final game = frame.hasGame() ? frame.game : null;
    final debug = game?.hasDebug() == true ? game!.debug : null;
    final server = debug?.hasServer() == true ? debug!.server : null;
    final network = debug?.hasNetwork() == true ? debug!.network : null;
    final state = frame.hasActor() && frame.actor.hasState()
        ? frame.actor.state
        : null;
    final label = switch (controlId) {
      'game-state' => 'STATE',
      'game-mode' => 'MODE',
      'debug-fps' => 'FPS',
      'debug-server-fps' => 'SERVER FPS',
      'debug-ping' => 'PING',
      'debug-frame-time' => 'FRAME TIME',
      'actor-player-name' => 'PLAYER',
      'actor-uec' => 'UEC',
      _ => throw ArgumentError.value(
        controlId,
        'controlId',
        'Not a header indicator',
      ),
    };
    final value = switch (controlId) {
      'game-state' =>
        game?.hasState() == true ? telemetryEnumName(game!.state) : '--',
      'game-mode' =>
        game == null || game.gameMode.isEmpty ? '--' : game.gameMode,
      'debug-fps' =>
        debug?.hasFps() == true ? debug!.fps.toStringAsFixed(1) : '--',
      'debug-server-fps' =>
        server?.hasFps() == true ? server!.fps.toStringAsFixed(1) : '--',
      'debug-ping' =>
        network?.hasPingMs() == true
            ? '${network!.pingMs.toStringAsFixed(1)} ms'
            : '--',
      'debug-frame-time' =>
        debug?.hasFrameTimeMs() == true
            ? '${debug!.frameTimeMs.toStringAsFixed(1)} ms'
            : '--',
      'actor-player-name' =>
        state == null || state.playerName.isEmpty ? '--' : state.playerName,
      'actor-uec' =>
        state?.hasUecBalance() == true
            ? formatCredits(state!.uecBalance.toString())
            : '--',
      _ => throw ArgumentError.value(
        controlId,
        'controlId',
        'Not a header indicator',
      ),
    };
    final palette = CockpitPalette.of(context);
    return Tooltip(
      message: '${metadataFor(controlId).name}: $value',
      child: Semantics(
        label: '$label: $value',
        child: Container(
          decoration: BoxDecoration(
            color: palette.tile,
            border: Border.all(color: palette.border),
            borderRadius: BorderRadius.circular(palette.radius),
          ),
          padding: const EdgeInsets.fromLTRB(4, 2, 18, 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 8, color: palette.muted),
              ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: palette.telemetryColor(Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
