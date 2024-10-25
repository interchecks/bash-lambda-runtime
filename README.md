# Bash Lambda Runtime

This is a runtime for AWS Lambda that allows functions to be written in bash.

## Overview

This runtime provides a familiar way to use standard Linux tools on Lambda infrastructure. It's useful for cases when
your service can be replaced with a simple pipeline of `grep`, `sed`, `cut`, `join`, etc. Inspired by: https://adamdrake.com/command-line-tools-can-be-235x-faster-than-your-hadoop-cluster.html

It's also useful for software that won't need to be updated very often, as the syntax and features of bash and
standard Linux tools can be considered stable.

## API

The script specified by the lambda handler is executed on every Lambda call. The calling parameters are passed via
stdin and can be accessed via `event="$(cat)"` in the handler. The handler's standard output is captured and sent
directly to the calling process. Standard error is collected and substituted for standard output when the handler
returns a non-zero exit code.

### Local Execution

The packaged lambda runtime can be executed locally on the AWS AL2023 image by running `make run`. This also includes
a test lambda (source in `src-lambda/handler.sh`) that echoes some runtime information. You can replace it with a path
to your own handler by running `make run HANDLER_DIR=/absolute/path/to/handler/dir`


## Logging and Metrics

Support for structured logs and embedded metrics format.

### M_new - Create a new Metrics object.

https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/CloudWatch_Embedded_Metric_Format_Specification.html#CloudWatch_Embedded_Metric_Format_Specification_structure_metricdefinition

Usage:

```bash
metrics="$(M_new "$serviceName"? "$namespace"? "$serviceType"? "$logGroupName"?)"
```

@returns new Metrics object as JSON.

### M_addMetric Add a metric value to a Metrics object.

This will overwrite any existing value for that metric.

Usage:

```bash
metrics="$(M_addMetric "$metrics" "$metricName" "$metricValue" "$unit"? "$storageResolution"?)"
```

@param metrics - Metrics object.

@param metricName - the name of the metric.

@param metricValue - metric value.

@param unit - metric unit, defaults to NONE

@param storageResolution - storage resolution, defaults to IGNORE. See https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/publishingMetrics.html#high-resolution-metrics

@returns updated Metrics object as JSON.

### M_addDimension - set a dimension on a Metrics object.

Usage:

```bash
metrics="$(M_addDimension "$metrics" "$dimensionName" "$dimensionValue")"
```

@param metrics - Metrics object.

@param dimensionName - dimension name.

@param dimensionValue - dimensionValue.

@returns updated Metrics object as JSON.

### M_addProperty - set a property on a Metrics object.

Properties do not get sent to CloudWatch metrics, but can be searched by CloudWatch Logs Insights. Appropriate for
high-cardinality values. Existing property values are overwritten.

Usage:

```bash
metrics="$(M_addProperty "$metrics" "$propName" "$propValue")"
```

@param metrics - Metrics object.

@param propName - the name of the property.

@param propValue - property value.

@returns updated Metrics object as JSON.

### M_flush - flush a Metrics object to stdout.

Send accumulated metrics to stdout.

Usage:

```bash
M_flush "$metrics"
```

@param - Metrics object.

@returns nothing.

### LOG - Output structured CloudWatch logs.

`LOG` outputs all logs to file descriptor 9, which the runtime captures and sends to CloudWatch at the end of execution.
This is to be able to capture regular standard error from running commands and send that as the output when the handler
returns a non-zero status. To have the logs output directly on stdout (useful when testing locally), you can define a
wrapper:

```bash
function _log() {
    LOG "$@" 9>&2
}
```

Usage:

```bash
LOG "$level" "$message"
```

@param level - Log level (TRACE, DEBUG, INFO, WARN, ERROR)

@param message - Log message string OR JSON object.

```bash
program_with_output | LOG "$level"
```

@param level - Log level (TRACE, DEBUG, INFO, WARN, ERROR)

@param stdin (via pipe) - raw message data

```bash
LOG "$level" "$key1" "$value1" ... "$keyN" "$valueN"
```

@param level - Log level (TRACE, DEBUG, INFO, WARN, ERROR)

@param key1 - First key of JSON message object.

@param value1 - Value corresponding to first key.

@param keyN - Nth key of JSON message object.

@param valueN - Value corresponding to Nth key.
