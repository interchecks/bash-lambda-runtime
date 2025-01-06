terraform {
  cloud {
    organization = "Interchecks"
    workspaces {
      name = "icgs-prod-al2023-bash-lambda-runtime"
    }
  }
}
