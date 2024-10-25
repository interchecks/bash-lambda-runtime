#!/bin/bash

source monitor.sh

event="$(cat)"
bash_version="$(bash --version | head -1)"
aws_version="$(aws --version)"
jq_version="$(jq --version)"

LOG "INFO" \
  "{
     \"bash_version\": \"$bash_version\",
     \"aws_version\": \"$aws_version\",
     \"jq_version\": \"$jq_version\"
   }"
LOG "INFO" "payload: $event"

exit 0
