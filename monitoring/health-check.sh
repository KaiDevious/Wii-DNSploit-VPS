#!/usr/bin/env bash
set -Eeuo pipefail

URL="${1:-http://127.0.0.1/}"
BODY="$(mktemp)"
trap 'rm -f "$BODY"' EXIT

if ! curl --fail --silent --show-error --max-time 10 "$URL" -o "$BODY"; then
  echo "HTTP health check failed: $URL" >&2
  exit 1
fi

grep -Fq "WII-DNSPLOIT-VPS-HTTP-001" "$BODY" || {
  echo "Health marker missing: $URL" >&2
  exit 1
}
echo "Healthy: $URL"
