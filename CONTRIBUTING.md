# Contributing

This page is the single place for the version rules, the release steps and the block contract.

## Workflow

Trunk-based: `feature/<detail>` -> reviewed pull request -> `main`. Nothing is pushed straight to `main`.

1. Branch from `main` as `feature/<detail>`.
2. Run the checks locally until they pass (same commands as CI, on Linux):

   ```bash
   bash scripts/ci_local.sh          # all jobs
   bash scripts/ci_local.sh <job>    # fmt, validate, tflint, test, docs, actionlint, secrets
   ```

3. Add a line under `Unreleased` in [CHANGELOG.md](CHANGELOG.md) naming the affected block.
4. Open a pull request to `main`. It needs one approving review and the required check `ci` (the job that gathers all CI
   jobs). The `infra-scan` workflow also runs the custom policy rules on `blocks/` and `templates/`, on pull requests to
   `main` and on pushes to `main`. Pull requests from a fork or from Dependabot get no secrets, so it is skipped there
   and runs on the later push.

Never run `plan`, `apply` or Terragrunt against an AWS account or a Google Cloud project from this repository.

## Versioning

One version (`vX.Y.Z`) covers the whole repository; there are no per-block tags.

| Bump | When |
|---|---|
| MAJOR | An input or output is removed or renamed; an input type changes; a default is removed; a default changes so that an existing caller's plan changes; a block is moved, renamed or removed |
| MINOR | A new block; a new optional input or output |
| PATCH | Fixes and documentation that change no plan |

A Dependabot pull request that raises a provider's upper bound across a major version (for example `< 7.0.0` to
`< 8.0.0`) is a candidate MAJOR release and is reviewed under these rules.

## Release steps

In this order:

1. The pull request is merged to `main`.
2. The `CHANGELOG.md` entries move from `Unreleased` to a new `## [X.Y.Z] - YYYY-MM-DD` section, listing the
   affected blocks and flagging breaking changes with **BREAKING** and the migration step.
3. The owner creates an annotated tag `vX.Y.Z` on that merge commit by hand and pushes it:

   ```bash
   git tag -a vX.Y.Z <merge-commit> -m "vX.Y.Z"
   git push origin vX.Y.Z
   ```

A pushed tag is never moved or deleted. A bad release is fixed by a new version.

## Block contract

Every block follows these rules:

1. **Location and scope.** `blocks/aws/<name>/` or `blocks/gcp/<name>/` in kebab-case, one cloud concept with its
   tightly coupled resources, with `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`, `README.md`,
   `examples/<case>/` and `tests/*.tftest.hcl`.
   The cloud folder selects the lint rules, and a block uses only the provider of its cloud.
2. **Versions.** `versions.tf` declares `required_version = "~> 1.16"` and its provider with a lower and an upper
   bound (today `hashicorp/aws >= 6.37.0, < 7.0.0` in `blocks/aws/` and `hashicorp/google >= 8.0.0, < 9.0.0` in
   `blocks/gcp/`). No `provider`, `backend` or state configuration in the block. No `.terraform.lock.hcl` is committed: consumers lock versions.
3. **Offline tests.** Every `*.tftest.hcl` declares a `mock_provider` for every cloud provider the block uses and no
   real provider, so `terraform test` needs no credentials or network access to the cloud.
4. **Secure defaults.** With only its required inputs a block has no public access, encryption on (customer-managed
   KMS where data lives) and logs on. Each input that relaxes a default says so in its name and description and is
   covered by a test; this covers `deletion_protection` of `eks-cluster` and `sqs_managed_encryption` of `sqs-queue`,
   whose descriptions say that they relax a default.
   One exception: the access logs of `cloudfront-distribution` need a bucket of the caller, so they are off by default and
   its README says so.
   Google Cloud encrypts everything with its own keys, so there `kms_key_id` is optional (null keeps the Google key) and
   the caller passes a customer managed key where user data or secrets live. An input that names an identity refuses
   public members, whole identity pools and whole clusters. Google does not record secret reads, key use or object access
   by default: the Data Access audit logs are a setting of the project, outside the blocks, and the
   README of each block that holds secrets, keys or objects says so.
5. **Names and tags.** Names are built inside the block with the team pattern from parts the caller supplies
   (`context`, `region_code`, `env_type`, optional descriptor). Mandatory tags come only from the caller's provider
   `default_tags`. The only tag a block sets is `Name`: on the network resources, on the key of `kms-key` through its
   option, on the certificate of `acm-certificate`, on the distribution of `cloudfront-distribution`, on the cluster
   of `eks-cluster` and on what the launch template of `eks-node-group` creates. Tags that come from inputs of the
   caller (the subnet tags of `vpc`, `propagated_tags` and `instance_tags`) are set as given. The block holds no
   account id, domain, e-mail address or environment-specific value.
   In Google Cloud the mandatory labels come from the provider `default_labels`; global names (secrets, service accounts)
   carry no region code. The provider skips `default_labels` where the resource has only `user_labels`, so
   `blocks/gcp/alert-policies` takes them as an input.
6. **README.** A short hand-written intro and example, then the inputs/outputs section generated by terraform-docs
   between fixed markers; the `docs` check fails when it is out of date.
7. **Policy scan.** The organization's custom Checkov rules run only in the `infra-scan` workflow. No
   `checkov:skip`, `--skip-check` or local exceptions. If a rule cannot be met, stop and request the exception from
   the rules repository.
8. **Secrets.** A block that receives a secret value takes it only through an input with `ephemeral = true` and writes it
   through a write-only argument (`*_wo`), so it is never in the plan or the state. No output returns it.

### Checklist for a new block pull request

- [ ] Folder `blocks/aws/<name>/` or `blocks/gcp/<name>/` with all the files of rule 1, at least one example and one
      test file.
- [ ] `versions.tf` matches rule 2; no provider, backend or lock file.
- [ ] Tests use `mock_provider` only and cover the secure defaults and every relaxing input.
- [ ] Names built from the caller's parts; no hard-coded tags or labels (`Name` is the only one, see rule 5), account ids,
      domains or e-mail addresses.
- [ ] A secret value enters only through an ephemeral input and a write-only argument (rule 8).
- [ ] README regenerated with terraform-docs.
- [ ] `bash scripts/ci_local.sh` passes locally.
- [ ] `CHANGELOG.md` line under `Unreleased` names `blocks/<cloud>/<name>` (a new block is a MINOR change).

## Owner actions on GitHub

Repository settings are applied by the owner, never by a pull request or a script:

- Branch protection on `main`: pull request with one approving review, required check `ci` (the `infra-scan` check,
  `custom-rules-scan`, can be added once its workflow is on `main`), no force push, no deletion.
  A skipped scan (fork or Dependabot pull request) counts as success for that required check.
- The repository secret `CHECKOV_RULES_READ_TOKEN`, which the `infra-scan` workflow needs to read the custom rules.
- Exception reasons for this repository are visible in its public workflow logs: keep sensitive text out of them.
- Dependabot alerts turned on.
