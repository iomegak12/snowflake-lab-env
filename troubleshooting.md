# Troubleshooting

Solutions to the most common issues when running
`Setup-SnowflakeTrainingLab.ps1`. If your problem isn't here, open an issue with
the full output and your `$PSVersionTable`.

---

## Quick triage

| Symptom | Jump to |
| --- | --- |
| "running scripts is disabled on this system" | [Execution policy](#execution-policy-blocks-the-script) |
| A new UAC / admin window opens and the first one does nothing | [Self-elevation](#a-second-window-opens-self-elevation) |
| `winget` not found | [winget missing](#winget-app-installer-not-found) |
| Tool installed but `git` / `python` / `snow` "not recognized" | [PATH not refreshed](#a-tool-installed-but-is-not-recognized) |
| Docker images show **Deferred** | [Docker daemon](#docker-images-show-deferred) |
| `pip` packages fail | [pip failures](#python-pip-packages-fail) |
| Downloads fail behind company network | [Proxy](#installs-fail-behind-a-corporate-proxy) |
| Garbled box characters (`â”‚`) in output | [Encoding](#garbled-characters-in-the-banner-or-table) |

---

## Execution policy blocks the script

> `... cannot be loaded because running scripts is disabled on this system.`

Allow scripts **for the current session only** (safest), then run:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
.\Setup-SnowflakeTrainingLab.ps1
```

## A second window opens (self-elevation)

If you didn't start PowerShell as Administrator, the script relaunches itself
elevated in a **new** window and the original returns immediately. Approve the
UAC prompt and watch the **new** window — that's where the work happens.

To avoid the extra window, start an **elevated** PowerShell first
(right-click → *Run as administrator*), then run the script.

## winget (App Installer) not found

> `winget (App Installer) not found...`

`winget` ships with *App Installer*. Install it from the
**Microsoft Store** (search "App Installer"), or via:

```powershell
# Check if it's there
Get-Command winget

# If your image lacks the Store, install App Installer from the MSIX bundle:
# https://learn.microsoft.com/windows/package-manager/winget/
```

Close and reopen PowerShell after installing, then re-run the script.

## A tool installed but is "not recognized"

> `git : The term 'git' is not recognized...` (or `python`, `snow`, `code`, `dbt`)

Newly installed tools are added to the **machine/user PATH**, but an already-open
shell keeps its **old** PATH. The script refreshes PATH mid-run, but some
installers register late.

**Fix:** open a **brand-new** terminal and try again. Everything reported as
`Installed` will be on PATH there. You can also re-run the whole script — it's
idempotent and the verification pass will confirm versions.

## Docker images show "Deferred"

> `Docker daemon not reachable. Start Docker Desktop...`

The image pulls require **Docker Desktop to be running** in
**Linux-container / WSL2** mode.

1. Launch **Docker Desktop** and wait until the whale icon says *Engine running*.
2. Confirm the daemon responds:
   ```powershell
   docker info
   ```
3. Re-run the script, or paste the exact `docker pull` commands the script
   printed under the Deferred message.

> If Docker was **just installed**, Windows may require a **sign-out or restart**
> (to add you to the `docker-users` group and finish WSL2 setup) before the
> daemon will start.

## Python / pip packages fail

> `dbt-snowflake (pip exit 1)` or similar

Common causes and fixes:

- **Python not on PATH this session** → open a new terminal, or run the script
  again. You can install the libs manually:
  ```powershell
  py -3.12 -m pip install --upgrade pip
  py -3.12 -m pip install snowflake-connector-python snowflake-snowpark-python dbt-snowflake
  ```
- **Build tool errors** (a dependency needs a C compiler) → install the
  **Microsoft C++ Build Tools**, or prefer wheels:
  ```powershell
  py -3.12 -m pip install --only-binary=:all: dbt-snowflake
  ```
- **Wrong Python picked up** → force 3.12 explicitly with `py -3.12`.
- Skip the libs entirely for now with `-SkipPythonLibs` and handle them later.

## Installs fail behind a corporate proxy

Downloads (winget, pip, docker) all need outbound HTTPS. On a corporate network,
set the proxy **before** running:

```powershell
$env:HTTP_PROXY  = 'http://proxy.company.com:8080'
$env:HTTPS_PROXY = 'http://proxy.company.com:8080'
.\Setup-SnowflakeTrainingLab.ps1
```

For pip specifically you can also pass `--proxy`, and for Docker configure the
proxy in **Docker Desktop → Settings → Resources → Proxies**.

## A single winget package fails (exit code)

> `<Tool> failed (winget exit N)`

The script logs the failure, marks it **FAILED** in the summary, and **keeps
going**. To retry just that package:

```powershell
winget install --exact --id <Package.Id> --silent `
  --accept-package-agreements --accept-source-agreements
```

Find the exact `Id` in the **Configuration** block of the script. Common winget
exit codes: `-1978335189` (already installed/no upgrade), `0x8A150011`
(another install in progress — wait and retry).

## Garbled characters in the banner or table

If the banner or summary table shows characters like `â”‚` or `Ã¢`, your console
isn't using UTF-8. The script sets UTF-8 automatically, but if it can't:

- Use **Windows Terminal** or the **VS Code integrated terminal** (recommended).
- Or set the code page before running:
  ```powershell
  chcp 65001
  ```

The script also falls back to plain ASCII markers (`[OK]`, `[X]`, …) when it
detects a non-UTF-8 console, so functionality is never affected — only the
visuals.

## The VS Code Snowflake extension was "Deferred"

> `code CLI not on PATH yet...`

VS Code's `code` command wasn't on PATH during the run. Open a **new** terminal
after VS Code is installed and run:

```powershell
code --install-extension snowflake.snowflake-vsc
```

## Still stuck?

Re-run the script (it's safe and idempotent) and copy:

- The full **summary table** and any red `✘ FAILED` lines.
- Output of `$PSVersionTable` and `winget --version`.
- Your Windows edition/build (`winver`).

Then open an issue — see **[contributing.md](contributing.md)**.
