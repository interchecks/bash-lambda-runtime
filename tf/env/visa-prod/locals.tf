locals {
  organization = "Interchecks"
  application  = "al2023-bash-lambda-runtime"
  name         = lower("${var.env}-${local.application}")
}
