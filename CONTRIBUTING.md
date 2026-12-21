# Contributing

Thanks for your interest in improving the Confident AI **Azure** Terraform module.

## Ways to contribute

- Report bugs or request features through GitHub Issues.
- Improve the docs (`README.md`, the `examples/`).
- Send fixes or enhancements as pull requests.

## Development setup

You'll need:

- [Terraform](https://developer.hashicorp.com/terraform/downloads) 1.5 or newer
- The Azure CLI (`az`), authenticated to a test subscription
- `kubectl` and `helm` if you're testing the full deploy
- [TFLint](https://github.com/terraform-linters/tflint), [Trivy](https://trivy.dev) and [terraform-docs](https://terraform-docs.io) for the checks CI runs

There are runnable configs in [`examples/quickstart`](./examples/quickstart) and [`examples/complete`](./examples/complete).

## Before you open a pull request

Run these and make sure they pass:

```bash
terraform fmt -recursive
terraform init -backend=false
terraform validate
terraform test
tflint --init && tflint --recursive --config "$PWD/.tflint.hcl"
trivy config --severity HIGH,CRITICAL --ignorefile .trivyignore.yaml .
terraform-docs .
```

`terraform test` uses mock providers, so it needs no Azure credentials. Run `terraform validate` in each `examples/` folder too.

- Keep changes focused and backward-compatible where you can.
- If you add or change input variables or outputs, give them a description and run `terraform-docs .` to regenerate the Inputs/Outputs tables in `README.md`.
- Never rename an input, change its type or default, or change anything that would make Terraform replace a resource holding data, unless the change is marked breaking and the README has upgrade notes for it.
- Follow the existing `confident_*` variable-naming convention.

## Commit messages

We use conventional prefixes:

- `feat:` a new capability
- `fix:` a bug fix
- `chore:` tooling or maintenance
- `refac:` refactor with no behavior change
- `docs:` documentation only

## Pull request flow

1. Fork the repo and branch off `main`.
2. Make your change and run the checks above.
3. Open a PR describing what changed and why; link any related issue.
4. A maintainer will review. Please respond to feedback and keep your branch current.

## Reporting security issues

Please do **not** file public issues for security problems. See [SECURITY.md](./SECURITY.md).

## License

By contributing, you agree that your contributions are licensed under the [MIT License](./LICENSE).
