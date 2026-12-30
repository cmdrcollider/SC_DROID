import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../../../generated/sc/game/telemetry/v1/types.pb.dart';
import '../telemetry_formatters.dart';
import '../dashboard_widget_sizing.dart';
import 'telemetry_vitals_widgets.dart';
import 'auto_dashboard_panels.dart';
import 'dashboard_mode_switch.dart';
import 'first_person_dashboard.dart' show MissionPanel;
import 'flight_instrument_tile.dart';
import 'compact_power_controls.dart';
import 'vehicle_controls.dart';

typedef FlightDesignerCallback = VoidCallback;
typedef FlightFirstPersonCallback = VoidCallback;

const _powerControls = [
  'powerplants',
  'engines',
  'power-weapons',
  'coolers',
  'life-support',
  'gravity-generators',
  'power-sensors',
  'shield-generators',
  'shield-emitter',
];

const _autoFlightSystemsHeight = 230.0;

double _autoShipSystemsHeight(double width) {
  // Match the compact panel's insets, six reading rows, and narrow graphic.
  final contentWidth = math.max(0.0, width - 26);
  final graphicHeight = contentWidth < 220
      ? math.min(110.0, contentWidth * 0.34) + 8
      : 0.0;
  return 220 + graphicHeight;
}

class FlightTelemetryDashboard extends StatefulWidget {
  const FlightTelemetryDashboard({
    super.key,
    required this.frame,
    this.onOpenDesigner,
    this.onOpenFirstPerson,
    this.onModeChanged,
    this.selectedMode = DashboardMode.flight,
    this.actions = const [],
    this.loadingActions = false,
    this.actionError,
    this.onRefreshActions,
    this.onTriggerAutoAction,
    this.showModeControls = true,
    this.powerState,
    this.weaponSettingsController,
  });

  final TelemetryStreamResponse frame;
  final FlightDesignerCallback? onOpenDesigner;
  final FlightFirstPersonCallback? onOpenFirstPerson;
  final ValueChanged<DashboardMode>? onModeChanged;
  final DashboardMode selectedMode;
  final List<TriggerableAction> actions;
  final bool loadingActions;
  final String? actionError;
  final VoidCallback? onRefreshActions;
  final AutoActionCallback? onTriggerAutoAction;
  final bool showModeControls;
  final CompactPowerState? powerState;
  final WeaponSettingsController? weaponSettingsController;

  @override
  State<FlightTelemetryDashboard> createState() =>
      _FlightTelemetryDashboardState();
}

class _FlightTelemetryDashboardState extends State<FlightTelemetryDashboard> {
  bool _showFlightSystems = false;

  Widget _powerPanel(CompactPowerState power) => _ShipPowerPanel(power: power);

  Widget _flightPanel(
    TelemetryStreamResponse frame,
    VehicleFlightInstruments? instruments,
  ) {
    if (widget.selectedMode == DashboardMode.auto) {
      return _FlightCorePanel(
        frame: frame,
        instruments: instruments,
        showSystems: true,
        movePowerControls: true,
      );
    }
    final navigation = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Previous flight panel',
          onPressed: _showFlightSystems
              ? () => setState(() => _showFlightSystems = false)
              : null,
          icon: const Icon(Icons.chevron_left),
          iconSize: 20,
          visualDensity: VisualDensity.compact,
        ),
        IconButton(
          tooltip: 'Next flight panel',
          onPressed: _showFlightSystems
              ? null
              : () => setState(() => _showFlightSystems = true),
          icon: const Icon(Icons.chevron_right),
          iconSize: 20,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
    return _FlightCorePanel(
      frame: frame,
      instruments: instruments,
      showSystems: _showFlightSystems,
      navigation: navigation,
    );
  }

  Widget _quantumTravelPanel(VehicleState? vehicle) => AutoQuantumTravelPanel(
    travel: vehicle?.hasQuantumTravel() == true ? vehicle!.quantumTravel : null,
  );

  @override
  Widget build(BuildContext context) {
    final frame = widget.frame;
    final actor = frame.hasActor() ? frame.actor : null;
    final autoPilot =
        widget.selectedMode == DashboardMode.auto &&
        actor?.hasState() == true &&
        actor!.state.locomotion ==
            ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED &&
        actor.state.crewRole == ActorCrewRole.ACTOR_CREW_ROLE_PILOT;
    if (widget.powerState case final power?) {
      return _buildDashboard(context, power, autoPilot);
    }
    return CompactPowerScope(
      frame: frame,
      pilot: autoPilot,
      actions: widget.actions,
      loading: widget.loadingActions,
      error: widget.actionError,
      onTrigger: widget.onTriggerAutoAction,
      builder: (context, power) => _buildDashboard(context, power, autoPilot),
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    CompactPowerState power,
    bool autoPilot,
  ) {
    final frame = widget.frame;
    final actor = frame.hasActor() ? frame.actor : null;
    final auto = widget.selectedMode == DashboardMode.auto;
    final vehicle = frame.hasVehicle() && frame.vehicle.hasState()
        ? frame.vehicle.state
        : null;
    final instruments =
        vehicle?.hasFlight() == true && vehicle!.flight.hasInstruments()
        ? vehicle.flight.instruments
        : null;

    return Container(
      color: CockpitPalette.of(context).background,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RepaintBoundary(
            child: auto
                ? AutoStatusStrip(
                    frame: frame,
                    onOpenDesigner: widget.onOpenDesigner,
                    showModeControls: widget.showModeControls,
                    onModeChanged: (mode) {
                      if (widget.onModeChanged != null) {
                        widget.onModeChanged!(mode);
                      } else if (mode == DashboardMode.person) {
                        widget.onOpenFirstPerson?.call();
                      }
                    },
                  )
                : _StatusStrip(
                    frame: frame,
                    onOpenDesigner: widget.onOpenDesigner,
                    onOpenFirstPerson: widget.onOpenFirstPerson,
                    onModeChanged: widget.onModeChanged,
                    selectedMode: widget.selectedMode,
                    showModeControls: widget.showModeControls,
                  ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                final rightColumnWidth = (constraints.maxWidth - 20) * 4 / 15;
                final minHeight = autoPilot
                    ? math.max(
                        490.0,
                        _autoShipSystemsHeight(rightColumnWidth) +
                            96 +
                            112 +
                            30 +
                            50,
                      )
                    : (auto ? 520.0 : 368.0);
                return wide
                    ? SingleChildScrollView(
                        child: SizedBox(
                          height: constraints.maxHeight < minHeight
                              ? minHeight
                              : constraints.maxHeight,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 4,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (auto) ...[
                                      SizedBox(
                                        height: 100,
                                        child: AutoIdentityPanel(actor: actor),
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                    Expanded(
                                      child: RepaintBoundary(
                                        child: _VitalsPanel(
                                          actor: actor,
                                          compact:
                                              widget.selectedMode ==
                                              DashboardMode.auto,
                                        ),
                                      ),
                                    ),
                                    if (auto) ...[
                                      const SizedBox(height: 10),
                                      AutoLocationPanel(actor: actor),
                                    ],
                                    if (autoPilot) ...[
                                      const SizedBox(height: 10),
                                      RepaintBoundary(
                                        child: _quantumTravelPanel(vehicle),
                                      ),
                                    ],
                                    if (widget.selectedMode !=
                                        DashboardMode.auto) ...[
                                      const SizedBox(height: 10),
                                      RepaintBoundary(
                                        child: _FlightEnvironmentPanel(
                                          environment: actor?.environment,
                                          gravity:
                                              actor?.vitals.hasGravity() == true
                                              ? actor!.vitals.gravity
                                              : null,
                                          pressure:
                                              actor?.vitals.hasPressure() ==
                                                  true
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
                                flex: 7,
                                child: Column(
                                  children: [
                                    if (autoPilot)
                                      SizedBox(
                                        height: _autoFlightSystemsHeight,
                                        child: RepaintBoundary(
                                          child: _flightPanel(
                                            frame,
                                            instruments,
                                          ),
                                        ),
                                      )
                                    else
                                      Expanded(
                                        child: RepaintBoundary(
                                          child: _flightPanel(
                                            frame,
                                            instruments,
                                          ),
                                        ),
                                      ),
                                    if (autoPilot) ...[
                                      const SizedBox(height: 10),
                                      _commandsPanel(vehicle),
                                      const SizedBox(height: 10),
                                      Expanded(
                                        child: MissionPanel(actor: actor),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 4,
                                child: LayoutBuilder(
                                  builder: (context, columnConstraints) =>
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (autoPilot)
                                            SizedBox(
                                              height: _autoShipSystemsHeight(
                                                columnConstraints.maxWidth,
                                              ),
                                              child: RepaintBoundary(
                                                child: _ShipSystemsPanel(
                                                  vehicle: vehicle,
                                                  compact: true,
                                                ),
                                              ),
                                            )
                                          else
                                            Expanded(
                                              child: RepaintBoundary(
                                                child: _ShipSystemsPanel(
                                                  vehicle: vehicle,
                                                  compact: auto,
                                                ),
                                              ),
                                            ),
                                          const SizedBox(height: 10),
                                          SizedBox(
                                            height: auto ? 96 : 156,
                                            child: RepaintBoundary(
                                              child: _ShipSubsystemsPanel(
                                                vehicle: vehicle,
                                                compact: auto,
                                              ),
                                            ),
                                          ),
                                          if (auto) ...[
                                            const SizedBox(height: 10),
                                            SizedBox(
                                              height: 112,
                                              child: _powerPanel(power),
                                            ),
                                          ],
                                          if (autoPilot) ...[
                                            const SizedBox(height: 10),
                                            Expanded(
                                              child: AutoWeaponsPanel(
                                                controller: widget
                                                    .weaponSettingsController,
                                                weapons: frame.hasWeapons()
                                                    ? frame.weapons
                                                    : null,
                                                actions: widget.actions,
                                                loading: widget.loadingActions,
                                                error: widget.actionError,
                                                onTrigger:
                                                    widget.onTriggerAutoAction,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView(
                        children: [
                          if (auto) ...[
                            SizedBox(
                              height: 100,
                              child: AutoIdentityPanel(actor: actor),
                            ),
                            const SizedBox(height: 10),
                          ],
                          SizedBox(
                            height: widget.selectedMode == DashboardMode.auto
                                ? (constraints.maxHeight * 0.4).clamp(
                                    120.0,
                                    310.0,
                                  )
                                : 340,
                            child: _VitalsPanel(
                              actor: actor,
                              compact:
                                  widget.selectedMode == DashboardMode.auto,
                            ),
                          ),
                          if (auto) ...[
                            const SizedBox(height: 10),
                            AutoLocationPanel(actor: actor),
                          ],
                          if (autoPilot) ...[
                            const SizedBox(height: 10),
                            RepaintBoundary(
                              child: _quantumTravelPanel(vehicle),
                            ),
                          ],
                          if (widget.selectedMode != DashboardMode.auto) ...[
                            const SizedBox(height: 10),
                            _FlightEnvironmentPanel(
                              environment: actor?.environment,
                              gravity: actor?.vitals.hasGravity() == true
                                  ? actor!.vitals.gravity
                                  : null,
                              pressure: actor?.vitals.hasPressure() == true
                                  ? actor!.vitals.pressure
                                  : null,
                            ),
                          ],
                          const SizedBox(height: 10),
                          SizedBox(
                            height: autoPilot
                                ? _autoFlightSystemsHeight
                                : widget.selectedMode == DashboardMode.auto
                                ? 260
                                : 440,
                            child: _flightPanel(frame, instruments),
                          ),
                          if (autoPilot) ...[
                            const SizedBox(height: 10),
                            _commandsPanel(vehicle),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: (constraints.maxHeight * 0.3).clamp(
                                100.0,
                                224.0,
                              ),
                              child: MissionPanel(actor: actor),
                            ),
                          ],
                          const SizedBox(height: 10),
                          if (autoPilot)
                            LayoutBuilder(
                              builder: (context, panelConstraints) => SizedBox(
                                height: _autoShipSystemsHeight(
                                  panelConstraints.maxWidth,
                                ),
                                child: _ShipSystemsPanel(
                                  vehicle: vehicle,
                                  compact: true,
                                ),
                              ),
                            )
                          else
                            SizedBox(
                              height: 330,
                              child: _ShipSystemsPanel(
                                vehicle: vehicle,
                                compact: auto,
                              ),
                            ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: auto ? 96 : 156,
                            child: _ShipSubsystemsPanel(
                              vehicle: vehicle,
                              compact: auto,
                            ),
                          ),
                          if (auto) ...[
                            const SizedBox(height: 10),
                            SizedBox(height: 112, child: _powerPanel(power)),
                          ],
                          if (autoPilot) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              height: (constraints.maxHeight * 0.3).clamp(
                                100.0,
                                220.0,
                              ),
                              child: AutoWeaponsPanel(
                                controller: widget.weaponSettingsController,
                                weapons: frame.hasWeapons()
                                    ? frame.weapons
                                    : null,
                                actions: widget.actions,
                                loading: widget.loadingActions,
                                error: widget.actionError,
                                onTrigger: widget.onTriggerAutoAction,
                              ),
                            ),
                          ],
                        ],
                      );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _commandsPanel(VehicleState? vehicle) => AutoFlightCommandsPanel(
    vehicle: vehicle,
    actions: widget.actions,
    loading: widget.loadingActions,
    error: widget.actionError,
    onRefresh: widget.onRefreshActions,
    onTrigger: widget.onTriggerAutoAction,
    shrinkWrap: true,
  );
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.frame,
    required this.onOpenDesigner,
    required this.onOpenFirstPerson,
    required this.onModeChanged,
    required this.selectedMode,
    required this.showModeControls,
  });

  final TelemetryStreamResponse frame;
  final VoidCallback? onOpenDesigner;
  final VoidCallback? onOpenFirstPerson;
  final ValueChanged<DashboardMode>? onModeChanged;
  final DashboardMode selectedMode;
  final bool showModeControls;

  @override
  Widget build(BuildContext context) {
    final game = frame.hasGame() ? frame.game : null;
    final debug = game?.hasDebug() == true ? game!.debug : null;
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: CockpitPalette.of(context).header,
        borderRadius: BorderRadius.circular(CockpitPalette.of(context).radius),
        border: Border.all(color: CockpitPalette.of(context).border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 1050;
          return Row(
            children: [
              Icon(
                Icons.sports_esports,
                color: CockpitPalette.of(context).accent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatusLabel(
                  label: 'STATE',
                  value: game == null
                      ? 'UNAVAILABLE'
                      : telemetryEnumName(game.state),
                ),
              ),
              if (!compact) ...[
                _StatusLabel(
                  label: 'MODE',
                  value: game?.gameMode.isNotEmpty == true
                      ? game!.gameMode
                      : 'UNKNOWN',
                  alignRight: true,
                ),
                const SizedBox(width: 18),
                _StatusLabel(
                  label: 'FPS',
                  value: debug == null ? '--' : debug.fps.toStringAsFixed(1),
                  alignRight: true,
                ),
                const SizedBox(width: 18),
                _StatusLabel(
                  label: 'FRAME',
                  value: debug == null
                      ? '--'
                      : '${debug.frameTimeMs.toStringAsFixed(1)} ms',
                  alignRight: true,
                ),
              ],
              if (showModeControls) ...[
                const SizedBox(width: 12),
                DashboardModeSwitch(
                  selected: selectedMode,
                  compact: constraints.maxWidth < 560,
                  onChanged: (mode) {
                    if (onModeChanged != null) {
                      onModeChanged!(mode);
                    } else if (mode == DashboardMode.person) {
                      onOpenFirstPerson?.call();
                    }
                  },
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
            ],
          );
        },
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({
    required this.label,
    required this.value,
    this.alignRight = false,
  });

  final String label;
  final String value;
  final bool alignRight;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: alignRight
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: CockpitPalette.of(context).muted,
            fontSize: 9,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: CockpitPalette.of(context).telemetryColor(Colors.white),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _FlightEnvironmentPanel extends StatelessWidget {
  const _FlightEnvironmentPanel({
    required this.environment,
    this.gravity,
    this.pressure,
  });

  final ActorEnvironment? environment;
  final double? gravity;
  final double? pressure;

  @override
  Widget build(BuildContext context) {
    return _CockpitPanel(
      title: 'ENVIRONMENT',
      icon: Icons.wb_sunny,
      minHeight: 0,
      shrinkWrap: true,
      child: TelemetryEnvironmentPanel(
        environment: environment,
        gravity: gravity,
        pressure: pressure,
      ),
    );
  }
}

class _VitalsPanel extends StatelessWidget {
  const _VitalsPanel({required this.actor, required this.compact});

  final ActorFrame? actor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return _CockpitPanel(
        title: 'BIO / ENV',
        icon: Icons.favorite,
        minHeight: 0,
        child: CompactVitalsGrid(
          vitals: actor?.hasVitals() == true ? actor!.vitals : null,
          environment: actor?.hasEnvironment() == true
              ? actor!.environment
              : null,
        ),
      );
    }
    final vitals = actor?.vitals;
    final state = actor?.state;
    final name = state?.playerName.isNotEmpty == true
        ? state!.playerName
        : 'UNKNOWN OPERATIVE';
    return _CockpitPanel(
      title: 'BIO / VITALS',
      icon: Icons.favorite,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  children: [
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: CockpitPalette.of(context)
                            .telemetryColor(Colors.white),
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TelemetryVitalGauge(
                      label: 'HEALTH',
                      icon: Icons.favorite,
                      value: vitals?.hasHealth() == true
                          ? vitals!.health.current
                          : 0,
                      max: vitals?.hasHealth() == true
                          ? vitals!.health.max
                          : 100,
                      color: const Color(0xFFEF5A67),
                    ),
                    TelemetryVitalGauge(
                      label: 'OXYGEN',
                      icon: Icons.air,
                      value: vitals?.hasOxygen() == true
                          ? vitals!.oxygen.current
                          : 0,
                      max: vitals?.hasOxygen() == true
                          ? vitals!.oxygen.max
                          : 100,
                      color: const Color(0xFF55C8F2),
                    ),
                    TelemetryVitalGauge(
                      label: 'HUNGER',
                      icon: Icons.restaurant,
                      value: vitals?.hasHunger() == true
                          ? vitals!.hunger.current
                          : 0,
                      max: vitals?.hasHunger() == true
                          ? vitals!.hunger.max
                          : 100,
                      color: const Color(0xFFF2A65A),
                    ),
                    TelemetryVitalGauge(
                      label: 'THIRST',
                      icon: Icons.water_drop,
                      value: vitals?.hasThirst() == true
                          ? vitals!.thirst.current
                          : 0,
                      max: vitals?.hasThirst() == true
                          ? vitals!.thirst.max
                          : 100,
                      color: const Color(0xFF66A7FF),
                    ),
                    TelemetryIntoxicationBar(
                      level: vitals?.intoxicationLevel ?? 0,
                    ),
                  ],
                ),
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
        ),
      ),
    );
  }
}

class _CockpitPanel extends StatelessWidget {
  const _CockpitPanel({
    required this.title,
    required this.icon,
    required this.child,
    this.navigation,
    this.minHeight = 260,
    this.titleTooltip,
    this.shrinkWrap = false,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? navigation;
  final double minHeight;
  final String? titleTooltip;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) => AutoPanel(
    title: title,
    icon: icon,
    trailing: navigation,
    minHeight: minHeight,
    titleTooltip: titleTooltip,
    shrinkWrap: shrinkWrap,
    cockpitStyle: true,
    child: child,
  );
}

class _FlightCorePanel extends StatelessWidget {
  const _FlightCorePanel({
    required this.frame,
    required this.instruments,
    required this.showSystems,
    this.navigation,
    this.movePowerControls = false,
  });

  final TelemetryStreamResponse frame;
  final VehicleFlightInstruments? instruments;
  final bool showSystems;
  final Widget? navigation;
  final bool movePowerControls;

  @override
  Widget build(BuildContext context) {
    final speed = instruments?.hasSpeed() == true ? instruments!.speed : 0.0;
    final heading = instruments?.hasHeading() == true
        ? instruments!.heading
        : null;
    final vehicle = frame.hasVehicle() && frame.vehicle.hasState()
        ? frame.vehicle.state
        : null;
    final name = vehicle?.name.trim() ?? '';
    final className = vehicle?.className.trim() ?? '';
    final manufacturer = vehicle?.manufacturer.trim() ?? '';
    final displayName = name.isNotEmpty
        ? name
        : className.isNotEmpty
        ? className
        : 'Vehicle unavailable';
    final vehicleInfo = manufacturer.isEmpty
        ? displayName
        : '$displayName / $manufacturer';

    return _CockpitPanel(
      title: movePowerControls
          ? vehicleInfo
          : showSystems
          ? 'FLIGHT SYSTEMS'
          : 'FLIGHT CORE',
      titleTooltip: movePowerControls ? vehicleInfo : null,
      icon: movePowerControls ? Icons.rocket_launch_outlined : Icons.flight,
      navigation: navigation,
      minHeight: movePowerControls ? 0 : 260,
      child: Column(
        children: [
          if (!movePowerControls)
            Tooltip(
              message: vehicleInfo,
              child: Row(
                children: [
                  Icon(
                    Icons.rocket_launch_outlined,
                    size: 14,
                    color: CockpitPalette.of(context).accent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      vehicleInfo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: CockpitPalette.of(context)
                            .mutedColor(const Color(0xFFB7CDD4)),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (!movePowerControls) const SizedBox(height: 8),
          if (!movePowerControls)
            Expanded(
              child: showSystems
                  ? _FlightSystemsContent(frame: frame)
                  : Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: CockpitPalette.of(context).border,
                              width: 8,
                            ),
                          ),
                          child: Container(
                            margin: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: CockpitPalette.of(context).accent,
                                width: 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'VELOCITY',
                                  style: TextStyle(
                                    color: CockpitPalette.of(context).muted,
                                    fontSize: 9,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  speed.toStringAsFixed(0),
                                  style: TextStyle(
                                    color: CockpitPalette.of(context)
                                        .telemetryColor(Colors.white),
                                    fontSize: 46,
                                    height: 1,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -2,
                                  ),
                                ),
                                Text(
                                  'm/s',
                                  style: TextStyle(
                                    color: CockpitPalette.of(context).accent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 18,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: CockpitPalette.of(context).header,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              heading == null
                                  ? 'HDG --'
                                  : 'HDG ${heading.toStringAsFixed(0).padLeft(3, '0')}',
                              style: TextStyle(
                                color: CockpitPalette.of(context).accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final tiles = [
                for (final id in FlightInstrumentTile.controlIds)
                  if ((showSystems || (id != 'heading' && id != 'speed')) &&
                      (movePowerControls || !id.startsWith('flight-')))
                    FlightInstrumentTile(controlId: id, frame: frame),
              ];
              if (showSystems) {
                return Column(
                  children: [
                    for (var row = 0; row < (tiles.length + 3) ~/ 4; row++) ...[
                      if (row > 0) const SizedBox(height: 8),
                      Row(
                        children: [
                          for (
                            var column = 0;
                            column < (row == 2 ? 2 : 4);
                            column++
                          ) ...[
                            if (column > 0) const SizedBox(width: 8),
                            Expanded(child: tiles[row * 4 + column]),
                          ],
                        ],
                      ),
                    ],
                  ],
                );
              }
              final tileWidth = (constraints.maxWidth - 16) / 3;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tile in tiles)
                    SizedBox(width: tileWidth, child: tile),
                ],
              );
            },
          ),
          if (movePowerControls) const Spacer(),
        ],
      ),
    );
  }
}

class _FlightSystemsContent extends StatelessWidget {
  const _FlightSystemsContent({required this.frame});

  final TelemetryStreamResponse frame;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisExtent: 76,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _powerControls.length,
      itemBuilder: (context, index) =>
          VehicleControlCard(controlId: _powerControls[index], frame: frame),
    );
  }
}

List<(String, String, double?)> _shieldFaceReadings(VehicleState? vehicle) {
  final faces = vehicle?.hasShields() == true
      ? vehicle!.shields.faces
      : <double>[];
  return switch (faces.length) {
    0 => [
      ('FWD', 'Forward shield', null),
      ('STBD', 'Starboard shield', null),
      ('AFT', 'Aft shield', null),
      ('PORT', 'Port shield', null),
    ],
    1 => [('BUBBLE', 'Bubble shield', faces[0].clamp(0.0, 1.0))],
    2 => [
      ('FWD', 'Forward shield', faces[0].clamp(0.0, 1.0)),
      ('AFT', 'Aft shield', faces[1].clamp(0.0, 1.0)),
    ],
    4 => [
      ('FWD', 'Forward shield', faces[0].clamp(0.0, 1.0)),
      ('STBD', 'Starboard shield', faces[3].clamp(0.0, 1.0)),
      ('AFT', 'Aft shield', faces[1].clamp(0.0, 1.0)),
      ('PORT', 'Port shield', faces[2].clamp(0.0, 1.0)),
    ],
    _ => [
      for (var index = 0; index < faces.length; index++)
        (
          'FACE ${index + 1}',
          'Shield face ${index + 1}',
          faces[index].clamp(0.0, 1.0),
        ),
    ],
  };
}

Widget _compactSystemGauge(
  String label,
  String name,
  double? value,
  Color color,
) => _CompactSystemReading(
  label: label,
  name: name,
  value: value == null ? '--' : '${(value * 100).round()}%',
  color: color,
  progress: value,
);

/// One reusable Adapt systems reading or shield graphic.
class CompactSystemControl extends StatelessWidget {
  const CompactSystemControl({
    super.key,
    required this.controlId,
    required this.vehicle,
    this.graphicSize,
  });

  final String controlId;
  final VehicleState? vehicle;
  final double? graphicSize;

  @override
  Widget build(BuildContext context) {
    const shieldColor = Color(0xFF55C8F2);
    final faceReadings = _shieldFaceReadings(vehicle);
    final faceCount = vehicle?.hasShields() == true
        ? vehicle!.shields.faces.length
        : 0;
    if (controlId == 'system-shield-graphic') {
      return LayoutBuilder(
        builder: (context, constraints) {
          return _ShieldVisualization(
            faces: switch (faceCount) {
              0 || 1 || 2 || 4 => faceReadings,
              _ => <(String, String, double?)>[],
            },
            color: CockpitPalette.of(context).telemetryColor(shieldColor),
            size: graphicSize ?? math.min(110.0, constraints.maxWidth),
          );
        },
      );
    }
    if (controlId.startsWith('system-face-')) {
      final index = int.parse(controlId.substring('system-face-'.length)) - 1;
      final (label, name, value) = index < faceReadings.length
          ? faceReadings[index]
          : ('FACE ${index + 1}', 'Shield face ${index + 1}', null);
      return _compactSystemGauge(label, name, value, shieldColor);
    }
    final flight =
        vehicle?.hasFlight() == true && vehicle!.flight.hasInstruments()
        ? vehicle!.flight.instruments
        : null;
    final travel = vehicle?.hasQuantumTravel() == true
        ? vehicle!.quantumTravel
        : null;
    final (label, name, value, color) = switch (controlId) {
      'system-shield' => (
        'SHLD',
        'Shields',
        vehicle?.hasShields() == true
            ? vehicle!.shields.level.clamp(0.0, 1.0)
            : null,
        shieldColor,
      ),
      'system-hull' => (
        'HULL',
        'Hull',
        vehicle?.hasHealth() == true ? vehicle!.health.clamp(0.0, 1.0) : null,
        const Color(0xFFEF5A67),
      ),
      'system-hydrogen' => (
        'H2',
        'Hydrogen fuel',
        flight?.hasHydrogenFuel() == true
            ? flight!.hydrogenFuel.clamp(0.0, 1.0)
            : null,
        const Color(0xFF6CE5C1),
      ),
      'system-quantum-fuel' => (
        'QT',
        'Quantum fuel',
        flight?.hasQuantumFuel() == true
            ? flight!.quantumFuel.clamp(0.0, 1.0)
            : null,
        const Color(0xFF9A82FF),
      ),
      'system-boost' => (
        'BOOST',
        'Afterburner reserves',
        flight?.hasBoost() == true
            ? flight!.boost.reserves.clamp(0.0, 1.0)
            : null,
        const Color(0xFFFFA857),
      ),
      'system-spool' => (
        'SPOOL',
        'Quantum spool',
        travel?.spoolRatio.clamp(0.0, 1.0),
        const Color(0xFF9A82FF),
      ),
      'system-calibration' => (
        'CAL',
        'Quantum calibration',
        travel?.calibrationRatio.clamp(0.0, 1.0),
        const Color(0xFF9A82FF),
      ),
      _ => ('', '', null, shieldColor),
    };
    if (controlId == 'system-master') {
      final mode = vehicle?.hasMasterMode() == true
          ? telemetryEnumName(vehicle!.masterMode.mode)
                .replaceAll('VEHICLE_MASTER_MODE_', '')
          : 'UNAVAILABLE';
      return _CompactSystemReading(
        label: 'MASTER',
        name: 'Master mode',
        value: mode,
        color: CockpitPalette.of(context).muted,
      );
    }
    return _compactSystemGauge(label, name, value, color);
  }
}

class _ShipSystemsPanel extends StatelessWidget {
  const _ShipSystemsPanel({required this.vehicle, this.compact = false});

  final VehicleState? vehicle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final shield = vehicle?.hasShields() == true
        ? vehicle!.shields.level.clamp(0.0, 1.0)
        : null;
    final health = vehicle?.hasHealth() == true
        ? vehicle!.health.clamp(0.0, 1.0)
        : null;
    double? hydrogen;
    double? quantumFuel;
    double? afterburnerReserves;
    final state = vehicle;
    if (state != null && state.hasFlight() && state.flight.hasInstruments()) {
      if (!compact || state.flight.instruments.hasHydrogenFuel()) {
        hydrogen = state.flight.instruments.hydrogenFuel.clamp(0.0, 1.0);
      }
      if (state.flight.instruments.hasQuantumFuel()) {
        quantumFuel = state.flight.instruments.quantumFuel.clamp(0.0, 1.0);
      }
      if (state.flight.instruments.hasBoost()) {
        afterburnerReserves = state.flight.instruments.boost.reserves.clamp(
          0.0,
          1.0,
        );
      }
    }
    final masterMode = vehicle?.hasMasterMode() == true
        ? telemetryEnumName(vehicle!.masterMode.mode)
        : 'UNAVAILABLE';
    if (compact) {
      final faceReadings = _shieldFaceReadings(vehicle);

      return _CockpitPanel(
        title: 'SYSTEMS',
        icon: Icons.memory,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final graphicWidth = math.min(110.0, constraints.maxWidth * 0.34);
            final graphic = CompactSystemControl(
              controlId: 'system-shield-graphic',
              vehicle: vehicle,
              graphicSize: graphicWidth,
            );
            Widget reading(String id) =>
                CompactSystemControl(controlId: id, vehicle: vehicle);
            final left = Column(
              children: [
                reading('system-shield'),
                for (final (label, name, value) in faceReadings)
                  _compactSystemGauge(
                    label,
                    name,
                    value,
                    const Color(0xFF55C8F2),
                  ),
                reading('system-hull'),
              ],
            );
            final right = Column(
              children: [
                reading('system-hydrogen'),
                reading('system-quantum-fuel'),
                reading('system-boost'),
                reading('system-master'),
                reading('system-spool'),
                reading('system-calibration'),
              ],
            );
            final narrow = constraints.maxWidth < 220;
            return SingleChildScrollView(
              child: Column(
                children: [
                  if (narrow) ...[
                    Center(child: graphic),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: left),
                      if (!narrow) ...[
                        const SizedBox(width: 6),
                        Padding(
                          padding: const EdgeInsets.only(top: 18),
                          child: graphic,
                        ),
                        const SizedBox(width: 6),
                      ] else
                        const SizedBox(width: 10),
                      Expanded(child: right),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    return _CockpitPanel(
      title: 'SHIP SYSTEMS',
      icon: Icons.memory,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const masterHeight = 42.0;
          final fits =
              constraints.maxHeight >=
              5 * _SystemGauge.totalHeight + masterHeight;
          final content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: fits ? MainAxisSize.max : MainAxisSize.min,
            children: [
              _SystemGauge(
                label: 'SHIELDS',
                icon: Icons.shield,
                value: shield,
                color: const Color(0xFF55C8F2),
              ),
              _SystemGauge(
                label: 'HULL',
                icon: Icons.health_and_safety,
                value: health,
                color: const Color(0xFFEF5A67),
              ),
              _SystemGauge(
                label: 'HYDROGEN',
                icon: Icons.local_gas_station,
                value: hydrogen,
                color: const Color(0xFF6CE5C1),
              ),
              _SystemGauge(
                label: 'QUANTUM FUEL',
                icon: Icons.propane,
                value: quantumFuel,
                color: const Color(0xFF9A82FF),
              ),
              _SystemGauge(
                key: const ValueKey('afterburner-reserves-gauge'),
                label: 'AFTERBURNER RESERVES',
                icon: Icons.rocket_launch,
                value: afterburnerReserves,
                color: const Color(0xFFFFA857),
              ),
              if (fits) const Spacer(),
              Container(
                height: masterHeight,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: CockpitPalette.of(context).tile,
                  borderRadius: BorderRadius.circular(
                    CockpitPalette.of(context).radius,
                  ),
                  border: Border.all(color: CockpitPalette.of(context).border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.tune,
                      size: 16,
                      color: CockpitPalette.of(context).muted,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'MASTER',
                      style: TextStyle(
                        color: CockpitPalette.of(context).muted,
                        fontSize: 8,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      masterMode.replaceAll('VEHICLE_MASTER_MODE_', ''),
                      style: TextStyle(
                        color: CockpitPalette.of(context)
                            .telemetryColor(Colors.white),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
          return fits ? content : SingleChildScrollView(child: content);
        },
      ),
    );
  }
}

class _ShieldVisualization extends StatelessWidget {
  const _ShieldVisualization({
    required this.faces,
    required this.color,
    required this.size,
  });

  final List<(String, String, double?)> faces;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final description = faces.isEmpty
        ? 'Shield visualization unavailable'
        : 'Shield visualization: ${faces.map((face) => '${face.$2} ${face.$3 == null ? 'unavailable' : '${(face.$3! * 100).round()}%'}').join(', ')}';
    return Semantics(
      label: description,
      child: Tooltip(
        message: description,
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            key: const ValueKey('shield-visualization'),
            painter: _ShieldVisualizationPainter(
              values: [for (final face in faces) face.$3],
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}

class _ShieldVisualizationPainter extends CustomPainter {
  const _ShieldVisualizationPainter({
    required this.values,
    required this.color,
  });

  final List<double?> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * 0.37;
    final ring = Rect.fromCircle(center: center, radius: radius);

    canvas.save();
    canvas.translate(0, size.height * 0.11);
    canvas.scale(1, 0.78);
    canvas.drawCircle(
      center,
      radius * 0.91,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.5),
          colors: [
            color.withValues(alpha: 0.25),
            color.withValues(alpha: 0.04),
          ],
        ).createShader(ring),
    );

    final track = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.1;
    final depth = Paint()
      ..color = color.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = track.strokeWidth;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = track.strokeWidth;
    final count = values.isEmpty ? 4 : values.length;
    final sector = 2 * math.pi / count;
    final sweep = sector - 0.14;
    for (var index = 0; index < count; index++) {
      final start = -math.pi / 2 - sector / 2 + sector * index + 0.07;
      canvas.drawArc(
        ring.shift(Offset(0, size.height * 0.045)),
        start,
        sweep,
        false,
        depth,
      );
      canvas.drawArc(ring, start, sweep, false, track);
      final value = values.isEmpty ? null : values[index];
      if (value != null && value > 0) {
        final fillSweep = sweep * value;
        canvas.drawArc(
          ring,
          start + (sweep - fillSweep) / 2,
          fillSweep,
          false,
          fill,
        );
      }
    }

    final ship = Path()
      ..moveTo(center.dx, center.dy - radius * 0.38)
      ..lineTo(center.dx + radius * 0.28, center.dy + radius * 0.28)
      ..lineTo(center.dx, center.dy + radius * 0.13)
      ..lineTo(center.dx - radius * 0.28, center.dy + radius * 0.28)
      ..close();
    canvas.drawPath(
      ship,
      Paint()
        ..color = color.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, size.shortestSide * 0.015),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ShieldVisualizationPainter oldDelegate) =>
      color != oldDelegate.color || !listEquals(values, oldDelegate.values);
}

class _CompactSystemReading extends StatelessWidget {
  const _CompactSystemReading({
    required this.label,
    required this.name,
    required this.value,
    required this.color,
    this.progress,
  });

  final String label;
  final String name;
  final String value;
  final Color color;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final palette = CockpitPalette.of(context);
    final displayColor = palette.telemetryColor(color);
    return Semantics(
      label: '$name: $value',
      excludeSemantics: true,
      child: Tooltip(
        message: '$name: $value',
        child: ConstrainedBox(
          key: ValueKey('ship-system-$label'),
          constraints: const BoxConstraints(
            minHeight: dashboardCompactSystemHeight,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        value,
                        style: TextStyle(
                          color: value == '--' ? palette.muted : displayColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (progress != null) ...[
                const SizedBox(height: 2),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 2,
                  color: displayColor,
                  backgroundColor: palette.screenControls
                      ? palette.background
                      : const Color(0xFF1A2A31),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ShipPowerPanel extends StatelessWidget {
  const _ShipPowerPanel({required this.power});

  final CompactPowerState power;

  @override
  Widget build(BuildContext context) => _CockpitPanel(
    title: 'POWER',
    icon: Icons.bolt,
    navigation: power.status == null ? null : CompactPowerStatus(power: power),
    child: LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 4.0;
        final width = (constraints.maxWidth - spacing * 4) / 5;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final controlId in dashboardPowerControlIds)
              SizedBox(
                width: width,
                height: dashboardCompactPowerHeight,
                child: CompactPowerButton(controlId: controlId, power: power),
              ),
          ],
        );
      },
    ),
  );
}

class _ShipSubsystemsPanel extends StatelessWidget {
  const _ShipSubsystemsPanel({required this.vehicle, this.compact = false});

  final VehicleState? vehicle;
  final bool compact;

  static const _subs =
      <(String, IconData, String Function(VehicleAnnunciator))>[
        ('PWR', Icons.bolt, _powerState),
        ('WPN', Icons.gps_fixed, _weaponState),
        ('THR', Icons.cloud, _thrusterState),
        ('SHLD', Icons.shield, _shieldState),
        ('COOL', Icons.ac_unit, _coolingState),
        ('QDRV', Icons.bolt, _quantumState),
        ('RADR', Icons.radar, _radarState),
        ('PROX', Icons.warning, _proximityState),
        ('HIT', Icons.my_location, _hitState),
        ('MISL', Icons.rocket_launch, _missileState),
      ];

  @override
  Widget build(BuildContext context) {
    return _CockpitPanel(
      title: compact ? 'SUBSYSTEMS' : 'SHIP SUBSYSTEMS',
      icon: Icons.grid_view,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final spacing = compact ? 4.0 : 6.0;
          final tileWidth = (constraints.maxWidth - (spacing * 4)) / 5;
          final tileHeight = compact ? 20.0 : 44.0;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final subsystem in _subs)
                SizedBox(
                  width: tileWidth,
                  height: tileHeight,
                  child: CompactSubsystemControl(
                    controlId: 'annunciator-${subsystem.$1.toLowerCase()}',
                    vehicle: vehicle,
                    compact: compact,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static String _powerState(VehicleAnnunciator value) =>
      telemetryEnumName(value.pwr);
  static String _weaponState(VehicleAnnunciator value) =>
      telemetryEnumName(value.wpn);
  static String _thrusterState(VehicleAnnunciator value) =>
      telemetryEnumName(value.thr);
  static String _shieldState(VehicleAnnunciator value) =>
      telemetryEnumName(value.shld);
  static String _coolingState(VehicleAnnunciator value) =>
      telemetryEnumName(value.cool);
  static String _quantumState(VehicleAnnunciator value) =>
      telemetryEnumName(value.qdrv);
  static String _radarState(VehicleAnnunciator value) =>
      telemetryEnumName(value.radr);
  static String _proximityState(VehicleAnnunciator value) =>
      telemetryEnumName(value.prox);
  static String _hitState(VehicleAnnunciator value) =>
      telemetryEnumName(value.hit);
  static String _missileState(VehicleAnnunciator value) =>
      telemetryEnumName(value.misl);
}

class CompactSubsystemControl extends StatelessWidget {
  const CompactSubsystemControl({
    super.key,
    required this.controlId,
    required this.vehicle,
    this.compact = true,
  });

  final String controlId;
  final VehicleState? vehicle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final matches = _ShipSubsystemsPanel._subs.where(
      (entry) => controlId == 'annunciator-${entry.$1.toLowerCase()}',
    );
    if (matches.isEmpty) throw ArgumentError.value(controlId, 'controlId');
    final (label, icon, readState) = matches.single;
    final annunciator = vehicle?.hasAnnunciators() == true
        ? vehicle!.annunciators
        : null;
    return _SubsystemIndicator(
      label: label,
      icon: icon,
      compact: compact,
      state: annunciator == null ? 'UNAVAILABLE' : readState(annunciator),
    );
  }
}

class _SubsystemIndicator extends StatelessWidget {
  const _SubsystemIndicator({
    required this.label,
    required this.icon,
    required this.state,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final String state;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = CockpitPalette.of(context);
    final normalized = state.toUpperCase();
    final (color, fill) = switch (normalized) {
      final value when value.contains('MAJOR') => (
        const Color(0xFFEF5A67),
        const Color(0xFF35171B),
      ),
      final value when value.contains('MINOR') || value.contains('FLASH') => (
        const Color(0xFFF2A65A),
        const Color(0xFF36261A),
      ),
      final value when value.contains('OFF') => (
        palette.screenControls ? palette.muted : const Color(0xFF71858E),
        palette.background,
      ),
      final value when value.contains('NOMINAL') => (
        CockpitPalette.of(context).accent,
        CockpitPalette.of(context).tile,
      ),
      'UNAVAILABLE' => (
        palette.screenControls ? palette.muted : const Color(0xFF71858E),
        palette.background,
      ),
      _ => (palette.telemetryColor(const Color(0xFF55C8F2)), palette.tile),
    };

    return Tooltip(
      message: '$label: $state',
      child: Container(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(compact ? 2 : 7),
          border: Border.all(color: color.withValues(alpha: 0.72)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!compact) ...[
              Icon(icon, size: 13, color: color),
              const SizedBox(height: 1),
            ],
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: compact ? 10 : 8,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SystemGauge extends StatelessWidget {
  const _SystemGauge({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.color,
  });

  final String label;
  final IconData icon;
  final double? value;
  final Color color;

  static const double height = 42;
  static const double bottomSpacing = 5;
  static const double totalHeight = height + bottomSpacing;

  @override
  Widget build(BuildContext context) {
    final palette = CockpitPalette.of(context);
    final displayColor = palette.telemetryColor(color);
    final progress = value?.clamp(0.0, 1.0) ?? 0.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: bottomSpacing),
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: CockpitPalette.of(context).tile,
          borderRadius: BorderRadius.circular(
            CockpitPalette.of(context).radius,
          ),
          border: Border.all(color: CockpitPalette.of(context).border),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: displayColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.screenControls
                          ? palette.muted
                          : const Color(0xFFA6BAC3),
                      fontSize: 9,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  value == null ? '--' : '${(progress * 100).toInt()}%',
                  style: TextStyle(
                    color: value == null ? palette.muted : displayColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: displayColor,
                backgroundColor: palette.screenControls
                    ? palette.background
                    : const Color(0xFF1A2A31),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
