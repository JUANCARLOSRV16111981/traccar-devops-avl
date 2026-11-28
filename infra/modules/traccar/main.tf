data "aws_secretsmanager_secret_version" "db_creds" {
  secret_id = var.secret_arn
}

locals {
  db_secret = jsondecode(data.aws_secretsmanager_secret_version.db_creds.secret_string)
}

resource "aws_ecs_cluster" "traccar" {
  name = "${var.environment}-traccar-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = {
    Environment = var.environment
    Application = "traccar"
  }
}

resource "aws_ecs_task_definition" "traccar" {
  family                   = "${var.environment}-traccar"
  network_mode             = "bridge"
  requires_compatibilities = ["EC2"]
  cpu                      = var.cpu
  memory                   = var.memory

  container_definitions = jsonencode([
    {
      name                   = "traccar"
      image                  = var.traccar_image
      essential              = true
      readonlyRootFilesystem = false
      portMappings = [
        {
          containerPort = 8082
          hostPort      = var.web_port
        },
        {
          containerPort = 5055
          hostPort      = var.gps_port
        }
      ]
      environment = [
        {
          name  = "CONFIG_USE_ENVIRONMENT_VARIABLES"
          value = "true"
        },
        {
          name  = "DATABASE_DRIVER"
          value = "org.postgresql.Driver"
        },
        {
          name  = "DATABASE_URL"
          value = "jdbc:postgresql://${var.db_host}:${var.db_port}/${local.db_secret.dbname}"
        },
        {
          name  = "DATABASE_USER"
          value = local.db_secret.username
        },
        {
          name  = "DATABASE_PASSWORD"
          value = local.db_secret.password
        }
      ]
    }
  ])

  tags = {
    Environment = var.environment
    Application = "traccar"
  }
}

resource "aws_ecs_service" "traccar" {
  name            = "${var.environment}-traccar-service"
  cluster         = aws_ecs_cluster.traccar.id
  task_definition = aws_ecs_task_definition.traccar.arn
  desired_count   = 1
  launch_type     = "EC2"

  tags = {
    Environment = var.environment
    Application = "traccar"
  }
}
