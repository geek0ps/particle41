# Local values for common tags and computed values

locals {
  # Common tags applied to all resources
  common_tags = {
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "Terraform"
  }

  # Resource name prefix
  name_prefix = var.project_name

  # Availability zones (first 2 available)
  availability_zones = slice(data.aws_availability_zones.available.names, 0, 2)

  # Resource naming
  vpc_name                    = "${local.name_prefix}-vpc"
  alb_name                    = "${local.name_prefix}-alb"
  alb_sg_name                 = "${local.name_prefix}-alb-sg"
  ecs_tasks_sg_name           = "${local.name_prefix}-ecs-tasks-sg"
  target_group_name           = "${local.name_prefix}-tg"
  ecs_cluster_name            = "${local.name_prefix}-cluster"
  ecs_service_name            = "${local.name_prefix}-service"
  ecs_task_family             = "${local.name_prefix}-task"
  ecs_container_name          = "${local.name_prefix}-container"
  cloudwatch_log_group_name   = "/ecs/${local.name_prefix}"
  ecs_task_execution_role_name = "${local.name_prefix}-ecs-task-execution-role"
  ecs_task_role_name          = "${local.name_prefix}-ecs-task-role"

  # Container configuration
  container_port = 8080
  alb_port       = 80
}

