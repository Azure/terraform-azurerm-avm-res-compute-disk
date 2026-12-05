# Defaults example

Creates an empty 32-GiB Premium SSD data disk using the required inputs and the size required by `create_option = "Empty"`. Optional feature inputs retain module defaults.

The resource group, random naming suffix, and Disk Access resource are setup dependencies. Disk Access accompanies the module's default `AllowPrivate` network policy. Location and telemetry are independent deployment controls. No private endpoint is created; use the [WAF-aligned example](../waf-aligned) for private import/export connectivity and zone redundancy.

Run with an authenticated Azure identity and a selected subscription. No interactive Terraform input is required. This creates billable Azure resources; destroy the example when finished.
