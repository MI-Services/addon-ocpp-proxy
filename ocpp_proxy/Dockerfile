# Thin wrapper around the upstream joulo-ocpp-proxy image (MIT, (c) 2026 Joulo B.V.).
# Upstream is pinned by multi-arch manifest digest - bump deliberately and record
# the new digest + upstream commit date in DOCS.md ("Upstream tracking").
# Upstream publishes no version tags (image is rebuilt on every push to main),
# hence digest pinning instead of a tag.
FROM ghcr.io/joulo-nl/joulo-ocpp-proxy@sha256:8772d94a8783a444ba9e2d1685a90306e60a2bd8bf6a4f659dbeb6dde823a0d5

USER root
RUN apk add --no-cache bash jq

COPY run.sh /run.sh
RUN chmod +x /run.sh

ENTRYPOINT ["/run.sh"]
