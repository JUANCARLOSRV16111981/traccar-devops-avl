resource "aws_secretsmanager_secret" "db_credentials" {
  name                    = "${var.environment}/traccar/db-credentials"
  recovery_window_in_days = 0

  tags = {
    Environment = var.environment
    Application = "traccar"
  }
}

resource "aws_secretsmanager_secret_version" "db_credentials_val" {
  secret_id = aws_secretsmanager_secret.db_credentials.id
  secret_string = jsonencode({
    username = var.db_user
    password = var.db_password
    dbname   = var.db_name
  })
}

resource "aws_db_instance" "postgres" {
  identifier              = "${var.environment}-traccar-db"
  engine                  = "postgres"
  engine_version          = "16"
  instance_class          = "db.t3.micro"
  allocated_storage       = var.allocated_storage
  db_name                 = var.db_name
  username                = var.db_user
  password                = var.db_password
  publicly_accessible     = false
  backup_retention_period = var.backup_retention_period
  skip_final_snapshot     = true
  deletion_protection     = true

  tags = {
    Environment = var.environment
    Application = "traccar"
  }
}
