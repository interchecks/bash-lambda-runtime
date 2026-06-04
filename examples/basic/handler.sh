#!/bin/bash
# SPDX-License-Identifier: MIT
set -e

# Read the Lambda event from stdin
EVENT=$(cat)

# Extract the message from the event (default to "hello world")
MESSAGE=$(echo "$EVENT" | jq -r '.message // "hello world"')

# Log what we're processing
LOG "INFO" "Converting message to uppercase"

# Convert to uppercase using tr
UPPERCASE=$(echo "$MESSAGE" | tr '[:lower:]' '[:upper:]')

# Return JSON response
jq -n \
  --arg original "$MESSAGE" \
  --arg result "$UPPERCASE" \
  '{
    statusCode: 200,
    original: $original,
    uppercase: $result
  }'