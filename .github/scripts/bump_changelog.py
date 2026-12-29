#!/usr/bin/env python3
"""Prepend an upstream-bump entry to ocpp_proxy/CHANGELOG.md.

Env vars (set by the upstream-bump workflow):
  NEW_DIGEST     new pinned upstream image digest (full sha256:...)
  OLD_DIGEST     previously pinned digest
  UPSTREAM_SHA   upstream commit sha (full)
  UPSTREAM_DATE  upstream commit date (ISO); falls back to today
  NEWVER         new add-on version (already written to config.json)
"""
import datetime
import os

new_digest = os.environ["NEW_DIGEST"]
old_digest = os.environ["OLD_DIGEST"]
upstream_sha = os.environ["UPSTREAM_SHA"]
sha_short = upstream_sha[:7]
date = (os.environ.get("UPSTREAM_DATE") or "")[:10] or datetime.date.today().isoformat()
ver = os.environ["NEWVER"]

path = "ocpp_proxy/CHANGELOG.md"
with open(path) as f:
    text = f.read()

entry = (
    f"## {ver} ({date})\n\n"
    f"- Bump upstream `joulo-ocpp-proxy` image digest\n"
    f"  `{old_digest[:19]}...` -> `{new_digest}`\n"
    f"  (upstream commit [`{sha_short}`]"
    f"(https://github.com/joulo-nl/joulo-ocpp-proxy/commit/{upstream_sha}), {date}).\n\n"
)

header = "# Changelog\n\n"
assert text.startswith(header), "unexpected CHANGELOG format"
with open(path, "w") as f:
    f.write(text.replace(header, header + entry, 1))
print(f"CHANGELOG: prepended entry for {ver} ({date})")
