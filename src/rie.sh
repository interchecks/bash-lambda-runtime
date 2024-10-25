#!/bin/bash

if [ -n "$INTERACTIVE" ]; then
  exec /bin/bash
else
  [ -x /opt/bootstrap ] || cd /opt && unzip bash-lambda-runtime.zip > /dev/null
  exec aws-lambda-rie "$LAMBDA_RUNTIME_DIR/bootstrap"
fi
