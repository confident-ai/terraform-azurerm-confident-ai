# Changelog

## [0.2.0](https://github.com/confident-ai/terraform-azurerm-confident-ai/compare/0.1.3...0.2.0) (2026-12-20)

Every 0.1.x input keeps its name, type and default, and upgrading replaces nothing that holds data. See [Upgrading from 0.1.x to 0.2.0](./README.md#upgrading-from-01x-to-020).

### Features

* Add an `exports` Blob container (`confident_exports_container`, output `exports_container`).
* Add an `ingestion` Blob container (`confident_ingestion_container`, output `ingestion_container`) and a lifecycle rule that deletes leftover blobs, versions and snapshots in it after `confident_ingestion_container_expiration_days` (default 1; null skips the policy).
* Run Azure Managed Redis with `NoEviction`, and create new instances with `NoCluster` for the app's standalone Redis client. Existing instances keep their clustering policy, with a plan warning and a documented `-replace` path.
* Limit the public AKS API server to `confident_public_access_cidrs` (default `["0.0.0.0/0"]`, which leaves it open as before).
* Add opt-in `CanNotDelete` locks on PostgreSQL, the Storage account, Key Vault and Managed Redis with `confident_deletion_locks_enabled`.
* Build `helm_values` with `yamlencode` from everything the module provisions: storage containers including `exportsBucket` and `ingestionBucket`, the code executor URL, `redis.internal`, the Key Vault External Secrets store and the ClickHouse backup container. It carries no secret values.
* Add runnable `examples/quickstart` and `examples/complete`, each with a README.

### Bug Fixes

* Grant the AKS identity _Network Contributor_ on the AKS subnet instead of on the identity itself, where it granted nothing.
* Require `azurerm` `>= 4.53, < 5.0`: earlier 4.x releases lack the Managed Redis settings the module uses, and 5.x is not supported yet.
* Leave ACR admin credentials unset when they are empty, so the code executor plans without them.
* Accept only HTTPS on the code executor Function.

### Maintenance

* CI for `terraform fmt`, `validate` (root and examples, Terraform 1.5 and current), `terraform test` with mock providers, TFLint with the azurerm ruleset, Trivy and terraform-docs, with actions pinned by SHA.
* Release with release-please.
