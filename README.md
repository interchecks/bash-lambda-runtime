# Bash Runtime for AWS Lambda

## Use Case

- When your program can easily be replaced with a few AWS API calls - some tasks make more sense as shell scripts than
  programs.

- Rapid prototyping - sometimes all you need is the AWS CLI, coreutils, and `jq`.

## Usage

### Runtime

To start writing Lambdas in `bash`, add `al2023-bash-runtime` as a layer to your Lambda function.

```terraform
resource "aws_lambda_function" "my_lambda" {
    layers           = [ "al2023-bash-runtime" ]
...
}
```

#### Handler

Set the Lambda handler to the name of your shell script.

`handler.sh`:

```bash
#! /bin/bash

# The runtime passes the Lambda event directly to the handler's stdin.
# Use command substitution to capture the raw event data in a variable.
event="$(cat)" 

# Log some event data using the runtime-provided log function.
log "INFO" "Received event" "{\"event\": \"${event}\"}"

# Emit a custom metric
add_metric "MyCustomMetric" 1 "Count"

# Return a JSON response
printf '{"message": "Hello from bash!", "receivedEvent": %s}' "${event}"
```

### AWS CLI layer

- Include the `aws-cli` layer in your Lambda function.
- Set memory to 512MB+ to avoid 10s startup
- Update environment variables at the top of your handler
    - TODO: this should be in a script in the AWS layer that can be `source`d.

`handler.sh`:

```bash
#! /bin/bash

# Include AWS cli in path
export PATH="/opt/lib/aws-cli/v2/dist:$PATH"
# AWS ships with its own dependencies, include them in linker path
export LD_LIBRARY_PATH="/opt/lib/aws-cli/v2/dist:$LD_LIBRARY_PATH"

log "INFO" "AWS version: $(aws --version)"
```

### jq CLI layer

- Include the `jq-cli` layer in your Lambda function.
- Use `jq`!


## TODO

- Testing
    - tested manually
