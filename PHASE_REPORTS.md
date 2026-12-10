# v0.3 phase reports

## Phase 0 — baseline audit, 10 December 2026

Source baseline: 4db3ed4, Godot 4.3.stable.official.77dcf97d8. Implementation audited across simulation, networking, presentation, input, persistence, native bridge, export, tests and workflow. Files added: V03_CHECKLIST.md, PHASE_REPORTS.md, tests/results/v0.3/baseline/; AGENTS.md and ignore rules updated.

Tests: existing formatter/linter/palette/profile/codec/mode checks pass; GUT **18 tests / 187 assertions** pass; **18** pure mode/arena combinations and **30** layouts pass. Rendered six modes, animation, ragdoll, native rope and three quality budgets pass under desktop Compatibility/Mesa; unsupported V-sync driver warning remains visible. Android export and v2 signature pass; package/resources smoke passes (not Android execution). Reconnect restores slot **1**; host-loss returns all **five** clients cleanly. The initial reconnect invocation incorrectly selected installed Godot 4.7.2; rerun with explicitly pinned 4.3 passes. Benchmark: **0.1804 ms/tick**, **16.48 MiB static allocations**, desktop headless simulation/codec only.

Six-process impaired ENet tests completed all six modes, unique slots and winner agreement. **Chained Climb FAILS gameplay completion: tick 5400, winner -1 (timeout)**. The legacy harness accepts this, so its success is not a summit pass. Packet counts are recorded in network.json; configured loss/latency are synthetic, not phone measurements.

Remaining bugs/gaps: see V03_CHECKLIST.md. All physical-phone gates remain **UNVERIFIED**; final release **BLOCKED**. Repository creation and remote Actions/release/Pages remain unverified.

## Phase 1 — Android diagnostics

Changed: game/android_plugin/BuddyLan.java, DeviceStatus.java, game/scripts/diagnostics.gd, game/tests/gut/test_mobile.gd, project/export version settings, build_apk.sh, tools/godot_check.py and tools/test_apk_contents.py.

Implemented: allowlisted model/Android/version/timestamp metadata, Wi-Fi state and connectivity, private IPv4/interfaces and LAN default routes, lifecycle and multicast-lock tracking, worker-thread native status sampling and share-file writes; battery current/charge/temperature and thermal status when supported; frame mean/p95/max and static memory. Bounded diagnostic text and explicit unavailable readings. Report/event failures remain visible and nonfatal. No SSID/BSSID/MAC/location/serial collection. Android cannot reliably distinguish phone hotspot from Wi-Fi AP, so reports say unavailable. Battery readings are whole-device, not game-only energy. GPU time remains unavailable without a supported profiler.

Verification: formatter/linter/palette/profile/codec and **18** mode/arena checks pass; GUT **19 tests / 198 assertions**, **30** layouts pass. Android Java compilation, **v2 signature**, version **0.3.0-dev / 3**, APK contents and exported-resource desktop boot pass. Fixed two development failures before passing: unsupported Godot 4.3 rendering-method API and noisy malformed-JSON handling. Export previously returned success despite script errors; build now uses the checked Godot runner and a bounded export timeout. Fresh export after corrections passes.

Still requires phones: native readings, Wi-Fi disabled/permission denial, pause/resume, asynchronous failure banners, chooser/recipient access, thermal and battery trends. No hardware gate passed. APK size/performance will be recorded for the final build.
