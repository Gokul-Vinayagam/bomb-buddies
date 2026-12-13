# Third-party notices

The game artwork and synthesized audio are original procedural content in this
repository. There are no downloaded character, arena, music or sound-effect assets.

- Godot Engine 4.3: MIT license, https://godotengine.org/license/ . Exported binaries
  also include Godot's third-party components under their respective licenses.
  Engine/source distributions contain the full copyright and license inventory.
- GUT 9.3.0 by bitwes and contributors: MIT license. Vendored under
  `game/addons/gut` strictly for testing and excluded from game exports. Its own
  license and framework UI assets are retained there.
- gdtoolkit 4.5.0: MIT license, used for formatting and linting; not included in APK.
- OpenJDK/Temurin and Android build tools: build-only dependencies downloaded by
  the bootstrap script, governed by their own licenses. Not part of this source
  archive or the original game assets.


## Native WebRTC

Official godotengine/webrtc-native 1.2.2, fetched with a pinned SHA256 by
`tools/install_webrtc.py`. Upstream MIT and dependency notices are installed under
`game/addons/webrtc_native/`. The archive supplies Android arm64 and desktop libraries;
third-party binaries are not original game assets. See upstream release and its
`thirdparty/README.md` for libdatachannel, mbedTLS and usrsctp licensing.
