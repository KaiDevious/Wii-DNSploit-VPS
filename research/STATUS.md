# Research status

## Confirmed project direction

- Build a provider-neutral VPS management repository.
- Use the GratisVPS pending order as the first candidate, without creating another order or paying.
- Keep x10Hosting as the known controlled-host baseline.
- First hosting milestone: Apache default-vhost marker page accepts a harmless, controlled Host header.

## Current implementation

- Initial Debian/Ubuntu bootstrap script.
- Apache default virtual host.
- Harmless HTTP marker page.
- Direct-IP and controlled Host-header diagnostics.
- Local HTTP health check.
- Provider provisioning policy and architecture docs.

## Not implemented

- Provider API provisioning.
- Remote deployment from GitHub Actions.
- HTTPS certificate automation.
- External uptime service integrations.
- DNS automation.

## Safety boundary

No Nintendo production DNS names are used by these tests. No Wii DNS changes are part of this repository's automated setup.
