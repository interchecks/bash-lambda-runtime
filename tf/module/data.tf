data "aws_s3_object" "al2023_bash_runtime" {
  bucket = var.s3_bucket_name
  key    = var.al2023_bash_runtime_filename
}

data "aws_s3_object" "al2023_bash_runtime_full" {
  bucket = var.s3_bucket_name
  key    = var.al2023_bash_runtime_full_filename
}

data "aws_s3_object" "aws_cli_layer" {
  bucket = var.s3_bucket_name
  key    = var.aws_cli_layer_filename
}

data "aws_s3_object" "al2023_bash_runtime_info" {
  bucket = var.s3_bucket_name
  key    = var.al2023_bash_runtime_info_filename
}
