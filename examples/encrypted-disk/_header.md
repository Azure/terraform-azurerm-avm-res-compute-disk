# Customer-managed encryption example

Creates an empty 32-GiB disk encrypted with a customer-managed RSA key. The `encryption` object references an existing Disk Encryption Set from the module's perspective.

All prerequisites use AzAPI: resource group, user-assigned identity, Key Vault, ARM key resource, the Key Vault Crypto Service Encryption User role assignment, and Disk Encryption Set. Key Vault uses RBAC, soft delete, purge protection, disabled public access and trusted-service access. The key is created through ARM, so the deployment runner does not need Key Vault data-plane connectivity or a Key Vault Administrator role. The identity receives only the encryption-service role on the vault.

The key has a rotation policy and the encryption set follows new versions. Its initial key URL is fully versioned. A bounded retry handles the encryption identity's RBAC propagation. Disk import/export is disabled with `DenyAll`; this does not prevent VM attachment.

Location and telemetry are independent deployment controls. The deployment identity must be able to create role assignments. This example creates billable resources. Purge protection is intentional: after destroy, the vault and key remain soft-deleted for seven days and cannot be purged early. Do not remove protection to accelerate test cleanup.
