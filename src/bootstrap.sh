#!/bin/bash

# Set error handling
set -euo pipefail

# Initialize runtime API endpoint
RUNTIME_API="http://${AWS_LAMBDA_RUNTIME_API}/2018-06-01/runtime"

# Helper function to escape JSON strings
function json_escape() {
    printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g; s/\n/\\n/g; s/\r/\\r/g; s/\t/\\t/g'
}

# Helper function to create EMF metadata block
function create_emf_metadata() {
    printf '{
    "_aws": {
        "Timestamp": %d,
        "CloudWatchMetrics": [{
            "Namespace": "%s",
            "Dimensions": [["FunctionName"]],
            "Metrics": []
        }]
    },
    "FunctionName": "%s"
}' "$(date +%s000)" "${AWS_LAMBDA_FUNCTION_NAME}" "${AWS_LAMBDA_FUNCTION_NAME}"
}

# EMF metrics state (using arrays since we can't use jq for JSON manipulation)
declare -a METRIC_NAMES
declare -a METRIC_VALUES
declare -a METRIC_UNITS

# Helper function to add a metric
# Usage: add_metric "ProcessingTime" 123 "Milliseconds"
function add_metric() {
    local name="$1"
    local value="$2"
    local unit="${3:-None}"
    
    METRIC_NAMES+=("$name")
    METRIC_VALUES+=("$value")
    METRIC_UNITS+=("$unit")
}

# Helper function to emit the current metrics buffer
function emit_metrics() {
    local metrics_json="$(create_emf_metadata)"
    
    # Remove the closing brace so we can append metrics
    metrics_json="${metrics_json%\}}"
    
    # Add each metric to both the metrics array and as a top-level value
    local metrics_array=""
    local i
    for i in "${!METRIC_NAMES[@]}"; do
        # Add to CloudWatchMetrics array
        metrics_array="${metrics_array:+$metrics_array,}{\"Name\":\"${METRIC_NAMES[i]}\",\"Unit\":\"${METRIC_UNITS[i]}\"}"
        
        # Add as top-level value
        metrics_json="${metrics_json},\"${METRIC_NAMES[i]}\":${METRIC_VALUES[i]}"
    done
    
    # Insert metrics array and close the JSON
    metrics_json="$(printf '%s,"_aws":{"CloudWatchMetrics":[{"Metrics":[%s]}]}}' "${metrics_json}" "${metrics_array}")"
    
    echo "${metrics_json}" >&2
    
    # Reset metrics arrays
    METRIC_NAMES=()
    METRIC_VALUES=()
    METRIC_UNITS=()
}

# Helper function to log with EMF support
# Usage: log "INFO" "Processing new event" ["additional_fields"]
function log() {
    local level="$1"
    local message="$2"
    local additional_fields="${3:-{}}"
    
    printf '{
    "level": "%s",
    "timestamp": "%s",
    "message": "%s"
    %s
}\n' "$(json_escape "$level")" "$(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ")" "$(json_escape "$message")" "${additional_fields:+,${additional_fields#\{}}"  >&2
}

function get_next_event() {
    log "INFO" "Fetching next event"
    curl --silent --show-error --fail \
        "${RUNTIME_API}/invocation/next"
}

function send_response() {
    local request_id="$1"
    local response="$2"
    log "INFO" "Sending response" "{\"requestId\":\"${request_id}\"}"
    curl --silent --show-error --fail \
        --request POST \
        --header "Content-Type: application/json" \
        --data "${response}" \
        "${RUNTIME_API}/invocation/${request_id}/response"
}

function send_error() {
    local request_id="$1"
    local error_message="$2"
    local error_type="$3"
    local stack_trace="${4:-}"
    
    log "ERROR" "${error_message}" "{\"requestId\":\"${request_id}\",\"errorType\":\"${error_type}\"}"
    
    # Create error JSON
    local stack_array
    if [[ -n "${stack_trace}" ]]; then
        # Convert newlines to array entries
        stack_array=$(printf '"%s"' "$(json_escape "$(echo "${stack_trace}" | tr '\n' '\t')")" | tr '\t' ',')
    else
        stack_array=""
    fi
    
    local error_json
    error_json=$(printf '{
        "errorMessage": "%s",
        "errorType": "%s",
        "stackTrace": [%s]
    }' "$(json_escape "${error_message}")" "$(json_escape "${error_type}")" "${stack_array%,}")
    
    curl --silent --show-error --fail \
        --request POST \
        --header "Content-Type: application/json" \
        --data "${error_json}" \
        "${RUNTIME_API}/invocation/${request_id}/error"
}

function validate_json() {
    local input="$1"
    # Simple JSON validation - checks for balanced braces and quotes
    local open=0
    local in_quote=0
    local in_escape=0
    local len=${#input}
    local i
    
    for ((i=0; i<len; i++)); do
        local char="${input:i:1}"
        if ((in_escape)); then
            in_escape=0
            continue
        fi
        if [[ $char == "\\" ]]; then
            in_escape=1
            continue
        fi
        if [[ $char == '"' ]] && ((in_quote)); then
            in_quote=0
            continue
        fi
        if [[ $char == '"' ]] && ((in_quote == 0)); then
            in_quote=1
            continue
        fi
        if ((in_quote)); then
            continue
        fi
        if [[ $char == "{" ]]; then
            ((open++))
        elif [[ $char == "}" ]]; then
            ((open--))
            if ((open < 0)); then
                return 1
            fi
        fi
    done
    
    ((open == 0 && in_quote == 0))
}

function process_event() {
    local event="$1"
    local request_id="$2"
    
    log "INFO" "Processing event" "{\"requestId\":\"${request_id}\"}"
    
    # Extract handler script path from _HANDLER environment variable
    local handler_script="${LAMBDA_TASK_ROOT}/${_HANDLER}"
    
    if [[ ! -f "${handler_script}" ]]; then
        send_error "${request_id}" "Handler script ${handler_script} not found" "HandlerNotFound"
        return 1
    fi
    
    if [[ ! -x "${handler_script}" ]]; then
        chmod +x "${handler_script}"
    fi
    
    # Temporary files for capturing output and errors
    local stdout_file stderr_file
    stdout_file=$(mktemp)
    stderr_file=$(mktemp)
    
    # Record start time for metrics
    local start_time
    start_time=$(date +%s%N)
    
    # Execute the handler script with event as input
    # We need to capture both stdout and stderr separately
    if ! bash -n "${handler_script}" 2>"${stderr_file}"; then
        # Script has syntax errors
        local syntax_errors
        syntax_errors=$(cat "${stderr_file}")
        add_metric "SyntaxErrors" 1 "Count"
        emit_metrics
        send_error "${request_id}" "Handler script has syntax errors" "SyntaxError" "${syntax_errors}"
        rm -f "${stdout_file}" "${stderr_file}"
        return 1
    fi
    
    if ! response=$(echo "${event}" | bash "${handler_script}" 1>"${stdout_file}" 2>"${stderr_file}"); then
        local exit_code=$?
        local stderr_content
        stderr_content=$(cat "${stderr_file}")
        
        # Calculate execution time even for failures
        local end_time
        end_time=$(date +%s%N)
        local duration_ms
        duration_ms=$(( (end_time - start_time) / 1000000 ))
        add_metric "ExecutionTime" "${duration_ms}" "Milliseconds"
        
        case ${exit_code} in
            1)
                # General runtime error
                add_metric "RuntimeErrors" 1 "Count"
                emit_metrics
                send_error "${request_id}" "Runtime error in handler script" "RuntimeError" "${stderr_content}"
                ;;
            2)
                # Syntax error (though we should have caught this earlier)
                add_metric "SyntaxErrors" 1 "Count"
                emit_metrics
                send_error "${request_id}" "Syntax error in handler script" "SyntaxError" "${stderr_content}"
                ;;
            3)
                # Handler-intended error (e.g., DB connection failure)
                # Attempt to parse stdout as error response, fall back to generic error if invalid
                if stdout_content=$(cat "${stdout_file}") && validate_json "${stdout_content}"; then
                    add_metric "HandlerErrors" 1 "Count"
                    emit_metrics
                    send_response "${request_id}" "${stdout_content}"
                else
                    add_metric "InvalidErrors" 1 "Count"
                    emit_metrics
                    send_error "${request_id}" "Handler error" "HandlerError" "${stderr_content}"
                fi
                ;;
            *)
                # Unknown error
                add_metric "UnknownErrors" 1 "Count"
                emit_metrics
                send_error "${request_id}" "Unknown error (exit code ${exit_code})" "UnknownError" "${stderr_content}"
                ;;
        esac
        
        rm -f "${stdout_file}" "${stderr_file}"
        return 1
    fi
    
    # Success path
    local end_time
    end_time=$(date +%s%N)
    local duration_ms
    duration_ms=$(( (end_time - start_time) / 1000000 ))
    
    # Forward any stderr content to CloudWatch
    if [[ -s "${stderr_file}" ]]; then
        cat "${stderr_file}" >&2
    fi
    
    # Add execution metrics
    add_metric "ExecutionTime" "${duration_ms}" "Milliseconds"
    add_metric "SuccessfulInvocations" 1 "Count"
    
    # Emit metrics before sending response
    emit_metrics
    
    # Send the response
    response=$(cat "${stdout_file}")
    if validate_json "${response}"; then
        send_response "${request_id}" "${response}"
    else
        send_error "${request_id}" "Handler returned invalid JSON" "InvalidResponse" "${response}"
    fi
    
    rm -f "${stdout_file}" "${stderr_file}"
}

# Export helper functions so they're available to handler scripts
export -f log add_metric emit_metrics json_escape

log "INFO" "Lambda runtime starting"

# Main event loop
while true; do
    # Get next event and request ID from headers
    response=$(curl --silent --show-error --fail \
        --header "Accept: application/json" \
        --header "Content-Type: application/json" \
        --include \
        "${RUNTIME_API}/invocation/next")
    
    # Parse response headers and body
    request_id=$(echo "$response" | grep -Fi Lambda-Runtime-Aws-Request-Id | tr -d '[:space:]' | cut -d: -f2)
    event=$(echo "$response" | tail -n 1)
    
    # Process the event
    process_event "${event}" "${request_id}" || true
done
