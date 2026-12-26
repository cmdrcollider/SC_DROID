# Changelog

## 0.0.4

- The Windows dashboard stores the telemetry passphrase in secure storage and migrates existing plaintext settings.
- The dashboard and relay Flutter projects live in `src\sc_droid` and `src\sc_droid_relay`; protocol definitions, scripts, and assets remain at the repository root.
- The relay is now a separate Windows Flutter project with its own minimal dependencies and build output.
- The Windows relay offers **Minimize to Tray** and a tray menu with Open, Minimize, and Exit. Minimizing keeps the relay running; closing the window or choosing Exit stops it and quits.
- On Android and Windows, the dashboard requests that the screen stay awake while it is in the foreground, including in preview mode. On Windows it also prevents idle sleep. The request is released when the app loses foreground focus or disconnects. Device policies and manual screen locking or sleep can still turn the screen off.

## Existing features

- Persistent Standard, Milspec, and Industrial themes, with migration from older theme selections.
- Auto, First Person, Flight Dashboard, and customizable dashboard layouts.
- Context-sensitive person and pilot panels with character, mission, vehicle, flight, and system telemetry.
- Available game and vehicle controls, including power, navigation, and weapon settings.
- Responsive, scrollable panels and game status, FPS, and network ping indicators.