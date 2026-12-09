# LAN platform bridge
`tools/prepare_android.py` copies BuddyLan.java into Godot's generated Gradle
source tree and registers the v2 plugin in the Android manifest. No native
GDExtension is needed. The bridge holds a Wi-Fi multicast lock while foregrounded
and exposes DHCP gateway information. It catches permission denial and null DHCP
results; broadcast, bounded unicast scanning and manual IP joining remain options.
This does not enable Wi-Fi or create a system hotspot without the user's OS controls.
