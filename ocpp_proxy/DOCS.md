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
| `primary_url` | yes | `ws://homeassistant.local:9001/` | `PRIMARY_CSMS_URL` | Websocket URL of the primary CSMS (base URL; the charge point ID is appended, see below) |
| `secondary_urls` | no | `[]` | `SECONDARY_CSMS_URLS` | List of mirror backend URLs (comma-joined upstream) |
| `port` | no | `9000` | `PORT` | Port the proxy listens on. With `host_network: true` this port is on the host's interfaces — point the charger at `ws://<host-ip>:<port>/` |
| `log_level` | no | `info` | `LOG_LEVEL` | `debug`, `info`, `warn`, `error` |
| `append_charge_point_id` | no | `true` | `PRIMARY_CSMS_APPEND_CHARGE_POINT_ID` + `SECONDARY_CSMS_APPEND_CHARGE_POINT_ID` | Append the incoming charge point ID to the backend URLs |

### Port planning (field-validated)

The add-on uses `host_network: true`, so its port lives directly on the host —
**and so does a host-networked primary** such as the lbbrhzn/ocpp HA integration.
Their defaults collide (both 9000). A working layout, validated on a Pi with HA OS:

- proxy add-on: **9000** (charger connects here)
- HA OCPP integration (lbbrhzn/ocpp): **9001** (set in its config flow; its
  default is 9000 — change it *before* the proxy takes 9000, or the integration
  fails to bind)
- `primary_url`: `ws://<host-ip>:9001/`

Avoid other host listeners (evcc 7070/8887, mosquitto 1883, …).

### Charge point setup

Point the charger's backend/CSMS URL at `ws://<host-ip>:<port>` — **nothing
after it**. Chargers that append their own identifier (Alfen appends its object
number, like it does for `wss://ocpp.joulo.nl`) produce
`ws://<host-ip>:<port>/<chargePointId>`; the proxy **requires** that ID in the
path and rejects connections without it. With `append_charge_point_id: true`
(the default) the proxy forwards it to every backend, so the primary and the
mirrors all see the same charge point identity.

Verified against lbbrhzn/ocpp v0.15.1: the integration takes the **last path
segment** as the charge point ID, and its default authorization key is empty
(OCPP security profile 0, no HTTP Basic auth). So
`primary_url = ws://<host-ip>:9001/` + append works as-is.

**Alfen (ACE Service Installer, FW6.x)** — field-validated procedure:
1. Connectivity → General → set **Backoffice preset** to
   `<Manually enter backend settings>` and Save. While a preset (e.g. Joulo) is
   selected, the CSMS URL field on the Network Profile tabs is **locked**.
2. Network Profile 1 → CSMS URL `ws://<host-ip>:9000`, Protocol OCPP 1.6,
   Security Profile 0. Leave the OCPP identifier/object number unchanged — it
   becomes the charge point ID end-to-end (primary and mirrors).
3. Save and **restart the charger** (Alfen requires this; an active charging
   session ends).

### Primary = HA OCPP integration (lbbrhzn/ocpp)

Set `primary_url` to the integration's websocket listener, e.g.
`ws://192.168.1.43:9001/` (use the host IP). In the integration's config flow,
set its listen port to one that does not collide with the proxy (see Port
planning) and pin the OCPP version to match the charger (e.g. `1.6`).

### Charger onboarding: the discovery flow (important, field-validated)

The lbbrhzn/ocpp integration **deliberately closes the websocket of any
unknown charge point**: on connect it starts a *discovery flow* in HA and
returns, waiting for that flow to be confirmed and the entry to reload. Symptom:
the proxy log shows a repeating loop of `charger connected` → `primary
connected` → `primary disconnected (code 1000)` every few seconds, and mirror
connects fail as a consequence (session teardown).

**Fix**: confirm the discovery in HA — Settings → Devices & Services →
Discovered (or the open flow) → the charge point (unique ID = the charge point
ID from the URL path, e.g. the Alfen object number). The `cp_user` form asks for
installation values; the ones that matter:

- `cpid` — name used for the device/entities (e.g. `alfen`)
- `max_current` — **set to the actual supply limit** (e.g. 16 for a single-phase
  16 A connection; the form default 32 is wrong for most homes)
- `three_phase_supply` — leave **off** for a single-phase supply
- `meter_interval` — how often the charger sends MeterValues; 10 s gives fresh
  power readings for energy management
- `force_smart_charging` — leave off unless the charger is Smart-Charging
  licensed and you want charging profiles
- `authorization_key` — leave empty for security profile 0

After confirming, the charger's next reconnect stays up (watch for
`primary connected` without a following `primary disconnected` in the proxy
log). Note for customer rollouts: **every new charge point needs this
confirmation step** — it is not automatic.

### Secondary = Joulo (ERE certificates)

`secondary_urls: ["wss://ocpp.joulo.nl"]` keeps the Joulo cloud feed alive for
ERE registration. Joulo only receives charger-initiated messages — sufficient
for session/energy data, not for control. The mirror connects once the primary
session is up; if the primary drops, the whole session (including mirrors) is
torn down by design.

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| Proxy log loops `charger connected` → `primary connected` → `primary disconnected (1000)` | Discovery flow not confirmed — see "Charger onboarding" above |
| Proxy log: `rejected connection: no charge point ID in path` | Charger connects without an identifier in the URL; check its CSMS URL/identifier settings (Alfen appends its object number automatically) |
| Mirror (`secondary error ... before the connection was established`) | Usually a consequence of the primary dropping (session teardown) — fix the primary first; also check outbound 443 from the host |
| HA integration fails to bind its port | Port collides with the proxy or another host listener — see Port planning |
| Charger shows in HA but no meter values | Check `meter_interval` in the charge point's options and that the charger sends MeterValues (measurand autoconfig) |

## Security note

The proxy websocket has no authentication (OCPP security profile 0), same as a
direct Joulo connection. Keep it on a trusted LAN; do not expose the port to
the internet.

## Upstream tracking

Upstream (`joulo-nl/joulo-ocpp-proxy`) publishes **no version tags** — its image
is rebuilt on every push to `main`. This wrapper therefore pins the upstream
image **by multi-arch manifest digest** in `ocpp_proxy/Dockerfile`.

**Automated bumps**: the workflow `.github/workflows/upstream-bump.yml` checks
daily (05:23 UTC, also manually via workflow_dispatch) whether the upstream
image digest changed. On change it opens a PR that bumps the pinned digest, the
add-on patch version and the CHANGELOG — review and merge it; optionally tag
`v<version>` afterwards to build the prebuilt image via `build.yml`.

Manual bump (same steps the workflow performs):
1. Fetch the new digest:
   `curl -sI -H "Authorization: Bearer $(curl -s 'https://ghcr.io/token?scope=repository:joulo-nl/joulo-ocpp-proxy:pull' | jq -r .token)" -H "Accept: application/vnd.oci.image.index.v1+json" https://ghcr.io/v2/joulo-nl/joulo-ocpp-proxy/manifests/main | grep -i docker-content-digest`
2. Update the `FROM` line in `ocpp_proxy/Dockerfile`.
3. Bump `version` in `ocpp_proxy/config.json` and add a CHANGELOG entry with the
   new digest + upstream commit date.

Historical pin at v0.1.0 (current pin: see `ocpp_proxy/Dockerfile`):
`sha256:8772d94a8783a444ba9e2d1685a90306e60a2bd8bf6a4f659dbeb6dde823a0d5`
(fetched 2026-12-29).

## Rollback

Stop/uninstall the add-on and repoint the charge point's backend URL to its
previous CSMS (e.g. directly to `wss://ocpp.joulo.nl`; for Alfen FW6.x: set the
Backoffice preset back or enter the old URL manually). No state is kept by the
proxy, so rollback is configuration-only.
