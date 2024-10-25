module "al2023-bash-lambda-runtime" {
  source         = "../../module"
  s3_bucket_name = "ic-artifacts-dev"
}

output "al2023-bash-lambda-runtime" {
  value = module.al2023-bash-lambda-runtime
}
