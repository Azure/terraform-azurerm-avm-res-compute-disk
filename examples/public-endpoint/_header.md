# Public endpoint example

An optional, deliberately non-WAF scenario that enables public import/export connectivity through both `AllowAll` and `public_network_access_enabled = true`. Microsoft Entra ID authentication remains required.

It also demonstrates a disk-scoped Reader role assignment for the deployment identity. Reader grants management visibility, not disk data import/export permissions. Deployment requires permission to create role assignments.

The resource group and random suffix are setup dependencies; location and telemetry are deployment controls. The disk is 32 GiB to limit example cost. Use [waf-aligned](../waf-aligned) instead for private networking and zone redundancy.
