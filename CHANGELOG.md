# Changelog

This project follows [Keep a Changelog](https://keepachangelog.com) and
[Semantic Versioning](https://semver.org).

## [0.1.1] - 2026-12-05

Housekeeping and simplification. The add-on itself is unchanged.

### Fixed

- A comma or semicolon in a `project.psd1` value, such as `Copyright (c) 2026 Acme, Inc.`, no longer breaks the build.
- A broken link in `RELEASING.md`, and the step numbering in `BUILD-SYSTEM.md`.

### Changed

- `deploy\install.ps1 -Uninstall` replaces `deploy\uninstall.ps1`, including in the portable ZIP.
- `scripts/new-project.ps1` now fills in the values in `project.psd1` instead of rewriting the whole file.
- Shorter `BUILD-SYSTEM.md`, without sections that repeated other docs.

### Removed

- The unused `-AlibreVersion` and `-GitHubEnv` options of `scripts/resolve-sdk.ps1`.

## [0.1.0] - 2026-11-07

### Added

- A minimal C# add-on with one ribbon button that opens a welcome window.
- GitHub Actions builds, installer tests and releases, with project details kept in `project.psd1`.
- `scripts/new-project.ps1`, which turns a copy of this boilerplate into your own project.
