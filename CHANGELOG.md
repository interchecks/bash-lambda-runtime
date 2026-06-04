# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-06-03

🎉 **First public release of Bash Lambda Runtime**

### Added

- Lambda Runtime API integration
- Bundled `curl` and `jq`
- Structured logging (`LOG`) with CloudWatch JSON format
- CloudWatch Embedded Metrics Format support (`M_new`, `M_addMetric`, `M_addDimension`, `M_addProperty`, `M_flush`)
- Bash unit tests (TAP) and Java integration tests via Testcontainers + Lambda RIE
- Example Lambdas: `basic` and `runtime-diags`
- `CODE_OF_CONDUCT.md`, `SECURITY.md`, `CONTRIBUTING.md`

[Unreleased]: https://github.com/interchecks/bash-lambda-runtime/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/interchecks/bash-lambda-runtime/releases/tag/v1.0.0
