# Online transport and operator setup

Phase 8 is authorized for v0.4. LAN ENet remains a separate option. The native
transport uses official godotengine/webrtc-native 1.2.2 (Godot 4.3+), pinned by
SHA256 in tools/install_webrtc.py. Its archive contains Android arm64 debug and
release libraries and upstream licenses. Build scripts install it automatically.

`PartySession` owns one MultiplayerPeer. LAN uses ENet; online uses
WebRTCMultiplayerPeer.create_server/create_client. Host ID is 1. Guests connect
only to the host. The same RPC handlers validate identity, input sequence/action
bounds, votes and repair actions; authoritative simulation produces winners and
rewards. Signaling never carries gameplay state. A compromised host remains
trusted; this is not a dedicated authoritative anti-cheat service.

The WebSocket service assigns peer IDs and eight-character invite codes. It
relays only allowlisted offer/answer/ICE fields inside one room, overwrites sender
IDs, rejects guest-to-guest routing, caps rooms at six peers and bounds message
sizes/rates. Leaving removes the signaling peer; the session retains its existing
30-second gameplay reservation. Rejoining the same room uses the existing local
identity/token. Host loss closes the room. No host migration or public room
listing is provided; discovery is by private invite code. Codes are not accounts.

## Local validation

```
python tools/install_webrtc.py
python -m pip install -r online/requirements.txt
python -m unittest discover -s online -p 'test_*.py' -v
GODOT=/path/to/Godot_v4.3-stable_linux.x86_64 python tests/online_integration.py
```

The last command starts a local signaling process and six actual Godot processes.
It is a real native WebRTC path on loopback, not evidence of internet NAT traversal,
TURN relay, Android execution or a production deployment.

## Deploying a service

Run `online/server.py` behind a TLS reverse proxy with WebSocket upgrade support.
Default bind is 127.0.0.1:9080. Set SIGNAL_BIND/PORT only for your deployment.
Use a valid certificate and WSS public endpoint. Limit concurrent connections,
connection lifetime and per-IP attempts at the proxy; monitor availability without
logging SDP, ICE candidates, invite codes or credentials. Configure origin policy
for any future web client. In-memory rooms disappear on restart; run one instance
or implement shared room routing before scaling horizontally.

Deploy an operator-owned TURN service with UDP/TCP/TLS reachability and allocate
its relay port range. Supply short-lived per-user TURN credentials through your
trusted provisioning process. Never embed a TURN shared secret or permanent
password in the APK, repository, logs or Pages. Credential issuance/authentication,
service ownership, DNS/TLS, abuse controls and production deployment still require
operator setup. No hosted endpoint or credentials are provided by this project.

In ONLINE enter the WSS endpoint and an ICE array, for example entries with
`urls` (STUN/TURN URI), `username` and `credential`. Actual values must come from
your operator. The sensitive field is masked and held in memory, not saved to
profile or diagnostics. Leave the code blank to create; share the returned code.
The client allows ws:// only for explicit 127.0.0.1 development tests. It never
silently substitutes LAN, bots or a simulated transport on failure.

Validate two independent internet networks and a forced-relay scenario before
advertising online play. Test failed signaling/TLS, ICE timeout, expired TURN,
guest reconnect, host loss, background/resume and all six modes with six devices.

A minimal operator deployment is included in `online/compose.yaml`: set
`SIGNAL_DOMAIN` to your owned DNS hostname and run `docker compose up --build -d`
in that directory. DNS must resolve to the host; ports 80/443 must be reachable
for certificate provisioning. Caddy proxies WSS to the private signaling container.
This configuration has not been deployed or verified remotely. Add your hosting
provider's connection/rate limits and access policy before public exposure; the
signaling app's per-connection limits do not constitute full DDoS protection.
TURN is separate; this composition does not deploy or invent TURN credentials.
