variable "aws_region" {
  description = "Região AWS"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Ambiente (dev, hml, prd)"
  type        = string
  default     = "dev"
}

variable "app_name" {
  description = "Nome base da aplicação"
  type        = string
  default     = "evento-pessoa"
}
