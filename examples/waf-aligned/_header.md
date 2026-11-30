# WAF-aligned disk example

Adapts the existing private-endpoint scenario to the applicable [Azure Disk Storage WAF recommendations](https://learn.microsoft.com/azure/well-architected/service-guides/azure-disk-storage):

| Area | Configuration |
| --- | --- |
| Reliability | Premium SSD ZRS replicates disk data across availability zones. No single `zone` is selected. |
| Network security | The module defaults disable public access and use `AllowPrivate`. A private endpoint targets Disk Access, with a private DNS zone and virtual network link for name resolution. |
| Authorization | Import/export requires Microsoft Entra ID authentication. Callers need an appropriate data-access role, such as Data Operator for Managed Disks; this example grants no data-access role automatically. |
| Data protection | Platform-managed server-side encryption is retained. A `CanNotDelete` lock protects the disk and is inherited by its private endpoint. |
| Operations | Tags identify the scenario. The small disk size limits example cost. |

Resource group, network, subnet, DNS and Disk Access resources are deployment prerequisites, separate from the disk feature configuration. The region must support Premium SSD ZRS. The default targets Azure public cloud; adapt the private DNS suffix for sovereign clouds.

Private Link controls disk import/export, not normal I/O from an attached VM. Clients must have connectivity to the virtual network and its DNS. VM placement, encryption at host, workload monitoring, alerting, backup, cross-region recovery and restore drills belong to the consuming workload and are not deployed here. ZRS and locks are not backups. Customer-managed encryption is demonstrated separately in [encrypted-disk](../encrypted-disk).

This scenario does not certify complete workload WAF compliance. Run with an authenticated Azure identity and a selected subscription; no interactive Terraform inputs are required. It creates billable resources. Terraform removes managed locks during destroy, so they do not prevent intentional teardown of the example.

During teardown, the private DNS zone retries `CannotDeleteResource` errors mentioning virtual network links to accommodate delayed Azure cleanup. The retry interval starts at 5 seconds and is capped at 30 seconds, with a 3-minute delete timeout. AzAPI reads retry and timeout settings from state during destroy, so apply these settings before starting teardown.
