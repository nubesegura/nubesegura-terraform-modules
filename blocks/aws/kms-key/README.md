# kms-key

A customer managed KMS key with rotation and its alias. The key policy gives administration to the account, usage only through the listed services and data key use to the listed service principals.

## Example

```hcl
module "kms_key" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/kms-key?ref=v1.0.0"

  context              = "demo"
  region_code          = "useast2"
  env_type             = "dev"
  description          = "Data key of the demo workload"
  deletion_window_days = 30
  via_services         = ["sqs", "sns", "dynamodb"]
  service_producers    = ["cloudwatch.amazonaws.com"]
}
```

Names are built from `context`, `region_code`, `env_type` and the descriptor where the block has one. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/).

## Inputs that weaken protection

- A short `deletion_window_days` (minimum 7) leaves less time to cancel a scheduled deletion; data encrypted with a deleted key cannot be recovered.
- Every entry of `via_services`, `grant_via_services` and `service_producers` widens who can use the key.
- `allow_events_without_source_account = true` (off by default) removes a protection. See below.
- Every entry of `log_group_arn_patterns`, `account_statements` and `custom_statements` widens who can use the key.
- `allow_autoscaling_node_volumes = true` lets the Auto Scaling service-linked role use the key. See below.

Without `custom_statements`, pass at least one entry in `via_services` and in `service_producers`.

## EventBridge and encrypted topics

By default, `events.amazonaws.com` in `service_producers` can use the key only with `aws:SourceAccount` equal to your account. AWS does not support `aws:SourceAccount`, `aws:SourceArn` or `aws:SourceOrgID` in a key policy for EventBridge publishing to an encrypted topic ([Amazon SNS key management](https://docs.aws.amazon.com/sns/latest/dg/sns-key-management.html)), so with the default a rule cannot deliver to a topic encrypted with this key.

`allow_events_without_source_account = true` moves the EventBridge principal to its own statement with no condition. What it relaxes: the key no longer checks on whose behalf EventBridge calls it, which is the protection against the confused deputy problem, so `kms:Decrypt` and `kms:GenerateDataKey*` are granted to the EventBridge service as a whole. The other service producers keep the condition. The topic policy still decides who can publish (see the `sns-topic` block); it does not protect other data encrypted with the same key. Turn it on only when rules must publish to an encrypted topic, or use a separate key for that topic.

## Extra statements

- `usage_principal_arn_patterns` and `grant_principal_arn_patterns` add an `ArnLike` condition on `aws:PrincipalArn` to the usage and grant statements. `usage_principal_arn_patterns` needs `deny_direct_grants = true`.
- `grant_principal_arn_patterns` alone does not limit who can create grants: the administration statement allows `kms:Create*`, which includes `CreateGrant`, so key administrators can still create grants.
- `deny_grants_by_other_principals = true` (off by default, needs the grant patterns) denies `CreateGrant` to every other principal. A service that creates a grant for an allowed caller works, because the request keeps the caller's role. Services that create grants with their own role (some use a service-linked role) need that role in the patterns. Only `CreateGrant` is denied, so the account keeps managing the key, and whoever may change the key policy can remove the denial.
- `log_group_arn_patterns` lets the CloudWatch Logs service of the Region encrypt the matching log groups.
- `deny_direct_grants = true` denies grants not made for an AWS resource and grants made outside `grant_via_services`.
- `account_statements` adds allow statements for principals of your account. Each needs a condition, and its actions must be exactly `kms:Encrypt`, `kms:Decrypt`, `kms:ReEncrypt*`, `kms:GenerateDataKey*` or `kms:DescribeKey`; anything else, other wildcards included, is refused. The block does not judge how narrow your condition is.

## Replacing the general statements

The default policy lets every principal of the account use the key through `via_services` and create grants for AWS resources. When a design gives each use to one role or service, `custom_statements` replaces those two statements with its own. The administration statement always stays.

```hcl
  via_services      = []
  service_producers = []

  custom_statements = [{
    sid     = "QueueProducer"
    actions = ["kms:Decrypt", "kms:GenerateDataKey"]
    condition = {
      StringEquals = { "kms:ViaService" = ["sqs.us-east-2.amazonaws.com"] }
      ArnEquals    = { "aws:PrincipalArn" = ["arn:aws:iam::000000000000:role/iamr-useast2-demo-worker-dev"] }
    }
    }, {
    sid                = "AlarmsPublishToTopic"
    actions            = ["kms:Decrypt", "kms:GenerateDataKey*"]
    service_principals = ["cloudwatch.amazonaws.com"]
    condition          = { StringEquals = { "aws:SourceAccount" = ["000000000000"] } }
  }]
```

- A statement is for the account principals or, with `service_principals`, for those AWS services. No other principal can be written.
- Actions are limited to data use, `kms:DescribeKey`, `kms:Describe*` and `kms:CreateGrant`; `kms:*` and administration actions are refused.
- Every statement needs a condition with at least one of `StringEquals`, `StringLike`, `ArnEquals` or `ArnLike` (`ForAnyValue:` allowed), which do not match when the key is absent. No value may be made only of `*` or `?`, and `aws:PrincipalArn` values need an account id.
- A statement with `kms:CreateGrant` needs `kms:GrantIsForAWSResource = true` or `kms:GrantOperations`, and `kms:GrantOperations` must not list `CreateGrant`.
- The block checks the shape of a condition, not how narrow it is: for example `StringEquals` on `kms:CallerAccount` of your own account alone still allows every principal of the account.
- A single value is written as a string and several as a list.
- The producer, log group, account and denial statements still follow their own inputs; `service_producers = []` leaves the producer statement out. `deny_direct_grants` denies grants that are not for an AWS resource, also those your statements allow.
- Inputs that only shape the replaced statements are refused: `usage_principal_arn_patterns`, `restrict_to_caller_account`, `grant_principal_arn_patterns` without `deny_grants_by_other_principals`, `grant_via_services` without `deny_direct_grants`, and `via_services` unless `deny_direct_grants` uses it (that is, with `grant_via_services` unset).

**On a key that already exists:** this changes the policy in place; a principal or service that relied on the general statements loses the key.

## Node volumes of Auto Scaling groups

`allow_autoscaling_node_volumes = true` (off by default) adds two statements after the log statement, with the Auto Scaling service-linked role (`AWSServiceRoleForAutoScaling`) as principal: `AutoScalingNodeVolumes` (data use) and `AutoScalingNodeVolumeGrants` (grants for AWS resources). Both require this account and EC2 of this Region. Instances of an Auto Scaling group, EKS managed nodes included, cannot start with volumes encrypted with this key without them.

The role must already exist in the account: KMS rejects a policy that names a missing one. With `deny_direct_grants`, `ec2` must be a grant service; with `deny_grants_by_other_principals`, one of the patterns must cover the role. Both statement ids are then reserved.

## Grants and Name tag

`grant_via_services` narrows the services that may create grants (by default the same as `via_services`). `name_tag = true` adds a `Name` tag, the only tag the block sets.

## Changing names on an existing key

Changing `alias_descriptor` on a key that already exists replaces the alias (the key stays): whatever refers to the old alias name stops working.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | ~> 1.16 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.37.0, < 7.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 6.37.0, < 7.0.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_kms_alias.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_alias) | resource |
| [aws_kms_key.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_account_statements"></a> [account\_statements](#input\_account\_statements) | Extra allow statements for principals of this account, always with a condition and limited to data use actions. Each one widens who can use the key. | `list(object({ sid = string, actions = list(string), condition = map(map(list(string))) }))` | `[]` | no |
| <a name="input_alias_descriptor"></a> [alias\_descriptor](#input\_alias\_descriptor) | Kebab-case naming segment placed before the environment in the alias (and in the Name tag); null for none. | `string` | `null` | no |
| <a name="input_allow_autoscaling_node_volumes"></a> [allow\_autoscaling\_node\_volumes](#input\_allow\_autoscaling\_node\_volumes) | Widens who can use the key: lets the Auto Scaling service-linked role of this account use it, and create grants for AWS resources, through EC2 only (encrypted volumes of instances in Auto Scaling groups, such as EKS managed nodes). The role must already exist. | `bool` | `false` | no |
| <a name="input_allow_events_without_source_account"></a> [allow\_events\_without\_source\_account](#input\_allow\_events\_without\_source\_account) | Relaxes protection: moves events.amazonaws.com (it must be in service\_producers) to its own statement WITHOUT the aws:SourceAccount condition, so the key no longer checks which account the EventBridge request comes from. Needed for EventBridge rules to publish to a topic encrypted with this key: AWS does not support aws:SourceAccount, aws:SourceArn or aws:SourceOrgID in the key policy for that delivery (https://docs.aws.amazon.com/sns/latest/dg/sns-key-management.html). | `bool` | `false` | no |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_custom_statements"></a> [custom\_statements](#input\_custom\_statements) | Replaces the general usage and grant statements (KeyUsageByAccountPrincipals, KeyGrantsForAwsResources) with these allow statements; the administration statement always stays. Each one is for the account principals (narrow them with aws:PrincipalArn in condition) or, with service\_principals, for those AWS services. null keeps the general statements. With it, via\_services must be empty unless deny\_direct\_grants uses it (grant\_via\_services unset), and service\_producers = [] leaves out the producer statement. | <pre>list(object({<br/>    sid                = string<br/>    actions            = list(string)<br/>    service_principals = optional(list(string), [])<br/>    condition          = map(map(list(string)))<br/>  }))</pre> | `null` | no |
| <a name="input_deletion_window_days"></a> [deletion\_window\_days](#input\_deletion\_window\_days) | Waiting period before a scheduled key deletion takes effect, 7 to 30 days. | `number` | n/a | yes |
| <a name="input_deny_direct_grants"></a> [deny\_direct\_grants](#input\_deny\_direct\_grants) | Deny grants that are not made for an AWS resource and grants made outside grant\_via\_services (via\_services when null). | `bool` | `false` | no |
| <a name="input_deny_grants_by_other_principals"></a> [deny\_grants\_by\_other\_principals](#input\_deny\_grants\_by\_other\_principals) | Deny kms:CreateGrant to every principal that does not match grant\_principal\_arn\_patterns, key administrators included. The patterns must cover every role, service-linked ones too, that creates resources encrypted with the key. With false, key administrators can still create grants. | `bool` | `false` | no |
| <a name="input_description"></a> [description](#input\_description) | Description of the key. | `string` | n/a | yes |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_grant_principal_arn_patterns"></a> [grant\_principal\_arn\_patterns](#input\_grant\_principal\_arn\_patterns) | IAM ARN patterns (aws:PrincipalArn) of the principals of this account that the grant statement allows. Alone it does not stop key administrators from creating grants (kms:Create* includes CreateGrant); see deny\_grants\_by\_other\_principals. null sets no principal condition. | `list(string)` | `null` | no |
| <a name="input_grant_via_services"></a> [grant\_via\_services](#input\_grant\_via\_services) | Short names of the services through which grants may be created (kms:ViaService); null uses via\_services. | `list(string)` | `null` | no |
| <a name="input_log_group_arn_patterns"></a> [log\_group\_arn\_patterns](#input\_log\_group\_arn\_patterns) | Log group ARN patterns that the CloudWatch Logs service of the Region may encrypt with the key; each entry widens who can use it. Empty adds no statement. | `list(string)` | `[]` | no |
| <a name="input_name_tag"></a> [name\_tag](#input\_name\_tag) | Set a Name tag on the key with the alias name without the alias/ prefix. | `bool` | `false` | no |
| <a name="input_policy_id"></a> [policy\_id](#input\_policy\_id) | Id of the key policy; null keeps MainKeyPolicy. | `string` | `null` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_restrict_to_caller_account"></a> [restrict\_to\_caller\_account](#input\_restrict\_to\_caller\_account) | Add the kms:CallerAccount condition (this account) to the usage and grant statements. | `bool` | `false` | no |
| <a name="input_service_producers"></a> [service\_producers](#input\_service\_producers) | Service principals that produce encrypted data with the key (for example the events and alarms services). | `list(string)` | n/a | yes |
| <a name="input_usage_principal_arn_patterns"></a> [usage\_principal\_arn\_patterns](#input\_usage\_principal\_arn\_patterns) | IAM ARN patterns (aws:PrincipalArn) of the principals of this account that the usage statement allows through via\_services; needs deny\_direct\_grants. Key administrators can still change the policy. null sets no principal condition. | `list(string)` | `null` | no |
| <a name="input_via_services"></a> [via\_services](#input\_via\_services) | Short names of the services allowed through kms:ViaService, for example the queue, topic and table services. | `list(string)` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_alias_name"></a> [alias\_name](#output\_alias\_name) | Alias of the key. |
| <a name="output_effective_settings"></a> [effective\_settings](#output\_effective\_settings) | Settings the key was configured with (read by the unit tests of the components). |
| <a name="output_key_arn"></a> [key\_arn](#output\_key\_arn) | Key ARN. |
| <a name="output_key_id"></a> [key\_id](#output\_key\_id) | Key id. |
<!-- END_TF_DOCS -->
