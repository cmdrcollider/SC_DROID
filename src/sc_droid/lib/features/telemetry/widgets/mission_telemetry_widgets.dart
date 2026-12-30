import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../generated/sc/game/telemetry/v1/types.pb.dart';

/// Suggested Designer IDs. Existing contract IDs are reused where available.
abstract final class MissionTelemetryIds {
  static const title = 'contract-title';
  static const objective = 'contract-objective';
  static const giver = 'contract-giver';
  static const deadline = 'contract-deadline';
  static const progress = 'contract-progress';
  static const all = [title, objective, giver, deadline, progress];
}

/// Reads the current frame only. Use frames normalized by TelemetryClientService
/// when consuming the server's revision-based contract detail updates.
class MissionTelemetryData {
  MissionTelemetryData(ActorFrame? actor)
    : details =
          actor?.hasState() == true &&
              actor!.state.hasTrackedContract() &&
              actor.state.trackedContract.hasDetails()
          ? actor.state.trackedContract.details
          : null;

  final ContractDetails? details;

  String get title =>
      details?.title.isNotEmpty == true ? details!.title : 'NO ACTIVE CONTRACT';
  String get objective => details?.hasCurrentObjective() == true
      ? details!.currentObjective.text
      : 'NO ACTIVE OBJECTIVE';
  String get giver =>
      details?.giverName.isNotEmpty == true ? details!.giverName : '--';
  String get progress => details == null
      ? '-- / --'
      : '${details!.objectivesCompleted} / ${details!.objectivesTotal}';

  String get deadline {
    if (details?.hasEndsAtUnixMs() != true) return '--';
    final ms = details!.endsAtUnixMs.toInt();
    if (ms.abs() > 8640000000000000) return 'INVALID DEADLINE';
    final date = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toLocal();
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

/// One independently placeable mission reading.
///
/// Pass the latest normalized actor on each rebuild. The default presentation is
/// self-contained; [embedded] preserves the existing MissionPanel text styles.
class MissionTelemetryReading extends StatelessWidget {
  const MissionTelemetryReading({
    super.key,
    required this.controlId,
    required this.actor,
    this.embedded = false,
  });

  final String controlId;
  final ActorFrame? actor;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final data = MissionTelemetryData(actor);
    final palette = CockpitPalette.of(context);
    final (label, value) = switch (controlId) {
      MissionTelemetryIds.title => ('CONTRACT', data.title),
      MissionTelemetryIds.objective => ('OBJECTIVE', data.objective),
      MissionTelemetryIds.giver => ('GIVER', data.giver),
      MissionTelemetryIds.deadline => ('DEADLINE', data.deadline),
      MissionTelemetryIds.progress => ('PROGRESS', data.progress),
      _ => throw ArgumentError.value(
        controlId,
        'controlId',
        'Unknown mission reading',
      ),
    };

    if (embedded) {
      return switch (controlId) {
        MissionTelemetryIds.objective => Text(
          value,
          style: TextStyle(
            color: palette.telemetryColor(Colors.white),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        MissionTelemetryIds.giver => Text(
          '$label  $value',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: palette.mutedColor(const Color(0xFFA6BAC3)),
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
        MissionTelemetryIds.deadline => Text(
          '$label  $value',
          style: TextStyle(
            color: palette.muted,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
        MissionTelemetryIds.progress => Text(
          data.details == null ? '0 / 0' : value,
          style: TextStyle(
            color: palette.accent,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        _ => Text(value),
      };
    }

    final objective = controlId == MissionTelemetryIds.objective;
    return Container(
      padding: EdgeInsets.all(objective ? 6 : 4),
      decoration: BoxDecoration(
        color: palette.tile,
        borderRadius: BorderRadius.circular(palette.radius),
        border: Border.all(color: palette.border),
      ),
      child: objective
          ? SingleChildScrollView(
              child: Text(
                value.isEmpty ? 'NO ACTIVE OBJECTIVE' : value,
                style: TextStyle(
                  color: palette.telemetryColor(Colors.white),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.telemetryColor(Colors.white),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
