# Provider provisioning adapters

This directory defines the future home for provider-specific API integrations.

No provider adapter is active yet. The initial release configures an existing VPS rather than creating one.

Before implementing an adapter, document:
- Official API documentation and required permissions.
- Instance sizes, regions, images, and current pricing fields.
- Whether the API call creates billable resources.
- Idempotency and duplicate-create behavior.
- How to inspect and delete resources safely.

**Hard rule:** never trigger paid provisioning from a push, pull request, scheduled workflow, or unattended retry. A future workflow must show the exact resource and cost estimate and require a separate human approval before creation.
