# Changelog

All notable changes to this project are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

_Nothing yet._

## [1.1.0] - 2026-06-04

### Added
- **Vibrant, color-coded console experience:**
  - Bold ASCII-art startup banner (`Show-Banner`) with a layered color palette.
  - Color-tagged status glyphs for every step — `✔` ok, `➜` working, `○` skipped,
    `▲` warning, `✘` failed — via the new `Write-Doing` helper and refreshed
    `Write-Ok` / `Write-Skip` / `Write-Warn2` / `Write-Err2` / `Write-Step`.
  - A **box-drawing summary table** (`Show-SummaryTable`) that renders every
    tool with a color-coded status cell (`Get-StatusColor`).
  - An at-a-glance **tally line** — installed · present · deferred · failed —
    plus a highlighted `NOTE` callout for next steps.
- UTF-8 output encoding setup with automatic **ASCII fallback** (`$Glyph` table)
  for the legacy `conhost` console so glyphs never appear as mojibake.

### Changed
- Replaced the plain `Format-Table -AutoSize` summary with the new colorful table.
- In-progress messages ("Installing…", "pip install…", "docker pull…") now use
  the unified `Write-Doing` style.

## [1.0.0] - 2026-06-01

### Added
- Initial release of `Setup-SnowflakeTrainingLab.ps1`.
- Idempotent installation of the full 3-day Snowflake Data Engineering toolset:
  - **Apps via winget:** Chrome, Git, VS Code, Python 3.12, JDK 21 (Temurin),
    Docker Desktop, AWS CLI, Postman, Snowflake CLI.
  - **Python libs via pip:** `snowflake-connector-python`,
    `snowflake-snowpark-python`, `dbt-snowflake`.
  - **VS Code extension:** Snowflake (`snowflake.snowflake-vsc`).
  - **Docker images:** Apache Airflow, Confluent Kafka stack, CloudBeaver.
- Automatic self-elevation to Administrator.
- `-SkipDockerImages` and `-SkipPythonLibs` switches.
- Pre-flight checks (winget presence), session PATH refresh, and a verification
  pass that prints installed tool versions.
- Graceful handling when the Docker daemon is not running (prints the exact
  `docker pull` commands to run later).

[Unreleased]: https://example.com/compare/v1.1.0...HEAD
[1.1.0]: https://example.com/releases/tag/v1.1.0
[1.0.0]: https://example.com/releases/tag/v1.0.0
