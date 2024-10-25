resource "aws_lambda_function" "al2023_bash_runtime_info" {
  function_name    = "al2023-bash-runtime-info"
  role             = aws_iam_role.al2023_bash_runtime_info_execution_role.arn
  s3_bucket        = var.s3_bucket_name
  s3_key           = var.al2023_bash_runtime_info_filename
  source_code_hash = data.aws_s3_object.al2023_bash_runtime_info.etag
  runtime          = "provided.al2023"
  handler          = "handler.sh"
  layers           = [
                      "${aws_lambda_layer_version.al2023_bash_runtime.arn}",
                      "${aws_lambda_layer_version.aws_cli_layer.arn}",
                      "${aws_lambda_layer_version.jq_cli_layer.arn}"
                     ]
  timeout          = 600
  memory_size      = 512
  vpc_config {
    security_group_ids = []
    subnet_ids = []
  }
  logging_config {
    log_format = "JSON"
    log_group  = aws_cloudwatch_log_group.al2023_bash_runtime_info.name
  }
}

resource "aws_iam_role" "al2023_bash_runtime_info_execution_role" {
  name                = "al2023-bash-runtime-info-execution-role"
  assume_role_policy  = <<POLICY
  {
    "Version":"2012-10-17",
    "Statement":[
      {
        "Effect":"Allow",
        "Principal":{
          "Service":[
            "lambda.amazonaws.com"
          ]
        },
        "Action":"sts:AssumeRole"
      }
    ]
  }
POLICY
  inline_policy {
    name   = "al2023-bash-runtime-info-invoke-policy"
    policy = <<POLICY
    {
      "Version": "2012-10-17",
      "Statement": [
        {
          "Effect": "Allow",
          "Action": [ "logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents" ],
          "Resource": [ "*" ]
        }
      ]
    }
POLICY
}

# Log group for sadmin Lambda webapp
resource "aws_cloudwatch_log_group" "al2023_bash_runtime_info" {
  name              = "/lambda/al2023-bash-runtime-info"
  retention_in_days = "1"
}

