# Claude Session Context: Bash Lambda Runtime

## Project Overview

**Bash Lambda Runtime** is a custom AWS Lambda runtime that allows Lambda functions to be written in bash scripts. It's a ~340-line runtime layer (`src-sh/bootstrap`) that handles the Lambda Runtime API, provides structured logging, CloudWatch Embedded Metrics Format (EMF), and makes simple glue scripts viable without Python/Node.js overhead.

**Author:** Kirill Ternovsky
**Company:** Interchecks
**License:** MIT
**Target Release:** v1.0.0

## Target Audience

Lambda-savvy developers who need simple glue scripts (e.g., `curl | grep | jq | aws s3 cp`). NOT for production systems in bash - this is for quick data pipelines and simple integrations where bash + coreutils is sufficient.

## Project Structure

```
bash-lambda-runtime/
├── src-sh/
│   └── bootstrap           # The 340-line runtime (core deliverable)
├── src/test/              # Java integration tests (Testcontainers)
├── examples/
│   ├── basic/             # Minimal ~20 line example (uppercase service)
│   └── runtime-diags/     # Comprehensive diagnostic tool
├── build/
│   └── layer/             # Built runtime (bootstrap + curl + jq)
├── Makefile               # Builds the layer
├── README.md              # Main documentation
├── LICENSE                # MIT License
├── AUTHORS                # Credits Kirill as author
└── pom.xml                # Java 17 test suite
```

## Current State

### ✅ Complete

1. **Core Runtime (`src-sh/bootstrap`)**
   - Lambda Runtime API integration
   - Structured logging (`LOG` function)
   - CloudWatch EMF support (`M_new`, `M_addMetric`, etc.)
   - Handler execution (stdin → stdout contract)
   - Error handling (stderr capture, exit codes)
   - Version identifier: `BASH_LAMBDA_RUNTIME_VERSION="1.0.0"`
   - X-Ray tracing **removed** (OpenTelemetry is the future)

2. **Licensing & Attribution**
   - MIT License in place
   - AUTHORS file credits Kirill Ternovsky
   - Copyright to Interchecks
   - SPDX headers in bootstrap

3. **Examples**
   - `examples/basic` - Minimal uppercase service (~20 lines, no functions)
   - `examples/runtime-diags` - Full diagnostic handler (listBins, envVars, runtimeInfo, etc.)
   - Both include Makefiles for SAM compatibility

4. **Build System**
   - Makefile downloads curl/jq, builds layer
   - Maven `pom.xml` runs `make` before tests automatically
   - Java 17 compatibility

5. **Testing**
   - Java integration tests with Testcontainers
   - All tests passing
   - Tests verify LOG, metrics, error handling

### 🚧 Needs Work Before Release

#### P0 (Blocking)

1. **Clean Git Working Tree**
   - Update `.gitignore` to exclude build artifacts

2. **First Release**
   - Create v1.0.0 tag
   - Upload `build/bash-lambda-runtime-1.0.0.zip` to GitHub Releases
   - Write release notes

#### P1 (Important for Adoption)

3. **CONTRIBUTING.md**
   - How to contribute
   - Development setup
   - Testing guidelines
   - PR process

4. **Troubleshooting Section in README**
   - "Handler not found" errors
   - Permission denied issues
   - jq/curl not available locally
   - Bootstrap not executable
   - Function exports not working

5. **Real-world Example**
   - S3 file processing example
   - Database query example
   - API webhook handler

6. **System Requirements Documentation**
   - Bash version (tested on 5.2+)
   - AL2023 compatibility
   - macOS/Linux differences for local testing

#### P2 (Polish)

7. **GitHub Metadata**
   - SECURITY.md (security vulnerability reporting)
   - CODE_OF_CONDUCT.md
   - CHANGELOG.md
   - GitHub badges (license, release version)

8. **CI/CD**
   - GitHub Actions workflow for releases
   - Automated testing on push
   - Release artifact creation

9. **Documentation Improvements**
   - Architecture diagram
   - Performance benchmarks
   - Comparison to other runtimes
   - FAQ section

## Key Design Decisions

### Why Bash?

**Use Case:** Simple glue scripts where `bash + coreutils + jq + curl` is sufficient. NOT general-purpose development.

**Benefits:**
- Zero cold start overhead vs interpreted languages
- Familiar Unix pipeline patterns
- Perfect for data pipelines (S3 → grep → jq → S3)
- No package management complexity

**Limitations:**
- No npm/pip packages
- Limited to coreutils + bundled binaries
- Not for complex business logic

### Runtime Architecture

1. **Handler Contract:** stdin → stdout, exit codes
2. **Export Functions:** `LOG`, `M_*` functions exported via `export -f` AFTER definition
3. **Subprocess Execution:** Handlers run in subprocess (`bash "$HANDLER"`), preserving parent state
4. **Sourcing Support:** Bootstrap can be sourced for local testing

### Important Implementation Details

**Function Exports:**
- `export -f` MUST come after function definitions (lines 327-329 in bootstrap)
- If handlers can't access LOG/M_*, check export placement
- Functions export to subprocesses via bash's function export mechanism

**SAM Compatibility:**
- Layer must NOT have `BuildMethod: makefile` (already built)
- Function source directory MUST have a Makefile with `build-FunctionName` target
- Makefile must copy files to `$(ARTIFACTS_DIR)`

**Logging:**
- `LOGGING_FD` points to stderr
- Structured logs go to `$LOGGING_FD`
- Runtime can disable its own logging with `DISABLE_RUNTIME_LOGGING=true`

**No X-Ray:**
- Removed in favor of future OpenTelemetry support
- Keep this decision in mind if users ask about tracing

## Testing Strategy

**Unit Tests:** None (bash runtime is integration-focused)

**Integration Tests:** Java + Testcontainers
- `TestingHandlerIntegrationTest.java` - Core runtime tests
- Tests LOG function, metrics, error handling, multiple invocations

**Local Testing:**
1. Direct: `source build/layer/bootstrap && echo '{}' | bash handler.sh`
2. Docker RIE: `docker run ... handler.sh '{}'`
3. SAM Local: `sam build && sam local invoke`

## Common Pitfalls

### Bootstrap not executable
```bash
# In Makefile, always:
chmod +x $(LAYER_DIR)/bootstrap
```

### find not available on AL2023
Use bash globs instead:
```bash
# ❌ find /bin -type f -executable
# ✅ for file in /bin/*; do [ -f "$file" ] && [ -x "$file" ] && ...; done
```

### Function exports before definition
```bash
# ❌ export -f LOG  (at top of file)
# ❌ function LOG() { ... }

# ✅ function LOG() { ... }
# ✅ export -f LOG  (after all functions)
```

### SAM layer BuildMethod
```yaml
# ❌ Metadata:
#     BuildMethod: makefile

# ✅ (no Metadata - layer is pre-built)
```

### Maven not running make
Fixed - `pom.xml` has `exec-maven-plugin` that runs `make` in `process-test-resources` phase

## File References

**Core Files:**
- `src-sh/bootstrap` - The runtime (lines 1-342)
- `Makefile` - Build system
- `README.md` - Main docs

**Key Line Numbers in bootstrap:**
- Lines 15-31: Exports section
- Lines 35-82: LOG function
- Lines 86-207: Metrics functions (M_new, M_addMetric, etc.)
- Lines 211-342: Runtime implementation (_runtime loop)
- Line 341: Sourcing detection and runtime start

**Examples:**
- `examples/basic/handler.sh` - 24 lines, minimal
- `examples/runtime-diags/src/handler.sh` - 212 lines, comprehensive

## Release Checklist

Before tagging v1.0.0:

- [ ] Update `.gitignore` (build/, target/, .DS_Store, *.orig)
- [ ] Create CONTRIBUTING.md
- [ ] Add troubleshooting section to README
- [ ] Run full test suite: `mvn clean test`
- [ ] Build release artifact: `make`
- [ ] Verify layer structure:
  ```bash
  unzip -l build/bash-lambda-runtime-1.0.0.zip
  # Should contain: bootstrap, bin/curl, bin/jq
  ```
- [ ] Test in actual Lambda (upload layer, create function)
- [ ] Tag: `git tag v1.0.0`
- [ ] Push: `git push origin v1.0.0`
- [ ] Create GitHub Release with zip artifact
- [ ] Write release notes

## Useful Commands

```bash
# Build everything
make

# Run tests (auto-builds first)
mvn test

# Clean
make veryclean && mvn clean

# Test specific handler locally
source build/layer/bootstrap
echo '{"test": "data"}' | bash examples/basic/handler.sh

# Test with Docker RIE
docker run --rm \
  -v "$PWD/build/layer":/opt \
  -v "$PWD/examples/basic":/var/task \
  public.ecr.aws/lambda/provided:al2023 \
  handler.sh '{}'

# Check bootstrap is executable
ls -l build/layer/bootstrap  # Should show -rwxr-xr-x
```

## Communication Style with User

- User (Kirill) is Lambda-savvy, understands AWS deeply
- Prefers concise explanations over verbose tutorials
- Values technical accuracy and directness
- This is for OSS release at Interchecks (corporate context)
- Focus on "good enough for release" not "perfect"

## Session Goals

This project is being prepared for open source release. Priority is:
1. Fix blocking issues (P0)
2. Make it usable for others (P1)
3. Polish as time allows (P2)

Don't over-engineer. Keep it simple and focused on the use case: simple bash glue scripts.
