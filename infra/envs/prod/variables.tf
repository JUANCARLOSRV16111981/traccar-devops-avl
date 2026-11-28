variable "environment" { type = string }
variable "db_name" { type = string }
variable "db_user" { type = string }
variable "db_password" {
  type      = string
  sensitive = true
}
variable "allocated_storage" { type = number }
variable "backup_retention_period" { type = number }
variable "traccar_image" {
  type    = string
  default = "traccar/traccar:latest"
}
variable "web_port" {
  type    = number
  default = 8081
}
variable "gps_port" {
  type    = number
  default = 5056
}
variable "cpu" {
  type    = string
  default = "256"
}
variable "memory" {
  type    = string
  default = "512"
}
