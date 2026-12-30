# Changelog

## 0.1.1 (2026-12-30)

- Prebuilt multi-arch image activated: `"image": "ghcr.io/mi-services/addon-ocpp-proxy"`
  in config.json. Installs now pull the CI-built image (linux/amd64 + linux/arm64,
  built by build.yml on version tags) instead of building on-device.
  Requires the ghcr package to be **public** — the HA supervisor has no registry
  credentials, so a private package makes installs fail.

## 0.1.0 (2026-12-29)

- Initial release. Thin wrapper around `joulo-nl/joulo-ocpp-proxy`
  (upstream image pinned at digest
  `sha256:8772d94a8783a444ba9e2d1685a90306e60a2bd8bf6a4f659dbeb6dde823a0d5`).
- Options mapped to upstream env vars: `primary_url`, `secondary_urls`, `port`,
  `log_level`, `append_charge_point_id`.
- `host_network: true` (charger reaches the proxy on the host LAN).
- On-device image build (no prebuilt image field yet); multi-arch CI workflow
  included for later activation.
- Docs expanded with field-validated operational notes: charger onboarding
  (discovery flow confirmation), Alfen ACE Service Installer procedure
  (Backoffice preset unlock), host-network port planning (proxy 9000 vs HA OCPP
  integration 9001), and a troubleshooting table.
