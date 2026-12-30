# alb

An application load balancer with an HTTPS listener (TLS 1.3 policy), HTTPS target groups, listener rules with an optional token check, access logs to your bucket and an optional redirect from port 80 and web ACL association. It registers no targets: an ECS service or an Auto Scaling group does that with the target group ARNs it outputs.

## Example

```hcl
module "load_balancer" {
  source = "git::https://github.com/nubesegura/nubesegura-terraform-modules.git//blocks/aws/alb?ref=v1.0.0"

  context     = "demo"
  region_code = "useast2"
  env_type    = "dev"
  descriptor  = "api"

  vpc_id             = "vpc-00000000000000000"
  subnet_ids         = ["subnet-00000000000000000", "subnet-11111111111111111"]
  security_group_ids = ["sg-00000000000000000"]
  certificate_arn    = "arn:aws:acm:us-east-2:000000000000:certificate/00000000-0000-0000-0000-000000000000"
  access_logs_bucket = "demo-shared-access-logs"
  access_logs_prefix = "demo-repository/dev"

  target_groups = {
    api = {
      descriptor   = "api"
      target_type  = "ip"
      port         = 8443
      health_check = { path = "/health" }
    }
  }

  rules = {
    api = {
      priority     = 110
      paths        = ["/api/v1/*"]
      target_group = "api"
      token = {
        issuer        = "https://issuer.example.com"
        jwks_endpoint = "https://issuer.example.com/.well-known/jwks.json"
        claims        = [{ name = "aud", values = ["demo-client"] }]
      }
    }
  }
}
```

The load balancer is named from `context`, `region_code`, `env_type` and `descriptor`; each target group from its own `descriptor`. Both names have at most 32 characters. Tags come from your provider `default_tags`. A runnable configuration is in [examples/basic](examples/basic/). The security groups come from the caller, for example from the `security-group` block.

## Rules

- Access logs cannot be turned off and the block creates no bucket. Read the name of the shared access log bucket of the account from its baseline parameter and pass it as `access_logs_bucket`. The bucket is in the same Region. Its shared policy accepts logs only under a prefix, so `access_logs_prefix` is required.
- An internet-facing load balancer needs `web_acl_arn` or `allow_internet_without_web_acl = true`. The ARN must be known at plan time: take it from a parameter or a variable, not from a resource of the same apply.
- Without `default_target_group`, a request that matches no rule gets a fixed 404 in JSON. With it, that request is forwarded to the group with no token check, so that group cannot be the target of a token rule.
- Every rule says whether it checks a token (`token`) or leaves its paths open (`without_token = true`). A token check needs at least one claim, for example `aud` or `client_id`: without it, a token issued to any client of the issuer passes. A rule accepts at most 5 values between `paths` and `methods`.
- Rules run by priority and the first match wins. An open rule without `methods` and with a lower number than a token rule of the same path leaves that path open, so give an open preflight rule `methods = ["OPTIONS"]`, and a lower number than the token rule of the same paths.
- The token check is done by the load balancer, which fetches the keys from `jwks_endpoint`: its security group needs outbound 443.
- Port, type and VPC of a target group replace it, and so does a change of its `descriptor`. The replacement fails while the group is in use: add another key with its own descriptor, move the traffic, then remove the old one.
- Changing the key of a target group or of a rule in the maps destroys one resource and creates another with the same name or priority, which can fail on the first apply.
- Changing `context`, `region_code`, `env_type`, `descriptor` or `internet_facing` replaces the load balancer, with a new DNS name. With deletion protection on, the replacement is refused.
- A destroy that AWS refuses because of deletion protection has already removed the listeners and rules: the service is down until the next apply. The target groups stay. To destroy, apply `deletion_protection = false` first. Do not run a destroy to test the protection.
- A target group ARN from `target_group_arns` is available only after the listeners and rules exist, so what registers targets is created after them.
- The block does not create the certificate, the DNS record, the web ACL, the security groups or alarms. It has no sticky sessions, weighted or HTTP targets, or login at the load balancer.

## Inputs that weaken protection

- `internet_facing = true`: a public address.
- `allow_internet_without_web_acl = true`: a public load balancer with no web ACL.
- `deletion_protection = false`: the load balancer can be deleted.
- `desync_mitigation_mode = "defensive"`: requests that do not fully follow the HTTP standard are forwarded.
- `without_token = true` in a rule, or `default_target_group`: requests reach the targets without a token check.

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
| [aws_lb.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb) | resource |
| [aws_lb_listener.http](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener) | resource |
| [aws_lb_listener.https](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener) | resource |
| [aws_lb_listener_rule.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_listener_rule) | resource |
| [aws_lb_target_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lb_target_group) | resource |
| [aws_wafv2_web_acl_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/wafv2_web_acl_association) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_access_logs_bucket"></a> [access\_logs\_bucket](#input\_access\_logs\_bucket) | Name of the existing bucket that receives the access logs, in the same Region. | `string` | n/a | yes |
| <a name="input_access_logs_prefix"></a> [access\_logs\_prefix](#input\_access\_logs\_prefix) | Prefix of the access logs in the bucket, for example <repository>/<environment>. | `string` | n/a | yes |
| <a name="input_allow_internet_without_web_acl"></a> [allow\_internet\_without\_web\_acl](#input\_allow\_internet\_without\_web\_acl) | true accepts an internet-facing load balancer with no web ACL in front of it. | `bool` | `false` | no |
| <a name="input_certificate_arn"></a> [certificate\_arn](#input\_certificate\_arn) | ARN of the ACM certificate of the HTTPS listener, in the Region of the load balancer. | `string` | n/a | yes |
| <a name="input_context"></a> [context](#input\_context) | Functional context shared by every resource of the workload (naming segment). | `string` | n/a | yes |
| <a name="input_default_target_group"></a> [default\_target\_group](#input\_default\_target\_group) | Key of the target group that gets what no rule matches, without a token check; null answers a fixed 404. | `string` | `null` | no |
| <a name="input_deletion_protection"></a> [deletion\_protection](#input\_deletion\_protection) | Deletion protection; false lets the load balancer be deleted. | `bool` | `true` | no |
| <a name="input_descriptor"></a> [descriptor](#input\_descriptor) | Kebab-case descriptor that identifies the load balancer inside the workload (naming segment). | `string` | n/a | yes |
| <a name="input_desync_mitigation_mode"></a> [desync\_mitigation\_mode](#input\_desync\_mitigation\_mode) | strictest, or defensive, which also forwards requests that do not fully follow the HTTP standard. | `string` | `"strictest"` | no |
| <a name="input_env_type"></a> [env\_type](#input\_env\_type) | Environment type, always the last segment of every name. | `string` | n/a | yes |
| <a name="input_http_redirect"></a> [http\_redirect](#input\_http\_redirect) | true adds a listener on port 80 that only redirects to HTTPS. | `bool` | `false` | no |
| <a name="input_idle_timeout"></a> [idle\_timeout](#input\_idle\_timeout) | Seconds that an idle connection stays open. | `number` | `60` | no |
| <a name="input_internet_facing"></a> [internet\_facing](#input\_internet\_facing) | true gives the load balancer a public address: anyone allowed by its security groups can reach it. | `bool` | `false` | no |
| <a name="input_region_code"></a> [region\_code](#input\_region\_code) | Region code without dashes (naming segment). | `string` | n/a | yes |
| <a name="input_rules"></a> [rules](#input\_rules) | Rules of the HTTPS listener by stable key. Each one has a token check or without\_token = true, which leaves its paths open. | <pre>map(object({<br/>    priority      = number<br/>    paths         = list(string)<br/>    methods       = optional(list(string), [])<br/>    target_group  = string<br/>    without_token = optional(bool, false)<br/>    token = optional(object({<br/>      issuer        = string<br/>      jwks_endpoint = string<br/>      claims = optional(list(object({<br/>        name   = string<br/>        values = list(string)<br/>        format = optional(string, "single-string")<br/>      })), [])<br/>    }))<br/>  }))</pre> | `{}` | no |
| <a name="input_security_group_ids"></a> [security\_group\_ids](#input\_security\_group\_ids) | Ids of the security groups of the load balancer. | `list(string)` | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Ids of the subnets of the load balancer, in at least two zones: public ones with internet\_facing. | `list(string)` | n/a | yes |
| <a name="input_target_groups"></a> [target\_groups](#input\_target\_groups) | HTTPS target groups by stable key; descriptor is the naming segment of each one and target\_type is ip or instance. | <pre>map(object({<br/>    descriptor           = string<br/>    target_type          = string<br/>    port                 = number<br/>    deregistration_delay = optional(number, 30)<br/>    health_check = object({<br/>      path                = string<br/>      interval            = optional(number, 15)<br/>      timeout             = optional(number, 5)<br/>      healthy_threshold   = optional(number, 2)<br/>      unhealthy_threshold = optional(number, 3)<br/>      matcher             = optional(string, "200")<br/>    })<br/>  }))</pre> | `{}` | no |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | Id of the VPC of the target groups. | `string` | n/a | yes |
| <a name="input_web_acl_arn"></a> [web\_acl\_arn](#input\_web\_acl\_arn) | ARN of the regional web ACL to associate; null associates none. It must be known at plan time. | `string` | `null` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_arn"></a> [arn](#output\_arn) | ARN of the load balancer. |
| <a name="output_arn_suffix"></a> [arn\_suffix](#output\_arn\_suffix) | Value of the LoadBalancer dimension of the CloudWatch metrics. |
| <a name="output_dns_name"></a> [dns\_name](#output\_dns\_name) | DNS name of the load balancer. |
| <a name="output_https_listener_arn"></a> [https\_listener\_arn](#output\_https\_listener\_arn) | ARN of the HTTPS listener. |
| <a name="output_target_group_arn_suffixes"></a> [target\_group\_arn\_suffixes](#output\_target\_group\_arn\_suffixes) | Value of the TargetGroup dimension of the CloudWatch metrics, by key. |
| <a name="output_target_group_arns"></a> [target\_group\_arns](#output\_target\_group\_arns) | Target group ARNs by key, available once the listeners and rules exist. |
| <a name="output_zone_id"></a> [zone\_id](#output\_zone\_id) | Hosted zone id of the load balancer, for an alias record. |
<!-- END_TF_DOCS -->
