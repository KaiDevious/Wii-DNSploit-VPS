#!/usr/bin/env bash
set -Eeuo pipefail

log() { printf '[wii-dnsploit-vps] %s\n' "$*"; }
fail() { printf '[wii-dnsploit-vps] ERROR: %s\n' "$*" >&2; exit 1; }

[[ "${EUID}" -eq 0 ]] || fail "Run as root: sudo bash setup/deploy-str2hax-site.sh"
command -v curl >/dev/null 2>&1 || fail "curl is required."
command -v unzip >/dev/null 2>&1 || fail "unzip is required."
command -v sha256sum >/dev/null 2>&1 || fail "sha256sum is required."
command -v apache2ctl >/dev/null 2>&1 || fail "Apache is not installed."
command -v systemctl >/dev/null 2>&1 || fail "systemd is required."
VHOST_CONFIG="/etc/apache2/sites-available/000-wii-dnsploit-default.conf"
[[ -f "${VHOST_CONFIG}" ]] || fail "Run the updated setup/bootstrap.sh first."
grep -Eq "^[[:space:]]*AllowOverride[[:space:]]+FileInfo([[:space:]]|$)" "${VHOST_CONFIG}" || fail "Apache vhost is not configured for FileInfo overrides; rerun setup/bootstrap.sh."
apache2ctl -M 2>/dev/null | grep -q rewrite_module || fail "mod_rewrite is not enabled; rerun setup/bootstrap.sh."

PAGES_BASE_URL="${WII_DNSPLOIT_PAGES_BASE_URL:-https://kaidevious.github.io/Wii-DNSploit}"
DOCROOT="/var/www/wii-dnsploit-vps"
BACKUP_ROOT="/var/backups/wii-dnsploit-vps"
WORK="$(mktemp -d)"
BACKUP="${BACKUP_ROOT}/str2hax-$(date -u +%Y%m%dT%H%M%SZ)"
SUCCESS=0
HAD_HTACCESS=0
HAD_HAXS=0

restore_previous() {
  if [[ "${SUCCESS}" -eq 1 ]]; then return; fi
  log "Deployment did not pass verification; restoring the previous site files."
  rm -f "${DOCROOT}/.htaccess"
  rm -rf "${DOCROOT}/haxs"
  if [[ "${HAD_HTACCESS}" -eq 1 && -f "${BACKUP}/.htaccess" ]]; then
    cp -a "${BACKUP}/.htaccess" "${DOCROOT}/.htaccess"
  fi
  if [[ "${HAD_HAXS}" -eq 1 && -d "${BACKUP}/haxs" ]]; then
    cp -a "${BACKUP}/haxs" "${DOCROOT}/haxs"
  fi
  apache2ctl configtest >/dev/null 2>&1 && systemctl reload apache2 >/dev/null 2>&1 || true
}
cleanup() {
  restore_previous
  rm -rf "${WORK}"
}
trap cleanup EXIT

mkdir -p "${DOCROOT}" "${BACKUP_ROOT}" "${BACKUP}"
if [[ -f "${DOCROOT}/.htaccess" ]]; then
  HAD_HTACCESS=1
  cp -a "${DOCROOT}/.htaccess" "${BACKUP}/.htaccess"
fi
if [[ -d "${DOCROOT}/haxs" ]]; then
  HAD_HAXS=1
  cp -a "${DOCROOT}/haxs" "${BACKUP}/haxs"
fi

log "Downloading the CI-built str2hax site archive and checksum."
curl --fail --location --silent --show-error --retry 3 \
  "${PAGES_BASE_URL}/downloads/str2hax-site.zip" -o "${WORK}/str2hax-site.zip"
curl --fail --location --silent --show-error --retry 3 \
  "${PAGES_BASE_URL}/downloads/str2hax-site.zip.sha256" -o "${WORK}/str2hax-site.zip.sha256"
(cd "${WORK}" && sha256sum --check str2hax-site.zip.sha256)
unzip -tq "${WORK}/str2hax-site.zip"

for entry in .htaccess haxs/.htaccess haxs/index.html haxs/payload.png haxs/rd.png; do
  unzip -Z1 "${WORK}/str2hax-site.zip" | grep -Fxq "${entry}" || fail "Archive missing ${entry}"
done

mkdir -p "${WORK}/unpacked"
unzip -q "${WORK}/str2hax-site.zip" -d "${WORK}/unpacked"
a2enmod rewrite >/dev/null
install -m 0644 "${WORK}/unpacked/.htaccess" "${DOCROOT}/.htaccess"
rm -rf "${DOCROOT}/haxs"
cp -a "${WORK}/unpacked/haxs" "${DOCROOT}/haxs"
chown -R root:root "${DOCROOT}/haxs"
find "${DOCROOT}/haxs" -type d -exec chmod 0755 {} +
find "${DOCROOT}/haxs" -type f -exec chmod 0644 {} +

apache2ctl configtest
systemctl reload apache2

curl --fail --silent --show-error \
  -H 'Host: cfh.wapp.wii.com' \
  -D "${WORK}/eula.headers" \
  -o "${WORK}/eula.html" \
  http://127.0.0.1/eula/049/en.html
grep -Eiq '^HTTP/[0-9.]+ 200([[:space:]]|$)' "${WORK}/eula.headers"
grep -Fq '<title>End User License Agreement</title>' "${WORK}/eula.html"

curl --fail --silent --show-error \
  -H 'Host: cfh.wapp.wii.com' \
  -D "${WORK}/payload.headers" \
  -o "${WORK}/payload.png" \
  http://127.0.0.1/haxs/payload.png
grep -Eiq '^Content-Type: image/png' "${WORK}/payload.headers"
[[ "$(od -An -N8 -tx1 "${WORK}/payload.png" | tr -d '[:space:]')" == "89504e470d0a1a0a" ]]

SUCCESS=1
log "PASS: str2hax EULA page is served locally with the original Host header."
log "PASS: payload.png is served as a valid PNG."
log "Previous site files, if any, are backed up under ${BACKUP}."
log "The root marker index.html was left untouched."
log "This verifies server routing only, not Wii compatibility or exploit execution."
