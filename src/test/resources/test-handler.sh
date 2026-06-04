#!/bin/bash
# SPDX-License-Identifier: MIT
set -e

# Read event data from stdin
EVENT_DATA=$(cat)
SCENARIO=$(<<<"$EVENT_DATA" jq -r '.scenario // "success"')

case "$SCENARIO" in
  "success")
    # Demonstrate structured logging
    LOG "INFO" "Processing request" "scenario" "$SCENARIO"

    # Emit CloudWatch metrics
    metrics="$(M_new "TestHandler" "TestNamespace")"
    metrics="$(M_addMetric "$metrics" "Invocations" "1" "Count")"
    metrics="$(M_addProperty "$metrics" "scenario" "$SCENARIO")"
    M_flush "$metrics"

    # Return success response
    jq -n --argjson event "$EVENT_DATA" \
      '{statusCode: 200, body: "Success", event: $event}'
    ;;

  "error")
    # Log error details to structured logs
    LOG "ERROR" "Handler failed" "reason" "simulated error"

    # Error details go to stderr (captured by runtime)
    echo "Error: Something went wrong in the handler" >&2
    exit 1
    ;;

  "logging")
    # Demonstrate various logging capabilities
    LOG "DEBUG" "Debug message"
    LOG "INFO" "String message"
    LOG "INFO" '{"structured": "json", "count": 42}'
    LOG "WARN" "Warning message"

    # Metrics with dimensions
    metrics="$(M_new "LoggingDemo")"
    metrics="$(M_addMetric "$metrics" "LogCount" "4" "Count")"
    metrics="$(M_addDimension "$metrics" "HandlerType" "demo")"
    M_flush "$metrics"

    jq -n '{statusCode: 200, message: "Check CloudWatch Logs for structured output"}'
    ;;

  *)
    # Default: echo back event
    jq -n --argjson event "$EVENT_DATA" '{statusCode: 200, event: $event}'
    ;;
esac