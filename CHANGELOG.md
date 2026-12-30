# Changelog

## 0.0.5

### SC_DROID

- Added individual player emote buttons and an all-emotes widget to Dashboard Designer.
- Added widget search to Dashboard Designer's controls sidebar.
- Renamed Flight Dashboard to **Pilot**. Designer layouts can now replace the Person and Pilot dashboards, including in Adapt; either built-in dashboard can be restored.
- Renamed the All-In-One dashboard to **Adapt**. The top bar now contains the app version, theme selector, and dashboard navigation.
- Updated Standard theme panels to match the relay's dark teal palette and use tighter corners.
- Redesigned Dashboard Designer around one free-form 48-column grid: widgets snap anywhere, optional titled frames group and move them together, and independently movable copies are supported. Saved panel layouts are converted automatically, keeping a `.bak` copy of the original when first saved.
- Added a customizable two-row header for compact telemetry indicators; it collapses to one row outside edit mode when possible. The widget palette starts collapsed.
- Updated the default Designer layout to resemble the Adapt pilot dashboard, with shared vitals, flight instruments, systems, quantum travel, mission, power, and weapon-setting controls. Existing saved layouts are not replaced.
- Added layout reset, reload, and XML import/export. Reload discards unsaved edits after confirmation; export includes unsaved edits, and import replaces the saved layout after confirmation.
- Improved Designer sizing, scrolling, and layout validation, including smaller player-name indicators and wider UEC and CrimeStat body widgets. Header UEC balances now use digit grouping.
- Added a collapsed connection log and clearer connection and discovery errors, with passphrases redacted.
- Windows settings and dashboard layouts now use `%LOCALAPPDATA%\sc_droid`; the deprecated `scdroid` folder is no longer read or modified.

### SC_DROID Relay 0.0.3

- Reorganized the window into status, general information, configured connection, and connected-client panels, with a collapsed log and responsive scrolling.
- Added configuration for the listen and game IPv4 addresses and ports while stopped. Settings are stored in `%LOCALAPPDATA%\sc_droid_relay\settings.ini`. Discovery is disabled when listening on a specific IP; use a manual connection in that case.
- Added an **Active Connections** tray submenu listing connected client IPs, and new app and tray icons indicating connection and error states.
- Normal window minimization now keeps the relay on the taskbar; **Minimize to Tray** explicitly hides it. Closing the window or choosing **Exit** stops the relay.
- Improved connection error reporting and recovery when the game is unavailable.

### Release tooling

- Added version-setting scripts, Windows installer scripts, and a versioned Android APK packaging script.

## 0.0.4

- The Windows dashboard stores the telemetry passphrase in secure storage and migrates existing plaintext settings.
- The dashboard and relay Flutter projects live in `src\sc_droid` and `src\sc_droid_relay`; protocol definitions, scripts, and assets remain at the repository root.
- The relay is now a separate Windows Flutter project with its own minimal dependencies and build output.
- The Windows relay offers **Minimize to Tray** and a tray menu with Open, Minimize, and Exit. Minimizing keeps the relay running; closing the window or choosing Exit stops it and quits.
- On Android and Windows, the dashboard requests that the screen stay awake while it is in the foreground, including in preview mode. On Windows it also prevents idle sleep. The request is released when the app loses foreground focus or disconnects. Device policies and manual screen locking or sleep can still turn the screen off.

## Existing features

- Persistent Standard, Milspec, and Industrial themes, with migration from older theme selections.
- Adapt, First Person, Pilot, and customizable dashboard layouts.
- Context-sensitive person and pilot panels with character, mission, vehicle, flight, and system telemetry.
- Available game and vehicle controls, including power, navigation, and weapon settings.
- Responsive, scrollable panels and game status, FPS, and network ping indicators.