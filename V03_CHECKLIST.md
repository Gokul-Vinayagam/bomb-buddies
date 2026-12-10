# v0.3 implementation checklist

Release approval: **BLOCKED**. No physical Android testing. Phase 8 / WebRTC is excluded.

- [x] Phase 0: read implementation, acceptance and v0.2 evidence; rerun baseline and verify Android export/signature.
- [x] Phase 1: richer bounded diagnostics, native lifecycle/network/power status, useful failures and report metadata.
- [x] Phase 2: interface-aware bounded discovery, stale-session reset, malformed-delta rejection, reservations and reconnect regressions. Preserve BB1, codec version 1 and existing RPC signatures.
- [x] Phase 3: diagnose and fix Chained Climb; six-player native-physics and impaired ENet summit success required. Timeouts fail.
- [x] Phase 4: full replay, trails/catalog, wiring and fuse screens, character/effect polish with centralized palette.
- [x] Phase 5: arbitrary saved touch layouts, multi-touch/safe areas, onboarding/accessibility/sound/haptics.
- [ ] Phase 6: complete checks, Android build/resource/signature verification, desktop renderer evidence and hardware measurement instructions.
- [ ] Phase 7: repository/Actions/APK prerelease/Pages/screenshots/GIF publication, verified remotely; creation approved but GitHub form fails; repository still absent.
- [ ] Phase 8: physical-device acceptance — UNVERIFIED; supplied measurements required (this is a release gate, not the forbidden online/WebRTC project phase).

## Audit findings to resolve

Chained Climb times out; cooperative bots punch teammates; recovery retains stale waypoint state. Native joint feedback and coordinated climbing need measurement. Replay contains positions only. Controls support a grid, not arbitrary dragging. Trails/catalog and dedicated puzzle screens are absent. Discovery continuously probes unrelated common subnets; address selection ignores interfaces. Session close retains old clock estimates. Delta decoder accepts invalid count masks and mismatched baseline sizes. Native diagnostics lack routes, frame/memory/power state and detailed lifecycle data. Physical phone measurements and all remote publication evidence remain absent.

## Evidence rules

For every phase record changed files, implemented behavior, exact test results, known defects and hardware requirements in PHASE_REPORTS.md. Keep v0.2 evidence unchanged. Never call a simulation a hardware test. Runtime unavailable telemetry must be labelled unavailable, never zero. No SSID, BSSID, MAC, serial, account, location or credential collection.
