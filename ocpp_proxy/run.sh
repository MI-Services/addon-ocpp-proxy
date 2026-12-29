#!/usr/bin/env bash
# Maps HA add-on options (/data/options.json) to the upstream proxy's environment
# variables, then execs the upstream entrypoint (node dist/index.js in /app).
# Upstream image: ghcr.io/joulo-nl/joulo-ocpp-proxy (MIT license, (c) 2026 Joulo B.V.).
set -euo pipefail

OPTIONS_FILE=/data/options.json

if [[ ! -f "$OPTIONS_FILE" ]]; then
  echo "FATAL: $OPTIONS_FILE not found - add-on options unavailable" >&2
  exit 1
fi

primary_url=$(jq -r '.primary_url // empty' "$OPTIONS_FILE")
if [[ -z "$primary_url" ]]; then
  echo "FATAL: option 'primary_url' is required (websocket URL of the primary CSMS)" >&2
  exit 1
fi

export PRIMARY_CSMS_URL="$primary_url"
export PORT=$(jq -r '.port // 9000' "$OPTIONS_FILE")
export LOG_LEVEL=$(jq -r '.log_level // "info"' "$OPTIONS_FILE")
export SECONDARY_CSMS_URLS=$(jq -r '.secondary_urls // [] | join(",")' "$OPTIONS_FILE")

append=$(jq -r '.append_charge_point_id // true' "$OPTIONS_FILE")
export PRIMARY_CSMS_APPEND_CHARGE_POINT_ID="$append"
export SECONDARY_CSMS_APPEND_CHARGE_POINT_ID="$append"

echo "ocpp-proxy: port=$PORT log_level=$LOG_LEVEL append_charge_point_id=$append"
echo "ocpp-proxy: primary=$PRIMARY_CSMS_URL"
echo "ocpp-proxy: secondaries=${SECONDARY_CSMS_URLS:-<none>}"

cd /app
exec node dist/index.js
