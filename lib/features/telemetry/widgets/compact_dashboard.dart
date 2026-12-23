import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../../../generated/sc/game/telemetry/v1/types.pb.dart';
import '../telemetry_formatters.dart';
import 'telemetry_vitals_widgets.dart';
import 'auto_dashboard_panels.dart';
import 'dashboard_mode_switch.dart';
import 'first_person_dashboard.dart' show MissionPanel;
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

const _autoFlightSystemsHeight = 196.0;
const _autoFlightCommandsHeight = 224.0;
const _autoQuantumTravelHeight = 120.0;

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

  @override
  State<FlightTelemetryDashboard> createState() =>
      _FlightTelemetryDashboardState();
}

class _FlightTelemetryDashboardState extends State<FlightTelemetryDashboard> {
  bool _showFlightSystems = false;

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
    final auto = widget.selectedMode == DashboardMode.auto;
    final autoPilot =
        auto &&
        actor?.hasState() == true &&
        actor!.state.locomotion ==
            ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED &&
        actor.state.crewRole == ActorCrewRole.ACTOR_CREW_ROLE_PILOT;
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
                  ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                final minHeight = autoPilot ? 620.0 : (auto ? 520.0 : 368.0);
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
                                      SizedBox(
                                        height: 130,
                                        child: AutoLocationPanel(actor: actor),
                                      ),
                                    ],
                                    if (autoPilot) ...[
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        height: _autoQuantumTravelHeight,
                                        child: RepaintBoundary(
                                          child: _quantumTravelPanel(vehicle),
                                        ),
                                      ),
                                    ],
                                    if (widget.selectedMode !=
                                        DashboardMode.auto) ...[
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        height: 156,
                                        child: RepaintBoundary(
                                          child: _FlightEnvironmentPanel(
                                            environment: actor?.environment,
                                            gravity:
                                                actor?.vitals.hasGravity() ==
                                                    true
                                                ? actor!.vitals.gravity
                                                : null,
                                            pressure:
                                                actor?.vitals.hasPressure() ==
                                                    true
                                                ? actor!.vitals.pressure
                                                : null,
                                          ),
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
                                      SizedBox(
                                        height: _autoFlightCommandsHeight,
                                        child: _commandsPanel(vehicle),
                                      ),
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
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: RepaintBoundary(
                                        child: _ShipSystemsPanel(
                                          vehicle: vehicle,
                                          compact:
                                              widget.selectedMode ==
                                              DashboardMode.auto,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      height: 156,
                                      child: RepaintBoundary(
                                        child: _ShipSubsystemsPanel(
                                          vehicle: vehicle,
                                        ),
                                      ),
                                    ),
                                    if (auto) ...[
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        height: 190,
                                        child: _ShipPowerPanel(frame: frame),
                                      ),
                                    ],
                                    if (autoPilot) ...[
                                      const SizedBox(height: 10),
                                      SizedBox(
                                        height: 100,
                                        child: AutoWeaponsPanel(
                                          weapons: frame.hasWeapons()
                                              ? frame.weapons
                                              : null,
                                        ),
                                      ),
                                    ],
                                  ],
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
                                ? 310
                                : 340,
                            child: _VitalsPanel(
                              actor: actor,
                              compact:
                                  widget.selectedMode == DashboardMode.auto,
                            ),
                          ),
                          if (auto) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 130,
                              child: AutoLocationPanel(actor: actor),
                            ),
                          ],
                          if (autoPilot) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              height: _autoQuantumTravelHeight,
                              child: RepaintBoundary(
                                child: _quantumTravelPanel(vehicle),
                              ),
                            ),
                          ],
                          if (widget.selectedMode != DashboardMode.auto) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 156,
                              child: _FlightEnvironmentPanel(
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
                            SizedBox(
                              height: _autoFlightCommandsHeight,
                              child: _commandsPanel(vehicle),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 280,
                              child: MissionPanel(actor: actor),
                            ),
                          ],
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 330,
                            child: _ShipSystemsPanel(
                              vehicle: vehicle,
                              compact:
                                  widget.selectedMode == DashboardMode.auto,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 156,
                            child: _ShipSubsystemsPanel(vehicle: vehicle),
                          ),
                          if (auto) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 230,
                              child: _ShipPowerPanel(frame: frame),
                            ),
                          ],
                          if (autoPilot) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 100,
                              child: AutoWeaponsPanel(
                                weapons: frame.hasWeapons()
                                    ? frame.weapons
                                    : null,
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
  );
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.frame,
    required this.onOpenDesigner,
    required this.onOpenFirstPerson,
    required this.onModeChanged,
    required this.selectedMode,
  });

  final TelemetryStreamResponse frame;
  final VoidCallback? onOpenDesigner;
  final VoidCallback? onOpenFirstPerson;
  final ValueChanged<DashboardMode>? onModeChanged;
  final DashboardMode selectedMode;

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
          style: const TextStyle(
            color: Colors.white,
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
        title: 'BIO / VITALS',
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
                      style: const TextStyle(
                        color: Colors.white,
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
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? navigation;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      decoration: BoxDecoration(
        color: CockpitPalette.of(context).panel,
        borderRadius: BorderRadius.circular(CockpitPalette.of(context).radius),
        border: Border.all(color: CockpitPalette.of(context).border),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: CockpitPalette.of(context).accent),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: CockpitPalette.of(context).muted,
                    fontSize: 10,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              ?navigation,
            ],
          ),
          const SizedBox(height: 10),
          Expanded(child: child),
        ],
      ),
    );
  }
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
    final altitude = instruments?.hasAltitude() == true
        ? instruments!.altitude
        : null;
    final heading = instruments?.hasHeading() == true
        ? instruments!.heading
        : null;
    final vertical = instruments?.hasVerticalSpeedIndicator() == true
        ? instruments!.verticalSpeedIndicator
        : null;
    final radarAltitude = instruments?.hasRadarAltitude() == true
        ? instruments!.radarAltitude
        : null;
    final density = instruments?.hasAtmosphericDensity() == true
        ? instruments!.atmosphericDensity
        : null;
    final gMeter = instruments?.hasGMeter() == true
        ? instruments!.gMeter
        : null;
    final boost = instruments?.hasBoost() == true ? instruments!.boost : null;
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
      title: showSystems ? 'FLIGHT SYSTEMS' : 'FLIGHT CORE',
      icon: Icons.flight,
      navigation: navigation,
      minHeight: movePowerControls ? 0 : 260,
      child: Column(
        children: [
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
                    style: const TextStyle(
                      color: Color(0xFFB7CDD4),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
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
                                  style: const TextStyle(
                                    color: Colors.white,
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
              final altitudeTile = TelemetryMetricTile(
                icon: Icons.flight,
                label: 'ALTITUDE',
                value: altitude == null
                    ? '--'
                    : '${altitude.toStringAsFixed(0)} m',
              );
              final radarTile = TelemetryMetricTile(
                icon: Icons.height,
                label: 'RADAR',
                value: radarAltitude == null
                    ? '--'
                    : '${radarAltitude.toStringAsFixed(0)} m',
              );
              final verticalTile = TelemetryMetricTile(
                icon: Icons.vertical_align_center,
                label: 'V/SPEED',
                value: vertical == null
                    ? '--'
                    : '${vertical.toStringAsFixed(1)} m/s',
              );
              final gMeterTile = TelemetryMetricTile(
                icon: Icons.speed,
                label: 'G-METER',
                value: gMeter == null
                    ? '--'
                    : '${gMeter.current.toStringAsFixed(1)} G',
              );
              final boostTile = TelemetryMetricTile(
                icon: Icons.rocket_launch,
                label: 'BOOST',
                value: boost == null
                    ? '--'
                    : boost.engaged
                    ? '${(boost.output * 100).toStringAsFixed(0)}%'
                    : 'IDLE',
              );
              final densityTile = TelemetryMetricTile(
                icon: Icons.cloud,
                label: 'ATMOS',
                value: density == null
                    ? '--'
                    : '${density.toStringAsFixed(3)} kg/m3',
              );
              final tiles = showSystems
                  ? [
                      TelemetryMetricTile(
                        icon: Icons.navigation,
                        label: 'HEADING',
                        value: heading == null
                            ? '--'
                            : heading.toStringAsFixed(0).padLeft(3, '0'),
                      ),
                      altitudeTile,
                      radarTile,
                      verticalTile,
                      TelemetryMetricTile(
                        icon: Icons.speed,
                        label: 'VELOCITY',
                        value: instruments?.hasSpeed() == true
                            ? '${speed.toStringAsFixed(0)} m/s'
                            : '--',
                      ),
                      gMeterTile,
                      boostTile,
                      densityTile,
                    ]
                  : [
                      altitudeTile,
                      radarTile,
                      verticalTile,
                      gMeterTile,
                      boostTile,
                      densityTile,
                    ];
              if (showSystems) {
                return Column(
                  children: [
                    for (var row = 0; row < 2; row++) ...[
                      if (row > 0) const SizedBox(height: 8),
                      Row(
                        children: [
                          for (var column = 0; column < 4; column++) ...[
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
    final travel = vehicle?.hasQuantumTravel() == true
        ? vehicle!.quantumTravel
        : null;

    if (compact) {
      Widget gauge(String label, IconData icon, double? value, Color color) {
        return CompactTelemetryTile(
          label: label,
          icon: icon,
          value: value == null ? '--' : '${(value * 100).toInt()}%',
          color: color,
          progress: value,
        );
      }

      return _CockpitPanel(
        title: 'SHIP SYSTEMS',
        icon: Icons.memory,
        child: CompactTelemetryGrid(
          tiles: [
            gauge('SHIELDS', Icons.shield, shield, const Color(0xFF55C8F2)),
            gauge(
              'HULL',
              Icons.health_and_safety,
              health,
              const Color(0xFFEF5A67),
            ),
            gauge(
              'HYDROGEN',
              Icons.local_gas_station,
              hydrogen,
              const Color(0xFF6CE5C1),
            ),
            gauge(
              'QUANTUM',
              Icons.propane,
              quantumFuel,
              const Color(0xFF9A82FF),
            ),
            gauge(
              'AFTERBURNER',
              Icons.rocket_launch,
              afterburnerReserves,
              const Color(0xFFFFA857),
            ),
            CompactTelemetryTile(
              label: 'MASTER',
              icon: Icons.tune,
              value: masterMode.replaceAll('VEHICLE_MASTER_MODE_', ''),
              color: const Color(0xFF7F9AA5),
            ),
            gauge(
              'SPOOL',
              Icons.donut_large,
              travel?.spoolRatio.clamp(0.0, 1.0),
              const Color(0xFF9A82FF),
            ),
            gauge(
              'CALIBRATION',
              Icons.tune,
              travel?.calibrationRatio.clamp(0.0, 1.0),
              const Color(0xFF9A82FF),
            ),
          ],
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
                    const Icon(Icons.tune, size: 16, color: Color(0xFF7F9AA5)),
                    const SizedBox(width: 8),
                    const Text(
                      'MASTER',
                      style: TextStyle(
                        color: Color(0xFF7F9AA5),
                        fontSize: 8,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      masterMode.replaceAll('VEHICLE_MASTER_MODE_', ''),
                      style: const TextStyle(
                        color: Colors.white,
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

class _ShipPowerPanel extends StatelessWidget {
  const _ShipPowerPanel({required this.frame});

  final TelemetryStreamResponse frame;

  @override
  Widget build(BuildContext context) => _CockpitPanel(
    title: 'POWER SYSTEMS',
    icon: Icons.bolt,
    child: CompactTelemetryGrid(
      tiles: [
        for (final controlId in _powerControls)
          VehicleControlCard(
            controlId: controlId,
            frame: frame,
            compactPower: true,
          ),
      ],
    ),
  );
}

class _ShipSubsystemsPanel extends StatelessWidget {
  const _ShipSubsystemsPanel({required this.vehicle});

  final VehicleState? vehicle;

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
    final annunciator = vehicle?.hasAnnunciators() == true
        ? vehicle!.annunciators
        : null;
    return _CockpitPanel(
      title: 'SHIP SUBSYSTEMS',
      icon: Icons.grid_view,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final spacing = 6.0;
          final tileWidth = (constraints.maxWidth - (spacing * 4)) / 5;
          final tileHeight = 44.0;
          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final subsystem in _subs)
                SizedBox(
                  width: tileWidth,
                  height: tileHeight,
                  child: _SubsystemIndicator(
                    label: subsystem.$1,
                    icon: subsystem.$2,
                    state: annunciator == null
                        ? 'UNAVAILABLE'
                        : subsystem.$3(annunciator),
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

class _SubsystemIndicator extends StatelessWidget {
  const _SubsystemIndicator({
    required this.label,
    required this.icon,
    required this.state,
  });

  final String label;
  final IconData icon;
  final String state;

  @override
  Widget build(BuildContext context) {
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
        const Color(0xFF71858E),
        const Color(0xFF18242A),
      ),
      final value when value.contains('NOMINAL') => (
        CockpitPalette.of(context).accent,
        CockpitPalette.of(context).tile,
      ),
      'UNAVAILABLE' => (const Color(0xFF71858E), const Color(0xFF18242A)),
      _ => (const Color(0xFF55C8F2), const Color(0xFF12252D)),
    };

    return Tooltip(
      message: '$label: $state',
      child: Container(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: color.withValues(alpha: 0.72)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(height: 1),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 8,
                letterSpacing: 0.6,
                fontWeight: FontWeight.w900,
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
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFA6BAC3),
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
                    color: value == null ? const Color(0xFF7F9AA5) : color,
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
                color: color,
                backgroundColor: const Color(0xFF1A2A31),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
