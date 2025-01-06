provider "aws" {
  region = "us-east-1"
  default_tags {
    tags = {
      Role         = "icgs"
      Name         = local.name
      Organization = local.organization
      Application  = local.application
      Environment  = var.env
    }
  }
}