import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show kPrimaryButton, kTouchSlop;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../../../generated/sc/game/telemetry/v1/types.pb.dart';
import '../dashboard_weapon_settings.dart';
import '../dashboard_widget_sizing.dart';
import '../telemetry_formatters.dart';
import 'dashboard_mode_switch.dart';
import 'telemetry_vitals_widgets.dart';

typedef AutoActionCallback = Future<TriggerGameActionResponse> Function(
  TriggerableAction action,
  int holdMs,
);

TriggerableAction? _findAction(List<TriggerableAction> actions, String name) {
  for (final action in actions) {
    if (action.actionName == name) return action;
  }
  return null;
}

mixin _AutoActionHandler<T extends StatefulWidget> on State<T> {
  String? _status;
  bool _busy = false;

  void _reportActionFailure(String message) {}

  Future<void> _trigger(
    TriggerableAction action,
    AutoActionCallback? onTrigger, {
    int? holdMs,
  }) async {
    if (_busy || onTrigger == null) return;
    setState(() {
      _busy = true;
      _status = 'Sending ${action.actionName}...';
    });
    try {
      final response = await onTrigger(
        action,
        holdMs ?? (action.holdable ? 250 : 0),
      );
      if (!mounted) return;
      setState(() {
        _status =
            '${telemetryEnumName(response.status)}${response.message.isEmpty ? '' : ': ${response.message}'}';
      });
      if (response.status !=
          TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK) {
        _reportActionFailure(_status!);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'Action failed: $error');
      _reportActionFailure(_status!);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class AutoStatusStrip extends StatelessWidget {
  const AutoStatusStrip({
    super.key,
    required this.frame,
    required this.onModeChanged,
    required this.onOpenDesigner,
    this.showModeControls = true,
  });

  final TelemetryStreamResponse frame;
  final ValueChanged<DashboardMode> onModeChanged;
  final VoidCallback? onOpenDesigner;
  final bool showModeControls;

  @override
  Widget build(BuildContext context) {
    final game = frame.hasGame() ? frame.game : null;
    final debug = game?.hasDebug() == true ? game!.debug : null;
    final server = debug?.hasServer() == true ? debug!.server : null;
    final network = debug?.hasNetwork() == true ? debug!.network : null;
    final gameState = game == null
        ? 'UNAVAILABLE'
        : switch (game.state) {
            GameState.GAME_STATE_FRONT_END => 'FRONT END',
            GameState.GAME_STATE_LOADING => 'LOADING',
            GameState.GAME_STATE_IN_GAME => 'IN GAME',
            _ => 'UNKNOWN',
          };
    final gameMode = game?.gameMode.trim() ?? '';

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = showModeControls && constraints.maxWidth < 700;
        final metrics = Row(
          children: [
            Expanded(
              child: _AutoStatusMetric(label: 'STATE', value: gameState),
            ),
            Expanded(
              child: _AutoStatusMetric(
                label: 'MODE',
                value: gameMode.isEmpty ? 'UNKNOWN' : gameMode,
              ),
            ),
            Expanded(
              child: _AutoStatusMetric(
                label: 'FPS',
                value: debug == null ? '--' : debug.fps.toStringAsFixed(1),
              ),
            ),
            Expanded(
              child: _AutoStatusMetric(
                label: 'SERVER FPS',
                value: server == null ? '--' : server.fps.toStringAsFixed(1),
              ),
            ),
            Expanded(
              child: _AutoStatusMetric(
                label: 'PING',
                value: network == null
                    ? '--'
                    : '${network.pingMs.toStringAsFixed(1)} ms',
              ),
            ),
          ],
        );
        final controls = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DashboardModeSwitch(
              selected: DashboardMode.auto,
              compact: compact,
              onChanged: onModeChanged,
            ),
            const SizedBox(width: 6),
            Tooltip(
              message: 'Open dashboard designer',
              child: IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onOpenDesigner,
                icon: Icon(
                  Icons.dashboard_customize,
                  color: CockpitPalette.of(context).accent,
                  size: 19,
                ),
              ),
            ),
          ],
        );
        return Container(
          height: compact ? 94 : 54,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: CockpitPalette.of(context).header,
            borderRadius: BorderRadius.circular(
              CockpitPalette.of(context).radius,
            ),
            border: Border.all(color: CockpitPalette.of(context).border),
          ),
          child: compact
              ? Column(
                  children: [
                    Expanded(child: metrics),
                    Align(alignment: Alignment.centerRight, child: controls),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: metrics),
                    if (showModeControls) ...[
                      const SizedBox(width: 12),
                      controls,
                    ],
                  ],
                ),
        );
      },
    );
  }
}

class _AutoStatusMetric extends StatelessWidget {
  const _AutoStatusMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: '$label: $value',
    child: Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 2,
              style: TextStyle(
                color: CockpitPalette.of(context).muted,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: CockpitPalette.of(context).telemetryColor(Colors.white),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class AutoPanel extends StatelessWidget {
  const AutoPanel({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.leading,
    this.trailing,
    this.shrinkWrap = false,
    this.cockpitStyle = false,
    this.showTitle = true,
    this.minHeight = 0,
    this.titleTooltip,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? leading;
  final Widget? trailing;
  final bool shrinkWrap;
  final bool cockpitStyle;
  final bool showTitle;
  final double minHeight;
  final String? titleTooltip;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: minHeight),
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: CockpitPalette.of(context).panel,
      borderRadius: BorderRadius.circular(CockpitPalette.of(context).radius),
      border: Border.all(color: CockpitPalette.of(context).border),
    ),
    child: Column(
      mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitle) ...[
          Row(
            children: [
              ?leading,
              Icon(icon, size: 16, color: CockpitPalette.of(context).accent),
              const SizedBox(width: 7),
              Expanded(
                child: Tooltip(
                  message: titleTooltip ?? (cockpitStyle ? '' : title),
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: CockpitPalette.of(context).muted,
                      fontSize: cockpitStyle ? 10 : 9,
                      letterSpacing: cockpitStyle ? 1.4 : null,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 6),
        ],
        if (shrinkWrap) child else Expanded(child: child),
      ],
    ),
  );
}

class AutoIdentityPanel extends StatelessWidget {
  const AutoIdentityPanel({super.key, required this.actor});
  final ActorFrame? actor;

  @override
  Widget build(BuildContext context) {
    final state = actor?.hasState() == true ? actor!.state : null;
    final name = state?.playerName.trim() ?? '';
    return AutoPanel(
      title: name.isEmpty ? 'UNKNOWN OPERATIVE' : name,
      icon: Icons.person,
      child: Row(
        children: [
          Expanded(
            child: AutoIdentityControl(controlId: 'actor-uec', actor: actor),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: AutoIdentityControl(
              controlId: 'actor-crime-stat',
              actor: actor,
            ),
          ),
        ],
      ),
    );
  }
}

class AutoIdentityControl extends StatelessWidget {
  const AutoIdentityControl({
    super.key,
    required this.controlId,
    required this.actor,
  });

  final String controlId;
  final ActorFrame? actor;

  @override
  Widget build(BuildContext context) {
    final state = actor?.hasState() == true ? actor!.state : null;
    return switch (controlId) {
      'actor-uec' => TelemetryMetricTile(
        icon: Icons.account_balance_wallet,
        label: 'UEC',
        value: state == null
            ? '--'
            : formatCredits(state.uecBalance.toString()),
      ),
      'actor-crime-stat' => TelemetryMetricTile(
        icon: Icons.gavel,
        label: 'CRIMESTAT',
        value: state?.crimeStat.toString() ?? '--',
        color: (state?.crimeStat ?? 0) > 0 ? const Color(0xFFEF5A67) : null,
        alert: (state?.crimeStat ?? 0) > 0,
      ),
      _ => throw ArgumentError.value(controlId, 'controlId'),
    };
  }
}

class AutoLocationPanel extends StatelessWidget {
  const AutoLocationPanel({super.key, required this.actor});
  final ActorFrame? actor;

  @override
  Widget build(BuildContext context) => AutoPanel(
    title: 'LOCATION',
    icon: Icons.location_on,
    shrinkWrap: true,
    child: SingleChildScrollView(
      child: Column(
        children: [
          for (final id in ['location', 'jurisdiction', 'armistice_zone'])
            AutoLocationControl(controlId: id, actor: actor),
        ],
      ),
    ),
  );
}

class AutoLocationControl extends StatelessWidget {
  const AutoLocationControl({
    super.key,
    required this.controlId,
    required this.actor,
  });

  final String controlId;
  final ActorFrame? actor;

  @override
  Widget build(BuildContext context) {
    final state = actor?.hasState() == true ? actor!.state : null;
    final location = state?.hasLocation() == true ? state!.location : null;
    final names =
        location?.hierarchy
            .map((item) => item.displayName.trim())
            .where((name) => name.isNotEmpty)
            .join(' / ') ??
        '';
    final jurisdiction = location?.hasJurisdiction() == true
        ? location!.jurisdiction.displayName.trim()
        : '';
    final (label, value) = switch (controlId) {
      'location' => ('LOCATION', names.isEmpty ? '--' : names),
      'jurisdiction' => (
        'JURISDICTION',
        jurisdiction.isEmpty ? '--' : jurisdiction,
      ),
      'armistice_zone' => (
        'ARMISTICE',
        location == null
            ? '--'
            : location.armisticeZone
            ? 'ACTIVE'
            : 'INACTIVE',
      ),
      _ => throw ArgumentError.value(controlId, 'controlId'),
    };
    return AutoLocationRow(label: label, value: value);
  }
}

class AutoWeaponsPanel extends StatefulWidget {
  const AutoWeaponsPanel({
    super.key,
    required this.weapons,
    this.actions = const [],
    this.loading = false,
    this.error,
    this.onTrigger,
    this.controller,
  });

  final WeaponsFrame? weapons;
  final List<TriggerableAction> actions;
  final bool loading;
  final String? error;
  final AutoActionCallback? onTrigger;
  final WeaponSettingsController? controller;

  @override
  State<AutoWeaponsPanel> createState() => _AutoWeaponsPanelState();
}

String _countermeasureAmount(
  WeaponsFrame? weapons,
  Countermeasures_CountermeasureType type,
) {
  final pods = weapons?.countermeasures.where((pod) => pod.type == type);
  if (pods == null || pods.isEmpty) return '--';
  return pods.fold<int>(0, (total, pod) => total + pod.amount).toString();
}

class AutoWeaponSummaryControl extends StatelessWidget {
  const AutoWeaponSummaryControl({
    super.key,
    required this.controlId,
    required this.weapons,
  });

  final String controlId;
  final WeaponsFrame? weapons;

  @override
  Widget build(BuildContext context) {
    final (label, value) = switch (controlId) {
      'countermeasure-decoy' => (
        'DECOY',
        _countermeasureAmount(
          weapons,
          Countermeasures_CountermeasureType.COUNTERMEASURE_TYPE_DECOY,
        ),
      ),
      'countermeasure-noise' => (
        'NOISE',
        _countermeasureAmount(
          weapons,
          Countermeasures_CountermeasureType.COUNTERMEASURE_TYPE_NOISE,
        ),
      ),
      'weapon-settings-status' => (
        'SETTINGS',
        weapons?.hasSettings() == true ? 'AVAILABLE' : '--',
      ),
      _ => throw ArgumentError.value(controlId, 'controlId'),
    };
    return AutoLocationRow(label: label, value: value);
  }
}

class WeaponSettingsController extends ChangeNotifier {
  WeaponsSettings? _settings;
  bool _busy = false;
  String? _status;
  bool Function(WeaponsSettings)? _pendingValue;
  bool? _pendingTarget;
  Timer? _timeout;
  bool _disposed = false;

  WeaponsSettings? get settings => _settings;
  String? get status => _status;
  bool get busy => _busy || _pendingValue != null;

  bool get _pendingConfirmed =>
      _settings != null &&
      _pendingValue != null &&
      _pendingValue!(_settings!) == _pendingTarget;

  void updateWeapons(WeaponsFrame? weapons) {
    _settings = weapons?.hasSettings() == true ? weapons!.settings : null;
    if (!_busy && _pendingConfirmed) {
      _clearPending();
      _status = 'Weapon setting updated';
      notifyListeners();
    }
  }

  void _clearPending() {
    _timeout?.cancel();
    _timeout = null;
    _pendingValue = null;
    _pendingTarget = null;
  }

  Future<void> setSetting({
    required TriggerableAction action,
    required WeaponSettingSpec setting,
    required bool target,
    required AutoActionCallback onTrigger,
    required ValueChanged<String> onFailure,
  }) async {
    if (busy) return;
    _busy = true;
    _pendingValue = setting.read;
    _pendingTarget = target;
    _status = 'Sending ${action.actionName}...';
    notifyListeners();
    try {
      final response = await onTrigger(action, 0);
      if (_disposed) return;
      if (response.status !=
          TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK) {
        final message =
            '${action.actionName}: ${telemetryEnumName(response.status)}'
            '${response.message.isEmpty ? '' : ': ${response.message}'}';
        _clearPending();
        _status = message;
        onFailure(message);
      } else if (_pendingConfirmed) {
        _clearPending();
        _status = 'Weapon setting updated';
      } else {
        _status = 'Waiting for weapon telemetry...';
        _timeout = Timer(const Duration(seconds: 20), () {
          if (_disposed || _pendingValue == null) return;
          const message = 'Weapon setting did not update; check telemetry.';
          _clearPending();
          _status = message;
          notifyListeners();
          onFailure(message);
        });
      }
    } catch (error) {
      if (_disposed) return;
      final message = 'Weapon action failed: $error';
      _clearPending();
      _status = message;
      onFailure(message);
    } finally {
      if (!_disposed) {
        _busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _clearPending();
    super.dispose();
  }
}

class WeaponSettingControl extends StatelessWidget {
  const WeaponSettingControl({
    super.key,
    required this.controlId,
    required this.controller,
    required this.actions,
    required this.loading,
    required this.error,
    required this.onTrigger,
  });

  final String controlId;
  final WeaponSettingsController controller;
  final List<TriggerableAction> actions;
  final bool loading;
  final String? error;
  final AutoActionCallback? onTrigger;

  @override
  Widget build(BuildContext context) {
    final setting = dashboardWeaponSettings[controlId];
    if (setting == null) throw ArgumentError.value(controlId, 'controlId');
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final settings = controller.settings;
        final value = settings == null ? null : setting.read(settings);
        final action = value == null
            ? null
            : _findAction(
                actions,
                value ? setting.disableAction : setting.enableAction,
              );
        final enabled =
            action != null &&
            onTrigger != null &&
            !loading &&
            error == null &&
            !controller.busy;
        final hint = error != null
            ? 'Action list failed: $error'
            : loading
            ? 'Loading actions'
            : controller.busy
            ? controller.status
            : action == null || onTrigger == null
            ? 'Action unavailable'
            : null;
        final palette = CockpitPalette.of(context);
        void change() => controller.setSetting(
          action: action!,
          setting: setting,
          target: !value!,
          onTrigger: onTrigger!,
          onFailure: (message) {
            if (context.mounted) {
              ScaffoldMessenger.maybeOf(context)
                  ?.showSnackBar(SnackBar(content: Text(message)));
            }
          },
        );
        return Tooltip(
          excludeFromSemantics: true,
          message: hint == null ? setting.label : '${setting.label}: $hint',
          child: Semantics(
            label: setting.label,
            hint: hint,
            toggled: value,
            enabled: enabled,
            onTap: enabled ? change : null,
            child: ExcludeSemantics(
              child: InkWell(
                onTap: enabled ? change : null,
                child: Container(
                  height: dashboardWeaponSettingHeight,
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: palette.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          setting.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.telemetryColor(Colors.white),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (value == null)
                        Text('--', style: TextStyle(color: palette.muted))
                      else
                        Container(
                          width: 38,
                          height: 20,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: enabled ? palette.accent : palette.muted,
                            ),
                          ),
                          child: Align(
                            alignment: value
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              width: 14,
                              height: 14,
                              color: enabled ? palette.accent : palette.muted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AutoWeaponsPanelState extends State<AutoWeaponsPanel>
    with AutomaticKeepAliveClientMixin {
  late WeaponSettingsController _controller;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? WeaponSettingsController();
    _controller.updateWeapons(widget.weapons);
  }

  @override
  void didUpdateWidget(covariant AutoWeaponsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (oldWidget.controller == null) _controller.dispose();
      _controller = widget.controller ?? WeaponSettingsController();
    }
    _controller.updateWeapons(widget.weapons);
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final weapons = widget.weapons;
    return AutoPanel(
      title: 'WEAPONS',
      icon: Icons.gps_fixed,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'DECOY ${_countermeasureAmount(weapons, Countermeasures_CountermeasureType.COUNTERMEASURE_TYPE_DECOY)}',
                    style: TextStyle(
                      color: CockpitPalette.of(context)
                          .telemetryColor(Colors.white),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'NOISE ${_countermeasureAmount(weapons, Countermeasures_CountermeasureType.COUNTERMEASURE_TYPE_NOISE)}',
                    style: TextStyle(
                      color: CockpitPalette.of(context)
                          .telemetryColor(Colors.white),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (weapons?.presetName.trim().isNotEmpty == true)
              AutoLocationRow(
                label: 'PRESET',
                value: weapons!.presetName.trim(),
              ),
            if (_controller.settings == null)
              const AutoLocationRow(label: 'SETTINGS', value: '--')
            else
              LayoutBuilder(
                builder: (context, constraints) => Wrap(
                  spacing: 8,
                  children: [
                    for (final id in dashboardWeaponSettings.keys)
                      SizedBox(
                        width: (constraints.maxWidth - 8) / 2,
                        child: WeaponSettingControl(
                          controlId: id,
                          controller: _controller,
                          actions: widget.actions,
                          loading: widget.loading,
                          error: widget.error,
                          onTrigger: widget.onTrigger,
                        ),
                      ),
                  ],
                ),
              ),
            if (widget.loading)
              const Text('Loading actions...')
            else if (widget.error != null)
              Text('Actions unavailable: ${widget.error}')
            else
              ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => _controller.status == null
                    ? const SizedBox.shrink()
                    : Text(_controller.status!),
              ),
          ],
        ),
      ),
    );
  }
}

class AutoLocationRow extends StatelessWidget {
  const AutoLocationRow({super.key, required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: dashboardLocationRowHeight,
    child: LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          SizedBox(
            width: constraints.hasBoundedWidth
                ? math.min(88, constraints.maxWidth * 0.45)
                : 88,
            child: Tooltip(
              message: label,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: CockpitPalette.of(context).muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Expanded(
            child: Tooltip(
              message: value,
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: CockpitPalette.of(context)
                      .telemetryColor(Colors.white),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class AutoQuantumTravelPanel extends StatelessWidget {
  const AutoQuantumTravelPanel({super.key, required this.travel});

  final VehicleQuantumTravel? travel;

  @override
  Widget build(BuildContext context) => AutoPanel(
    title: 'QUANTUM TRAVEL',
    icon: Icons.blur_circular,
    shrinkWrap: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final id in [
          'quantum-destination',
          'quantum-eta',
          'quantum-distance',
        ])
          AutoQuantumTravelControl(controlId: id, travel: travel),
      ],
    ),
  );
}

class AutoQuantumTravelControl extends StatelessWidget {
  const AutoQuantumTravelControl({
    super.key,
    required this.controlId,
    required this.travel,
  });

  final String controlId;
  final VehicleQuantumTravel? travel;

  @override
  Widget build(BuildContext context) {
    final destination = travel?.hasDestination() == true
        ? travel!.destination.displayName.trim()
        : '';
    final (label, value) = switch (controlId) {
      'quantum-destination' => (
        'DESTINATION',
        destination.isEmpty ? '--' : destination,
      ),
      'quantum-eta' => (
        'ETA',
        travel?.hasEtaSeconds() == true
            ? '${travel!.etaSeconds.toStringAsFixed(1)} s'
            : '--',
      ),
      'quantum-distance' => (
        'DISTANCE',
        travel?.hasRemainingDistanceM() == true
            ? '${travel!.remainingDistanceM.toStringAsFixed(0)} m'
            : '--',
      ),
      _ => throw ArgumentError.value(controlId, 'controlId'),
    };
    return AutoLocationRow(label: label, value: value);
  }
}

class AutoFlightCommandsPanel extends StatefulWidget {
  const AutoFlightCommandsPanel({
    super.key,
    required this.vehicle,
    required this.actions,
    required this.loading,
    required this.error,
    required this.onRefresh,
    required this.onTrigger,
    this.shrinkWrap = false,
    this.commandIndex,
  });

  final VehicleState? vehicle;
  final List<TriggerableAction> actions;
  final bool loading;
  final String? error;
  final VoidCallback? onRefresh;
  final AutoActionCallback? onTrigger;
  final bool shrinkWrap;
  final int? commandIndex;

  @override
  State<AutoFlightCommandsPanel> createState() =>
      _AutoFlightCommandsPanelState();
}

const _flightCommandShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(2)),
);

ButtonStyle _flightCommandStyle() => OutlinedButton.styleFrom(
  shape: _flightCommandShape,
  padding: const EdgeInsets.symmetric(horizontal: 4),
  minimumSize: Size.zero,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

class _AutoFlightCommandsPanelState extends State<AutoFlightCommandsPanel>
    with _AutoActionHandler<AutoFlightCommandsPanel> {
  final ScrollController _scrollController = ScrollController();

  @override
  void _reportActionFailure(String message) {
    if (widget.commandIndex != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  TriggerableAction? _action(String name) => _findAction(widget.actions, name);

  String _quantumStateLabel(QuantumTravelState? state) {
    if (state == null) return '--';
    if (state == QuantumTravelState.QUANTUM_TRAVEL_STATE_OFF) return 'OFF';
    if (state == QuantumTravelState.QUANTUM_TRAVEL_STATE_IDLE) return 'IDLE';
    if (state == QuantumTravelState.QUANTUM_TRAVEL_STATE_ALIGNING) {
      return 'ALIGNING';
    }
    if (state == QuantumTravelState.QUANTUM_TRAVEL_STATE_TRAVELING) {
      return 'TRAVELING';
    }
    if (state == QuantumTravelState.QUANTUM_TRAVEL_STATE_COOLDOWN) {
      return 'COOLDOWN';
    }
    return 'UNKNOWN';
  }

  Future<void> _triggerHeldAction(String actionName) async {
    final action = _action(actionName);
    if (widget.loading ||
        widget.error != null ||
        widget.vehicle == null ||
        widget.onTrigger == null ||
        _busy ||
        action == null) {
      setState(() => _status = 'Action unavailable. Refresh actions.');
      return;
    }
    await _trigger(action, widget.onTrigger);
  }

  String? _componentActionName(
    VehicleComponentDeploymentState? state,
    String deploy,
    String retract,
  ) {
    if (state ==
        VehicleComponentDeploymentState
            .VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTED) {
      return deploy;
    }
    if (state ==
        VehicleComponentDeploymentState
            .VEHICLE_COMPONENT_DEPLOYMENT_STATE_DEPLOYED) {
      return retract;
    }
    return null;
  }

  String _componentStateLabel(VehicleComponentDeploymentState? state) {
    if (state == null) return '--';
    if (state ==
        VehicleComponentDeploymentState
            .VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTED) {
      return 'RETRACTED';
    }
    if (state ==
        VehicleComponentDeploymentState
            .VEHICLE_COMPONENT_DEPLOYMENT_STATE_DEPLOYED) {
      return 'DEPLOYED';
    }
    if (state ==
        VehicleComponentDeploymentState
            .VEHICLE_COMPONENT_DEPLOYMENT_STATE_DEPLOYING) {
      return 'DEPLOYING';
    }
    if (state ==
        VehicleComponentDeploymentState
            .VEHICLE_COMPONENT_DEPLOYMENT_STATE_RETRACTING) {
      return 'RETRACTING';
    }
    return 'UNKNOWN';
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = widget.vehicle;
    final settings =
        vehicle?.hasFlight() == true && vehicle!.flight.hasSettings()
        ? vehicle.flight.settings
        : null;
    final flightState =
        vehicle?.hasFlight() == true && vehicle!.flight.hasState()
        ? vehicle.flight.state
        : null;
    final components = [
      (
        label: 'GEAR',
        state: flightState?.hasGear() == true ? flightState!.gear : null,
        deploy: 'v_deploy_landing_system',
        retract: 'v_retract_landing_system',
      ),
      (
        label: 'VTOL',
        state: flightState?.hasVtol() == true ? flightState!.vtol : null,
        deploy: 'v_vtol_on',
        retract: 'v_vtol_off',
      ),
    ];
    final transformState = flightState?.hasTransformation() == true
        ? flightState!.transformation
        : null;
    final transformAction = _action('v_transform_cycle');
    final missingComponentAction = components.any((component) {
      final name = _componentActionName(
        component.state,
        component.deploy,
        component.retract,
      );
      return name != null && _action(name) == null;
    });
    final lightAction = _action('v_light_amplification_toggle');
    final exteriorLightAction = _action('v_lights');
    final doors = vehicle?.hasDoors() == true ? vehicle!.doors : null;
    final open =
        doors?.openState ==
        VehicleDoorState_DoorOpenState.DOOR_OPEN_STATE_OPENED;
    final closed =
        doors?.openState ==
        VehicleDoorState_DoorOpenState.DOOR_OPEN_STATE_CLOSED;
    final doorAction = open
        ? _action('v_close_all_doors')
        : closed
        ? _action('v_open_all_doors')
        : null;
    final locked =
        doors?.lockState ==
        VehicleDoorState_DoorLockState.DOOR_LOCK_STATE_LOCKED;
    final unlocked =
        doors?.lockState ==
        VehicleDoorState_DoorLockState.DOOR_LOCK_STATE_UNLOCKED;
    final doorLockAction = locked
        ? _action('v_unlock_all_doors')
        : unlocked
        ? _action('v_lock_all_doors')
        : null;
    final masterMode = vehicle?.hasMasterMode() == true
        ? vehicle!.masterMode.mode
        : null;
    final masterModeTarget = switch (masterMode) {
      VehicleMasterMode.VEHICLE_MASTER_MODE_NAVIGATION => 'SCM',
      VehicleMasterMode.VEHICLE_MASTER_MODE_SCM => 'NAVIGATION',
      _ => null,
    };
    final masterModeActionName = switch (masterMode) {
      VehicleMasterMode.VEHICLE_MASTER_MODE_NAVIGATION =>
        'v_master_mode_set_scm',
      VehicleMasterMode.VEHICLE_MASTER_MODE_SCM => 'v_master_mode_set_nav',
      _ => null,
    };
    final masterModeAction = masterModeActionName == null
        ? null
        : _action(masterModeActionName);
    final masterModeLabel = switch (masterMode) {
      VehicleMasterMode.VEHICLE_MASTER_MODE_NAVIGATION => 'NAV',
      VehicleMasterMode.VEHICLE_MASTER_MODE_SCM => 'SCM',
      VehicleMasterMode.VEHICLE_MASTER_MODE_STEALTH => 'STEALTH',
      _ => '--',
    };
    final quantumState = vehicle?.hasQuantumTravel() == true
        ? vehicle!.quantumTravel.state
        : null;
    final quantumStateReady =
        quantumState == QuantumTravelState.QUANTUM_TRAVEL_STATE_IDLE ||
        quantumState == QuantumTravelState.QUANTUM_TRAVEL_STATE_ALIGNING ||
        quantumState == QuantumTravelState.QUANTUM_TRAVEL_STATE_TRAVELING;
    final quantumReady =
        masterMode == VehicleMasterMode.VEHICLE_MASTER_MODE_NAVIGATION &&
        quantumStateReady;
    final quantumAction = _action('v_toggle_qdrive_engagement');
    final canTrigger =
        !widget.loading &&
        widget.error == null &&
        widget.onTrigger != null &&
        !_busy;
    final status = widget.loading
        ? 'Loading actions...'
        : widget.error != null
        ? 'Action list failed: ${widget.error}'
        : widget.actions.isEmpty
        ? 'No actions available'
        : _status;
    final missingAction =
        lightAction == null ||
        (vehicle != null && exteriorLightAction == null) ||
        ((open || closed) && doorAction == null) ||
        ((locked || unlocked) && doorLockAction == null) ||
        missingComponentAction ||
        (vehicle != null && transformAction == null) ||
        (quantumReady && quantumAction == null) ||
        (masterModeTarget != null && masterModeAction == null);
    final showMissing =
        !widget.loading &&
        widget.error == null &&
        widget.actions.isNotEmpty &&
        missingAction;
    final showRefresh =
        !widget.loading &&
        widget.onRefresh != null &&
        (widget.error != null || widget.actions.isEmpty || missingAction);

    final content = LayoutBuilder(
      builder: (context, constraints) {
        final width = widget.commandIndex == null
            ? (constraints.maxWidth - 18) / 4
            : constraints.maxWidth;
        Widget command(
          String label,
          TriggerableAction? action, {
          bool available = true,
          bool holdToConfirm = false,
          int? holdMs,
          String? tooltip,
        }) {
          final enabled = canTrigger && available && action != null;
          final buttonLabel = FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(fontSize: width < 100 ? 10 : 11),
            ),
          );
          return SizedBox(
            width: width,
            height: 30,
            child: Tooltip(
              message:
                  (widget.commandIndex != null && widget.error != null
                      ? 'Action list failed: ${widget.error}'
                      : widget.commandIndex != null && widget.loading
                      ? 'Loading actions...'
                      : null) ??
                  tooltip ??
                  (action == null
                      ? '$label unavailable'
                      : holdToConfirm
                      ? 'Hold $label for 2 seconds'
                      : label),
              child: holdToConfirm
                  ? _HoldToConfirmButton(
                      label: label,
                      onConfirmed: enabled
                          ? () => _triggerHeldAction(action.actionName)
                          : null,
                      onShortTap: () {
                        final message = 'Hold $label for 2 seconds.';
                        setState(() => _status = message);
                        if (widget.commandIndex != null) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(message)));
                        }
                      },
                      child: buttonLabel,
                    )
                  : OutlinedButton(
                      style: _flightCommandStyle(),
                      onPressed: enabled
                          ? () => _trigger(
                              action,
                              widget.onTrigger,
                              holdMs: holdMs,
                            )
                          : null,
                      child: buttonLabel,
                    ),
            ),
          );
        }

        Widget direct(
          String label,
          String name, {
          bool holdToConfirm = false,
          String? tooltip,
        }) => command(
          label,
          _action(name),
          available: vehicle != null,
          holdToConfirm: holdToConfirm,
          holdMs: name == 'v_invoke_ping' || name == 'v_emergency_exit'
              ? 0
              : null,
          tooltip: _action(name) == null ? '$label unavailable' : tooltip,
        );

        final commands = <Widget>[
          command(
            settings == null
                ? 'LIGHT AMP: --'
                : settings.flightLightAmplification
                ? 'LIGHT AMP: ON'
                : 'LIGHT AMP: OFF',
            lightAction,
            available: settings != null,
          ),
          command(
            vehicle == null
                ? 'LIGHTS: --'
                : vehicle.lightsEnabled
                ? 'LIGHTS: ON'
                : 'LIGHTS: OFF',
            exteriorLightAction,
            available: vehicle != null,
          ),
          command(
            vehicle == null
                ? 'DOORS: --'
                : doors == null
                ? 'NO DOORS'
                : open
                ? 'CLOSE DOORS'
                : closed
                ? 'OPEN DOORS'
                : 'DOORS: UNKNOWN',
            doorAction,
          ),
          for (final component in components)
            Builder(
              builder: (context) {
                final name = _componentActionName(
                  component.state,
                  component.deploy,
                  component.retract,
                );
                final state = _componentStateLabel(component.state);
                return command(
                  '${component.label}: $state',
                  name == null ? null : _action(name),
                  tooltip: name == null
                      ? '${component.label}: $state'
                      : '${name == component.deploy ? 'Deploy or enable' : 'Retract or disable'} ${component.label}',
                );
              },
            ),
          command(
            'TRANSFORM: ${_componentStateLabel(transformState)}',
            transformAction,
            available: vehicle != null,
            tooltip: vehicle == null
                ? 'Vehicle unavailable'
                : transformAction == null
                ? 'Transformation action unavailable'
                : transformState == null ||
                      transformState ==
                          VehicleComponentDeploymentState
                              .VEHICLE_COMPONENT_DEPLOYMENT_STATE_UNSPECIFIED
                ? 'Cycle transformation (state unavailable)'
                : 'Cycle transformation',
          ),
          command(
            locked
                ? 'UNLOCK DOORS\nLOCKED'
                : unlocked
                ? 'LOCK DOORS\nUNLOCKED'
                : 'DOOR LOCK: --',
            doorLockAction,
          ),
          direct(
            'TOGGLE PORT LOCKS',
            'v_toggle_all_portlocks',
            tooltip: 'Toggle port locks (state not reported)',
          ),
          direct('FLIGHT READY', 'v_flightready'),
          command(
            'QUANTUM: ${_quantumStateLabel(quantumState)}',
            quantumAction,
            available: quantumReady,
            tooltip:
                masterMode == VehicleMasterMode.VEHICLE_MASTER_MODE_NAVIGATION
                ? 'Toggle quantum drive engagement'
                : 'Switch to Navigation mode to engage quantum',
          ),
          command(
            'MASTER: $masterModeLabel',
            masterModeAction,
            available: masterModeTarget != null,
            tooltip: masterModeTarget == null
                ? 'Master mode unavailable'
                : masterModeAction == null
                ? 'Set $masterModeTarget mode unavailable'
                : 'Switch to $masterModeTarget mode',
          ),
          direct('ATC REQUEST', 'v_atc_request'),
          direct('PING', 'v_invoke_ping'),
          direct('EMERGENCY EXIT', 'v_emergency_exit'),
          direct('EJECT', 'v_eject', holdToConfirm: true),
          direct('SELF DESTRUCT', 'v_self_destruct', holdToConfirm: true),
        ];
        final index = widget.commandIndex;
        if (index != null) {
          return commands[index];
        }
        return Scrollbar(
          controller: _scrollController,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _scrollController,
            child: Wrap(spacing: 6, runSpacing: 4, children: commands),
          ),
        );
      },
    );
    if (widget.commandIndex != null) return content;
    return AutoPanel(
      title: 'COMMANDS',
      icon: Icons.gamepad,
      shrinkWrap: widget.shrinkWrap,
      trailing: status == null && !showMissing && !showRefresh
          ? null
          : Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (status != null)
                    Flexible(
                      child: Tooltip(
                        message: status,
                        child: Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: CockpitPalette.of(context)
                                .mutedColor(const Color(0xFFA6BAC3)),
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  if (showMissing)
                    const Tooltip(
                      message: 'Required action unavailable',
                      child: Icon(
                        Icons.warning_amber,
                        size: 16,
                        color: Color(0xFFF2A65A),
                      ),
                    ),
                  if (showRefresh)
                    IconButton(
                      tooltip: 'Refresh actions',
                      onPressed: widget.onRefresh,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                      icon: const Icon(Icons.refresh, size: 18),
                    ),
                ],
              ),
            ),
      child: content,
    );
  }
}

class _HoldToConfirmButton extends StatefulWidget {
  const _HoldToConfirmButton({
    required this.label,
    required this.child,
    required this.onConfirmed,
    required this.onShortTap,
  });

  final String label;
  final Widget child;
  final VoidCallback? onConfirmed;
  final VoidCallback onShortTap;

  @override
  State<_HoldToConfirmButton> createState() => _HoldToConfirmButtonState();
}

class _HoldToConfirmButtonState extends State<_HoldToConfirmButton>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _progress;
  final FocusNode _focusNode = FocusNode();
  int? _pointer;
  Offset? _pointerOrigin;
  LogicalKeyboardKey? _key;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _progress = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..addListener(_onProgress);
  }

  @override
  void didUpdateWidget(covariant _HoldToConfirmButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onConfirmed == null) _cancelHold();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _cancelHold();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _progress.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startHold() {
    _completed = false;
    _progress.forward(from: 0);
  }

  void _cancelHold() {
    _pointer = null;
    _pointerOrigin = null;
    _key = null;
    _progress.stop();
    _progress.value = 0;
  }

  void _onProgress() {
    if (_progress.value >= 1 &&
        !_completed &&
        (_pointer != null || _key != null) &&
        widget.onConfirmed != null) {
      _completed = true;
      widget.onConfirmed!();
    }
  }

  void _onPointerDown(PointerDownEvent event) {
    if (widget.onConfirmed == null ||
        _pointer != null ||
        _key != null ||
        event.buttons & kPrimaryButton == 0) {
      return;
    }
    _pointer = event.pointer;
    _pointerOrigin = event.position;
    _startHold();
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    final size = context.size;
    if ((event.position - _pointerOrigin!).distance > kTouchSlop ||
        size == null ||
        !(Offset.zero & size).contains(event.localPosition)) {
      _cancelHold();
    }
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.space &&
        key != LogicalKeyboardKey.enter &&
        key != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    if (widget.onConfirmed == null) return KeyEventResult.ignored;
    if (event is KeyDownEvent && _key == null && _pointer == null) {
      _key = key;
      _startHold();
    } else if (event is KeyUpEvent && _key == key) {
      if (!_completed) widget.onShortTap();
      _cancelHold();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      hint: 'Hold for 2 seconds to activate',
      child: Focus(
        focusNode: _focusNode,
        canRequestFocus: widget.onConfirmed != null,
        onFocusChange: (focused) {
          if (!focused) _cancelHold();
        },
        onKeyEvent: _onKeyEvent,
        child: ExcludeFocus(
          child: Listener(
            onPointerDown: _onPointerDown,
            onPointerMove: _onPointerMove,
            onPointerUp: (event) {
              if (event.pointer == _pointer) _cancelHold();
            },
            onPointerCancel: (event) {
              if (event.pointer == _pointer) _cancelHold();
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                OutlinedButton(
                  style: _flightCommandStyle(),
                  onPressed: widget.onConfirmed == null
                      ? null
                      : () {
                          if (!_completed) widget.onShortTap();
                        },
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      widget.child,
                      const Text('HOLD 2S', style: TextStyle(fontSize: 8)),
                    ],
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipPath(
                      clipper: const ShapeBorderClipper(
                        shape: _flightCommandShape,
                      ),
                      child: AnimatedBuilder(
                        animation: _progress,
                        builder: (context, child) => Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            key: ValueKey('hold-progress-${widget.label}'),
                            widthFactor: _progress.value,
                            heightFactor: 1,
                            child: child,
                          ),
                        ),
                        child: ColoredBox(
                          color: CockpitPalette.of(context).accent
                              .withValues(alpha: 0.3),
                        ),
                      ),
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
