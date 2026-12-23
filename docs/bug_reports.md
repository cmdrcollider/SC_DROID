# Bug reports

## Vehicle transformation state missing from telemetry

**Observed:** 2026-12-22, in a ship the player reports supports transformation.

### Steps to reproduce

1. Sit in the pilot seat of a ship that supports transformation.
2. Connect to the game's `GameTelemetryService.TelemetryStream`.
3. Inspect `vehicle.state.flight.state.transformation` in the streamed frames.

### Expected

For a supported ship, `VehicleFlightState.transformation` reports the current
deployment state, such as retracted, deploying, deployed, or retracting.

### Observed

The optional `transformation` field was absent in 80 sampled frames across two
read-only stream connections. In those frames, `gear` and `vtol` were both
present and reported `RETRACTED`.

The decoded and re-serialized `VehicleFlightState` contained bytes
`10 01 18 01`: field 2 (`gear`) and field 3 (`vtol`), each with value 1
(`RETRACTED`). Field 4 (`transformation`) was absent. The client therefore
shows the transformation state as unavailable and disables its command.

The action catalog included `v_transform_deploy` and `v_transform_retract`,
but catalog availability alone does not establish support for a particular
ship. No actions were triggered during this investigation, and a mode change
was not tested.

**Ship and game build:** Not recorded; please add these before submitting.

## Door lock actions succeed but `doors.lock_state` never changes

**Observed:** 2026-12-23, seated in the pilot seat of a ship with doors. The
player reports that this ship has no in-game door-lock indication.

### Steps to reproduce

1. Sit in the pilot seat and connect to `GameTelemetryService.TelemetryStream`.
2. Watch `vehicle.state.doors`: it reports `open_state = CLOSED` and
   `lock_state = UNLOCKED`.
3. Call `TriggerGameAction` with `v_lock_all_doors`, then with
   `v_toggle_all_doorlocks`. Both are advertised by `ListTriggerableActions`
   in category `seat_general`.
4. Keep watching the stream for several seconds after each call.

### Expected

Either `lock_state` changes to `LOCKED` (and back to `UNLOCKED` after
`v_unlock_all_doors`), or the action returns a status showing that it was not
applied.

### Observed

Both calls returned `TRIGGER_GAME_ACTION_STATUS_OK`, but `lock_state` remained
`DOOR_LOCK_STATE_UNLOCKED` in every frame afterwards (about 4 seconds, roughly
20 frames per second). `open_state` also stayed `CLOSED`. A call with
`hold_ms = 500` returned `TRIGGER_GAME_ACTION_STATUS_HOLD_NOT_ALLOWED`, so the
actions are tap-only and no hold is missing.

It is unclear whether the action did nothing, the ship ignores it, or the
state is not reported correctly. Clients cannot tell, because the response is
`OK` either way, and the dashboard's lock button therefore appears not to work.

**Ship and game build:** Not recorded; please add these before submitting.
