# Android LAN and diagnostics bridge

`tools/prepare_android.py` copies the Java sources into the generated Gradle tree
and registers Godot's v2 BuddyLan plugin. No GDExtension is needed.

The bridge acquires/releases a foreground Wi-Fi multicast lock, exposes the DHCP
gateway and lock status, and queues bounded service/lifecycle failures for the
in-game diagnostics banner. Runtime permission/service failures return a failure
value without intentionally terminating offline play. Subnet probes and manual
room-code/IP joining remain available.

Export logs writes an app-private cache text file and uses `BuddyLogProvider`, a
separate FileProvider subclass, to avoid merging with Godot's existing provider.
The manifest exposes only `cache/diagnostics/`, uses a non-exported provider and
grants temporary read access via the sharing intent. No external-storage
permission is requested. UI-thread share failures enter the same error queue.

Compilation and packaged manifest checks pass. Android plugin execution, sharing,
permission denial and background/resume remain unverified on real devices.
