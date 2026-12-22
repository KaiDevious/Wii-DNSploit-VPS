# Public relay candidate check — 2026-12-22

## Required behavior

The Wii requests plain HTTP on TCP port 80 and sends the original Host header `cfh.wapp.wii.com`. A viable relay for the GitHub Actions Ubuntu runner must therefore accept public IPv4 TCP/80, preserve the incoming Host header (or provide a raw TCP pass-through), and forward to the runner's Apache listener. A random high public port is not sufficient because the Wii's HTTP URL uses the default port 80.

## Candidates checked

### OpenPort — not yet qualified

Official site: https://openport.pw/

- Advertises free TCP/UDP forwarding, no signup, no card, and a persistent assigned public port.
- CLI exposes a local port and prints the assigned public port.
- Public documentation does not state that the assigned port can be 80 or that port 80 is available.
- Verdict: interesting raw-TCP candidate, but do not integrate or call it Wii-compatible until an actual allocation confirms public TCP/80.

### Portmap.io — does not meet the free-plan requirement as documented

Official pages:
- https://portmap.io/
- https://portmap.io/support

- Free Basic plan provides one forwarding rule and a random external port.
- Custom external ports are a Premium feature.
- Support FAQ says ports 80/443 are available only for its OpenVPN HTTP/HTTPS protocols and are shared; it does not establish that a free arbitrary Host request for `cfh.wapp.wii.com` will route to a customer's rule.
- Custom domain/Host-as-custom-domain configuration is documented as Premium.
- Verdict: not qualified for the original Wii Host header and fixed public port 80.

### Portwarp — not yet qualified

Official pricing: https://portwarp.com/pricing

- Advertises a $0 plan with one active tunnel, TCP/UDP support, and two extra ports per tunnel.
- Free plan excludes custom domains; the pricing page does not document public port 80 allocation or arbitrary Host-header ingress.
- Verdict: insufficient evidence; do not treat as compatible.

### Pinggy — free TCP exists, but not suitable for Wii port 80

Official site: https://pinggy.io/

- Free plan includes TCP tunnels, but free tunnels time out after 60 minutes.
- TCP endpoint is assigned as a public host and port; documentation does not offer fixed public port 80.
- HTTP tunnels use public HTTPS URLs and terminate TLS at the edge, so they are not equivalent to raw plain-HTTP TCP/80.
- Verdict: useful for temporary TCP diagnostics, not a verified solution for the Wii's default HTTP port.

### Portwarp — still unqualified

Official site: https://portwarp.com/

- Advertises free TCP/UDP tunnels and no payment card.
- Public docs demonstrate arbitrary service ports and public endpoints, but do not state that free users can reserve public TCP/80 or preserve an arbitrary incoming Host header at that port.
- Verdict: not qualified until those two behaviors are documented or tested.

### Serveo — previously tested, rejected

- Assigned tunnel hostname successfully reached the runner and forwarded a configured backend Host header.
- A request arriving at the relay edge with the original Wii Host header returned HTTP 502 because edge routing depended on Serveo's assigned hostname.
- Verdict: not compatible with the required original Host at public ingress.

### tunnl.gg — tested, rejected

Official docs: https://tunnl.gg/docs

- Free SSH reverse tunnel starts without an account and accepts `-R 80:localhost:8080`; this means remote application-port mapping, not proof of a public plain-HTTP listener that accepts arbitrary Host headers.
- GitHub Actions test commit: `7e8e85b3ebb80c347759a8f21e09b3bd91786ec7`.
- Workflow run: https://github.com/KaiDevious/Wii-DNSploit-VPS/actions/runs/51100128507
- Harmless Apache marker was successfully reached through the assigned HTTPS URL (`HTTP/2 200`).
- Plain HTTP to the assigned hostname returned `301 Moved Permanently`.
- Synthetic plain HTTP request to the relay edge IP with `Host: cfh.wapp.wii.com` returned `409 Conflict`, Cloudflare error 1001; the marker origin was not reached.
- Verdict: **not compatible** with the Wii's original plain-HTTP Host request. The temporary tunnel was stopped at job end.

### GOST Wisper — tested, rejected

Official documentation: https://gost.run/en/tutorials/reverse-proxy-tunnel/

- GOST's public Wisper service anonymously allocates a temporary endpoint, documented as valid for 24 hours. It exposes the service at an assigned `*.gost.run` hostname.
- GitHub Actions test commit: `6b74343485c3f320847f90a070f96df120e90962`.
- Workflow run: https://github.com/KaiDevious/Wii-DNSploit-VPS/actions/runs/51100446972
- Harmless Apache marker reached through assigned HTTPS endpoint: `HTTP/2 200`.
- Plain HTTP to assigned hostname returned `301 Moved Permanently` from Cloudflare.
- Synthetic plain HTTP request with `Host: cfh.wapp.wii.com` returned `409 Conflict`, Cloudflare error 1001; marker origin was not reached.
- Verdict: **not compatible** with original Wii plain-HTTP Host request. Tunnel process stopped after test.

### OpenPort — documentation disqualifies both current variants

- **OpenPort.pw** advertises free no-signup raw TCP/UDP forwarding and a permanent assigned public port. Its examples explicitly connect using `openport.pw:<assigned_port>`; it does not document allocation of public port 80. Source: https://openport.pw/
- **Openport.io HTTP forwarding** is a separate service/product. Its docs confirm public HTTP on port 80, but routing is hostname-based and the application receives the generated `*.u.openport.io` Host header, not the original Host. A free account is required for HTTP forwarding. Source: https://openport.readthedocs.io/en/latest/http_forwarding.html
- Verdict: neither documented option meets both fixed public TCP/80 and original Host preservation. No signup or test tunnel was created.

### HYEHOST free shared hosting — lead paused / Host routing unknown

- Official free-hosting page advertises $0 hosting, no card, DirectAdmin + LiteSpeed, one site, and 30-day manual renewal. It is for genuine personal/non-commercial websites and testing. Source: https://hyehost.org/free-hosting
- The page says the site can be published to a free hosted domain, but does not document an arbitrary-host/default-vhost feature or confirm plain HTTP ingress behavior for an unrelated Host header.
- HYEHOST's own blog currently says new shared, WordPress, reseller, and free-hosting orders are paused. Source: https://hyehost.org/blog/web-hosting-vs-vps-hosting
- Verdict: not testable as a current candidate; do not create an account or assume it would accept `Host: cfh.wapp.wii.com`. Revisit only if orders reopen and the provider confirms default-vhost behavior or offers an authorized controlled-host test.

### Additional shared-hosting leads — feature claims do not establish catch-all Host support

- **FreeWHA (Free Web Hosting Area):** advertises free subdomains, Apache 2.4, `.htaccess`/mod_rewrite, and explicitly says HTTPS support is still under revision. This makes it a plausible plain-HTTP shared-hosting test target, but its public page does not state that unknown Host headers are routed to a customer's account. An account and assigned server IP would be needed for a meaningful synthetic test. Source: https://www.freewebhostingarea.com/
- **HostingOne:** advertises a $0 PHP/cPanel plan, free subdomain option, and LiteSpeed. It documents neither default-vhost control nor arbitrary Host handling. Source: https://www.hostingone.net/free-web-hosting/php/
- **GoogieHost:** advertises free DirectAdmin/LiteSpeed hosting with free subdomains and SSL, but does not document catch-all Host routing. It is also a previously investigated provider; do not repeat signup or verification attempts without new evidence. Source: https://googiehost.com/freephphosting
- **HOKAS:** advertises a free PHP container and browser-based file manager, but its own-hostname ingress model does not establish arbitrary Host acceptance; previous browser verification friction makes it a poor next step. Source: https://hokas.net/free-php-hosting
- Verdict: FreeWHA is the only newly identified shared-host candidate worth keeping on a watchlist for a later controlled-host test. None is currently verified for original Wii Host delivery. No accounts were created and no DNS was changed.

### FreeWHA terms review — disqualified for this project

- FreeWHA advertises Apache 2.4, mod_rewrite, .htaccess, free subdomains, and free hosting. Source: https://freewha.com/
- Its own error/terms page explicitly prohibits private projects, test websites, APIs, bots, password-protected sites, streaming, and storage on the free tier; accounts may be terminated. Source: https://err.freewebhostingarea.com/not_allowed.html
- Our harmless marker/Host-header validation site is a test project, so using this free plan would violate the provider's stated terms. Do not register or deploy the project there.
- The provider also does not document arbitrary unknown Host-header routing. Verdict: disqualified on terms and unverified routing, despite Apache feature compatibility.

### 67hosting — not yet qualified

- Documentation advertises free static sites on `name.host67.com` and custom-domain A-record setup. Source: https://host67.com/docs
- It documents no arbitrary Host-header/default-vhost behavior, no evidence that a custom domain can be skipped, and no confirmation of original-host acceptance. Static hosting may route only registered site hostnames.
- Verdict: informational lead only; no account or deployment until provider documents or confirms catch-all Host behavior and permitted testing.

### Catch-all/default-vhost clarification — what actually has to be controlled

- Apache's documented behavior: for a matching address/port with name-based vhosts, an unrecognized `Host:` is served by the first configured vhost. The server operator controls that ordering; a normal account's `.htaccess` cannot reorder server-level vhosts. Source: https://httpd.apache.org/docs/current/vhosts/examples.html
- A wildcard DNS record (for example `*.example.com`) only makes names under a domain resolve. It cannot make a provider accept an unrelated hostname such as `cfh.wapp.wii.com`, and it does not change the HTTP Host header. Source: https://www.namecheap.com/support/knowledgebase/article.aspx/597/2237/how-can-i-set-up-a-catchall-wildcard-subdomain/
- Plesk documents that unknown-host requests can be routed to a default domain/default virtual host, but this is a server/provider-level setting, not a capability automatically granted to each shared-hosting customer. Source: https://docs.plesk.com/en-US/obsidian/administrator-guide/website-management/websites-and-domains/virtual-hosts-configuration/
- InfinityFree's own forum confirms wildcard subdomains are not supported on its free tier and each hostname must be added individually. This does not prove all arbitrary-host behavior, but it rules out treating wildcard DNS as a workaround there. Source: https://forum.infinityfree.com/t/wildcard-subdomain-shows-domain-suspended-although-dns-points-correctly/117128
- Consequence: the remaining viable hosting route is either (a) a provider explicitly offering a customer-selectable default vhost on the shared public IPv4:80 listener, or (b) a free public HTTP reverse proxy that accepts arbitrary Host values at ingress and forwards the original Host unchanged. No newly discovered service has yet documented all of those properties.

### Apache matching nuance — default name-based vhost vs `_default_`

- Apache distinguishes an unknown Host on an address/port that already has name-based vhosts from a request to an address/port with no matching vhost set.
- When the address/port is already used by name-based vhosts, an unknown or absent Host is served by the first configured name-based vhost. The special `<VirtualHost _default_:80>` does **not** override that case. Source: https://httpd.apache.org/docs/current/en/vhosts/examples.html
- Apache's in-depth matching documentation confirms that vhost order matters for each address set and that the main server only handles requests when no vhost matches the destination address/port. Source: https://httpd.apache.org/docs/current/vhosts/details.html
- Plesk documents a provider-level "default domain" and "default virtual host" resolution path for requests whose hostname does not match a configured site. This confirms the feature exists in control panels, but does not show that a shared-hosting customer can select their account as the default. Source: https://docs.plesk.com/en/for-hosters-and-providers/advanced-admin-linux/virtual-hosts-configuration/about-virtual-hosts-configuration/
- Search outcome: no newly verified free provider was found that gives a normal customer control of the first/default vhost on a shared public IPv4:80 listener. No new signup or deployment recommended.

### DirectAdmin "Set as Default" is ambiguous — do not treat it as proof of catch-all routing

- DirectAdmin's user-level "Set as Default" can select the account's primary/default domain and affect the `/~username` or `public_html` mapping. It does not, by itself, prove the provider has configured that account as the first server-level name-based vhost for the shared IPv4:80 listener. Source: https://faq.rahul.net/?cmd=install
- Some DirectAdmin forum answers describe the setting as changing the default website on the server IP, but this is not a universal guarantee; server templates, webserver stack, and provider configuration matter. Source: https://forum.directadmin.com/threads/default-website-on-server-ip.54915/
- Plesk's provider documentation makes the separation explicit: a default domain is configured for a specific IP address, and a separate default virtual host catches requests not resolved by a default domain. This is provider-side routing. Source: https://docs.plesk.com/en/for-hosters-and-providers/advanced-admin-linux/virtual-hosts-configuration/about-virtual-hosts-configuration/
- Our x10Hosting synthetic test already sent `Host: cfh.wapp.wii.com` to the hosting IP and received the provider's generic 404, so x10's current configuration does not route that unknown Host to our account. Do not assume toggling DirectAdmin's account default will fix it without provider confirmation and a controlled test.
- Result: no newly qualified provider. The next candidate must explicitly confirm that setting an account's primary/default domain makes its content the first/default HTTP vhost for unknown Host headers on the shared IPv4.

### DOM Cloud free plan — not a catch-all solution

- DOM Cloud advertises a no-payment-information free plan with 1.5 GB storage, 2 GB monthly outbound traffic, SSH/Git integration, and a `*.domcloud.dev` hostname. An invitation code is required unless the GitHub account is older than six months and has at least one follower. Source: https://domcloud.co/docs/intro/free-plan
- Free sites have an outbound firewall blocking most third-party HTTP destinations; free-domain visitors see an interstitial/banner. The docs do not establish that a customer's site becomes the default vhost for arbitrary unrelated Host headers.
- Verdict: not qualified. The invitation gate is an additional access barrier, and no arbitrary-Host/default-vhost support is documented. No account or site created.

### Correction: Plesk "default website for an IP" is not proof of unknown-Host routing

- Plesk's documented "Default site" selection is described for visitors browsing the IP address itself rather than a domain name. It should not be cited as proof that arbitrary unknown Host headers are sent to that website. Source: https://docs.plesk.com/en/administrator-documentation/server-administration/ip-addresses-management/
- The relevant requirement remains explicit provider-side handling of unknown Host values on the shared IPv4:80 listener. A default site for IP-only requests is insufficient.

### Virtualmin customer toggle — technically ideal, but requires server-level hosting

- Virtualmin exposes `Default website for IP address` under Web Configuration → Website Options. Its documented behavior is to serve the selected virtual server for requests whose hostname does not match a configured Virtualmin domain. Source: https://www.virtualmin.com/docs/server-components/virtual-servers/
- Community examples confirm this catches nonexistent hostnames on that server, not just requests made by IP address. Source: https://forum.virtualmin.com/t/any-non-existant-subdomain-shows-main-website/117984
- Important limitation: Virtualmin is a server administration panel installed by the VPS/server operator. This is not a feature a typical shared-hosting customer can enable through .htaccess or an ordinary account panel. It requires the hosting provider to expose the setting or grant control of the Virtualmin server.
- Plesk likewise has a provider-admin setting to assign a default website to an IP address; official docs place it under IP Addresses management. Source: https://docs.plesk.com/en/administrator-documentation/server-administration/ip-addresses-management/
- No free, no-card provider found in this pass that offers this control to an ordinary shared-hosting account. No signups, purchases, or network changes.

### Re-check of free VPS/NAT options — public port 80 still unavailable

- **VPSFree.io:** current official terms describe free servers as LXC/NAT containers with a shared public IPv4 and assigned forwarded-port blocks; free instances run 10 days and require sponsor renewals. Its own NAT guide explicitly says shared IPv4 ports 80 and 443 belong to the host, so they cannot be bound by a free instance. Sources: https://vpsfree.io/terms and https://vpsfree.io/blog/what-is-nat-vps
- **KmerHosting:** official Free VPS docs state the free LXC receives one SSH port on the shared public IPv4 and HTTPS through its Domains tab. It does not offer an arbitrary public TCP/80 listener. Source: https://kmerhosting.com/docs/services/free-vps
- **TheUltraHost:** free student VPS is KVM but uses IPv6 plus 20 NAT IPv4 ports; it does not document fixed public TCP/80, and eligibility requires student verification. Source: https://theultrahost.com/free-vps
- **Simafri:** free VPS uses a provider front end to serve customer-owned, verified domains over HTTP/HTTPS; domain ownership is required and the front end does not document arbitrary Host routing. Source: https://www.simafri.com/en/free-vps/
- **GratisVPS:** excluded by the user's explicit instruction; do not revisit or recommend it.
- Verdict: none of these is a viable replacement for a public IPv4:80 listener accepting the original unowned Host header. No account was created and no payment or DNS change was made.

### GratisVPS re-check — existing free trial order is not yet confirmed provisioned (2026-12-22)

- The user's existing order confirmation for order `4991560301` identifies product `Free VPS (Trial) - KVM VPS Free Trial`, Los Angeles (2Gbps), Ubuntu 24.04, and $0 due. The email says a separate setup email will follow; no server IP or credentials are included in the confirmation.
- Gmail search of the connected inbox found the order confirmation dated 2026-12-21 but no subsequent GratisVPS provisioning/activation email or server credentials as of this check. This is evidence of no email found in that inbox search, not proof that the provider's control panel has no status update.
- The confirmation's “click here” link points to a generic knowledgebase article about activating/knowing when a VPS is ready, not an order-specific activation token. The provider's own guide says to check Client Area → Services → Your VPS; status Pending means not ready, Active means ready, and a ready server email should contain IP, root username/password and OS details. Source: https://gratisvps.net/manage/knowledgebase/8/How-to-Know-When-Your-VPS-Is-Ready.html
- Current public site advertises a new $0 free plan with 2 vCPU, 2 GB RAM, 40 GB NVMe, 5 TB/month, shared IPv4+IPv6, and a one-year term. Source: https://gratisvps.net/
- Current order catalog lists a $0 KVM VPS Free Trial separately; the paid KVM VPS Pro item shows out of stock. Source: https://gratisvps.net/manage/store/free-vps
- The existing order's legacy trial description/specification differs from the newly advertised one-year free plan. Do not place a second order, upgrade, or enter payment details. First check the existing order's status in the client area. If Pending, ask support about the existing order number only; if Active, verify the provided public IP and SSH access before using it.
- Verdict: GratisVPS is reopened for checking the already-existing $0 order only. No new order, payment, or server configuration was performed. Provisioning remains unverified.

### BrowserPod Edge Portals — useful public previews, not a public port-80 server

- BrowserPod runs its Linux-like microVM inside the user's browser tab, not on a persistent cloud VM. Edge Portals assign a random hostname in the form `<id>-<port>.browserportal.io` for a port opened inside the pod. Sources: https://browserpod.io/ and https://browserpod.io/features/portals/
- The docs say anyone with the generated link can reach the server, with 1,000 Edge connected hours free per month. The public hostname is generated per port; custom domains require self-hosted Enterprise Edge.
- This does not establish a public IPv4 TCP/80 listener or acceptance of an unrelated original `Host: cfh.wapp.wii.com`. The edge routes by its generated Portal hostname. It also requires the user's browser tab/pod to remain active, so it is not an always-on server.
- Verdict: potentially useful for browser demos, but not suitable for the Wii's plain HTTP request to the original Nintendo hostname. No account/API key or pod was created.

### Other temporary compute leads

- **Tropic.host:** advertises a five-day Ubuntu 24.04 trial with root SSH and no card, but its public page describes an HTTPS-ready `*.pal.mk` address; it does not confirm raw public IPv4 TCP/80 or arbitrary original Host handling. It is time-limited and deleted unless the user tops up. Source: https://tropic.host/en/free-vps
- **Redundant Web Services sandbox:** offers a 15-minute Ubuntu 24.04 container with no signup/card, but its page describes an isolated terminal and automatic deletion, not public inbound networking. Source: https://www.redundantwebservices.com/sandbox
- **Prolink.org:** offers a one-hour public-IPv4 Debian VPS but requires a €0 card or IBAN verification, so it is excluded under the no-card constraint. Source: https://prolink.org/en/free-trial
- Verdict: none of these is currently a qualifying public port-80 option. No signups or payment details entered.

### NAT VPS re-check: Natbox and current GratisVPS free plan

- **Natbox free trial:** official FAQ states the five forwarded IPv4 ports include SSH plus four high-numbered app ports; public IPv4 TCP/80 and 443 are shared and routed only for domains verified in the Domains tab. An unlinked Host receives a provider error page. The domain-verification requirement cannot be met for `cfh.wapp.wii.com`, which the user does not own. Sources: https://natbox.io/faq and https://natbox.io/docs
- Natbox's trial is one month, no card, but drops are extremely limited and its own history says slots sell out in under minutes. Even if obtained, the domain-routing restriction disqualifies it for the original Nintendo Host header.
- **GratisVPS current free plan:** official docs now clarify shared IPv4 means services are reached through ports assigned to the server; a dedicated IPv4 is a paid-plan feature. Public IPv6 is assigned separately. Sources: https://gratisvps.net/free-vps-server.html and https://gratisvps.net/plans.html
- The user's existing legacy trial order remains Pending. Do not create another order. If it is eventually provisioned, inspect its assigned IPv4 ports and IPv6 details before installing Apache. An arbitrary high IPv4 port will not satisfy the Wii's URL, which defaults to TCP/80. A public IPv6 address is not useful unless the Wii/network path supports IPv6; do not assume that.
- Verdict: neither Natbox nor the current GratisVPS free tier is presently proven to provide public IPv4 TCP/80 with arbitrary Host preservation. No signup, order, payment, or DNS change made.

### Fresh hosting sweep — no new qualifying public TCP/80 ingress found

- Rechecked current public offers for free no-card compute: GratisVPS free KVM now advertises shared IPv4+IPv6 but does not advertise a dedicated IPv4 on the free plan; existing order remains Pending. Source: https://gratisvps.net/
- VPSFree.io currently advertises NAT LXC instances with 20 forwarded ports on shared IPv4, but its free plan documentation reserves public 80/443 for the host; KVM dedicated IPv4 offers are separate. Sources: https://vpsfree.io/ and https://vpsfree.io/blog/what-is-nat-vps
- Natbox trial advertises five forwarded IPv4 ports and a routed IPv6 /80, but public web ports use provider domain routing and require a verified domain; no arbitrary Host routing for `cfh.wapp.wii.com`. Source: https://natbox.io/free-vps-trial
- Simafri advertises free root VPS with public IPv6 and IPv4 HTTP/HTTPS through a front end, but requires a domain the user owns and verifies; therefore it cannot route the unowned Nintendo hostname. Source: https://www.simafri.com/en/free-vps/
- Prolink's one-hour public IPv4 Debian trial requires €0 card or IBAN verification, excluded by the no-card requirement. Source: https://prolink.org/en/free-trial
- Search also surfaced AlaVPS and FreeVPS.edu.pl, but these had already been rejected in prior research for trust/eligibility concerns; do not re-recommend or create accounts absent materially new evidence.
- Result: no new provider meets free/no-card + public IPv4 TCP/80 + plain HTTP + arbitrary original Host preservation. Continue using the passing Actions Ubuntu lab for configuration tests only. No Wii DNS change, no new VPS order, and no payment.

### AlaVPS re-check — still excluded; independent reports match the user's Pending-order problem

- AlaVPS's current marketing pages claim a free KVM VPS with dedicated IPv4, full root, and no card. However, the same site's pages conflict: one says no billing details ever, while its homepage FAQ says a credit card is required for verification and the free period is promotional (typically 1–3 months). Sources: https://alavps.com/vps.html and https://alavps.com/index.html
- Independent Trustpilot profile currently shows 1.8/5 from 15 reviews, with 93% one-star. Recent reviews describe free VPS orders remaining Pending, no IP/SSH delivery, and unanswered support. Source: https://www.trustpilot.com/review/alavps.com
- ScamAdviser and Gridinsoft also show very low trust/reputation signals; these are third-party risk assessments, not proof of fraud. Sources: https://www.scamadviser.com/check-website/alavps.com and https://gridinsoft.com/online-virus-scanner/url/alavps-com
- A provider-aggregator review independently describes the offer as write-gated/unfulfilled, citing multiple Pending-order reports. Source: https://gh.fshy.ajam.dev/p/alavps/
- Verdict: keep AlaVPS excluded. Its advertised network specs would fit the technical need if genuinely provisioned, but the contradictory card requirements and repeated Pending/non-delivery reports make it an unacceptable recommendation. This also reinforces why the user's existing GratisVPS Pending order should not be duplicated elsewhere. No signup, personal data submission, payment, or order created.

### VPSFree.io apparent KVM/public-IPv4 page rechecked — not a verified free offer

- Search surfaced `/linux-vps` claiming a free KVM server with 2 vCPU, 2 GB RAM, public IPv4 plus /64 IPv6, Ubuntu 24.04, and root SSH. Source: https://vpsfree.io/linux-vps
- However, the provider's live homepage and plans inventory currently show the actual free plan as a 192 MB LXC/NAT VPS with shared IPv4, 20 forwarded ports, and no IPv6; the live inventory lists the Amsterdam free plan and paid KVM/LXC offers separately. Sources: https://vpsfree.io/ and https://vpsfree.io/plans
- The provider's Terms of Service explicitly describe its services as isolated Linux containers/NAT VPSs, with shared public IPv4 and assigned forwarded port blocks. Source: https://vpsfree.io/terms
- Its own NAT FAQ states shared IPv4 ports 80 and 443 belong to the host and cannot be used by the NAT VPS; only a server's own IPv6 can use those ports, or a proxy/tunnel in front. Source: https://vpsfree.io/blog/what-is-nat-vps
- The `/linux-vps` landing page conflicts with the live inventory, plans page, and Terms of Service. It may be an unpublished/legacy offer or inconsistent marketing; do not infer that the free plan includes KVM or public IPv4.
- Verdict: do not sign up for this as a port-80 solution. The verifiable free plan remains NAT-only and cannot accept the required public IPv4 TCP/80 request. No account or order created.

### Tropic.host — promising temporary KVM candidate; public port 80 still needs verification

- Official free-trial page currently advertises one Ubuntu 24.04 KVM VPS for 4–5 days, 1 vCPU, 2 GB RAM, 15 GB NVMe, full root SSH, €0, and no card/payment details. Trial can be declined after provider review; after 5 days the server/data are deleted unless balance is topped up within 24 hours. Source: https://tropic.host/en/free-vps
- Provider's subdomain documentation says each cloud server gets its own address/wildcard, DNS records point directly to the destination, and Tropic does not proxy traffic. It supports A/AAAA/CNAME/MX/TXT/SRV records. Source: https://tropic.host/en/subdomains
- This is materially more promising than hosted HTTPS tunnels: it appears to be a real KVM VM with root access and a direct DNS name, so Apache may be able to bind TCP/80 and receive an arbitrary HTTP Host header. However, the public documentation reviewed does not explicitly guarantee an assigned public IPv4, unrestricted inbound IPv4 TCP/80, or absence of provider-level filtering. These must be verified after provisioning.
- Terms require account holders to be at least 18 years old and legally capable of entering a contract. Source: https://tropic.host/de/terms
- If the user is eligible under the provider's age terms and chooses to try it, use only the no-card €0 trial; select a clean Ubuntu 24.04 image, do not top up, and do not enter payment information. After provisioning, first inspect the server's public IPv4 and assigned hostname; then configure the harmless Apache marker, permit TCP/80 in host/provider firewalls, and run the repository's `diagnostics/original-host-check.sh` against the assigned public IPv4. Keep the test harmless and do not change Wii DNS unless it passes.
- Verdict: best new candidate found in this sweep, but not yet verified. No account created, no trial launched, no payment details entered, and no Wii DNS changes.

## Current conclusion

No newly checked provider is verified to meet all requirements. Keep the GitHub Actions Apache :80 workflow as the origin-side test. Do not change Wii DNS, deploy exploit content to a public relay, or claim public Wii compatibility until an external synthetic request using Host `cfh.wapp.wii.com` succeeds over plain HTTP on public TCP/80.

## Next useful test

If OpenPort can be tested safely, first confirm its assigned public port. If it is not 80, stop: it can demonstrate raw TCP forwarding but cannot serve the Wii's default HTTP URL without another public front end. Do not assume a high port can be represented in DNS; DNS records do not encode TCP ports.
