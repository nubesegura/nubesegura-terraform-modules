# nubesegura-terraform-modules

Public library of generic Terraform blocks for AWS and Google Cloud, shared by the nubesegura projects.
A block is one cloud building block with its tightly coupled resources, secure defaults and no application logic.

Spanish version: [docs-es/README.md](docs-es/README.md).

## Blocks

### AWS

| Block | What it creates |
|---|---|
| [acm-certificate](blocks/aws/acm-certificate/) | Public certificate for one or more host names, validated by DNS; it creates no DNS record |
| [alb](blocks/aws/alb/) | Application load balancer with HTTPS, optional token check per rule, access logs and web ACL |
| [appsync-events](blocks/aws/appsync-events/) | AppSync Events API with channel namespaces, Cognito and IAM only, encrypted logs |
| [appsync-graphql](blocks/aws/appsync-graphql/) | AppSync GraphQL API with Cognito, data sources, resolvers and encrypted logs |
| [cloudfront-distribution](blocks/aws/cloudfront-distribution/) | Distribution with origin access control for S3 and function URL origins and security headers |
| [cloudwatch-alarm](blocks/aws/cloudwatch-alarm/) | A set of CloudWatch alarms on plain metrics or metric math that notify SNS topics |
| [cognito-user-pool](blocks/aws/cognito-user-pool/) | User pool with administrator-only users and public app clients without a secret |
| [dynamodb-table](blocks/aws/dynamodb-table/) | Encrypted on-demand table with optional sort key, stream and expiry, and throttle alarms (on by default) |
| [ec2-autoscaling](blocks/aws/ec2-autoscaling/) | Launch template and Auto Scaling group with lifecycle hooks and target tracking; it replaces no server by itself |
| [ecr-repository](blocks/aws/ecr-repository/) | Private repository with immutable tags, scan on push, KMS encryption and image expiry |
| [ecs-cluster](blocks/aws/ecs-cluster/) | ECS cluster with Container Insights |
| [ecs-service](blocks/aws/ecs-service/) | Fargate service in private subnets, with rollback of failed deployments |
| [ecs-task](blocks/aws/ecs-task/) | Fargate task definition with one container, its roles and log group |
| [eks-cluster](blocks/aws/eks-cluster/) | Private EKS cluster with encrypted secrets and control plane logs, API authentication and deletion protection |
| [eks-node-group](blocks/aws/eks-node-group/) | EKS managed node group with hardened metadata, encrypted disks and propagated tags |
| [eks-pod-identity](blocks/aws/eks-pod-identity/) | IAM role of one Kubernetes service account, with its inline policy and EKS Pod Identity association |
| [elasticache-redis](blocks/aws/elasticache-redis/) | Redis replication group without cluster mode, encrypted in transit and at rest |
| [event-bus](blocks/aws/event-bus/) | Custom event bus, account-only publishing, archive |
| [eventbridge-rule](blocks/aws/eventbridge-rule/) | Rule with one target, retries and dead-letter queue |
| [kms-key](blocks/aws/kms-key/) | Customer managed key with rotation, alias and optional extra or replacement policy statements |
| [lambda-function](blocks/aws/lambda-function/) | Python function with its role, logs, alias, alarms and optional queue or stream trigger |
| [lambda-layer](blocks/aws/lambda-layer/) | Layer version from an S3 object |
| [nat-scheduler](blocks/aws/nat-scheduler/) | Schedules, role and permissions to turn a NAT gateway on and off |
| [rds-postgres](blocks/aws/rds-postgres/) | Private encrypted PostgreSQL instance, TLS required, master password managed by RDS |
| [rest-api](blocks/aws/rest-api/) | Regional REST API with Cognito authorizer and custom domain |
| [s3-bucket](blocks/aws/s3-bucket/) | Private versioned bucket with KMS encryption and TLS-only policy |
| [secretsmanager-secret](blocks/aws/secretsmanager-secret/) | Encrypted secret with TLS-only policy, optional write-only first value and rotation |
| [security-group](blocks/aws/security-group/) | Security group with one resource per inbound and outbound rule |
| [sns-topic](blocks/aws/sns-topic/) | Topic with TLS-only policy, encrypted with a customer key unless you opt out |
| [sqs-queue](blocks/aws/sqs-queue/) | Encrypted queue with TLS-only policy and optional redrive |
| [vpc](blocks/aws/vpc/) | VPC with two public and two private subnets, internet gateway, route tables and S3 gateway endpoint |
| [websocket-api](blocks/aws/websocket-api/) | WebSocket API with Lambda authorizer, explicit deployments, throttling, encrypted logs and optional domain |

### Google Cloud

| Block | What it creates |
|---|---|
| [alert-policies](blocks/gcp/alert-policies/) | Alert policies on metrics, PromQL or log entries that notify your channels |
| [kms-keyring](blocks/gcp/kms-keyring/) | Key ring with rotated keys that cannot be destroyed, and who may use each one |
| [secret](blocks/gcp/secret/) | Secret in one region, empty or with a write-only value, and its readers |
| [storage-bucket](blocks/gcp/storage-bucket/) | Private versioned bucket with soft delete, optional customer key and grants by prefix |
| [workload-service-account](blocks/gcp/workload-service-account/) | Service account without keys and who may act as it |

Each block has its own README with an example and its inputs and outputs, and a runnable configuration in
`examples/basic/`. Releases are tags `vX.Y.Z`, listed in [CHANGELOG.md](CHANGELOG.md).

## Three-layer model

| Layer | Lives in | Content |
|---|---|---|
| Blocks | this repository, `blocks/aws/<name>/` and `blocks/gcp/<name>/` | Generic Terraform blocks, versioned by tag |
| Components | each application repository | Compositions of blocks for one application |
| Terragrunt units | each application repository | Environments, regions, state and account values |

This repository holds no environments, state, account values or Terragrunt units. The
[Terragrunt template](templates/terragrunt/) is a starting point that application repositories copy; nothing reads it
at runtime.

## Using a block

Pin a block by tag, never by branch. `<cloud>` is `aws` or `gcp`:

```hcl
module "example" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/<cloud>/<name>?ref=vX.Y.Z"
}
```

One version covers the whole repository. Each changelog line names the block it affects, so you can skip changes to
blocks you do not use. Breaking changes are marked **BREAKING** with the migration step.
Up to v0.12.0 the AWS blocks were in `blocks/<name>`.

Blocks build resource names from parts you pass (`context`, `region_code`, `env_type`, optional descriptor) and take
the mandatory tags from your provider `default_tags` (`default_labels` in Google Cloud).

## Supported versions

| Tool | Version |
|---|---|
| Terraform | `~> 1.16` (CI runs 1.16.2) |
| `hashicorp/aws` provider | `>= 6.37.0, < 7.0.0` |
| `hashicorp/google` provider (`blocks/gcp/` only) | `>= 8.0.0, < 9.0.0` |
| Terragrunt (template only) | 1.1.5 |

## Contributing

Version rules, release steps and the block contract are in [CONTRIBUTING.md](CONTRIBUTING.md). Run the same checks
as CI before pushing:

```bash
bash scripts/ci_local.sh          # all jobs
bash scripts/ci_local.sh <job>    # fmt, validate, tflint, test, docs, actionlint, secrets
```

## License

Apache License 2.0. See [LICENSE](LICENSE).
