# Contributing to Bash Lambda Runtime

Thanks for your interest in contributing! This project aims to keep bash Lambda functions simple and focused on practical glue script use cases.

## What We Accept

✅ **Welcome Contributions**:
- Bug fixes and error handling improvements
- Documentation improvements and clarifications
- Additional real-world examples (S3 processing, API webhooks, data pipelines)
- Test coverage improvements
- Performance optimizations
- Troubleshooting guides

❌ **Out of Scope**:
- Major runtime architecture rewrites
- Breaking API changes to LOG or M_* functions
- Language features beyond bash
- Additional runtime dependencies (keep it minimal)
- Features that significantly increase layer size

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

All pull requests must:

1. **Pass existing tests**: Run `mvn clean test` successfully
2. **Add tests for new features**: Integration tests in `src/test/java/`
3. **Include example usage**: Add to existing examples or create new ones
4. **Maintain backward compatibility**: Don't break existing handler contracts

### Writing Tests

- Integration tests use **Testcontainers** with AWS Lambda RIE
- Test both success and failure scenarios
- Verify LOG output and metrics formatting
- See `src/test/java/com/example/lambda/TestHandlerIntegrationTest.java` for patterns

### Testing Locally

```bash
# Direct execution
source build/layer/bootstrap
echo '{}' | bash your-handler.sh

# Docker RIE
docker run --rm -p 9000:8080 \
  -v "$PWD/build/layer":/opt \
  -v "$PWD/examples/basic":/var/task \
  public.ecr.aws/lambda/provided:al2023 \
  handler.sh

# Invoke
curl -XPOST "http://localhost:9000/2015-03-31/functions/function/invocations" \
  -d '{"message": "test"}'
```

## Code Style

### Bash Scripts

Follow the style in `src-sh/bootstrap`:

- Use `set -euo pipefail` at the top of scripts
- Quote all variables: `"$VAR"` not `$VAR`
- Function syntax: `function name() { ... }`
- Use `local` for function variables
- Add comments for non-obvious logic
- Keep functions focused and single-purpose

**Example**:
```bash
function process_event() {
  local event="$1"
  local name

  name="$(echo "$event" | jq -r '.name // "World"')"
  LOG "INFO" "Processing request for $name"

  echo "{\"result\": \"Hello, $name!\"}"
}
```

### Commit Messages

Use **imperative mood** and be concise:

✅ **Good**:
```
Add S3 file processing example
Fix LOG function handling of multiline JSON
Update README troubleshooting section
```

❌ **Bad**:
```
Added stuff
Fixed bug
WIP
```

Format:
- First line: < 72 characters, imperative mood
- Reference issues: `Fix handler timeout (#42)`
- Add details in body if needed

## Pull Request Process

### 1. Fork and Branch

```bash
# Fork the repo on GitHub, then:
git clone https://github.com/YOUR_USERNAME/bash-lambda-runtime.git
cd bash-lambda-runtime
git checkout -b feature/your-feature-name
```

### 2. Make Changes

- Write code following style guidelines
- Add or update tests
- Update documentation (README, examples, etc.)
- Test locally: `mvn clean test`

### 3. Commit and Push

```bash
git add .
git commit -m "Add feature X"
git push origin feature/your-feature-name
```

### 4. Open Pull Request

- Go to GitHub and open a PR from your branch
- Use a clear PR title and description
- Explain **what** changed and **why**
- Reference related issues

### 5. Code Review

- Address reviewer feedback promptly
- Make requested changes in new commits
- Keep discussion professional and constructive

### 6. Merge

- PRs will be **squash merged** to `main` (one commit per feature)
- After merge, your branch will be deleted
- You'll be credited in the commit and release notes

## Examples and Documentation

When adding examples:

1. **Create a new directory** under `examples/`
2. **Include**:
   - `handler.sh` - The handler implementation
   - `README.md` - Usage instructions
   - `template.yaml` - SAM template (if applicable)
   - `Makefile` - For SAM builds
3. **Test end-to-end** with SAM or Docker RIE
4. **Document** in main README.md

## Issue Reporting

### Bug Reports

Include:
- **Runtime version** (e.g., v1.0.0)
- **Lambda runtime** (e.g., provided.al2023)
- **Expected behavior** vs **actual behavior**
- **Minimal reproduction** (handler code + event)
- **Error messages** or logs

### Feature Requests

Explain:
- **Use case**: What problem does this solve?
- **Proposed solution**: How should it work?
- **Alternatives considered**: Other approaches?
- **Backward compatibility**: Breaking changes?

## Questions?

- **Check existing issues** before opening new ones
- **Open a discussion** for questions about architecture
- **Open an issue** for bugs or feature requests
- Keep bug reports focused and minimal

## License

By contributing, you agree that your contributions will be licensed under the [MIT License](LICENSE).

---

Thank you for helping make bash Lambda functions better! 🚀