# Cloud-init quick deployment

For a new VPS, choose a supported Ubuntu/Debian image and paste the contents of `setup/cloud-init.yaml` into the provider's user-data/cloud-init field.

At first boot, cloud-init:
1. Installs Git.
2. Clones this public repository to `/opt/Wii-DNSploit-VPS`.
3. Runs the bootstrap script to install Apache and deploy the harmless HTTP marker page.

Before using this on a provider:
- Confirm the instance image uses cloud-init and supports the selected configuration.
- Confirm inbound TCP/80 is available at the provider/network layer.
- Review the bootstrap script and firewall behavior.
- Check the provider's displayed price and billing interval.

This only configures a VPS that the provider has already created. It does not create or pay for an instance.
