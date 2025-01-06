terraform {
  cloud {
    organization = "Interchecks"
    workspaces {
      name = "icgs-dev-al2023-bash-lambda-runtime"
    }
  }
}
