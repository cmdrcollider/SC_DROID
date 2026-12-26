import '../../generated/sc/game/telemetry/v1/api.pb.dart';
import '../../generated/sc/game/telemetry/v1/types.pb.dart';

import 'package:fixnum/fixnum.dart';

class TelemetryDemoFrame {
  static TelemetryStreamResponse create() {
    final actor = ActorFrame(
      vitals: ActorVitals(
        health: Gauge(current: 86, max: 100),
        oxygen: Gauge(current: 96, max: 100),
        hunger: Gauge(current: 42, max: 100),
        thirst: Gauge(current: 68, max: 100),
        bodyTemperature: Gauge(current: 37.1, max: 45),
        heartRate: 72,
        gravity: 1,
        pressure: 1,
        intoxicationLevel: 2,
      ),
      state: ActorState(
        locomotion: ActorLocomotionState.ACTOR_LOCOMOTION_STATE_SEATED,
        crewRole: ActorCrewRole.ACTOR_CREW_ROLE_PILOT,
        seatName: 'Pilot',
        playerName: 'Vega-19',
        crimeStat: 0,
        uecBalance: Int64(124850),
        operatorMode: ActorOperatorMode.ACTOR_OPERATOR_MODE_FLIGHT,
        location: ActorLocation(
          hierarchy: [
            LocationName(id: 'stanton', displayName: 'Stanton'),
            LocationName(id: 'microtech', displayName: 'MicroTech'),
            LocationName(id: 'new_babbage', displayName: 'New Babbage'),
          ],
          jurisdiction: LocationName(
            id: 'microtech_law',
            displayName: 'microTech Security',
          ),
          armisticeZone: true,
        ),
        trackedContract: ActorContract(
          revision: 3,
          details: ContractDetails(
            contractId: 'contract_cargo_aware',
            title: 'Courier of the Snow',
            giverName: 'Covalex',
            currentObjective: ContractObjective(
              text: 'Deliver 3 encrypted packages to New Babbage',
            ),
            objectivesCompleted: 1,
            objectivesTotal: 3,
            endsAtUnixMs: Int64(
              DateTime.now()
                  .add(const Duration(hours: 2))
                  .millisecondsSinceEpoch,
            ),
          ),
        ),
      ),
      environment: ActorEnvironment(
        externalTemperature: -18.4,
        ambientRadiationRate: 0.02,
        breathableAtmosphere: true,
      ),
    );

    final instruments = VehicleFlightInstruments(
      speed: 184,
      altitude: 12640,
      radarAltitude: 8420,
      verticalSpeedIndicator: 36,
      atmosphericDensity: 0.001,
      heading: 284,
      hydrogenFuel: 0.73,
      quantumFuel: 0.58,
      gMeter: Gauge(current: 1.8, max: 8),
      boost: VehicleThrusterBoost(
        engaged: false,
        output: 0.08,
        reserves: 0.64,
        critical: false,
      ),
    );

    final vehicle = VehicleFrame(
      state: VehicleState(
        name: 'Anvil Carrack',
        className: 'ANVL_Carrack',
        manufacturer: 'Anvil Aerospace',
        type: VehicleType.VEHICLE_TYPE_SPACESHIP,
        lightsEnabled: true,
        health: 0.91,
        shields: VehicleShields(level: 0.76, faces: [0.82, 0.71, 0.79, 0.72]),
        flight: VehicleFlight(
          state: VehicleFlightState(isLanded: false),
          instruments: instruments,
        ),
        power: VehiclePowerState(
          powerplants: true,
          engines: true,
          weapons: true,
          coolers: true,
          lifeSupport: true,
          gravityGenerators: true,
          sensors: true,
          shieldGenerators: true,
          shieldEmitters: true,
        ),
        masterMode: VehicleMasterModeState(
          mode: VehicleMasterMode.VEHICLE_MASTER_MODE_SCM,
          spooled: true,
        ),
        quantumTravel: VehicleQuantumTravel(
          state: QuantumTravelState.QUANTUM_TRAVEL_STATE_TRAVELING,
          spoolRatio: 1,
          calibrationRatio: 0.82,
          destination: LocationName(displayName: 'MicroTech'),
          etaSeconds: 18,
          remainingDistanceM: 124000,
        ),
      ),
    );

    final game = GameFrame(
      state: GameState.GAME_STATE_IN_GAME,
      menuOpen: false,
      gameMode: 'SC_Default',
      debug: GameDebugInfo(
        fps: 74.1,
        frameTimeMs: 13.5,
        mainThreadMs: 7.2,
        renderThreadMs: 4.8,
        gpuMs: 9.1,
        shardName: 'SOL_3',
      ),
    );

    final weapons = WeaponsFrame(
      countermeasures: [
        Countermeasures(
          type: Countermeasures_CountermeasureType.COUNTERMEASURE_TYPE_DECOY,
          amount: 48,
        ),
        Countermeasures(
          type: Countermeasures_CountermeasureType.COUNTERMEASURE_TYPE_NOISE,
          amount: 5,
        ),
      ],
    );
    return TelemetryStreamResponse(
      actor: actor,
      vehicle: vehicle,
      weapons: weapons,
      game: game,
    );
  }
}
