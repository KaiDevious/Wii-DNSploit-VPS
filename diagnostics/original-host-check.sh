#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  echo "Usage: $0 SERVER_IPV4"
  echo "Sends a harmless synthetic Host: cfh.wapp.wii.com request to the supplied server IP."
  echo "Only use an IP you own or are authorized to test."
}
[[ $# -eq 1 ]] || { usage; exit 2; }
SERVER_IPV4="$1"

if ! python3 - "${SERVER_IPV4}" <<'PY'
import ipaddress
import sys

try:
    address = ipaddress.IPv4Address(sys.argv[1])
except ipaddress.AddressValueError:
    raise SystemExit(1)
if not address.is_global:
    raise SystemExit(1)
PY
then
  echo "Provide a globally routable public IPv4 address." >&2
  exit 2
fi
command -v curl >/dev/null 2>&1 || { echo "curl is required" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT
url="http://cfh.wapp.wii.com/eula/049/en.html"

status="$(curl --silent --show-error --connect-timeout 5 --max-time 15 \
  --resolve "cfh.wapp.wii.com:80:${SERVER_IPV4}" \
  -D "${tmp}/headers" -o "${tmp}/body" -w '%{http_code}' "${url}")"

if [[ "${status}" != "200" ]]; then
  echo "FAIL: expected HTTP 200, received HTTP ${status}." >&2
  sed -n '1,15p' "${tmp}/headers" >&2
  exit 1
fi
if ! grep -Eiq '^Content-Type:[[:space:]]*text/html([;[:space:]]|$)' "${tmp}/headers"; then
  echo "FAIL: response is not text/html." >&2
  sed -n '1,15p' "${tmp}/headers" >&2
  exit 1
fi
if ! grep -Fq 'WII-DNSPLOIT-VPS-HTTP-001' "${tmp}/body"; then
  echo "FAIL: harmless marker missing; Host routing did not reach this project page." >&2
  exit 1
fi

echo "PASS: server ${SERVER_IPV4}:80 accepted Host: cfh.wapp.wii.com"
echo "PASS: /eula/049/en.html returned HTTP 200, text/html, and the harmless marker."
echo "NOTE: This is an HTTP routing test only; it does not test Wii compatibility or code execution."
