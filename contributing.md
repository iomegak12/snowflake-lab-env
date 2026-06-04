# Contributing

Thanks for your interest in improving the **Snowflake Training Lab Provisioner**!
This is a small, focused project, so the guidelines are light — but please read
them before sending a change.

## Table of contents

- [Code of conduct](#code-of-conduct)
- [Ways to contribute](#ways-to-contribute)
- [Development setup](#development-setup)
- [Making a change](#making-a-change)
- [Coding conventions](#coding-conventions)
- [Testing your change](#testing-your-change)
- [Commit & PR guidelines](#commit--pr-guidelines)

---

## Code of conduct

Be respectful and constructive. Assume good intent, keep feedback technical, and
help newcomers. Harassment of any kind is not tolerated.

## Ways to contribute

- 🐛 **Report a bug** — open an issue with the full error output, your Windows
  and PowerShell version (`$PSVersionTable`), and the exact command you ran.
- 💡 **Suggest a tool/version** — propose additions or version bumps to the
  toolset (apps, pip packages, Docker images).
- 📖 **Improve docs** — fixes to the README, troubleshooting guide, or comments.
- 🔧 **Submit a fix** — see the workflow below.

## Development setup

You only need a Windows machine (or VM) with:

- Windows 10/11
- PowerShell 5.1+ (or `pwsh` 7+)
- `winget` (App Installer)
- Git

Clone the repo and you're ready:

```powershell
git clone <your-fork-url>
cd Snowflake-Lab-Env
```

## Making a change

1. **Fork** the repository and create a feature branch:
   ```powershell
   git checkout -b feature/short-description
   ```
2. Make your change in `Setup-SnowflakeTrainingLab.ps1` (or the docs).
3. Keep the script **idempotent** — every install step must first check whether
   the tool is already present and skip it if so. This is the single most
   important property of this script.
4. Update **[changelog.md](changelog.md)** under the `Unreleased` heading.
5. Update **[readme.md](readme.md)** / **[troubleshooting.md](troubleshooting.md)**
   if your change affects usage or introduces a new failure mode.

## Coding conventions

This is a PowerShell project — please match the existing style:

- **Verb-Noun** function names (`Write-Step`, `Test-WingetInstalled`).
- Use the existing **status helpers** (`Write-Ok`, `Write-Skip`, `Write-Warn2`,
  `Write-Err2`, `Write-Doing`) for all user-facing output — don't hand-roll new
  `Write-Host` color calls so the look stays consistent.
- Record every installed/skipped/failed item with **`Add-Result`** so it shows up
  in the final summary table.
- Keep all tunable versions and image tags in the **Configuration** block near
  the top of the script — never hard-code them inline.
- Prefer `-ErrorAction SilentlyContinue` guards and `$LASTEXITCODE` checks over
  unhandled failures; the script should continue and report, not crash.
- Target **PowerShell 5.1** compatibility (no PS7-only syntax) unless guarded.
- Keep glyph output safe: anything fancy must have an ASCII fallback (see the
  `$Glyph` table).

## Testing your change

Because the script installs real software, test deliberately:

```powershell
# 1. Syntax-check without running anything
$e=$null; [System.Management.Automation.Language.Parser]::ParseFile(
  "$PWD\Setup-SnowflakeTrainingLab.ps1", [ref]$null, [ref]$e) | Out-Null
if ($e) { $e } else { 'PARSE OK' }

# 2. Run with both skip flags first (fastest, app-only path)
.\Setup-SnowflakeTrainingLab.ps1 -SkipDockerImages -SkipPythonLibs

# 3. Re-run with no flags to confirm idempotency (everything should read "Present")
.\Setup-SnowflakeTrainingLab.ps1
```

Verify that:

- The run is **idempotent** (a second run installs nothing new).
- The **summary table** renders aligned and correctly color-codes statuses.
- Failures are **reported**, not fatal — the script always reaches the summary.

Ideally test in a **throwaway VM or fresh lab image**, since the script changes
system state.

## Commit & PR guidelines

- Write clear, imperative commit messages: `Add Terraform to winget package list`.
- One logical change per PR.
- In the PR description, include: what changed, why, and how you tested it
  (paste the relevant summary-table output).
- Make sure the changelog entry is included.

Thank you for contributing! 🙌
