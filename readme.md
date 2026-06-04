# ❄️ Snowflake Data Engineering — Training Lab Provisioner

An **idempotent** PowerShell setup script that provisions a Windows 11 cloud-lab
desktop with the complete toolset for a **3-day Snowflake Data Engineering**
training (Fidelity Investments lab environment).

For every tool it first checks whether the tool is already present and installs
it **only if missing** — so you can re-run it as often as you like without harm.

---

## ✨ What it installs

| Category | Items |
| --- | --- |
| **Applications** (via `winget`) | Google Chrome · Git · Visual Studio Code · Python 3.12 · Java JDK 21 (Temurin) · Docker Desktop · AWS CLI · Postman · Snowflake CLI (`snow`) |
| **Python libraries** (via `pip`) | `snowflake-connector-python` · `snowflake-snowpark-python` · `dbt-snowflake` |
| **VS Code extension** | Snowflake (`snowflake.snowflake-vsc`) |
| **Docker images** | Apache Airflow · Confluent Kafka stack (ZooKeeper, Kafka, Schema Registry, Kafka Connect) · CloudBeaver (DBeaver) |

---

## 🚀 Quick start

1. Open **Windows PowerShell as Administrator** (the script will try to
   self-elevate if you forget).
2. Allow the script to run for this session and execute it:

   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
   .\Setup-SnowflakeTrainingLab.ps1
   ```

That's it. Grab a coffee — first runs download a few GB of installers and images.

---

## ⚙️ Options

| Flag | Effect |
| --- | --- |
| `-SkipDockerImages` | Skip pulling the Airflow / Kafka / DBeaver Docker images. |
| `-SkipPythonLibs` | Skip the `pip install` of the Snowflake/dbt Python libraries. |

```powershell
# Apps + Python libs only, no Docker pulls
.\Setup-SnowflakeTrainingLab.ps1 -SkipDockerImages

# Apps + Docker only, no Python libs
.\Setup-SnowflakeTrainingLab.ps1 -SkipPythonLibs
```

---

## 🎨 What you'll see

The script gives you a **vibrant, color-coded run experience**:

- A bold ASCII banner on launch.
- Live, color-tagged status lines for every step
  (`✔` ok · `➜` working · `○` skipped · `▲` warning · `✘` failed).
- A **colorful box-drawing summary table** at the end listing every tool, its
  status, and any detail.
- An at-a-glance **tally line** — *installed · present · deferred · failed* —
  followed by clear next-step notes.

```
  ┌─────────────────┬───────────┬───────────────────────────┐
  │ TOOL / ARTIFACT │ STATUS    │ DETAIL                    │
  ├─────────────────┼───────────┼───────────────────────────┤
  │ Google Chrome   │ Present   │                           │
  │ Docker Desktop  │ Installed │                           │
  │ dbt-snowflake   │ FAILED    │ pip exit 1                │
  │ Docker images   │ Deferred  │ Docker daemon not running │
  └─────────────────┴───────────┴───────────────────────────┘
```

> 💡 Colors and box-drawing glyphs render best in **Windows Terminal** or
> **VS Code's integrated terminal**. In the legacy `conhost` console the script
> automatically falls back to ASCII markers.

---

## 📋 Requirements

- **Windows 11** (also works on Windows 10 with App Installer).
- **PowerShell 5.1+** (built in) — `pwsh` 7+ works too.
- **Administrator** rights (the script self-elevates).
- **Internet access.** Behind a corporate proxy? Set `HTTP_PROXY` /
  `HTTPS_PROXY` before running.
- **`winget`** (Windows Package Manager / *App Installer*). If missing, install
  *App Installer* from the Microsoft Store and re-run.
- **Docker Desktop** must be **running** in Linux-container / WSL2 mode for the
  image pulls. If the daemon is down, the script skips the pulls and prints the
  exact `docker pull` commands to run later.

---

## 🔁 Idempotency

Re-running is safe and fast. Already-installed tools are reported as
**`Present`** and skipped; only missing pieces are installed. This makes the
script ideal for refreshing a lab desktop or fixing a partial first run.

---

## 🛠️ Configuration

Tool versions and image tags live in a clearly marked **Configuration** block
near the top of the script. Edit the variables there to pin different versions
(e.g. keep the Airflow image tag aligned with your `docker-compose.yaml`).

---

## 🆘 Troubleshooting

Hit a snag? See **[troubleshooting.md](troubleshooting.md)** for fixes to the
most common issues (PATH not refreshed, Docker daemon not reachable, proxy
failures, winget errors, and more).

---

## 🤝 Contributing

Contributions are welcome! Please read **[contributing.md](contributing.md)**
before opening a pull request.

## 📜 Changelog

See **[changelog.md](changelog.md)** for the version history.

## 📄 License

Released under the **MIT License** — see **[LICENSE](LICENSE)**.
