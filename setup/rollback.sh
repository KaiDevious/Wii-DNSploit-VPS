#!/usr/bin/env bash
set -Eeuo pipefail

log() { printf '[wii-dnsploit-vps-rollback] %s\n' "$*"; }
fail() { printf '[wii-dnsploit-vps-rollback] ERROR: %s\n' "$*" >&2; exit 1; }

[[ "${EUID}" -eq 0 ]] || fail "Run with sudo: sudo bash setup/rollback.sh"
command -v apache2ctl >/dev/null 2>&1 || fail "Apache does not appear to be installed."
command -v a2dissite >/dev/null 2>&1 || fail "a2dissite is unavailable."
command -v a2ensite >/dev/null 2>&1 || fail "a2ensite is unavailable."
command -v systemctl >/dev/null 2>&1 || fail "systemd is required."

SITE_NAME="000-wii-dnsploit-default.conf"
SITE_AVAILABLE="/etc/apache2/sites-available/${SITE_NAME}"
DEFAULT_SITE="/etc/apache2/sites-available/000-default.conf"
BACKUP_DIR="/var/backups/wii-dnsploit-vps"
STATE_FILE="${BACKUP_DIR}/original-state"
ORIGINAL_CUSTOM="${BACKUP_DIR}/original-${SITE_NAME}"

[[ -f "${STATE_FILE}" ]] || fail "Original Apache state was not found; refusing to guess the prior configuration."
# State file is generated locally by bootstrap and contains only three yes/no values.
# shellcheck disable=SC1090
. "${STATE_FILE}"
for value in "${default_enabled:-}" "${custom_available:-}" "${custom_enabled:-}"; do
  [[ "${value}" == yes || "${value}" == no ]] || fail "Original Apache state file is invalid."
done

log "Disabling the Wii DNSploit virtual host."
a2dissite "${SITE_NAME%.conf}" >/dev/null 2>&1 || true

if [[ "${custom_available}" == yes ]]; then
  [[ -f "${ORIGINAL_CUSTOM}" ]] || fail "Original custom virtual-host backup is missing; refusing to remove it."
  install -m 0644 "${ORIGINAL_CUSTOM}" "${SITE_AVAILABLE}"
  if [[ "${custom_enabled}" == yes ]]; then
    a2ensite "${SITE_NAME%.conf}" >/dev/null
  else
    a2dissite "${SITE_NAME%.conf}" >/dev/null 2>&1 || true
  fi
else
  rm -f "${SITE_AVAILABLE}"
fi

if [[ -f "${DEFAULT_SITE}" ]]; then
  if [[ "${default_enabled}" == yes ]]; then
    log "Restoring packaged default site to enabled state."
    a2ensite 000-default.conf >/dev/null
  else
    log "Restoring packaged default site to disabled state."
    a2dissite 000-default.conf >/dev/null 2>&1 || true
  fi
fi

log "Checking Apache configuration before reload."
apache2ctl configtest
systemctl reload apache2
rm -f "${STATE_FILE}" "${ORIGINAL_CUSTOM}"
log "Rollback complete. Original Apache site enablement state was restored."
log "Apache packages, marker files, and UFW rules were not removed or changed."
