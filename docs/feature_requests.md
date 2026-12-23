# Feature requests

## Expose vehicle port-lock state in telemetry

### Current behavior

`GameTelemetryService.ListTriggerableActions` advertises
`v_lock_all_ports`, `v_unlock_all_ports`, and `v_toggle_all_portlocks`.
However, `TelemetryStream` does not report the current port-lock state.
The existing `vehicle.state.doors.lock_state` describes doors and cannot be
assumed to represent all ports.

### Requested behavior

Add a port-lock state to vehicle telemetry and update it when port locks
change, including changes made outside the telemetry client. Distinguish
locked, unlocked, mixed, and unavailable or unknown states. If feasible,
also provide individual port states so clients can identify which ports
are locked.

This would let dashboards show the actual state and offer an appropriate
lock or unlock control without guessing from previously sent commands.
The additional field should remain compatible with existing clients.
