#!/bin/bash

set -euo pipefail
source ./test/lib/tap.sh
source ./src/monitor.sh

function test_simpleMessageLogOutput() {
  local expected actual
  expected="$(jq --compact-output --null-input '{
    "level": "INFO",
    "requestId": "N/A",
    "message": "Hello, world!"
  }')"
  actual="$(LOG "INFO" "Hello, world!" 9>&1 | jq --compact-output 'delpaths([["timestamp"]])')"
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
  actual="$(LOG "INFO" '{"hello": "world"}' 9>&1 | jq --compact-output 'delpaths([["timestamp"]])')"
  tap_cmp "$actual" "$expected" "structured JSON logging"
}

function test_keyValueJsonOutput() {
  local expected actual
  expected="$(jq --compact-output --null-input '{
    "level": "INFO",
    "requestId": "N/A",
    "message": {
      "hello": "world"
    }
  }')"
  actual="$(LOG "INFO" "hello" "world" 9>&1 | jq --compact-output 'delpaths([["timestamp"]])')"
  tap_cmp "$actual" "$expected" "structured JSON logging"
}

main() {
  test_simpleMessageLogOutput
  test_jsonMessageOutput
  test_keyValueJsonOutput
  tap_end 3
}

main
