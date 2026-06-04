#!/bin/bash

set -euo pipefail
source ./test-sh/lib/tap.sh

export LOGGING_FD=2
source ./src-sh/bootstrap

function test_simpleMessageLogOutput() {
  local expected actual
  expected="$(jq --compact-output --null-input '{
    "level": "INFO",
    "requestId": "N/A",
    "message": "Hello, world!"
  }')"
  actual="$(LOG "INFO" "Hello, world!" 2>&1 | jq --compact-output 'del(.timestamp)')"
  tap_cmp "$actual" "$expected" "simple string log message output"
}

function test_jsonMessageOutput() {
  local expected actual
  expected="$(jq --compact-output --null-input '{
    "level": "INFO",
    "requestId": "N/A",
    "message": {
      "hello": "world"
    }
  }')"
  actual="$(LOG "INFO" '{"hello": "world"}' 2>&1 | jq --compact-output 'del(.timestamp)')"
  tap_cmp "$actual" "$expected" "structured JSON logging"
}

main() {
  test_simpleMessageLogOutput
  test_jsonMessageOutput
  tap_end 2
}

main
