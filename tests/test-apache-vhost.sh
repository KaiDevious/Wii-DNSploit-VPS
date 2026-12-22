#!/usr/bin/env bash
set -Eeuo pipefail

[[ "${EUID}" -eq 0 ]] || { echo "Run as root." >&2; exit 1; }
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
DOCROOT="/var/www/wii-dnsploit-vps-ci"
SITE="/etc/apache2/sites-available/000-wii-dnsploit-ci.conf"

cleanup() {
  a2dissite 000-wii-dnsploit-ci.conf >/dev/null 2>&1 || true
  rm -f "${SITE}"
  rm -rf "${DOCROOT}"
  service apache2 stop >/dev/null 2>&1 || true
}
trap cleanup EXIT

install -d -m 0755 "${DOCROOT}"
install -m 0644 "${ROOT}/webserver/index.html" "${DOCROOT}/index.html"
cat > "${DOCROOT}/.htaccess" <<\'HTACCESS\'
RewriteEngine On
RewriteRule ^eula/049/en.html$ /index.html [L]
HTACCESS
sed "s|/var/www/wii-dnsploit-vps|${DOCROOT}|g" \
  "${ROOT}/setup/apache-default.conf" > "${SITE}"
chmod 0644 "${SITE}"

a2enmod rewrite >/dev/null
a2dissite 000-default.conf >/dev/null 2>&1 || true
a2ensite 000-wii-dnsploit-ci.conf >/dev/null
apache2ctl configtest
service apache2 start

for host in controlled.example cfh.wapp.wii.com; do
  body="$(curl --fail --silent --show-error -H "Host: ${host}" http://127.0.0.1/eula/049/en.html)"
  grep -Fq 'WII-DNSPLOIT-VPS-HTTP-001' <<< "${body}"
  grep -Fq 'HTTP delivery only' <<< "${body}"
  echo "PASS Apache integration: Host ${host} received harmless EULA-route marker"
done
