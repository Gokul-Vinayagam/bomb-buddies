# v0.3 phase reports

## Phase 0 — baseline audit, 10 December 2026

Source baseline: 4db3ed4, Godot 4.3.stable.official.77dcf97d8. Implementation audited across simulation, networking, presentation, input, persistence, native bridge, export, tests and workflow. Files added: V03_CHECKLIST.md, PHASE_REPORTS.md, tests/results/v0.3/baseline/; AGENTS.md and ignore rules updated.

Tests: existing formatter/linter/palette/profile/codec/mode checks pass; GUT **18 tests / 187 assertions** pass; **18** pure mode/arena combinations and **30** layouts pass. Rendered six modes, animation, ragdoll, native rope and three quality budgets pass under desktop Compatibility/Mesa; unsupported V-sync driver warning remains visible. Android export and v2 signature pass; package/resources smoke passes (not Android execution). Reconnect restores slot **1**; host-loss returns all **five** clients cleanly. The initial reconnect invocation incorrectly selected installed Godot 4.7.2; rerun with explicitly pinned 4.3 passes. Benchmark: **0.1804 ms/tick**, **16.48 MiB static allocations**, desktop headless simulation/codec only.

Six-process impaired ENet tests completed all six modes, unique slots and winner agreement. **Chained Climb FAILS gameplay completion: tick 5400, winner -1 (timeout)**. The legacy harness accepts this, so its success is not a summit pass. Packet counts are recorded in network.json; configured loss/latency are synthetic, not phone measurements.

Remaining bugs/gaps: see V03_CHECKLIST.md. All physical-phone gates remain **UNVERIFIED**; final release **BLOCKED**. Repository creation and remote Actions/release/Pages remain unverified.
