# Third-party notices

This add-on wraps the following upstream project. The wrapper image is
`FROM` the upstream image, so its layers contain the upstream code.

## joulo-ocpp-proxy

- Project: https://github.com/joulo-nl/joulo-ocpp-proxy
- Copyright (c) 2026 Joulo B.V.
- License: MIT (full text in the upstream repository and in the base image)
- Used as: base image `ghcr.io/joulo-nl/joulo-ocpp-proxy`, pinned by digest in
  `ocpp_proxy/Dockerfile`; entrypoint `node dist/index.js` invoked by `run.sh`.

MIT License summary: permission is granted to use, copy, modify, merge, publish,
distribute, sublicense and sell copies, provided the copyright notice and
permission notice are included. The upstream copyright notice is preserved in
the base image layers and referenced here.
