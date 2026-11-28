output "db_address" {
  value = aws_db_instance.postgres.address
}

output "db_port" {
  value = aws_db_instance.postgres.port
}

output "secret_arn" {
  value = aws_secretsmanager_secret.db_credentials.arn
}
