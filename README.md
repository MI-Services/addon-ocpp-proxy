# OCPP Proxy add-on

Home Assistant add-on wrapping [joulo-nl/joulo-ocpp-proxy](https://github.com/joulo-nl/joulo-ocpp-proxy):
a lightweight OCPP 1.6 / 2.0.1 websocket proxy that connects **one charge point to
multiple CSMS backends** — one primary with full bidirectional control, plus any
number of read-only mirrors.

Typical use (MI Services home/customer setups):

```
Charge point ──OCPP──> this add-on ──PRIMARY (bidirectional)──> HA OCPP integration
                            └──SECONDARY (read-only mirror)──> wss://ocpp.joulo.nl
```

The mirror carries all charger-initiated messages (BootNotification,
StatusNotification, MeterValues, Start/StopTransaction), which is what ERE
certificate registration needs. Secondary backends cannot send commands to the
charger (upstream design).

## Status

v0.1.0 — initial wrapper, **validated end-to-end in the field** (2026-12-29):
Alfen Eve Mini (OCPP 1.6J) → this add-on → lbbrhzn/ocpp HA integration as
primary, with a Joulo cloud mirror for ERE registration. See
`ocpp_proxy/DOCS.md` for installation, configuration, the charger-onboarding
discovery flow, an Alfen-specific setup procedure, and troubleshooting.

## Layout

- `ocpp_proxy/` — the add-on (config.json, Dockerfile, run.sh, build.yaml, DOCS.md)
- `repository.json` — add-on store metadata (add this repo's URL under
  Settings → Add-ons → ⋮ → Repositories in HA)
- `.github/workflows/build.yml` — multi-arch image build on `v*` tags
  (activation planned once prebuilt images replace on-device builds)

## Upstream

- Code: https://github.com/joulo-nl/joulo-ocpp-proxy (MIT, (c) 2026 Joulo B.V.)
- This add-on is a thin wrapper: upstream image pinned by digest in
  `ocpp_proxy/Dockerfile`, options mapped to upstream env vars by `run.sh`.
  See `THIRD_PARTY_NOTICES.md`.
