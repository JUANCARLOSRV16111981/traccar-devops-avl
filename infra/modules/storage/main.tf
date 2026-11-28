resource "aws_s3_bucket" "backup_bucket" {
  bucket        = "traccar-${var.environment}-backups"
  force_destroy = var.environment != "prod" # Protege Prod contra borrado accidental

  tags = {
    Environment = var.environment
    Application = "traccar"
  }
}
