# Bash Lambda Runtime

Custom runtime for AWS Lambda API that allows Lambdas to be written in bash, plain executables, or a pipeline combining
both. It's packaged with `jq` and `curl` to parse Lambda events and communicate with AWS APIs, and provides access to
AL2023's `coreutils` environment, which includes `grep`, `sed`, `awk`, `cut`, etc. Inspired by https://adamdrake.com/command-line-tools-can-be-235x-faster-than-your-hadoop-cluster.html

## How It Works

The runtime is packaged as an [AWS Lambda Layer](https://docs.aws.amazon.com/lambda/latest/dg/chapter-layers.html)
designed to run on the [Amazon Linux 2023 OS-only
runtime](https://docs.aws.amazon.com/lambda/latest/dg/runtimes-provided.html) (`provided.al2023`). It
sets up [interations with the Lambda runtime](https://docs.aws.amazon.com/lambda/latest/dg/runtimes-api.html) and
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
LOG "ERROR" "operation" "failed" "reason" "timeout"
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

## License

MIT License - see [LICENSE](LICENSE) file for details.
