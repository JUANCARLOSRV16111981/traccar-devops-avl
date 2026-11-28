variable "environment" {
  type = string
}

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

variable "db_host" {
  type = string
}

variable "db_port" {
  type    = number
  default = 5432
}

variable "secret_arn" {
  type = string
}
  