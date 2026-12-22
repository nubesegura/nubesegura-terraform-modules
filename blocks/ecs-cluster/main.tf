# No capacity provider association: services name FARGATE in their own strategy.
resource "aws_ecs_cluster" "this" {
  name = "ecsc-${var.region_code}-${var.context}-${var.descriptor}-${var.env_type}"

  setting {
    name  = "containerInsights"
    value = var.container_insights
  }
}
