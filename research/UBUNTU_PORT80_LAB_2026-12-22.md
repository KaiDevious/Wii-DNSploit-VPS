# Ubuntu TCP/80 lab — 2026-12-22

## Implementation

The VPS repository now uses its actual setup/bootstrap.sh script inside a disposable GitHub Actions Ubuntu runner. The bootstrap installs Apache, installs the harmless marker page, enables the project's default virtual host, and starts Apache.

The Apache vhost maps both:
- `/` → harmless marker page
- `/eula/049/en.html` → same harmless marker page

The route is an HTTP compatibility test only. It is not the upstream str2hax payload and does not execute code.

## Successful run

Workflow: https://github.com/KaiDevious/Wii-DNSploit-VPS/actions/runs/51104463015

Commit under test: `b79cf55f3d339323ab4e9e4ea183bea0f1f7f869`

Observed:
- `apache2ctl configtest` → `Syntax OK`
- `systemctl is-active apache2` → success
- `ss -ltn` → Apache listening on `*:80`
- `Host: cfh.wapp.wii.com` + `/` → HTTP 200 and marker
- `Host: cfh.wapp.wii.com` + `/eula/049/en.html` → HTTP 200 and marker
- Project health check → `Healthy`

## Network boundary

This proves the project's Ubuntu/Apache configuration works on local TCP/80 and serves the requested Host header inside the runner. GitHub Actions runners do not expose inbound port 80 publicly by default. This run did not establish a public endpoint, test the Wii, or demonstrate exploit execution. The runner is temporary and is destroyed after the workflow.

## Next requirement

A separate public ingress/VPS is still needed for a Wii to reach the server. It must accept plain HTTP on public IPv4 TCP/80 and route the original `Host: cfh.wapp.wii.com` request to this Apache site. Do not change Wii DNS until an external synthetic test passes.
## Public endpoint diagnostic added

A manual GitHub Actions workflow now accepts a public IPv4 for a server the user owns or is authorized to test. It validates the address as globally routable, checks TCP/80, then runs `diagnostics/original-host-check.sh` using curl `--resolve` to send `Host: cfh.wapp.wii.com` to that exact IP without changing DNS.

Workflow: https://github.com/KaiDevious/Wii-DNSploit-VPS/actions/workflows/check-public-http.yml

Validation runs succeeded:
- https://github.com/KaiDevious/Wii-DNSploit-VPS/actions/runs/51108009788
- https://github.com/KaiDevious/Wii-DNSploit-VPS/actions/runs/51107997704

The endpoint checker does not configure or expose a server. It is a client-side probe only. A public IPv4 server with TCP/80 already reachable is still required.
## Live Tropic.host VPS verification

- User reported the Tropic.host Ubuntu 26.04 LTS console was up and Apache was listening on `*:80`.
- Public endpoint workflow run: https://github.com/KaiDevious/Wii-DNSploit-VPS/actions/runs/51114269581
- Target: `195.123.6.193`.
- GitHub Actions verified the address is globally routable, TCP connection to `195.123.6.193:80` succeeds, and `Host: cfh.wapp.wii.com` with `/eula/049/en.html` returns HTTP 200, `text/html`, and marker `WII-DNSPLOIT-VPS-HTTP-001`.
- This is a successful external plain-HTTP routing test to the user's VPS. It proves public IPv4 TCP/80 ingress and original Host-header routing for the harmless marker. It does not prove Wii browser compatibility, EULA application behavior, or exploit execution.
- Do not change Wii DNS yet. Next server-side milestone is deploy/validate the correct project artifact and keep the marker rollback path. Hardware testing should be a separate, explicit step after checking the exact content and rollback procedure.