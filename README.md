# Bash Lambda Runtime

[![CI](https://github.com/interchecks/bash-lambda-runtime/actions/workflows/pr.yml/badge.svg)](https://github.com/interchecks/bash-lambda-runtime/actions/workflows/pr.yml)
[![Latest Release](https://img.shields.io/github/v/release/interchecks/bash-lambda-runtime)](https://github.com/interchecks/bash-lambda-runtime/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Custom AWS Lambda runtime that makes bash a first-class handler language. Useful for Lambdas that are glue, performing
mostly/only combinations of:

- moving files
- calling HTTP APIs
- simple data transformations

A bash script is often the simplest and most direct solution. As a bonus, it avoids cold starts and doesn't prescribe frameworks or dependencies. All you need is a script (or binary) that reads from stdin and writes to stdout, the runtime handles the rest.

The runtime is packaged as a Lambda layer for `provided.al2023` and bundles `curl` and `jq`. Additionally, the full AL2023 `coreutils` environment is available - `grep`, `sed`, `cut`, `awk`, etc. Static binaries can also be included either in your copy of the layer or alongside your handler for additional functionality: `busybox` for a richer shell processing pipeline, `psql` for performing Postgres operations, or any other static binary you need.

Plain executables and pipelines are supported alongside bash scripts. Structured logging and [CloudWatch Embedded
Metrics](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/CloudWatch_Embedded_Metric_Format_Specification.html)
are built in.

> For data-pipeline workloads, Unix CLI tools can be [orders of magnitude faster](https://adamdrake.com/command-line-tools-can-be-235x-faster-than-your-hadoop-cluster.html) than equivalent framework-based solutions.

## How It Works

The runtime is packaged as an [AWS Lambda Layer](https://docs.aws.amazon.com/lambda/latest/dg/chapter-layers.html)
designed to run on the [Amazon Linux 2023 OS-only
runtime](https://docs.aws.amazon.com/lambda/latest/dg/runtimes-provided.html) (`provided.al2023`). It
sets up [interactions with the Lambda runtime](https://docs.aws.amazon.com/lambda/latest/dg/runtimes-api.html) and
executes the defined handler file.

## Deployment & AWS Use

### Building from Source (Option 1)

```bash
# Clone the repository
git clone https://github.com/interchecks/bash-lambda-runtime
cd bash-lambda-runtime
# Build the layer archive
make
# runtime layer archive location:
ls build/bash-lambda-runtime-X.Y.Z.zip
```

### Download Release (Option 2)

Download the latest release from https://github.com/interchecks/bash-lambda-runtime/releases

### Publish Bash Runtime Layer

```bash
# Retrieve `LayerVersionArn` from the output
aws lambda publish-layer-version --layer-name bash-lambda-runtime --zip-file fileb://path-to-release.zip --compatible-runtimes provided.al2023
```

### Use In Function

```bash
# LAYER_VERSION_ARN is the value of `LayerVersionArn` from the publish step
aws lambda create-function --layers "$LAYER_VERSION_ARN" ... # Use your bash script as a Lambda handler!
```

## Local Development

Start with a basic project structure:

```
.
├── src
│   └── handler.sh
└── vendor
```

Extract the layer archive (obtained above from sources or releases) into `vendor/bash-lambda-runtime`, resulting in the
following tree:

```
.
├── src
│   └── handler.sh
└── vendor
    └── bash-lambda-runtime
        ├── bin
        │   ├── curl
        │   └── jq
        └── bootstrap

```

### Shell Execution

For smoke tests & quick iteration during development, it's convenient to be able to run your handler via shell. This is
possible by sourcing the runtime and calling your handler directly:

```
source vendor/bash-lambda-runtime/bootstrap
echo "function_input" | bash ./src/handler.sh
```

### SAM Execution

#### Project Structure

```
.
├── src
│   ├── handler.sh
│   └── Makefile        # Required for SAM build
├── vendor
│   └── bash-lambda-runtime
│       ├── bin
│       │   ├── curl
│       │   └── jq
│       └── bootstrap
└── template.yaml
```

#### Setup Makefile

SAM requires a Makefile in your source directory to copy handler files during build. Create `src/Makefile`:

```makefile
.PHONY: build-MyFunction

# SAM build target - copy handler to artifacts directory
build-MyFunction:
	cp -f handler.sh $(ARTIFACTS_DIR)/
```

**Important:** Replace `MyFunction` with your actual function name from template.yaml.

#### SAM Template

Include the layer definition and reference it in your function:

```yaml
# template.yaml
AWSTemplateFormatVersion: '2010-09-09'
Transform: AWS::Serverless-2016-10-31
Description: Example Bash Lambda Runtime

Globals:
  Function:
    Timeout: 30
    MemorySize: 128

Resources:
  BashRuntimeLayer:
    Type: AWS::Serverless::LayerVersion
    Properties:
      LayerName: bash-runtime
      Description: Bash Lambda runtime
      ContentUri: ./vendor/bash-lambda-runtime/
      CompatibleRuntimes:
        - provided.al2023

  MyFunction:
    Type: AWS::Serverless::Function
    Properties:
      FunctionName: my-function
      Handler: handler.sh
      Runtime: provided.al2023
      CodeUri: ./src/
      Layers:
        - !Ref BashRuntimeLayer

Outputs:
  MyFunctionArn:
    Description: Lambda ARN
    Value: !GetAtt MyFunction.Arn
```

#### Build and Invoke

```bash
# Build the SAM application
sam build

# Invoke locally with an event
sam local invoke MyFunction -e myevent.json

# Start local API Gateway
sam local start-api

# Deploy to AWS
sam deploy --guided
```

### Runtime Interface Emulator Execution

The Runtime Interface Emulator is a docker image from AWS that simulates the Lambda Runtime API, used by SAM under the
hood. Using it directly allows for CI/CD setups that only require docker. To start up a container that will respond to
raw HTTP requests the same way as Lambda:

```bash
docker run --rm -p 9000:8080 \
  -v vendor/bash-runtime/layer:/opt \
  -v src:/var/task \
  public.ecr.aws/lambda/provided:al2023 \
  handler.sh
```

To invoke it, use `curl`:

```bash
curl -XPOST "http://localhost:9000/2015-03-31/functions/function/invocations" \
    -d '{"event": "data"}'
```

## API Reference

### Handler Contract

Handlers receive the Lambda event via `stdin` and must write their response to `stdout`:

```bash
#!/bin/bash
set -e

EVENT=$(cat)
NAME=$(echo "$EVENT" | jq -r '.name')

echo "{\"message\": \"Hello, $NAME!\"}"
```

- **Exit code 0** = Success (stdout sent as response)
- **Non-zero exit** = Error (stderr captured in error message)

### Structured Logging

```bash
LOG "INFO" "Processing started"
echo "output" | LOG "DEBUG"
```

Log levels: `TRACE`, `DEBUG`, `INFO`, `WARN`, `ERROR`

### CloudWatch Embedded Metrics

```bash
metrics="$(M_new "ServiceName" "Namespace")"
metrics="$(M_addMetric "$metrics" "RequestCount" "1" "Count")"
metrics="$(M_addDimension "$metrics" "Environment" "prod")"
metrics="$(M_addProperty "$metrics" "RequestId" "$REQ_ID")"
M_flush "$metrics"
```

See [CloudWatch EMF docs](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/CloudWatch_Embedded_Metric_Format_Specification.html) for details.

## Examples & Testing

See [examples/basic](./examples/basic) and [examples/runtime-diags](./examples/runtime-diags) for comprehensive guides on:
- Testing with SAM Local, Docker RIE, or direct execution
- CI/CD integration (GitHub Actions, GitLab CI)
- Runtime diagnostics and debugging techniques
- Real-world handler implementations

## Troubleshooting

**Handler not found**
```
Error: Runtime.NoSuchHandler - Handler handler.sh not found.
```
The runtime looks for your handler relative to `LAMBDA_TASK_ROOT` (`/var/task`). Verify the `Handler` field in your function config matches the filename you deployed, and that the file was included in your deployment package.

**Permission denied when running handler**
The handler must be readable by the runtime. If executing directly (binary or script with shebang), it also needs the executable bit:
```bash
chmod +x src/handler.sh
```

**`jq` or `curl` not found during local shell execution**
When sourcing the bootstrap for local testing (`source vendor/bash-lambda-runtime/bootstrap`), the runtime prepends its `bin/` directory to `PATH`. If you get command-not-found errors, confirm the layer was extracted with its directory structure intact. `bin/curl` and `bin/jq` must sit alongside `bootstrap`.

**Exported functions not available inside handler**
`LOG` and `M_*` are exported via `export -f` at the bottom of `bootstrap`. If they're not visible inside your handler, the handler is running in a context that doesn't inherit exported functions (e.g., a non-bash subshell or a binary). Bash scripts sourced or invoked by the runtime inherit them automatically.

**Handler stderr appears in error response, not logs**
On success (exit 0) the runtime forwards any stderr to a `WARN` log. On failure (non-zero exit) stderr is captured in the `errorMessage` field of the Lambda error response. Use `LOG` for structured output you always want in CloudWatch; use stderr only for unexpected errors.

## License

MIT License — see [LICENSE](LICENSE) file for details.

## Third-Party Licenses

This project bundles two statically-linked binaries in the Lambda layer. Their licenses are compatible with MIT and apply to those binaries only.

| Binary | Source                                    | Version | SPDX   |
|--------|-------------------------------------------|---------|--------|
| `curl` | [curl/curl](https://github.com/curl/curl) | 8.5.0   | `curl` |
| `jq`   | [jqlang/jq](https://github.com/jqlang/jq) | 1.7.1   | `MIT`  |

The curl license is a permissive MIT/BSD-style license; full text at <https://curl.se/docs/copyright.html>.
The jq license is MIT; full text at <https://github.com/jqlang/jq/blob/master/COPYING>.
