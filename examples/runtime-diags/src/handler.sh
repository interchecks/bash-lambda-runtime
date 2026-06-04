#!/bin/bash
# SPDX-License-Identifier: MIT
set -euo pipefail

# Runtime Diagnostics Handler
# Provides information about the Lambda runtime environment
#
# Operations:
#   listBins      - List all available binaries
#   binVersion    - Get version info for a specific binary
#   envVars       - Show Lambda environment variables
#   runtimeInfo   - Show runtime version and system info
#   diskSpace     - Show /tmp disk usage
#   listTools     - Show common tools and their versions

function list_bins() {
  local bins=()
  for dir in /bin /sbin /var/runtime/bin; do
    if [ -d "$dir" ]; then
      for file in "$dir"/*; do
        if [ -f "$file" ] && [ -x "$file" ]; then
          bins+=("$(basename "$file")")
        fi
      done
    fi
  done

  # Sort and output as JSON array
  printf '%s\n' "${bins[@]}" | sort | jq -R . | jq -s '{binaries: .}'
}

function bin_version() {
  local bin="$1"
  local version_output=""
  local exit_code=0

  # Try common version flags
  for flag in "--version" "-v" "version" "-V"; do
    if version_output=$("$bin" "$flag" 2>&1); then
      exit_code=0
      break
    else
      exit_code=$?
    fi
  done

  jq -n \
    --arg bin "$bin" \
    --arg version "$version_output" \
    --argjson exitCode "$exit_code" \
    '{binary: $bin, version: $version, exitCode: $exitCode}'
}

function env_vars() {
  jq -n \
    --arg runtime_version "${BASH_LAMBDA_RUNTIME_VERSION:-unknown}" \
    --arg request_id "${LAMBDA_REQUEST_ID:-N/A}" \
    --arg function_name "${AWS_LAMBDA_FUNCTION_NAME:-unknown}" \
    --arg function_version "${AWS_LAMBDA_FUNCTION_VERSION:-unknown}" \
    --arg memory "${AWS_LAMBDA_FUNCTION_MEMORY_SIZE:-unknown}" \
    --arg log_group "${AWS_LAMBDA_LOG_GROUP_NAME:-unknown}" \
    --arg log_stream "${AWS_LAMBDA_LOG_STREAM_NAME:-unknown}" \
    --arg region "${AWS_REGION:-unknown}" \
    --arg handler "${_HANDLER:-unknown}" \
    --arg task_root "${LAMBDA_TASK_ROOT:-unknown}" \
    --arg runtime_dir "${LAMBDA_RUNTIME_DIR:-unknown}" \
    '{
      runtimeVersion: $runtime_version,
      requestId: $request_id,
      function: {
        name: $function_name,
        version: $function_version,
        memoryMB: $memory,
        handler: $handler
      },
      logs: {
        group: $log_group,
        stream: $log_stream
      },
      paths: {
        taskRoot: $task_root,
        runtimeDir: $runtime_dir
      },
      region: $region
    }'
}

function runtime_info() {
  jq -n \
    --arg bash_version "$BASH_VERSION" \
    --arg runtime_version "${BASH_LAMBDA_RUNTIME_VERSION:-unknown}" \
    --arg os "$(uname -s)" \
    --arg kernel "$(uname -r)" \
    --arg arch "$(uname -m)" \
    --arg hostname "$(hostname)" \
    '{
      runtime: {
        version: $runtime_version,
        bash: $bash_version
      },
      system: {
        os: $os,
        kernel: $kernel,
        architecture: $arch,
        hostname: $hostname
      }
    }'
}

function disk_space() {
  local df_output
  df_output=$(df -h /tmp 2>/dev/null | tail -n 1)

  read -r filesystem size used avail use_pct mounted <<<"$df_output"

  jq -n \
    --arg filesystem "$filesystem" \
    --arg size "$size" \
    --arg used "$used" \
    --arg available "$avail" \
    --arg usePct "$use_pct" \
    --arg mountPoint "$mounted" \
    '{
      filesystem: $filesystem,
      size: $size,
      used: $used,
      available: $available,
      usePercent: $usePct,
      mountPoint: $mountPoint
    }'
}

function list_tools() {
  local tools=("bash" "awk" "sed" "grep" "cut" "tr" "jq" "curl" "date" "cat" "paste" "join" "dd")
  local results=()

  for tool in "${tools[@]}"; do
    if command -v "$tool" >/dev/null 2>&1; then
      local path
      path=$(command -v "$tool")
      local version=""

      # Get version for specific tools
      case "$tool" in
        bash) version="$BASH_VERSION" ;;
        jq) version=$(jq --version 2>&1 || echo "unknown") ;;
        curl) version=$(curl --version 2>&1 | head -n1 || echo "unknown") ;;
        awk) version=$(awk --version 2>&1 | head -n1 || echo "unknown") ;;
        grep) version=$(grep --version 2>&1 | head -n1 || echo "unknown") ;;
        sed) version=$(sed --version 2>&1 | head -n1 || echo "unknown") ;;
        *) version="available" ;;
      esac

      results+=("$(jq -n \
        --arg tool "$tool" \
        --arg path "$path" \
        --arg version "$version" \
        '{name: $tool, path: $path, version: $version, available: true}')")
    else
      results+=("$(jq -n \
        --arg tool "$tool" \
        '{name: $tool, available: false}')")
    fi
  done

  # Combine into single JSON array
  printf '%s\n' "${results[@]}" | jq -s '{tools: .}'
}

function main() {
  local input
  input="$(cat)"

  local op
  op="$(<<<"$input" jq -rc '.op // "INVALID"')"

  LOG "INFO" "Processing diagnostics request operation: $op"

  case "$op" in
    listBins)
      list_bins
      ;;
    binVersion)
      local bin
      bin="$(<<<"$input" jq -rc '.data.bin // ""')"
      if [ -z "$bin" ]; then
        jq -n '{error: "Missing required field: data.bin"}'
        return 1
      fi
      bin_version "$bin"
      ;;
    envVars)
      env_vars
      ;;
    runtimeInfo)
      runtime_info
      ;;
    diskSpace)
      disk_space
      ;;
    listTools)
      list_tools
      ;;
    *)
      jq -n \
        --arg op "$op" \
        '{error: "Invalid operation", operation: $op, validOps: ["listBins", "binVersion", "envVars", "runtimeInfo", "diskSpace", "listTools"]}'
      return 1
      ;;
  esac
}

main
