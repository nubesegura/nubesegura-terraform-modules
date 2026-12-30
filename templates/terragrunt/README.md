# Terragrunt layout template

Starting point for an AWS application repository that consumes the blocks of `blocks/aws/`. There is no
template for Google Cloud. It holds the root (provider
with the five mandatory tags, S3 backend, naming inputs), one shared unit file and `dev` and `prod` in `us-east-2`.
It is only formatted here (`terragrunt hcl fmt --check`); it is never planned or applied in this repository.

```
root.hcl            provider, backend and naming inputs for every unit
naming.hcl          `context` segment of the names, same in every environment
_envcommon/         one file per unit, shared by every environment (source pinned by tag)
dev/ prod/          env.hcl (values that differ per environment) and <region>/region.hcl
<env>/<region>/<unit>/terragrunt.hcl   includes root.hcl and _envcommon/<unit>.hcl
```

## Copy steps

1. Copy this directory into the application repository (for example `terraform/environments/`).
2. Replace every placeholder: `<context>` in `naming.hcl`; `<team-owner>`, `<project-name>`, `<app-name>` and
   `<repo-name>` in `root.hcl`; `<block-name>` and `vX.Y.Z` in `_envcommon/example.hcl` (use a published tag).
3. Rename the `example` unit (folder under each `<env>/us-east-2/` and its `_envcommon` file); add one folder and one
   `_envcommon` file per unit, with the same units in every environment.
4. Put per-environment values only in `dev/env.hcl` and `prod/env.hcl`. Keep `env` exactly `dev` or `prod`.
5. Export the runtime values before any run; there is no default, an empty value stops the run:
   `AWS_ACCOUNT_ID` (account the provider accepts) and `TG_STATE_BUCKET` (state bucket of the account baseline).
6. To add a region, create `<env>/<region>/region.hcl` with `aws_region` and copy the unit folders.

The state key is `<repo-name>/<env>/<region>/<unit>/terraform.tfstate`. Names built by the blocks follow
`<acronym>-<region>-<context>[-<descriptor>]-<env-type>`.
