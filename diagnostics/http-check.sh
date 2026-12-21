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

if [[ -n "${HOSTNAME}" && ! "${HOSTNAME}" =~ ^[A-Za-z0-9.-]+$ ]]; then
  echo "Use a plain controlled DNS hostname (letters, digits, dots, hyphens)." >&2
  exit 2
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

check_response() {
  local label="$1"
  local url="$2"
  local body="$3"
  local headers="$4"
  shift 4

  echo "== ${label} =="
  local status
  status="$(curl --connect-timeout 5 --max-time 15 -sS "$@" \
    -D "${headers}" -o "${body}" -w '%{http_code}' "${url}")"

  if [[ "${status}" != 200 ]]; then
    echo "Expected HTTP 200; received HTTP ${status}." >&2
    sed -n '1,12p' "${headers}" >&2
    exit 1
  fi
  if ! grep -Eiq '^Content-Type:[[:space:]]*text/html([;[:space:]]|$)' "${headers}"; then
    echo "Expected a text/html response." >&2
    sed -n '1,12p' "${headers}" >&2
    exit 1
  fi
  if ! grep -Fq "WII-DNSPLOIT-VPS-HTTP-001" "${body}"; then
    echo "Marker not found in response body." >&2
    exit 1
  fi

  echo "PASS: HTTP 200, text/html, and marker verified."
}

check_response "Direct IP request" "http://${SERVER_IP}/" \
  "${TMP_DIR}/direct.body" "${TMP_DIR}/direct.headers"

if [[ -n "${HOSTNAME}" ]]; then
  check_response "Controlled Host-header request" "http://${HOSTNAME}/" \
    "${TMP_DIR}/host.body" "${TMP_DIR}/host.headers" \
    --resolve "${HOSTNAME}:80:${SERVER_IP}" -H "Host: ${HOSTNAME}"
fi
