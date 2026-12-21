#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  echo "Usage: $0 SERVER_IP [CONTROLLED_HOSTNAME]"
  echo "Example: $0 203.0.113.10 test.example"
}
[[ $# -ge 1 && $# -le 2 ]] || { usage; exit 2; }
SERVER_IP="$1"
HOSTNAME="${2:-}"

command -v curl >/dev/null 2>&1 || { echo "curl is required" >&2; exit 1; }

echo "== Direct IP request =="
curl --connect-timeout 5 --max-time 15 -sS -D - "http://${SERVER_IP}/" -o /tmp/wii-dnsploit-http-body
grep -F "WII-DNSPLOIT-VPS-HTTP-001" /tmp/wii-dnsploit-http-body >/dev/null || {
  echo "Marker not found in direct response." >&2
  exit 1
}
echo "Direct HTTP marker verified."

if [[ -n "${HOSTNAME}" ]]; then
  echo "== Controlled Host-header request =="
  curl --connect-timeout 5 --max-time 15 -sS -D - \
    --resolve "${HOSTNAME}:80:${SERVER_IP}" \
    -H "Host: ${HOSTNAME}" "http://${HOSTNAME}/" \
    -o /tmp/wii-dnsploit-host-body
  grep -F "WII-DNSPLOIT-VPS-HTTP-001" /tmp/wii-dnsploit-host-body >/dev/null || {
    echo "Marker not found for controlled Host header." >&2
    exit 1
  }
  echo "Controlled Host-header marker verified."
fi
