<img width="1980" height="1311" alt="Screenshot 2026-12-24 153518" src="https://github.com/user-attachments/assets/d11a6259-c056-453e-8368-a00ababfb10d" />

SC_DROID - Windows relay and Android app
========================================

This package connects the Android dashboard to Star Citizen running on a
Windows PC.

Package contents
----------------
- Telemetry dashboard app for Android.
- Telemetry dashboard app for Windows. (If you only use the Windows app, the
  relay is not needed.)
- Windows relay app to allow local network discovery and connection, from the
  android app to the game telemetry.

Requirements
------------
- Install Visual C++ v14 Redistributable on the Windows PC:
  https://aka.ms/vc14/vc_redist.x64.exe

Setup
-----
1. Install SC_DROID Relay on the Windows PC.
2. Transfer sc_droid_[version].apk to the Android device and install it. Android
   may ask you to allow installation from the app used to open the APK.
3. Connect the PC and Android device to the same trusted local network. Guest
   Wi-Fi and client isolation can prevent devices from connecting.
4. Start Star Citizen and enable its telemetry service and telemetry actions.
   Note the telemetry passphrase shown in the game's Comms settings.
5. On the PC, run sc_droid_relay.exe and leave its window open or minimized.
6. On Android, open SC_DROID, select the discovered PC, enter the telemetry
   passphrase, and connect.

The relay accepts connections on TCP port 2943 and forwards them to the game
on 127.0.0.1:2942. If Windows Firewall prompts for permission, allow access on
private networks.

If the PC is not discovered
---------------------------
Use Manual Direct Connection in the Android app. Enter the PC's address shown
in the relay window, port 2943, and the telemetry passphrase. If several
addresses are listed, choose the one for the network shared with the Android
device. You can also find the PC's IPv4 address by running ipconfig in a
Windows terminal.

If the connection fails, check that the game and relay are running, the relay
window shows that it is listening, Windows Firewall allows inbound TCP 2943 on
the private network profile, and the router does not isolate devices. Automatic
discovery also requires mDNS traffic on the local network.

Security
--------
Use the relay only on a trusted network. Its traffic is not encrypted: the
passphrase, telemetry, and game controls can be observed on the network. Do
not expose port 2943 to the internet or use the relay on a public network.
Close the relay window when it is not needed.
