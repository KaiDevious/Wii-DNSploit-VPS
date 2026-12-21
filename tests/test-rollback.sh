#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

fail() { printf 'rollback test: %s\n' "$*" >&2; exit 1; }

make_mocks() {
  local bin="$1"
  mkdir -p "${bin}"
  cat > "${bin}/apache2ctl" <<'MOCK'
#!/usr/bin/env bash
[[ "${1:-}" == configtest ]] || exit 2
exit 0
MOCK
  cat > "${bin}/systemctl" <<'MOCK'
#!/usr/bin/env bash
[[ "${1:-}" == reload && "${2:-}" == apache2 ]] || exit 2
exit 0
MOCK
  for command in a2dissite a2ensite; do
    cat > "${bin}/${command}" <<'MOCK'
#!/usr/bin/env bash
printf '%s %s\n' "$(basename "$0")" "$*" >> "${MOCK_LOG}"
exit 0
MOCK
  done
  chmod +x "${bin}"/*
}

run_case() {
  local name="$1" default_enabled="$2" custom_available="$3" custom_enabled="$4"
  local base="${TMP}/${name}"
  local available="${base}/sites-available"
  local enabled="${base}/sites-enabled"
  local backup="${base}/backups"
  local bin="${base}/bin"
  local script="${base}/rollback.sh"
  local log="${base}/commands.log"
  mkdir -p "${available}" "${enabled}" "${backup}"
  make_mocks "${bin}"

  printf 'packaged default\n' > "${available}/000-default.conf"
  printf 'replacement config\n' > "${available}/000-wii-dnsploit-default.conf"
  if [[ "${custom_available}" == yes ]]; then
    printf 'original custom config\n' > "${backup}/original-000-wii-dnsploit-default.conf"
  fi
  printf 'default_enabled=%s\ncustom_available=%s\ncustom_enabled=%s\n' \
    "${default_enabled}" "${custom_available}" "${custom_enabled}" > "${backup}/original-state"

  sed \
    -e "s|/etc/apache2/sites-available|${available}|g" \
    -e "s|/etc/apache2/sites-enabled|${enabled}|g" \
    -e "s|/var/backups/wii-dnsploit-vps|${backup}|g" \
    "${ROOT}/setup/rollback.sh" > "${script}"

  if [[ "${EUID}" -eq 0 ]]; then
    MOCK_LOG="${log}" PATH="${bin}:${PATH}" bash "${script}" || fail "${name}: rollback command failed"
  else
    sudo env MOCK_LOG="${log}" PATH="${bin}:${PATH}" bash "${script}" || fail "${name}: rollback command failed"
  fi

  if [[ "${custom_available}" == yes ]]; then
    grep -Fxq 'original custom config' "${available}/000-wii-dnsploit-default.conf" || fail "${name}: original custom config not restored"
  else
    [[ ! -e "${available}/000-wii-dnsploit-default.conf" ]] || fail "${name}: generated vhost was not removed"
  fi

  if [[ "${default_enabled}" == yes ]]; then
    grep -Fq 'a2ensite 000-default.conf' "${log}" || fail "${name}: default site was not re-enabled"
  else
    grep -Fq 'a2dissite 000-default.conf' "${log}" || fail "${name}: default site was not kept disabled"
  fi

  if [[ "${custom_available}" == yes && "${custom_enabled}" == yes ]]; then
    grep -Fq 'a2ensite 000-wii-dnsploit-default' "${log}" || fail "${name}: original custom site was not enabled"
  elif [[ "${custom_available}" == yes ]]; then
    grep -Fq 'a2dissite 000-wii-dnsploit-default' "${log}" || fail "${name}: original custom site was not disabled"
  fi

  [[ ! -e "${backup}/original-state" ]] || fail "${name}: state snapshot was not cleared after success"
  printf 'PASS %s\n' "${name}"
}

run_case "restore-existing-custom-disabled" yes yes no
run_case "remove-generated-site-default-disabled" no no no
run_case "restore-existing-custom-enabled" no yes yes

printf 'All rollback behavior tests passed.\n'
