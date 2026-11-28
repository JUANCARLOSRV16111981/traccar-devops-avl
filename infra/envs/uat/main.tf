module "network" {
  source = "../../modules/network"
}

module "storage" {
  source      = "../../modules/storage"
  environment = var.environment
}

module "database" {
  source                  = "../../modules/database"
  environment             = var.environment
  db_name                 = var.db_name
  db_user                 = var.db_user
  db_password             = var.db_password
  allocated_storage       = var.allocated_storage
  backup_retention_period = var.backup_retention_period
}

module "traccar" {
  source        = "../../modules/traccar"
  environment   = var.environment
  traccar_image = var.traccar_image
  web_port      = var.web_port
  gps_port      = var.gps_port
  cpu           = var.cpu
  memory        = var.memory
  db_host       = module.database.db_address
  db_port       = module.database.db_port
  secret_arn    = module.database.secret_arn

  depends_on = [module.database]
}
