# Changelog

All notable changes to this repository are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/)
as defined in [CONTRIBUTING.md](CONTRIBUTING.md).

One version covers the whole repository. Each line names the block it affects (`blocks/<name>`), so consumers of other
blocks can skip it. Breaking changes start with **BREAKING** and give the migration step.

## [Unreleased]

## [0.2.0] - 2026-12-22

Network blocks. The new inputs of the existing blocks are optional and change nothing for v0.1.0 callers.

### Added

- `blocks/vpc`: new block. VPC, public and private subnets in two zones, internet gateway, route tables without inline
  routes, S3 gateway endpoint, default security group with no rules and optional NAT Elastic IP. No flow logs.
- `blocks/security-group`: new block. Security group with one resource per rule and no egress unless asked.
- `blocks/nat-scheduler`: new block. On and off schedules, their role and the NAT statements of the function.
- `blocks/kms-key`: optional alias descriptor, policy id, `kms:CallerAccount` condition, separate list of services for
  grants and `Name` tag.
- `blocks/kms-key`: option, off by default, that lets `events.amazonaws.com` use the key without `aws:SourceAccount`
  (needed for encrypted topics that receive events).
- `blocks/sns-topic`: optional policy id, and patterns that allow rules and alarms of the same account, always with the
  source account and source ARN.
- `blocks/sqs-queue`: the same patterns, the scheduler service as a source, policy id, and alarm comparison and
  threshold.
- `blocks/lambda-function`: optional role name suffix, source account in the trust, VPC settings with the network
  interface permissions, dead-letter queue, optional alias (on by default), choice of alarms with their period and
  threshold, and the output `function_arn`.

Before using the new inputs on resources that already exist: changing `alias_descriptor` (`kms-key`) replaces the key
alias, changing `role_name_suffix` (`lambda-function`) replaces the execution role and its inline policy, and
`create_alias = false` destroys the `live` alias.

## [0.1.0] - 2026-12-22

### Added

- Repository bootstrap: README (English and Spanish), Apache-2.0 license, contribution rules and block contract,
  Terragrunt template, local and CI checks, Dependabot.
- `blocks/dynamodb-table`: new block. Encrypted on-demand table with throttle alarms.
- `blocks/event-bus`: new block. Custom event bus, account-only publishing, archive.
- `blocks/eventbridge-rule`: new block. Rule with one target, retries and dead-letter queue.
- `blocks/kms-key`: new block. Customer managed key with rotation and alias.
- `blocks/lambda-function`: new block. Python function with its role, logs, alias and alarms.
- `blocks/lambda-layer`: new block. Layer version from an S3 object.
- `blocks/rest-api`: new block. Regional REST API with Cognito authorizer and custom domain.
- `blocks/sns-topic`: new block. Encrypted topic with TLS-only policy.
- `blocks/sqs-queue`: new block. Encrypted queue with TLS-only policy and optional redrive.
- `infra-scan` workflow: the organization's custom policy rules scan `blocks/` and `templates/`.
