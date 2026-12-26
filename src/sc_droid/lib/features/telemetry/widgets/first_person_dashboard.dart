import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../../../generated/sc/game/telemetry/v1/types.pb.dart';
import 'dashboard_mode_switch.dart';
import 'auto_dashboard_panels.dart';
import '../telemetry_formatters.dart';
import 'telemetry_vitals_widgets.dart';

typedef FirstPersonDesignerCallback = VoidCallback;
typedef FirstPersonFlightCallback = VoidCallback;
typedef FirstPersonActionCallback = Future<TriggerGameActionResponse> Function(
  TriggerableAction action,
  int holdMs,
);

class FirstPersonTelemetryDashboard extends StatelessWidget {
  const FirstPersonTelemetryDashboard({
    super.key,
    required this.frame,
    required this.onOpenDesigner,
    required this.onOpenFlight,
    required this.actions,
    required this.loadingActions,
    required this.actionError,
    required this.onRefreshActions,
    required this.onTriggerAction,
    this.onModeChanged,
    this.selectedMode = DashboardMode.person,
    this.autoStatus,
  });

  final TelemetryStreamResponse frame;
  final FirstPersonDesignerCallback onOpenDesigner;
  final FirstPersonFlightCallback onOpenFlight;
  final List<TriggerableAction> actions;
  final bool loadingActions;
  final String? actionError;
  final Future<void> Function() onRefreshActions;
  final FirstPersonActionCallback onTriggerAction;
  final ValueChanged<DashboardMode>? onModeChanged;
  final DashboardMode selectedMode;
  final String? autoStatus;

  @override
  Widget build(BuildContext context) {
    final actor = frame.hasActor() ? frame.actor : null;
    return Container(
      color: CockpitPalette.of(context).background,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (selectedMode == DashboardMode.auto)
            AutoStatusStrip(
              frame: frame,
              onOpenDesigner: onOpenDesigner,
              onModeChanged: (mode) {
                if (onModeChanged != null) {
                  onModeChanged!(mode);
                } else if (mode == DashboardMode.flight) {
                  onOpenFlight();
                }
              },
            )
          else
            _FirstPersonHeader(
              frame: frame,
              actor: actor,
              onOpenDesigner: onOpenDesigner,
              onOpenFlight: onOpenFlight,
              onModeChanged: onModeChanged,
              selectedMode: selectedMode,
            ),
          if (autoStatus != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                autoStatus!,
                style: const TextStyle(color: Color(0xFFF2A65A), fontSize: 11),
              ),
            ),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                if (!wide) {
                  return ListView(
                    children: [
                      if (selectedMode == DashboardMode.auto) ...[
                        SizedBox(
                          height: 100,
                          child: AutoIdentityPanel(actor: actor),
                        ),
                        const SizedBox(height: 10),
                      ],
                      SizedBox(
                        height: selectedMode == DashboardMode.auto
                            ? (constraints.maxHeight * 0.4).clamp(120.0, 310.0)
                            : 520,
                        child: _CharacterVitalsPanel(
                          actor: actor,
                          compact: selectedMode == DashboardMode.auto,
                        ),
                      ),
                      if (selectedMode == DashboardMode.auto) ...[
                        const SizedBox(height: 10),
                        AutoLocationPanel(actor: actor),
                      ],
                      if (selectedMode != DashboardMode.auto) ...[
                        const SizedBox(height: 10),
                        _PersonPanel(
                          title: 'ENVIRONMENT',
                          icon: Icons.wb_sunny,
                          shrinkWrap: true,
                          child: TelemetryEnvironmentPanel(
                            environment: actor?.environment,
                            gravity: actor?.vitals.hasGravity() == true
                                ? actor!.vitals.gravity
                                : null,
                            pressure: actor?.vitals.hasPressure() == true
                                ? actor!.vitals.pressure
                                : null,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      if (selectedMode != DashboardMode.auto) ...[
                        SizedBox(
                          height: 280,
                          child: _LocationLawPanel(actor: actor),
                        ),
                        const SizedBox(height: 10),
                      ],
                      SizedBox(
                        height: selectedMode == DashboardMode.auto
                            ? (constraints.maxHeight * 0.3).clamp(100.0, 224.0)
                            : 280,
                        child: MissionPanel(actor: actor),
                      ),
                    ],
                  );
                }
                return SingleChildScrollView(
                  child: SizedBox(
                    height: constraints.maxHeight < 300
                        ? 300
                        : constraints.maxHeight,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            children: [
                              if (selectedMode == DashboardMode.auto) ...[
                                SizedBox(
                                  height: 100,
                                  child: AutoIdentityPanel(actor: actor),
                                ),
                                const SizedBox(height: 10),
                              ],
                              Expanded(
                                child: _CharacterVitalsPanel(
                                  actor: actor,
                                  compact: selectedMode == DashboardMode.auto,
                                ),
                              ),
                              if (selectedMode == DashboardMode.auto) ...[
                                const SizedBox(height: 10),
                                AutoLocationPanel(actor: actor),
                              ],
                              if (selectedMode != DashboardMode.auto) ...[
                                const SizedBox(height: 10),
                                _PersonPanel(
                                  title: 'ENVIRONMENT',
                                  icon: Icons.wb_sunny,
                                  shrinkWrap: true,
                                  child: TelemetryEnvironmentPanel(
                                    environment: actor?.environment,
                                    gravity: actor?.vitals.hasGravity() == true
                                        ? actor!.vitals.gravity
                                        : null,
                                    pressure:
                                        actor?.vitals.hasPressure() == true
                                        ? actor!.vitals.pressure
                                        : null,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 5,
                          child: Column(
                            children: [
                              if (selectedMode != DashboardMode.auto) ...[
                                Expanded(
                                  child: _LocationLawPanel(actor: actor),
                                ),
                                const SizedBox(height: 10),
                              ],
                              Expanded(child: MissionPanel(actor: actor)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          _PersonActionDock(
            actions: actions,
            loading: loadingActions,
            error: actionError,
            onRefresh: onRefreshActions,
            onTrigger: onTriggerAction,
          ),
        ],
      ),
    );
  }
}

class _FirstPersonHeader extends StatelessWidget {
  const _FirstPersonHeader({
    required this.frame,
    required this.actor,
    required this.onOpenDesigner,
    required this.onOpenFlight,
    required this.onModeChanged,
    required this.selectedMode,
  });

  final TelemetryStreamResponse frame;
  final ActorFrame? actor;
  final VoidCallback onOpenDesigner;
  final VoidCallback onOpenFlight;
  final ValueChanged<DashboardMode>? onModeChanged;
  final DashboardMode selectedMode;

  @override
  Widget build(BuildContext context) {
    final state = actor?.state;
    final name = state?.playerName.isNotEmpty == true
        ? state!.playerName
        : 'UNKNOWN OPERATIVE';
    final uec = state?.hasUecBalance() == true
        ? formatCredits(state!.uecBalance.toString())
        : '--';

    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: CockpitPalette.of(context).header,
        borderRadius: BorderRadius.circular(CockpitPalette.of(context).radius),
        border: Border.all(color: CockpitPalette.of(context).border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            Icon(Icons.person, color: CockpitPalette.of(context).accent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'FIRST PERSON',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: CockpitPalette.of(context).muted,
                      fontSize: 8,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: CockpitPalette.of(context)
                          .telemetryColor(Colors.white),
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _HeaderMetric(label: 'UEC', value: uec),
            ),
            const SizedBox(width: 12),
            DashboardModeSwitch(
              selected: selectedMode,
              compact: constraints.maxWidth < 560,
              onChanged: (mode) {
                if (onModeChanged != null) {
                  onModeChanged!(mode);
                } else if (mode == DashboardMode.flight) {
                  onOpenFlight();
                }
              },
            ),
            const SizedBox(width: 6),
            Tooltip(
              message: 'Open dashboard designer',
              child: IconButton(
                onPressed: onOpenDesigner,
                icon: Icon(
                  Icons.dashboard_customize,
                  color: CockpitPalette.of(context).accent,
                  size: 19,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderMetric extends StatelessWidget {
  const _HeaderMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: TextStyle(
            color: CockpitPalette.of(context).muted,
            fontSize: 8,
            letterSpacing: 1,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: CockpitPalette.of(context).telemetryColor(Colors.white),
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _PersonPanel extends StatelessWidget {
  const _PersonPanel({
    required this.title,
    required this.icon,
    required this.child,
    this.shrinkWrap = false,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CockpitPalette.of(context).panel,
        borderRadius: BorderRadius.circular(CockpitPalette.of(context).radius),
        border: Border.all(color: CockpitPalette.of(context).border),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: CockpitPalette.of(context).accent),
              const SizedBox(width: 7),
              Text(
                title,
                style: TextStyle(
                  color: CockpitPalette.of(context).muted,
                  fontSize: 10,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (shrinkWrap) child else Expanded(child: child),
        ],
      ),
    );
  }
}

class _CharacterVitalsPanel extends StatelessWidget {
  const _CharacterVitalsPanel({required this.actor, required this.compact});

  final ActorFrame? actor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return _PersonPanel(
        title: 'BIO / ENV',
        icon: Icons.favorite,
        child: CompactVitalsGrid(
          vitals: actor?.hasVitals() == true ? actor!.vitals : null,
          environment: actor?.hasEnvironment() == true
              ? actor!.environment
              : null,
        ),
      );
    }
    final vitals = actor?.vitals;

    return _PersonPanel(
      title: 'BIO / VITALS',
      icon: Icons.favorite,
      child: SingleChildScrollView(
        child: Column(
          children: [
            TelemetryVitalGauge(
              label: 'HEALTH',
              icon: Icons.favorite,
              value: vitals?.hasHealth() == true
                  ? vitals!.health.current
                  : null,
              max: vitals?.hasHealth() == true ? vitals!.health.max : null,
              color: const Color(0xFFEF5A67),
            ),
            TelemetryVitalGauge(
              label: 'OXYGEN',
              icon: Icons.air,
              value: vitals?.hasOxygen() == true
                  ? vitals!.oxygen.current
                  : null,
              max: vitals?.hasOxygen() == true ? vitals!.oxygen.max : null,
              color: const Color(0xFF55C8F2),
            ),
            TelemetryVitalGauge(
              label: 'HUNGER',
              icon: Icons.restaurant,
              value: vitals?.hasHunger() == true
                  ? vitals!.hunger.current
                  : null,
              max: vitals?.hasHunger() == true ? vitals!.hunger.max : null,
              color: const Color(0xFFF2A65A),
            ),
            TelemetryVitalGauge(
              label: 'THIRST',
              icon: Icons.water_drop,
              value: vitals?.hasThirst() == true
                  ? vitals!.thirst.current
                  : null,
              max: vitals?.hasThirst() == true ? vitals!.thirst.max : null,
              color: const Color(0xFF66A7FF),
            ),
            TelemetryIntoxicationBar(level: vitals?.intoxicationLevel ?? 0),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TelemetryMetricTile(
                    icon: Icons.monitor_heart,
                    label: 'HEART RATE',
                    value: vitals?.hasHeartRate() == true
                        ? '${vitals!.heartRate.toStringAsFixed(0)} bpm'
                        : '--',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TelemetryMetricTile(
                    icon: Icons.thermostat,
                    label: 'BODY TEMP',
                    value: vitals?.hasBodyTemperature() == true
                        ? '${vitals!.bodyTemperature.current.toStringAsFixed(1)} C'
                        : '--',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationLawPanel extends StatelessWidget {
  const _LocationLawPanel({required this.actor});

  final ActorFrame? actor;

  @override
  Widget build(BuildContext context) {
    final state = actor?.state;
    final location = state?.hasLocation() == true ? state!.location : null;
    final hierarchy = location?.hierarchy ?? const <LocationName>[];
    final currentLocation = hierarchy.isEmpty
        ? 'LOCATION UNKNOWN'
        : hierarchy.map((item) => item.displayName).join(' / ');
    final jurisdiction = location?.hasJurisdiction() == true
        ? location!.jurisdiction.displayName
        : 'NO JURISDICTION';
    final crimeStat = state?.hasCrimeStat() == true
        ? state!.crimeStat.toString()
        : '--';
    return _PersonPanel(
      title: 'LOCATION / LAW',
      icon: Icons.location_on,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _LocationBanner(
              icon: Icons.place,
              label: 'LOCATION',
              value: currentLocation,
            ),
            const SizedBox(height: 8),
            Column(
              children: [
                _LocationBanner(
                  icon: Icons.gavel,
                  label: 'JURISDICTION',
                  value: jurisdiction,
                  danger:
                      location?.hasJurisdiction() == true &&
                      (state?.crimeStat ?? 0) > 0,
                ),
                const SizedBox(height: 6),
                _LocationBanner(
                  icon: Icons.shield,
                  label: 'ARMISTICE',
                  value: location?.armisticeZone == true
                      ? 'ACTIVE'
                      : 'INACTIVE',
                ),
                const SizedBox(height: 6),
                _LocationBanner(
                  icon: Icons.gavel,
                  label: 'CRIMESTAT',
                  value: crimeStat,
                  danger: (state?.crimeStat ?? 0) > 0,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationBanner extends StatelessWidget {
  const _LocationBanner({
    required this.icon,
    required this.label,
    required this.value,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger
        ? const Color(0xFFEF5A67)
        : CockpitPalette.of(context).accent;
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: CockpitPalette.of(context).tile,
        borderRadius: BorderRadius.circular(CockpitPalette.of(context).radius),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: CockpitPalette.of(context).muted,
                    fontSize: 8,
                    letterSpacing: 0.9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MissionPanel extends StatelessWidget {
  const MissionPanel({super.key, required this.actor});

  final ActorFrame? actor;

  @override
  Widget build(BuildContext context) {
    final contract = actor?.state.hasTrackedContract() == true
        ? actor!.state.trackedContract
        : null;
    final details = contract?.hasDetails() == true ? contract!.details : null;
    final title = details?.title.isNotEmpty == true
        ? details!.title
        : 'NO ACTIVE CONTRACT';
    final giver = details?.giverName.isNotEmpty == true
        ? details!.giverName
        : '--';
    final objective = details?.hasCurrentObjective() == true
        ? details!.currentObjective.text
        : 'NO ACTIVE OBJECTIVE';
    final completed = details?.objectivesCompleted ?? 0;
    final total = details?.objectivesTotal ?? 0;

    String deadline = '--';
    if (details?.hasEndsAtUnixMs() == true) {
      final ms = details!.endsAtUnixMs.toInt();
      final date = DateTime.fromMillisecondsSinceEpoch(
        ms,
        isUtc: true,
      ).toLocal();
      deadline =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
          '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }

    return _PersonPanel(
      title: 'MISSION',
      icon: Icons.flag,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LocationBanner(
                icon: Icons.description,
                label: 'CONTRACT',
                value: title,
              ),
              const SizedBox(height: 8),
              Container(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 52).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CockpitPalette.of(context).tile,
                  borderRadius: BorderRadius.circular(
                    CockpitPalette.of(context).radius,
                  ),
                  border: Border.all(color: CockpitPalette.of(context).border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      objective,
                      style: TextStyle(
                        color: CockpitPalette.of(context)
                            .telemetryColor(Colors.white),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'GIVER  $giver',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: CockpitPalette.of(context)
                                      .mutedColor(const Color(0xFFA6BAC3)),
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '$completed / $total',
                              style: TextStyle(
                                color: CockpitPalette.of(context).accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'DEADLINE  $deadline',
                          style: TextStyle(
                            color: CockpitPalette.of(context).muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonActionDock extends StatefulWidget {
  const _PersonActionDock({
    required this.actions,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.onTrigger,
  });

  final List<TriggerableAction> actions;
  final bool loading;
  final String? error;
  final Future<void> Function() onRefresh;
  final FirstPersonActionCallback onTrigger;

  @override
  State<_PersonActionDock> createState() => _PersonActionDockState();
}

class _PersonActionDockState extends State<_PersonActionDock> {
  String? _status;

  bool _isPersonAction(TriggerableAction action) {
    final text = '${action.category} ${action.actionName}'.toLowerCase();
    const excluded = <String>[
      'turret',
      'remote',
      'vehicle',
      'ship',
      'flight',
      'quantum',
      'weapon',
      'power',
      'engine',
      'shield',
      'landing',
      'master',
    ];
    if (excluded.any(text.contains)) return false;
    return text.contains('emote') ||
        action.category.toLowerCase().contains('social');
  }

  IconData _iconFor(TriggerableAction action) {
    final text = '${action.category} ${action.actionName}'.toLowerCase();
    if (text.contains('emote') || text.contains('dance')) {
      return Icons.emoji_emotions;
    }
    if (text.contains('helmet') || text.contains('eva')) {
      return Icons.sports_motorsports;
    }
    if (text.contains('sit') || text.contains('seat')) {
      return Icons.event_seat;
    }
    if (text.contains('med') || text.contains('heal')) {
      return Icons.medical_services;
    }
    if (text.contains('eat') || text.contains('drink')) {
      return Icons.restaurant;
    }
    if (text.contains('flash') || text.contains('light')) {
      return Icons.flashlight_on;
    }
    if (text.contains('take') ||
        text.contains('equip') ||
        text.contains('place')) {
      return Icons.back_hand;
    }
    return Icons.touch_app;
  }

  Future<void> _trigger(TriggerableAction action) async {
    setState(() => _status = 'COMMAND QUEUED  ${action.actionName}');
    try {
      final response = await widget.onTrigger(
        action,
        action.holdable ? 250 : 0,
      );
      if (!mounted) return;
      setState(() {
        _status = '${action.actionName}: ${telemetryEnumName(response.status)}';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'ACTION FAILED  $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final emotes = widget.actions
        .where(_isPersonAction)
        .toList(growable: false);
    var visibleEmotes = emotes
        .where(
          (action) =>
              !action.actionName.toLowerCase().contains('helmet') &&
              !action.actionName.toLowerCase().contains('eva'),
        )
        .toList(growable: false);
    if (visibleEmotes.isEmpty && widget.actions.isEmpty && !widget.loading) {
      visibleEmotes = [
        TriggerableAction(actionName: 'p_emote_wave', category: 'Emotes'),
        TriggerableAction(actionName: 'p_emote_agree', category: 'Emotes'),
        TriggerableAction(actionName: 'p_emote_bow', category: 'Emotes'),
        TriggerableAction(actionName: 'p_emote_cheer', category: 'Emotes'),
        TriggerableAction(actionName: 'p_emote_sit', category: 'Emotes'),
        TriggerableAction(actionName: 'p_emote_dance', category: 'Emotes'),
      ];
    }
    final helmetActions = widget.actions
        .where((action) {
          final text = '${action.category} ${action.actionName}'.toLowerCase();
          return text.contains('helmet') ||
              text.contains('eva') ||
              text.contains('toggle_helmet');
        })
        .take(1)
        .toList(growable: false);

    return Container(
      constraints: const BoxConstraints(minHeight: 68, maxHeight: 150),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: CockpitPalette.of(context).header,
        borderRadius: BorderRadius.circular(CockpitPalette.of(context).radius),
        border: Border.all(color: CockpitPalette.of(context).border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 700;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 20,
                child: Row(
                  children: [
                    Text(
                      'PERSON ACTIONS',
                      style: TextStyle(
                        color: CockpitPalette.of(context).muted,
                        fontSize: 8,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.loading
                            ? 'LOADING ACTIONS'
                            : widget.error != null
                            ? 'ACTION SERVICE ERROR'
                            : _status ?? 'SYSTEMS READY',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: compact ? TextAlign.right : TextAlign.left,
                        style: TextStyle(
                          color: CockpitPalette.of(context)
                              .telemetryColor(Colors.white),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: widget.loading
                    ? const Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : visibleEmotes.isEmpty && helmetActions.isEmpty
                    ? Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: widget.onRefresh,
                          icon: const Icon(Icons.refresh, size: 14),
                          label: const Text('REFRESH'),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, actionConstraints) {
                          final buttonWidth = actionConstraints.maxWidth < 700
                              ? 78.0
                              : 92.0;
                          final actions = <Widget>[
                            for (final action in helmetActions) ...[
                              _PersonCommandButton(
                                action: action,
                                icon: Icons.sports_motorsports,
                                shortLabel: 'HELMET',
                                width: buttonWidth,
                                onPressed: () => _trigger(action),
                              ),
                              const SizedBox(width: 7),
                            ],
                            for (final action in visibleEmotes) ...[
                              _PersonCommandButton(
                                action: action,
                                icon: _iconFor(action),
                                width: buttonWidth,
                                onPressed: () => _trigger(action),
                              ),
                              const SizedBox(width: 7),
                            ],
                          ];
                          return SingleChildScrollView(
                            scrollDirection: Axis.vertical,
                            child: Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: actions,
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PersonCommandButton extends StatelessWidget {
  const _PersonCommandButton({
    required this.action,
    required this.icon,
    required this.onPressed,
    this.shortLabel,
    this.width = 92,
  });

  final TriggerableAction action;
  final IconData icon;
  final VoidCallback onPressed;
  final String? shortLabel;
  final double width;

  @override
  Widget build(BuildContext context) {
    final palette = CockpitPalette.of(context);
    final rawLabel = shortLabel ?? action.actionName.replaceAll('_', ' ');
    var label = rawLabel.trim();
    if (label.toLowerCase().startsWith('p ')) {
      label = label.substring(2).trim();
    }
    if (label.toLowerCase().startsWith('emote ')) {
      label = label.substring(6).trim();
    }
    label = label
        .split(RegExp(r'\s+'))
        .where((part) => part.toLowerCase() != 'emote')
        .join(' ')
        .toUpperCase();
    return Tooltip(
      message: action.actionName,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: width,
          height: 48,
          decoration: palette.commandDecoration(),
          child: palette.screenTexture(
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: palette.muted,
                  shadows: palette.screenGlow,
                ),
                const SizedBox(height: 3),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 8,
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w800,
                      shadows: palette.screenGlow,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
