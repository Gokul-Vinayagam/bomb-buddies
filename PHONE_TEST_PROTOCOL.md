# Physical Android release protocol — all results UNVERIFIED

Record model, Android version, APK SHA256 and renderer for each device. Do not record names, SSID, MAC, serial numbers or account identifiers. Both APKs use the same package: install one renderer at a time. Preserve the development signing key when updating; a differently signed APK requires uninstalling and loses local saves.

1. Install and launch on Android 8+ arm64; record errors and startup time. Test both Mobile and Compatibility on supported hardware.
2. Connect 4, then 5, then 6 phones to one router/hotspot with internet disabled. Disable bots. Test broadcast, subnet discovery, room code with broadcast blocked, and manual IP. Repeat on different hotspot subnets and with an extra VPN/interface. Record selected interface/gateway and the reason for any failure. Codes cannot bypass client isolation.
3. Complete every mode. In Chained Climb require all six players grounded at the summit; timeout FAILS. Evaluate rope stability and human controls separately from bot automation.
4. Disconnect/reconnect a guest inside its reserved window; background/resume both host and guest; turn Wi-Fi off/on; deny permissions; stop the host. Verify useful messages, no freeze/crash and no stale multicast lock.
5. Export diagnostics and open the text in another app. Verify device/version/time, interfaces, scan attempts, connection errors, RTT/jitter/snapshot gaps, frame time/FPS/memory and lifecycle. Do not treat snapshot gaps as measured radio loss. Exercise canceled sharing and unavailable recipients.
6. Run each renderer for at least 15 minutes on mid-range hardware. Record per-minute FPS, p95/max frame time, PSS/static memory, battery level/current/temperature, thermal status and quality level. Battery telemetry is whole-device, not app-only energy. GPU timing is unavailable in this build. Use an external GPU profiler if available; otherwise mark unavailable.
7. Confirm continuous FPS <55 for 3 seconds lowers auto quality; manual quality stays fixed. Record sustained performance, not a brief peak. No 60 FPS claim without measurements.
8. Drag/save/reload controls, rotate/resize where supported, test notch safe areas and joystick plus simultaneous action fingers. Test onboarding, mute, haptics, reduced motion/flashes and camera shake.
9. Record multiple phones together with a high-frame-rate camera to measure explosion presentation skew. Check puzzles, cosmetics, replay, ragdoll recovery and victory animations visually.

For every case record PASS/FAIL, evidence filename, measured values, reproduction steps and crashes/warnings. Until supplied evidence is reviewed, every physical gate remains **UNVERIFIED**, and release approval is **BLOCKED**. Phase 8 / WebRTC is excluded.


## v0.4 online additions — UNVERIFIED

Install both renderer variants with the native WebRTC library. Use an operator-owned
WSS endpoint and short-lived TURN credentials. Test six devices on separate networks,
then force relay at the operator network to confirm TURN operation. Record negotiated
route/relay evidence without secrets. Test expired credentials, blocked UDP/TCP/TLS,
failed signaling/ICE, reserved-slot reconnect and host loss. Test all modes including
six-player summit. Desktop signaling success alone does not pass any online gate.
