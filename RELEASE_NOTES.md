# Release Notes

## v1.0.0

🎉 **First stable release of Bash Lambda Runtime**

### 🚀 Features

#### Core Runtime
- **Custom Lambda Runtime** for `provided.al2023` (Amazon Linux 2023)
- **Handler Contract**: stdin → stdout with exit code handling
- **~340 line implementation** - small, focused, readable
- **Bundled binaries**: curl and jq included in layer

#### Structured Logging
- `LOG` function with JSON output to CloudWatch
- Log levels: TRACE, DEBUG, INFO, WARN, ERROR
- Automatic request ID correlation
- ISO 8601 timestamps

#### CloudWatch Embedded Metrics Format (EMF)
- `M_new` - Create metrics objects
- `M_addMetric` - Add metric values with units
- `M_addDimension` - Add dimensions for grouping
- `M_addProperty` - Add searchable properties
- `M_flush` - Publish to CloudWatch

#### Developer Experience
- Multiple testing methods: SAM Local, Docker RIE, direct execution
- Comprehensive Java integration tests (Testcontainers)
- Two example handlers included (basic + diagnostics)
- MIT License

### 📦 What's Included

- `bootstrap` - The Lambda runtime (~12KB)
- `bin/curl` - HTTP client (~5.4MB)
- `bin/jq` - JSON processor (~2.3MB)

**Total layer size**: ~7.7MB

### 📚 Documentation

See [README.md](./README.md) for:
- Complete API reference
- Local development setup
- SAM and Docker testing
- Troubleshooting guide

## 🔮 Future Considerations

- OpenTelemetry support
