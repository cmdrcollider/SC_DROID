import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../telemetry_formatters.dart';
import 'auto_dashboard_panels.dart';
import 'vehicle_controls.dart';

/// Owns the shared action lock and telemetry confirmation for a group of
/// individually positioned [CompactPowerButton]s.
class CompactPowerScope extends StatefulWidget {
  const CompactPowerScope({
    super.key,
    required this.frame,
    required this.pilot,
    required this.actions,
    required this.builder,
    this.loading = false,
    this.error,
    this.onTrigger,
  });

  final TelemetryStreamResponse frame;
  final bool pilot;
  final List<TriggerableAction> actions;
  final bool loading;
  final String? error;
  final AutoActionCallback? onTrigger;
  final Widget Function(BuildContext context, CompactPowerState power) builder;

  @override
  State<CompactPowerScope> createState() => _CompactPowerScopeState();
}

class _CompactPowerScopeState extends State<CompactPowerScope> {
  late final CompactPowerState _power;

  @override
  void initState() {
    super.initState();
    _power = CompactPowerState._(widget, (message) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    });
  }

  @override
  void didUpdateWidget(covariant CompactPowerScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    _power._update(widget);
  }

  @override
  void dispose() {
    _power.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _power,
    builder: (context, _) => widget.builder(context, _power),
  );
}

/// State shared by all controls built within one [CompactPowerScope].
class CompactPowerState extends ChangeNotifier {
  CompactPowerState._(this._config, this._report);

  CompactPowerScope _config;
  final void Function(String) _report;
  bool _disposed = false;
  bool busy = false;
  String? status;
  bool failed = false;
  bool? _thrusterTarget;
  Timer? _thrusterTimeout;

  bool get thrusterPending => _thrusterTarget != null;

  void _update(CompactPowerScope config) {
    _config = config;
    final frame = config.frame;
    if (_thrusterTarget != null &&
        frame.hasVehicle() &&
        frame.vehicle.hasState() &&
        frame.vehicle.state.hasPower() &&
        frame.vehicle.state.power.engines == _thrusterTarget) {
      _clearThrusterTarget();
      if (!busy) status = 'Thruster power updated';
    }
  }

  void _clearThrusterTarget() {
    _thrusterTimeout?.cancel();
    _thrusterTimeout = null;
    _thrusterTarget = null;
  }

  Future<void> _trigger(
    TriggerableAction action, {
    bool? thrusterTarget,
  }) async {
    final onTrigger = _config.onTrigger;
    if (busy || onTrigger == null) return;
    busy = true;
    if (thrusterTarget != null) _thrusterTarget = thrusterTarget;
    status = 'Sending ${action.actionName}...';
    failed = false;
    notifyListeners();
    try {
      final response = await onTrigger(action, 0);
      if (_disposed) return;
      final responseStatus = telemetryEnumName(response.status);
      final message =
          '${action.actionName}: $responseStatus'
          '${response.message.isEmpty ? '' : ': ${response.message}'}';
      failed =
          response.status !=
          TriggerGameActionStatus.TRIGGER_GAME_ACTION_STATUS_OK;
      status = message;
      if (failed && thrusterTarget != null) _clearThrusterTarget();
      if (failed) {
        _report(message);
      } else if (thrusterTarget != null && _thrusterTarget != null) {
        status = 'Waiting for thruster telemetry...';
        _thrusterTimeout = Timer(const Duration(seconds: 20), () {
          if (_disposed || _thrusterTarget == null) return;
          const message = 'Thruster state did not update; check telemetry.';
          _clearThrusterTarget();
          status = message;
          failed = true;
          notifyListeners();
          _report(message);
        });
      }
    } catch (error) {
      if (_disposed) return;
      final message = 'Power action failed: $error';
      status = message;
      failed = true;
      if (thrusterTarget != null) _clearThrusterTarget();
      _report(message);
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _clearThrusterTarget();
    super.dispose();
  }
}

/// The compact Adapt power indicator/action, without fixed sizing.
class CompactPowerButton extends StatelessWidget {
  const CompactPowerButton({
    super.key,
    required this.controlId,
    required this.power,
  });

  final String controlId;
  final CompactPowerState power;

  @override
  Widget build(BuildContext context) {
    final config = power._config;
    final frame = config.frame;
    final vehicle = frame.hasVehicle() && frame.vehicle.hasState()
        ? frame.vehicle.state
        : null;
    final telemetry = vehicle?.hasPower() == true ? vehicle!.power : null;
    final actionable =
        controlId == 'powerplants' ||
        controlId == 'engines' ||
        controlId == 'power-weapons' ||
        controlId == 'shield-generators';
    final targetOn = telemetry == null
        ? null
        : controlId == 'powerplants'
        ? !telemetry.powerplants
        : controlId == 'engines'
        ? !telemetry.engines
        : controlId == 'power-weapons'
        ? !telemetry.weapons
        : controlId == 'shield-generators'
        ? !(telemetry.shieldGenerators && telemetry.shieldEmitters)
        : null;
    final system = controlId == 'power-weapons' ? 'weapons' : 'shields';
    final actionName = targetOn == null
        ? null
        : controlId == 'powerplants'
        ? 'v_power_set_${targetOn ? 'on' : 'off'}'
        : controlId == 'engines'
        ? 'v_power_toggle_thrusters'
        : 'v_power_set_${system}_${targetOn ? 'on' : 'off'}';
    TriggerableAction? action;
    for (final candidate in config.actions) {
      if (candidate.actionName == actionName) {
        action = candidate;
        break;
      }
    }
    final available =
        actionable &&
        config.pilot &&
        telemetry != null &&
        !config.loading &&
        config.error == null &&
        !power.busy &&
        (controlId != 'engines' || !power.thrusterPending) &&
        config.onTrigger != null &&
        action != null;
    final hint = !actionable
        ? null
        : config.error != null
        ? 'Action list failed: ${config.error}'
        : !available
        ? 'Power action unavailable'
        : controlId == 'powerplants'
        ? targetOn!
              ? 'Turn on ship power; some subsystems may remain off'
              : 'Turn off ship power and its subsystems'
        : controlId == 'shield-generators'
        ? 'Turn ${targetOn! ? 'on' : 'off'} shield generators and emitters'
        : controlId == 'engines'
        ? 'Turn ${targetOn! ? 'on' : 'off'} thruster power'
        : 'Turn ${targetOn! ? 'on' : 'off'} weapon power';
    return VehicleControlCard(
      controlId: controlId,
      frame: frame,
      compactPower: true,
      compactPowerActionable: actionable,
      onCompactPowerPressed: available
          ? () => power._trigger(
              action!,
              thrusterTarget: controlId == 'engines' ? targetOn : null,
            )
          : null,
      compactPowerActionHint: hint,
    );
  }
}

/// Optional status indicator for the shared action state.
class CompactPowerStatus extends StatelessWidget {
  const CompactPowerStatus({super.key, required this.power});

  final CompactPowerState power;

  @override
  Widget build(BuildContext context) => power.status == null
      ? const SizedBox.shrink()
      : Tooltip(
          message: power.status!,
          child: Icon(
            power.busy
                ? Icons.hourglass_empty
                : power.failed
                ? Icons.error_outline
                : Icons.check_circle_outline,
            size: 15,
            color: power.failed
                ? const Color(0xFFEF5A67)
                : CockpitPalette.of(context).accent,
          ),
        );
}
