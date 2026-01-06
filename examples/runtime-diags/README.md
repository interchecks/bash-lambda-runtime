# Runtime Diagnostics Example

A diagnostic Lambda function that provides detailed information about the bash runtime environment.

## Purpose

This example demonstrates:
- How to build a practical diagnostic tool
- Runtime environment inspection
- JSON output formatting
- Error handling and validation
- Using structured logging

## Operations

### `listBins` - List Available Binaries

Lists all executable binaries available in the runtime:

```bash
sam local invoke RuntimeDiags -e events/listBins.json
```

**Output:**
```json
{
  "binaries": ["awk", "bash", "cat", "curl", "cut", "date", "grep", "jq", "..."]
}
```

### `binVersion` - Get Binary Version

Get version information for a specific binary:

```bash
sam local invoke RuntimeDiags -e events/binVersion.json
```

**Input:**
```json
{"op": "binVersion", "data": {"bin": "awk"}}
```

**Output:**
```json
{
  "binary": "awk",
  "version": "GNU Awk 5.1.0...",
  "exitCode": 0
}
```

### `envVars` - Lambda Environment Variables

Show Lambda-specific environment variables:

```bash
sam local invoke RuntimeDiags -e events/envVars.json
```

**Output:**
```json
{
  "runtimeVersion": "X.Y.Z",
  "requestId": "abc-123-def",
  "function": {
    "name": "runtime-diags",
    "version": "$LATEST",
    "memoryMB": "128",
    "handler": "handler.sh"
  },
  "logs": {
    "group": "/aws/lambda/runtime-diags",
    "stream": "2025/01/05/[$LATEST]..."
  },
  "paths": {
    "taskRoot": "/var/task",
    "runtimeDir": "/var/runtime"
  },
  "region": "us-east-1"
}
```

### `runtimeInfo` - System Information

Show runtime and system details:

```bash
sam local invoke RuntimeDiags -e events/runtimeInfo.json
```

**Output:**
```json
{
  "runtime": {
    "version": "1.0.0",
    "bash": "5.2.15(1)-release"
  },
  "system": {
    "os": "Linux",
    "kernel": "5.10.0-1234",
    "architecture": "x86_64",
    "hostname": "..."
  }
}
```

### `diskSpace` - Disk Usage

Show `/tmp` disk space availability:

```bash
sam local invoke RuntimeDiags -e events/diskSpace.json
```

**Output:**
```json
{
  "filesystem": "/dev/xvda1",
  "size": "512M",
  "used": "12M",
  "available": "500M",
  "usePercent": "3%",
  "mountPoint": "/tmp"
}
```

### `listTools` - Common Tools Inventory

Show common tools and their versions:

```bash
sam local invoke RuntimeDiags -e events/listTools.json
```

**Output:**
```json
{
  "tools": [
    {"name": "bash", "path": "/bin/bash", "version": "5.2.15", "available": true},
    {"name": "awk", "path": "/usr/bin/awk", "version": "GNU Awk 5.1.0", "available": true},
    {"name": "jq", "path": "/var/runtime/bin/jq", "version": "jq-1.7.1", "available": true},
    "..."
  ]
}
```

## Local Testing

### Prerequisites

1. Build the runtime layer:
   ```bash
   cd ../..  # Go to project root
   make
   ```

2. Copy runtime to vendor directory:
   ```bash
   cd examples/runtime-diags
   mkdir -p vendor/bash-lambda-runtime
   cp -r ../../build/layer/* vendor/bash-lambda-runtime/
   ```

### Using SAM Local

```bash
# Build
sam build

# Test each operation
sam local invoke RuntimeDiags -e events/listBins.json
sam local invoke RuntimeDiags -e events/binVersion.json
sam local invoke RuntimeDiags -e events/envVars.json
sam local invoke RuntimeDiags -e events/runtimeInfo.json
sam local invoke RuntimeDiags -e events/diskSpace.json
sam local invoke RuntimeDiags -e events/listTools.json
```

### Using Docker RIE

```bash
# From project root
docker run --rm \
  -v "$PWD/examples/runtime-diags/vendor/bash-lambda-runtime":/opt \
  -v "$PWD/examples/runtime-diags/src":/var/task \
  public.ecr.aws/lambda/provided:al2023 \
  handler.sh '{"op": "runtimeInfo"}'
```

## Use Cases

1. **Debugging** - Understand what's available in the runtime
2. **Documentation** - Generate inventory of tools for documentation
3. **Monitoring** - Track runtime versions in production
4. **Validation** - Verify expected tools are present
5. **Development** - Discover available utilities for your handlers

## Adding More Operations

To add a new diagnostic operation:

1. **Add the function:**
   ```bash
   function my_diagnostic() {
     # Your diagnostic logic here
     jq -n '{result: "..."}'
   }
   ```

2. **Add to case statement:**
   ```bash
   case "$op" in
     myDiagnostic)
       my_diagnostic
       ;;
     # ... other cases
   esac
   ```

3. **Create event file:**
   ```bash
   echo '{"op": "myDiagnostic"}' > events/myDiagnostic.json
   ```

4. **Update this README** with usage documentation

## Deployment

Deploy to AWS:

```bash
sam build
sam deploy --guided
```

Then invoke:

```bash
aws lambda invoke \
  --function-name runtime-diags \
  --payload '{"op": "runtimeInfo"}' \
  output.json

cat output.json | jq
```

## Notes

- All operations return JSON for easy parsing
- Structured logging is used for operation tracking
- Error cases return JSON with `error` field
- The handler validates input and provides helpful error messages
