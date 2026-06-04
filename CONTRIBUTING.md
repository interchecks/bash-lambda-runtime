# Contributing to Bash Lambda Runtime

Thanks for your interest in contributing! This project aims to keep bash Lambda functions simple and focused on practical glue script use cases.

## What We Accept

✅ **Welcome Contributions**:
- Bug fixes and error handling improvements
- Additional integrations with the Lambda Runtime API
- Documentation improvements and clarifications
- Additional real-world examples (S3 processing, API webhooks, data pipelines)

❌ **Out of Scope**:
- Breaking API changes to `LOG` or `M_*` functions
- Language features beyond bash

## Branch Strategy

| Branch | Purpose |
|--------|---------|
| `develop` | Integration branch — all PRs target this |
| `main` | Stable releases only — updated by maintainers when a release tag is cut, never directly by contributors |

Please branch off `develop` for all contributions.

## PR Setup

All pull requests:

- **Pass existing tests**: run `mvn clean test` successfully
- **Include example usage**: add to existing examples or create new ones

Ideal pull requests also update the `[Unreleased]` section of CHANGELOG.md


## Development Setup

### Prerequisites

- **Bash** 5.2+ (macOS or Linux)
- **Make** (build system)
- **Docker** (for Runtime Interface Emulator and tests)
- **Java 17+** and **Maven** (for integration tests)
- **Git**

### Quick Start

```bash
# Clone the repository
git clone https://github.com/interchecks/bash-lambda-runtime.git
cd bash-lambda-runtime

# Build the runtime layer
make

# Run full test suite
mvn clean test

# Test a handler locally
source build/layer/bootstrap
echo '{"test": "data"}' | bash examples/basic/handler.sh
```

### Project Structure

```
bash-lambda-runtime/
├── src-sh/
│   └── bootstrap           # Core runtime (~340 lines)
├── src/test/              # Java integration tests (Testcontainers)
├── examples/
│   ├── basic/             # Simple uppercase example
│   └── runtime-diags/     # Comprehensive diagnostics
├── build/                 # Build output (gitignored)
├── Makefile               # Builds layer with curl/jq
└── pom.xml                # Maven test configuration
```

## Testing Requirements


### Writing Tests

#### Java

- Integration tests use **Testcontainers for Java** with AWS Lambda RIE
- See `src/test/java/com/example/lambda/TestHandlerIntegrationTest.java`

#### bash

- Tests use vendored `tap.sh` for unit testing functions
- See `test-sh/test-log.sh`
- The filename of each test is added to `ALL_TESTS` in the Makefile

## Issue Reporting

### Bug Reports

Include:
- **Runtime version** (e.g., v1.0.0)
- **Lambda runtime** (e.g., provided.al2023)
- **Error messages** or logs

## License

By contributing, you agree that your contributions will be licensed under the [MIT License](LICENSE).

---

Thank you for helping make bash Lambda functions better! 🚀