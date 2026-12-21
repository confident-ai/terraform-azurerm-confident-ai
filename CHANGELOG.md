# Changelog

## [0.3.0](https://github.com/confident-ai/terraform-azurerm-confident-ai/compare/0.2.0...0.3.0) (2026-12-21)


### Features

* 0.2.0 exports and ingestion containers, NoEviction Redis, full helm_values, CI ([893fe5f](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/893fe5f06fa395e30f4b3cebcc92f323bf2aefa6))
* add a complete example that turns on every module feature ([0480e43](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/0480e43a52c2ee17b9c0040ef61dc5a69d50b592))
* add an exports Blob container for generated CSV and JSONL exports ([fd272fc](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/fd272fc0245c18e0428f02427b13f3ee1ead3aae))
* add an ingestion Blob container whose leftover trace payloads expire after a day ([4f48929](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/4f48929204fc94b466f190b1aa80e208027eb580))
* add opt-in CanNotDelete locks on the data stores with confident_deletion_locks_enabled ([ec45093](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/ec450936f132d348334864da742a8ee992c83d09))
* build helm_values with yamlencode from everything the module provisions ([83c7cf9](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/83c7cf997d4c7e55b833c9e99d630b3618bd0730))
* limit the public AKS API server to confident_public_access_cidrs ([cbab58c](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/cbab58cdce4b5623ed7670af446fe705d2ab17fb))
* run managed Redis with NoEviction and, for new instances, without clustering ([23d4372](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/23d437216354d68073c1168537edae9a0bd9b6a6))
* turn the quickstart into a runnable example that creates its own network ([0c0e6d9](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/0c0e6d9fa5526df28e772bbef75913434e42ef37))
* update AKS to v1.36 ([13c0c48](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/13c0c483d57607bf32dd1414bedae81c248fc8c4))


### Bug Fixes

* accept only HTTPS on the code executor Function ([2b7a463](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/2b7a4637edd6ef492a4b92d98eb92e7ced7e73d2))
* grant the AKS identity Network Contributor on its subnet instead of on the identity itself ([3bde5bb](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/3bde5bb41715c710c58a83486e6f59c4ea4af2f1))
* keep the module on azurerm 4.x from the first release with Managed Redis network settings ([6d23076](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/6d23076416e23c47ca40bed006c9ea9c2005d737))
* leave the ACR admin credentials unset when they are empty so the code executor plans ([dc30c6a](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/dc30c6a7731a1a3958deaede49ba17c40534c374))


### Refactoring

* read the kubelet identity with one() so the output evaluates before the cluster exists ([845e2ed](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/845e2ed11f3432f170f8c088e97fe0ebec57c527))
* state Kubernetes RBAC on the cluster explicitly, matching the provider default ([e7c859e](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/e7c859e319d8c7a5798bba5bd663f07107f60e55))


### Documentation

* add a changelog with the 0.2.0 notes ([3f7c299](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/3f7c299ee85cdcf9f1f0265ab57d4402cbc33fd8))
* generate inputs and outputs with terraform-docs and add usage, helm_values and 0.2.0 upgrade notes ([65deb27](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/65deb27ddaa005091e7af39f6392e9f2517162e6))
* list the checks CI runs and the examples folders in CONTRIBUTING ([0f5074e](https://github.com/confident-ai/terraform-azurerm-confident-ai/commit/0f5074e27e292e2cbe6fc49ef1b0f121a544c69c))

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
