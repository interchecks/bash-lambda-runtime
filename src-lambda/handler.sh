#!/bin/bash

# Add AWS CLI
export PATH="/opt/lib/aws-cli/v2/dist:$PATH"
export LD_LIBRARY_PATH="/opt/lib/aws-cli/v2/dist:$LD_LIBRARY_PATH"

event="$(cat)"
bash_version="$(bash --version | head -1)"
aws_version="$(aws --version)"
jq_version="$(jq --version)"

log "INFO" "Lambda runtime info"
log "INFO" "bash version: $bash_version"
log "INFO" "AWS Version: $aws_version"
log "INFO" "jq Version: $jq_version"

# Add a custom metric
add_metric "BashLambdaInfoSeen" 1 "Count"

# Return a JSON response
printf '{"message": "Hello from bash!", "receivedEvent": %s}' "${event}"
