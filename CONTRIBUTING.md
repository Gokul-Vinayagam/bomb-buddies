# Contributing

Read AGENTS.md and the current acceptance/evidence reports. Preserve all six modes
and both transports. Keep gameplay decisions on the host and presentation separate.
Use the centralized palette and Container layouts. Run tools/check.sh; add focused
regressions for changed behavior. Networking changes also require actual process
harnesses. Build both APK renderers when changing runtime/export dependencies.

Never commit keys, credentials, personal diagnostic exports, SDK caches or APKs.
Describe what was tested, exact results, and what remains unverified. Do not label
loopback, emulation or resource checks as physical Android evidence. Submit focused
commits and a PR explaining behavior and validation. The existing MIT license is retained unchanged; bundled dependencies retain their
own upstream notices.
