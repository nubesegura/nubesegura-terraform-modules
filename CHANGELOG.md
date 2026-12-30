# Changelog

All notable changes to this repository are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [Semantic Versioning](https://semver.org/)
as defined in [CONTRIBUTING.md](CONTRIBUTING.md).

One version covers the whole repository. Each line names the block it affects (`blocks/<cloud>/<name>`; `blocks/<name>` up
to v0.12.0), so consumers of other
blocks can skip it. Breaking changes start with **BREAKING** and give the migration step.

## [Unreleased]

## [1.1.0] - 2026-12-30

### Added

- `blocks/aws/eks-cluster`: new block. Private EKS cluster with encrypted secrets, encrypted control plane logs, API authentication and deletion protection.
- `blocks/aws/eks-node-group`: new block. Managed node group with metadata tokens (hop limit 1), encrypted disks and tags on instances, volumes and interfaces.
- `blocks/aws/vpc`: optional `public_subnet_tags` and `private_subnet_tags`.
- `blocks/aws/sqs-queue`: optional `sqs_managed_encryption`; `kms_key_id` is now optional, and exactly one of the two is required.
- `blocks/aws/kms-key`: optional `allow_autoscaling_node_volumes`, the statements for the Auto Scaling service-linked role.

## [1.0.0] - 2026-12-30

One folder per cloud, and the first blocks for Google Cloud.

### Changed

- **BREAKING** The AWS blocks moved from `blocks/<name>` to `blocks/aws/<name>`. Migration: in each `source`, replace
  `//blocks/<name>` with `//blocks/aws/<name>` and set `ref=v1.0.0`. Inputs, outputs and resource addresses do not change.
  Tags up to v0.12.0 keep the old paths.
- Lint: the folder of the cloud selects the AWS or the Google rules of TFLint.

### Added

- `blocks/gcp/kms-keyring`: new block. Key ring with keys that rotate every 90 days at most and cannot be destroyed, and
  one grant per identity.
- `blocks/gcp/storage-bucket`: new block. Private versioned bucket with soft delete, deletion protection, optional
  customer managed key, expiration rules and grants limited to a prefix.
- `blocks/gcp/secret`: new block. Secret in one region, created empty or with a write-only value, and its readers.
- `blocks/gcp/workload-service-account`: new block. Service account without keys, protected
  against deletion by default, and the grants on the account itself.
- `blocks/gcp/alert-policies`: new block. Alerts on a metric threshold, a PromQL expression or a log entry.

## [0.12.0] - 2026-12-29

No existing name, address or resource changes for callers that pass no new input.

### Added

- `blocks/acm-certificate`: optional `subject_alternative_names` and output `validation_records` (every validation record,
  keyed by host name); `validation_record` stays the record of `domain_name`.
- `blocks/cloudfront-distribution`: optional `allow_missing_aliases`, to create a distribution without host names, and
  `custom_response_headers`, added to the response headers policy.

## [0.11.0] - 2026-12-27

No existing name, address or resource changes for callers that pass no new input.

### Added

- `blocks/kms-key`: optional `custom_statements`, which replaces the general usage and grant statements with statements of
  the caller for account principals or AWS services; the administration statement always stays.
- `blocks/lambda-function`: optional `role_descriptor`, which replaces the `service` segment in the role and inline
  policy names.

## [0.10.0] - 2026-12-23

No existing name, address or resource changes for callers that pass no new input.

### Added

- `blocks/eks-pod-identity`: new block. One role with the baseline boundary, its inline policy and the EKS Pod Identity
  association; the trust policy is fixed to one account, cluster, namespace and service account.
- `blocks/sqs-queue`: optional `allow_bucket_arns` (S3 event notifications of buckets of this account) and
  `receive_wait_seconds` (long polling, default 0). `effective_settings` gains `receive_wait_seconds`.

## [0.9.0] - 2026-12-23

No existing name, address or resource changes for callers that pass no new input.

### Added

- `blocks/cognito-user-pool`: new block. User pool with deletion protection on by default and public app clients; no
  client secret anywhere.
- `blocks/cloudfront-distribution`: new block. Distribution with origin access control, security headers, and optional
  access logs and geographic restriction (both off by default).
- `blocks/s3-bucket`: optional `use_service_managed_key` and `bucket_name`; `kms_key_arn` is required only while the
  first is `false`. New outputs `bucket_regional_domain_name` and `effective_settings`.

## [0.8.0] - 2026-12-23

No existing name, address or resource changes for callers that pass no new input.

### Added

- `blocks/websocket-api`: new block. WebSocket API with a Lambda authorizer on `$connect`, explicit deployments,
  encrypted log groups, an optional custom domain and `disable_execute_api_endpoint`. Removing a route needs two applies (`redeploy_token`).
- `blocks/appsync-events`: new block. Events API with channel namespaces, Cognito and IAM only.
- `blocks/appsync-graphql`: new block. GraphQL API with Cognito, Lambda and DynamoDB data sources and unit resolvers.
- `blocks/acm-certificate`: new block. One DNS validated certificate, with or without the wait for its issuance.
- `blocks/sns-topic`: optional `disable_kms_encryption` (default `false`); `kms_key_id` is required only while it is
  `false`.

## [0.7.0] - 2026-12-23

No existing name, address or resource changes for callers that pass no new input.

### Added

- `blocks/kms-key`: optional `usage_principal_arn_patterns`, `grant_principal_arn_patterns`, `log_group_arn_patterns`,
  `deny_direct_grants`, `deny_grants_by_other_principals` and `account_statements`.
  `usage_principal_arn_patterns` needs `deny_direct_grants`; `grant_principal_arn_patterns` alone does not stop key
  administrators from creating grants.
- `blocks/dynamodb-table`: optional `range_key`, `stream_view_type` and `ttl_attribute`, and the output `stream_arn`.
- `blocks/lambda-function`: optional `description`, `log_group_kms_key_arn` and `stream_source`, and the outputs
  `invoke_arn` and `stream_mapping_id`.
- `blocks/lambda-layer`: optional `skip_destroy` (default `true`, the value it had).

Before using the new inputs on resources that already exist: setting `range_key` (`dynamodb-table`) replaces the table and
its data is lost.

## [0.6.0] - 2026-12-23

No existing block changes: a caller that moves from v0.5.0 sees no difference.

### Added

- `blocks/ec2-autoscaling`: new block. Launch template and Auto Scaling group with a launch hook, an optional termination
  hook and target tracking policies. It starts no instance refresh and keeps the group on its template version: the caller
  replaces the servers.

## [0.5.0] - 2026-12-23

No existing name, address or resource changes for callers that pass no new input.

### Added

- `blocks/cloudwatch-alarm`: new block. One call creates a map of alarms on a plain metric or on metric math, all notifying
  the given SNS topics.
- `blocks/event-bus`: optional `descriptor` for the bus and archive names, and optional `archive_description`.
- `blocks/dynamodb-table`: optional `throttle_alarms` (default `true`); `alarm_topic_arn` is now optional and required only
  while `throttle_alarms` is `true`.

Before using the new inputs on resources that already exist: changing `descriptor` (`event-bus`) replaces the bus and the
archive, and the archived events are lost.

## [0.4.0] - 2026-12-22

Compute blocks. The only change to an existing block is the fix in `rds-postgres`; no input or output of an existing block
changes.

### Added

- `blocks/ecr-repository`: new block. Private repository with immutable tags, scan on push, encryption with the caller's
  KMS key and a lifecycle policy that keeps the newest images. No repository policy.
- `blocks/ecs-cluster`: new block. ECS cluster with Container Insights, which can be turned off.
- `blocks/ecs-task`: new block. Fargate task definition with one unprivileged container on a read-only root filesystem, its
  log group, and execution and task roles with the permissions boundary.
- `blocks/ecs-service`: new block. Fargate service without a public address, with circuit breaker rollback, optional load
  balancer registration and a wait for a stable deployment.
- `blocks/alb`: new block. Application load balancer with a TLS 1.3 listener, HTTPS target groups, rules with an optional
  token check, access logs, optional redirect from port 80 and web ACL association.

### Fixed

- `blocks/rds-postgres`: the parameter `rds.force_ssl` is set with `apply_method = "pending-reboot"`, as RDS reports it, so
  the same change is no longer planned on every run.

Before using the new blocks:

- `blocks/ecs-service`: by default the apply waits up to 20 minutes for a stable deployment. If the first creation fails,
  the service stays in AWS as tainted and the next plan replaces it. `desired_count` is set on every apply.
- `blocks/alb`: access logs always go to the shared access log bucket of the account, which must exist, under a prefix. An
  internet-facing load balancer needs a web ACL or `allow_internet_without_web_acl = true`.
- Some inputs replace resources: names everywhere; `kms_key_arn` (`ecr-repository`, the images are not copied);
  `cluster_arn` (`ecs-service`, down in between); port, type or VPC of a target group and `internet_facing` (`alb`). A new
  task definition is always a new revision.
- `blocks/alb`, `blocks/ecr-repository`: apply the delete settings before the destroy that uses them. A refused destroy has
  already removed the listeners and rules of a load balancer, or the lifecycle policy of a repository: apply again.

## [0.3.0] - 2026-12-22

Data blocks. The new inputs of `eventbridge-rule` are optional and change nothing for v0.2.0 callers on a custom bus; on
the `default` bus the output `rule_arn` changes (see Fixed).

### Added

- `blocks/s3-bucket`: new block. Private bucket with versioning, KMS encryption, TLS-only policy, and optional lifecycle
  rules, policy statements and EventBridge notifications. No server access logs.
- `blocks/secretsmanager-secret`: new block. Encrypted secret with TLS-only policy, optional first value through an
  ephemeral input and a write-only argument, and optional rotation by the caller's function.
- `blocks/rds-postgres`: new block. Private encrypted PostgreSQL instance with its subnet group, TLS-only parameter group,
  engine log groups and a master password that RDS creates and rotates. No password input.
- `blocks/elasticache-redis`: new block. Redis replication group without cluster mode, encrypted in transit and at rest,
  with its subnet group. No password: access depends on the security groups.
- `blocks/eventbridge-rule`: optional `event_pattern_json` (pattern as JSON text, for nested patterns), `target_role_arn`,
  `ecs_target` (Fargate task, needs the role) and `input_transformer`. `event_pattern` is now optional: pass exactly one of
  the two pattern forms.

### Fixed

- `blocks/eventbridge-rule`: on the `default` bus the output `rule_arn` no longer has a bus segment, so it is the real ARN
  of the rule. Policies built from that output change in the next plan. On custom buses it is the same as before.

Before using the new blocks:

- `blocks/secretsmanager-secret`: changing `secret_value_version` overwrites the live value, also after rotations. With
  `rotation`, set it to null right after the first apply; the plan then shows one delete that leaves the live value alone.
- `blocks/rds-postgres`, `blocks/elasticache-redis`: `kms_key_arn` must be the ARN of the key, never of an alias.
- `blocks/elasticache-redis`: `engine_version` accepts only `7.1`.
- `blocks/rds-postgres`, `blocks/s3-bucket`, `blocks/secretsmanager-secret`: apply the delete settings before the destroy
  that uses them. A refused destroy of a database or a bucket has already removed some settings: apply again after it.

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
