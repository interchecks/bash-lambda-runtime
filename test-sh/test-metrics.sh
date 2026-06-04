#! /bin/bash

set -euo pipefail
source ./test-sh/lib/tap.sh

export LOGGING_FD=2
source ./src-sh/bootstrap

function test_createWithDefaultValues() {
  local metrics expected actual
  metrics="$(M_new)"
  expected="$(jq --compact-output --null-input '{
    "LogGroup": "Unknown-metrics",
    "ServiceName": "Unknown",
    "ServiceType": "Unknown",
    "_aws": {
      "CloudWatchMetrics": [{
        "Dimensions": [],
        "Metrics": [],
        "Namespace": "aws-embedded-metrics"
      }]
    }
  }')"
  actual="$(M_flush "$metrics" 2>&1 | jq --compact-output 'delpaths([["_aws", "Timestamp"]])')"

  tap_cmp "$actual" "$expected" "default values"
}

function test_createFromEnvironmentVariables() {
  local metrics expected actual
  export AWS_EMF_SERVICE_NAME="BashRuntimeUnitTests"
  export AWS_EMF_NAMESPACE="UnitTests"
  export AWS_EMF_SERVICE_TYPE="Test"
  export AWS_EMF_LOG_GROUP_NAME="/icgs/tests/bash-runtime-tests"
  metrics="$(M_new)"
  expected="$(jq --compact-output --null-input '{
    "LogGroup": "/icgs/tests/bash-runtime-tests",
    "ServiceName": "BashRuntimeUnitTests",
    "ServiceType": "Test",
    "_aws": {
      "CloudWatchMetrics": [{
        "Dimensions": [],
        "Metrics": [],
        "Namespace": "UnitTests"
      }]
    }
  }')"
  actual="$(M_flush "$metrics" 2>&1 | jq --compact-output 'delpaths([["_aws", "Timestamp"]])')"

  tap_cmp "$actual" "$expected" "Environment variables values"

}

function test_addCustomMetricsAndDimensionsAndProperties() {
  local metrics expected actual
  metrics="$(M_new "TestService" "UnitTests" "Lambda" "/icgs/tests/bash-lambda-runtime")"
  metrics="$(M_addMetric "$metrics" "CustomMetric" "47.9" "Count")"
  metrics="$(M_addDimension "$metrics" "CustomDimension" "DimensionValue")"
  metrics="$(M_addProperty "$metrics" "CustomProperty" "PropertyValue")"
  expected="$(jq --compact-output --null-input '{
    "LogGroup": "/icgs/tests/bash-lambda-runtime",
    "ServiceName": "TestService",
    "ServiceType": "Lambda",
    "_aws": {
      "CloudWatchMetrics": [{
        "Dimensions": [["CustomDimension"]],
        "Metrics": [
          {
            "Name": "CustomMetric",
            "Unit": "Count"
          }
        ],
        "Namespace": "UnitTests"
      }]
    },
    "CustomMetric": 47.9,
    "CustomDimension": "DimensionValue",
    "CustomProperty": "PropertyValue"
  }')"
  actual="$(M_flush 2>&1 "$metrics" | jq --compact-output 'delpaths([["_aws", "Timestamp"]])')"

  tap_cmp "$actual" "$expected" "emit custom metric data"
}

main () {
  test_createWithDefaultValues
  test_createFromEnvironmentVariables
  test_addCustomMetricsAndDimensionsAndProperties
  tap_end 3
}

main
