# Basic Bash Lambda Example

A minimal example showing how simple a Bash Lambda handler can be. This handler reads a message, converts it to uppercase using `tr`, and logs the operation - all in ~20 lines with no functions or complex logic.

## Prerequisites

1. Docker (required)
2. [AWS SAM CLI](https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/install-sam-cli.html) (optional, for SAM testing)
3. Build the runtime layer:
   ```bash
   cd ../..  # Go to project root
   make      # Builds build/layer with runtime
   ```

## The Handler

The handler is intentionally minimal to show how simple bash Lambda functions can be:

```bash
#!/bin/bash
set -e

# Read the Lambda event from stdin
EVENT=$(cat)

# Extract the message from the event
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
```

No functions, no complex logic - just a linear script using standard Unix tools (`cat`, `tr`, `jq`).

## Quick Test

### Using SAM Local

```bash
sam build
sam local invoke DemoFunction -e events/simple.json
```

Expected output:
```json
{
  "statusCode": 200,
  "original": "hello from bash lambda",
  "uppercase": "HELLO FROM BASH LAMBDA"
}
```

### Using Docker RIE Directly

From the project root:

```bash
docker run --rm \
  -v "$PWD/examples/basic":/var/task \
  -v "$PWD/build/layer":/opt \
  public.ecr.aws/lambda/provided:al2023 \
  handler.sh '{"message": "test this out"}'
```

### Direct Handler Test

```bash
source build/layer/bootstrap
echo '{"message": "quick test"}' | bash examples/basic/handler.sh
```

## Viewing Logs

The structured log will appear in the container output:

```json
{"timestamp":"2026-01-05T04:15:30.123Z","level":"INFO","requestId":"abc-123","message":"Converting message to uppercase"}
```

## For More Advanced Examples

See [examples/runtime-diags](../runtime-diags) for a more comprehensive example that demonstrates:
- Multiple operations with case statements
- Error handling
- Runtime introspection
- Advanced JSON manipulation
