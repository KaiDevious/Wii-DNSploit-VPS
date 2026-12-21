# Architecture

## Current deployment path

1. A human creates or selects a VPS through a provider.
2. The operator reviews this repository's bootstrap script.
3. The operator runs the script on the VPS with sudo.
4. The script installs Apache, writes a default virtual host, enables the site, and configures UFW when available.
5. Diagnostics verify the local HTTP response and can test a chosen hostname against the server IP.

## Future provider provisioning

Provider adapters may eventually create instances through official APIs. Each adapter must:

- Display provider, region, image, size, estimated price, billing interval, and any trial limits before creation.
- Require an explicit approval step for every resource creation.
- Never silently retry a failed create request if that could create duplicate billable resources.
- Store credentials in a secret manager, never in source control or workflow logs.
- Support listing and inspecting resources before offering destructive actions.
- Require separate explicit approval before deletion or resizing.

GitHub Actions must not provision paid resources automatically on push or pull request.

## HTTP Host routing

Apache's first/default virtual host can serve requests that do not match another configured name-based virtual host. This repository configures a dedicated default site with a harmless marker page so the operator can test that behavior using a controlled hostname.

This is a hosting compatibility test only. It does not establish that any Wii exploit works.
