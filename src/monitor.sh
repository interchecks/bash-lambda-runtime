#!/bin/bash
## ## Logging and Metrics
#
# Support for structured logs and embedded metrics format.

## ### Create a new Metrics object.
#
# https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/CloudWatch_Embedded_Metric_Format_Specification.html#CloudWatch_Embedded_Metric_Format_Specification_structure_metricdefinition
#
# Usage:
# ```bash
# metrics="$(M_new "$serviceName"? "$namespace"? "$serviceType"? "$logGroupName"?)"
# ```
#
# @returns new Metrics object as JSON.
function M_new() {
  local serviceName="${1:-${AWS_EMF_SERVICE_NAME:-Unknown}}"
  local namespace="${2:-${AWS_EMF_NAMESPACE:-aws-embedded-metrics}}"
  local serviceType="${3:-${AWS_EMF_SERVICE_TYPE:-Unknown}}"
  local logGroupName="${4:-${AWS_EMF_LOG_GROUP_NAME:-$serviceName-metrics}}"
  jq --compact-output --null-input \
     --arg serviceName "$serviceName" \
     --arg namespace "$namespace" \
     --arg serviceType "$serviceType" \
     --arg logGroupName "$logGroupName" \
  '{
     "LogGroup": $logGroupName,
     "ServiceName": $serviceName,
     "ServiceType": $serviceType,
     "_aws": {
       "Timestamp": (now | floor * 1000),
       "CloudWatchMetrics": [{
         "Dimensions": [],
         "Metrics": [],
         "Namespace": $namespace
       }]
     }
   }'
}
readonly -f M_new

## ### M_addMetric Add a metric value to a Metrics object.
#
# This will overwrite any existing value for that metric.
#
# https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/CloudWatch_Embedded_Metric_Format_Specification.html#CloudWatch_Embedded_Metric_Format_Specification_structure_metricdefinition
#
# Usage:
# ```bash
# metrics="$(M_addMetric "$metrics" "$metricName" "$metricValue" "$unit"? "$storageResolution"?)"
# ```
#
# @param metrics - Metrics object.
# @param metricName - the name of the metric.
# @param metricValue - metric value.
# @param unit - metric unit, defaults to NONE
# @param storageResolution - storage resolution, defaults to IGNORE. See https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/publishingMetrics.html#high-resolution-metrics
#
# @returns updated Metrics object as JSON.
function M_addMetric() {
  local metrics="$1" metricName="$2" metricValue="$3" unit="${4:-NONE}" storageResolution="${5:-IGNORE}"
  <<<"$metrics" jq --compact-output \
     --arg metricName "$metricName" \
     --argjson metricValue "$metricValue" \
     --arg unit "$unit" \
     --arg storageResolution "${storageResolution:-IGNORE}" \
     ' .[$metricName] |= $metricValue |
        ._aws.CloudWatchMetrics[0].Metrics += ([{
          "Name": $metricName,
          "Unit": $unit,
        } + if $storageResolution == "IGNORE" then {} else { "StorageResolution": $storageResolution } end ])
      '
}
readonly -f M_addMetric

## M_addDimension - set a dimension on a Metrics object.
#
# Usage:
# ```bash
# metrics="$(M_addDimension "$metrics" "$dimensionName" "$dimensionValue")"
# ```
#
# @param metrics - Metrics object.
# @param dimensionName - dimension name.
# @param dimensionValue - dimensionValue.
#
# @returns updated Metrics object as JSON.
function M_addDimension() {
  local metrics="$1" dimensionName="$2" dimensionValue="$3"
  <<<"$metrics" jq --compact-output \
     --arg dimensionName "$dimensionName" \
     --arg dimensionValue "$dimensionValue" \
     '.[$dimensionName] = $dimensionValue | ._aws.CloudWatchMetrics[0].Dimensions[0] += [ $dimensionName ]'
}
readonly -f M_addDimension


## M_addProperty - set a property on a Metrics object.
#
# Properties do not get sent to CloudWatch metrics, but can be searched by CloudWatch Logs Insights. Appropriate for
# high-cardinality values. Existing property values are overwritten.
#
# Usage:
# ```bash
# metrics="$(M_addProperty "$metrics" "$propName" "$propValue")"
# ```
#
# @param metrics - Metrics object.
# @param propName - the name of the property.
# @param propValue - property value.
#
# @returns updated Metrics object as JSON.
function M_addProperty() {
  local metrics="$1" propName="$2" propValue="$3"
  echo "$metrics" | \
  jq --compact-output \
     --arg propName "$propName" \
     --arg propValue "$propValue" \
     '.[$propName] = $propValue'
}
readonly -f M_addProperty

## M_flush - flush a Metrics object to stdout.
#
# Send accumulated metrics to stdout.
#
# Usage:
# ```bash
# M_flush "$metrics"
# ```
#
# @param - Metrics object.
#
# @returns nothing.
function M_flush() {
  local metrics="$1"
  jq -c <<<"$metrics" >&9
}
readonly -f M_flush

## LOG - Output structured CloudWatch logs.
#
# `LOG` outputs all logs to file descriptor 9, which the runtime captures and sends to CloudWatch at the end of
# execution.  This is to be able to capture regular standard error from running commands and send that as the output
# when the handler returns a non-zero status. To have the logs output directly on stdout (useful when testing locally),
# you can define a wrapper:
#
# ```bash
# function _log() {
#   LOG "$@" 9>&2
# }
# ```
#
# Usage:
# ```bash
# LOG "$level" "$message"
# ```
#
# @param level - Log level (TRACE, DEBUG, INFO, WARN, ERROR)
# @param message - Log message string OR JSON object.
#
# ```bash
# program_with_output | LOG "$level"
# ```
#
# @param level - Log level (TRACE, DEBUG, INFO, WARN, ERROR)
# @param stdin (via pipe) - raw message data
#
# ```bash
# LOG "$level" "$key1" "$value1" ... "$keyN" "$valueN"
# ```
#
# @param level - Log level (TRACE, DEBUG, INFO, WARN, ERROR)
# @param key1 - First key of JSON message object.
# @param value1 - Value corresponding to first key.
# @param keyN - Nth key of JSON message object.
# @param valueN - Value corresponding to Nth key.
function LOG() {
  local level="$1" message
  local messageArg
  case $# in
    1)  message="$(cat)"
        if [ -z "$message" ]; then
          return
        fi
        if [ "${message::1}" = "{" ] && echo "$message" | jq -reM > /dev/null 2>&1; then
          messageArg=("--argjson" "message" "$message")
        else
          messageArg=("--arg" "message" "$message")
        fi
        ;;
    2)  message="$2"
        if [ -z "$message" ]; then
          return
        fi
        if [ "${message::1}" = "{" ] && echo "$message" | jq -reM > /dev/null 2>&1; then
          messageArg=("--argjson" "message" "$message")
        else
          messageArg=("--arg" "message" "$message")
        fi
        ;;
    *)  shift
        local argsObj
        argsObj="$(jq --null-input \
                      'def nwise($n):
                         def _nwise:
                           if length <= $n then . else .[0:$n] , (.[$n:]|_nwise) end;
                         _nwise;
                       reduce ($ARGS.positional | nwise(2)) as [$key, $value] (null; . + {$key: $value})' \
                       --args "$@")"
        messageArg=("--argjson" "message" "$argsObj")
    ;;
  esac

  jq --compact-output --null-input \
     --arg level "$level" \
     --arg timestamp "$(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ")" \
     --arg requestId "${LAMBDA_REQUEST_ID:-N/A}" \
     "${messageArg[@]}" \
     '{
        timestamp: $timestamp,
        level: $level,
        requestId: $requestId,
        message: $message
      }' >&9
}
readonly -f LOG
