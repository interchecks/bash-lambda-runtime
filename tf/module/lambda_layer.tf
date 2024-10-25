resource "aws_lambda_layer_version" "al2023_bash_runtime" {
  layer_name = "al2023-bash-runtime"
  compatible_architectures = [ "x86_64" ]
  compatible_runtimes = [ "provided.al2023" ]
  description = "Bash runtime for AL2023."
  s3_bucket = var.s3_bucket_name
  s3_key = var.al2023_bash_runtime_filename
  source_code_hash = data.aws_s3_object.al2023_bash_runtime.etag
}

resource "aws_lambda_layer_version" "aws_cli_layer" {
  layer_name = "aws-cli"
  compatible_architectures = [ "x86_64" ]
  compatible_runtimes = [ "provided.al2023" ]
  description = "AWS CLI layer for AL2023"
  s3_bucket = var.s3_bucket_name
  s3_key = var.aws_cli_layer_filename
  source_code_hash = data.aws_s3_object.aws_cli_layer.etag
}

resource "aws_lambda_layer_version" "jq_cli_layer" {
  layer_name = "jq-cli"
  compatible_architectures = [ "x86_64" ]
  compatible_runtimes = [ "provided.al2023" ]
  description = "jq CLI layer for AL2023"
  s3_bucket = var.s3_bucket_name
  s3_key = var.jq_cli_layer_filename
  source_code_hash = data.aws_s3_object.jq_cli_layer.etag
}
