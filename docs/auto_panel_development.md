# Auto dashboard development

Auto is the default and first option in the dashboard mode switch. Manual Person and Flight
remain available. Auto follows each actor telemetry frame:

- On foot or in EVA: show person panels.
- Seated with `ACTOR_CREW_ROLE_PILOT` (1): show flight panels.
- Seated with `ACTOR_CREW_ROLE_GUNNER` (2) or `ACTOR_CREW_ROLE_CREW` (3):
  show person panels with a notice until dedicated panels are designed.
- Missing or unspecified actor state, locomotion, or seated role: show person
  panels with a notice rather than assuming the player is a pilot.

The Auto bio/vitals panel uses compact, labeled tiles with vertical gauges at
the right. Heart rate and body temperature show values without gauges. Missing
readings show `--`. Panels scroll when space is constrained.
Manual dashboard layouts are unchanged.
The Auto header always shows game state, game mode, client FPS, server FPS, and
network ping, including on narrow screens. FPS and ping readings show `--` when
their debug, server, or network statistics are unavailable.

As an experiment, Auto's bio/vitals panel also includes external temperature,
radiation, breathable atmosphere, gravity, and pressure tiles, replacing the
separate environment panel in Auto. The manual dashboards retain that panel.
The Auto pilot view shows Flight Systems without Flight Core navigation, and
Ship Systems uses compact tiles with vertical gauges. Quantum Travel is always
shown below Location for a seated pilot, with destination, ETA, and remaining
distance using the same row layout. Missing readings show `--`. Flight Systems
remains visible regardless of quantum state. Flight Commands switches master
mode between Navigation and SCM; quantum engagement is available in Navigation.
Spool and calibration appear beside Master in Ship Systems.
Flight Commands uses four columns.
The nine vehicle power status widgets are in a dedicated Power Systems panel
below Ship Subsystems. Manual Flight is unchanged.

Auto places the player name, UEC, and CrimeStat above bio/vitals, with location,
jurisdiction, and armistice below. A seated pilot gets Flight Systems and Flight
Commands above the tracked mission panel, which expands to fill the remaining
column height on wide layouts. Weapons is below Ship Subsystems and
shows the summed flare (decoy) and chaff (noise) charges reported by the game;
unreported types show `--` and counts change only with telemetry. Combat actions
are disabled by design. Lights use the reported vehicle state and the `v_lights`
action. Light amplification uses the live setting and the
`v_light_amplification_toggle` action. Doors use `v_open_all_doors` when closed
and `v_close_all_doors` when open; the door-lock button shows the reported lock
state and uses `v_lock_all_doors` or `v_unlock_all_doors` for the next action.
A single port-lock control
uses `v_toggle_all_portlocks`; the game does not report port-lock state. Gear
uses `v_deploy_landing_system` and
`v_retract_landing_system`; VTOL uses `v_vtol_on` and `v_vtol_off`; and
transformation uses `v_transform_deploy` and `v_transform_retract`.
The four-column Flight Commands panel also provides flight-ready, ATC request,
and a normal-tap ping. Its master-mode button switches between Navigation
(`v_master_mode_set_nav`) and SCM (`v_master_mode_set_scm`) based on reported
mode. Eject, emergency exit, and self-destruct require a
continuous two-second hold, with progress shown on the button. Releasing early,
moving away, or losing availability cancels the hold. Actions unavailable in the game catalog are
disabled, and the panel scrolls to reach additional commands.
Quantum drive engagement uses the listed `v_toggle_qdrive_engagement` action;
it is available in Navigation when the reported state is idle, aligning, or
traveling.
These commands follow their reported deployment state and are disabled during
deployment or retraction, or when their telemetry, action, or connection is
unavailable. The game response is shown after a click.

## Future work

- Design gunner panels around turret telemetry and relevant weapon controls;
  design crew panels for station and ship-system responsibilities.
- Adapt to operator mode and seat capabilities as telemetry becomes available.
- Further compact and prioritize non-vitals panels for small screens, while
  keeping controls legible, accessible, and safely actionable.
- Consider user-configurable tile ordering and alert thresholds, and investigate
  transition hysteresis if rapidly changing telemetry causes layout flicker.
