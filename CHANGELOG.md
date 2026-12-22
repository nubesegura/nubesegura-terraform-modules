# Changelog

All notable changes to this repository are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/)
as defined in [CONTRIBUTING.md](CONTRIBUTING.md).

One version covers the whole repository. Each line names the block it affects (`blocks/<name>`), so consumers of other
blocks can skip it. Breaking changes start with **BREAKING** and give the migration step.

## [Unreleased]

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
