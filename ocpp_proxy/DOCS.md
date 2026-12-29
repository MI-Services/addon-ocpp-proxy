# Installation & configuration

## What it does

Sits between your OCPP charge point and one or more backends (CSMS):

- **Primary CSMS** — full bidirectional connection. The primary can send commands
  (RemoteStart/RemoteStop, charging profiles) to the charger.
- **Secondary CSMS (mirror, N×)** — read-only copy of everything the charger
  initiates. Commands from secondaries are logged and discarded (upstream design).

## Install

### As a git add-on store (recommended for customer devices)

1. In HA: Settings → Add-ons → ⋮ (top right) → Repositories.
2. Add `https://github.com/MI-Services/addon-ocpp-proxy`.
3. The "OCPP Proxy" add-on appears; install it.

### Local (testing on your own HA OS host)

Copy the `ocpp_proxy/` directory to `/addons/ocpp_proxy` on the host (SSH/Samba),
then it appears under Settings → Add-ons → "Local add-ons". The supervisor
builds the image on-device on install (a few minutes on a Pi).

## Configuration

| Option | Required | Default | Maps to upstream env | Description |
|---|---|---|---|---|
| `primary_url` | yes | — | `PRIMARY_CSMS_URL` | Websocket URL of the primary CSMS (base URL; the charge point ID is appended, see below) |
| `secondary_urls` | no | `[]` | `SECONDARY_CSMS_URLS` | List of mirror backend URLs (comma-joined upstream) |
| `port` | no | `9000` | `PORT` | Port the proxy listens on. With `host_network: true` this port is on the host's interfaces — point the charger at `ws://<host-ip>:<port>/` |
| `log_level` | no | `info` | `LOG_LEVEL` | `debug`, `info`, `warn`, `error` |
| `append_charge_point_id` | no | `true` | `PRIMARY_CSMS_APPEND_CHARGE_POINT_ID` + `SECONDARY_CSMS_APPEND_CHARGE_POINT_ID` | Append the incoming charge point ID to the backend URLs |

### Port planning

The add-on uses `host_network: true` (same pattern as the evcc add-on), so its
port lives directly on the host. Pick a port that does not collide with
existing listeners (evcc 7070/8887, mosquitto 1883, the HA OCPP integration's
listen port, …). Default 9000.

### Charge point setup (example: Alfen Eve)

In the charger's web interface set the backend/CSMS URL to
`ws://<host-ip>:<port>/` (OCPP 1.6J, JSON, security profile 0). The charger
appends its own charge point ID; the proxy forwards it to the backends
(`append_charge_point_id: true`, matching how Joulo expects
`wss://ocpp.joulo.nl` + object number).

### Primary = HA OCPP integration

Point `primary_url` at the HA OCPP integration's websocket listener, e.g.
`ws://192.168.1.43:9001/` (use the host IP, not 127.0.0.1, if the integration
binds to a specific interface). Register the charge point ID in the integration
so it accepts the proxied connection.

### Secondary = Joulo (ERE certificates)

`secondary_urls: ["wss://ocpp.joulo.nl"]` keeps the Joulo cloud feed alive for
ERE registration. Joulo only receives charger-initiated messages — sufficient
for session/energy data, not for control.

## Security note

The proxy websocket has no authentication (OCPP security profile 0), same as a
direct Joulo connection. Keep it on a trusted LAN; do not expose the port to
the internet.

## Upstream tracking

Upstream (`joulo-nl/joulo-ocpp-proxy`) publishes **no version tags** — its image
is rebuilt on every push to `main`. This wrapper therefore pins the upstream
image **by multi-arch manifest digest** in `ocpp_proxy/Dockerfile`.

To bump upstream:
1. Fetch the new digest:
   `curl -sI -H "Authorization: Bearer $(curl -s 'https://ghcr.io/token?scope=repository:joulo-nl/joulo-ocpp-proxy:pull' | jq -r .token)" -H "Accept: application/vnd.oci.image.index.v1+json" https://ghcr.io/v2/joulo-nl/joulo-ocpp-proxy/manifests/main | grep -i docker-content-digest`
2. Update the `FROM` line in `ocpp_proxy/Dockerfile`.
3. Bump `version` in `ocpp_proxy/config.json` and add a CHANGELOG entry with the
   new digest + upstream commit date.

Pinned upstream digest at v0.1.0:
`sha256:8772d94a8783a444ba9e2d1685a90306e60a2bd8bf6a4f659dbeb6dde823a0d5`
(fetched 2026-12-29).

## Rollback

Stop/uninstall the add-on and repoint the charge point's backend URL to its
previous CSMS (e.g. directly to `wss://ocpp.joulo.nl`). No state is kept by the
proxy, so rollback is configuration-only.
