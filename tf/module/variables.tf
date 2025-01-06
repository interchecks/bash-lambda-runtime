variable "al2023_bash_runtime_filename" {
  type        = string
  description = "Bash runtime zip file name in s3 bucket"
  default     = "al2023-bash-lambda-runtime.zip"
}

variable "al2023_bash_runtime_full_filename" {
  type        = string
  description = "Bash runtime zip file name in s3 bucket"
  default     = "al2023-bash-lambda-runtime-full.zip"
}

variable "aws_cli_layer_filename" {
  type        = string
  description = "AWS CLI Lambda layer zip file name in s3 bucket"
  default     = "aws-cli-layer.zip"
}

variable "jq_cli_layer_filename" {
  type        = string
  description = "jq CLI Lambda layer zip file name in s3 bucket"
  default     = "jq-cli-layer.zip"
}

variable "s3_bucket_name" {
  type        = string
  description = "Lambda layer bucket name"
  default     = "ic-artifacts-dev"
}

variable "al2023_bash_runtime_info_filename" {
  type        = string
  description = "AL2023 Runtime Info Lambda zip file name in s3 bucket"
  default     = "al2023-bash-runtime-info-lambda.zip"
}
