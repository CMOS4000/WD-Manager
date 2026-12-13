# WD-Manager

[简体中文](README.md) | English

A clean, transparent **single-file batch script (`.cmd`)** for Windows 11 / Windows 10 that thoroughly disables or restores Microsoft Defender antivirus services, filter drivers, background scans, and notifications—**while keeping Core Isolation (VBS / HVCI / Kernel-mode Hardware-enforced Stack Protection) and the Windows Security UI intact**.

> [!NOTE]
> Zero third-party binaries, zero external `.ps1` payloads, zero kernel drivers or persistent injectors. Everything applied by `[1]` is cleanly reversible via `[2]`.

---

## Key Features

- **Targeted Antivirus Shutdown Without Breaking Hardware Security**:
  - Disables `WinDefend`, `WdFilter`, `WdBoot`, `WdNisSvc`, `WdNisDrv`, `MDCoreSvc`, and `MpDefenderCoreService` (`Start = 4`).
  - Sets `IFEO` `Debugger` entries (`%SystemRoot%\System32\taskkill.exe` expanded to its literal path) for `MsMpEng.exe`, `MpDefenderCoreService.exe`, `NisSrv.exe`, `ConfigSecurityPolicy.exe`, and `MpCmdRun.exe`.
  - Applies policies hidden when the Defender UI is locked: Real-Time Monitoring, Behavior Monitoring, IOAV, Script Scanning, Dev Drive async scan (`DisableAsyncScanOnOpen`), scheduled/heuristic scans, Cloud Protection, Automatic Sample Submission, and Controlled Folder Access.
  - Disables Defender scheduled tasks, ETW logging channels (`Operational` / `WHC`) & Autologgers, warning popups, and hides the Security Center system tray icon (`HideSystray = 1`).
- **Leaves Core Isolation & Manually Toggleable Features Untouched**:
  - **Preserves** VBS, Memory Integrity (HVCI), Kernel-mode Hardware-enforced Stack Protection, LSA Protection, Windows Firewall (`mpssvc`), and the Windows Security framework (`wscsvc` / `SecurityHealthService`).
  - **Does not touch** features you can toggle manually and keep off in Windows Security (such as SmartScreen or Smart App Control).
- **Double-Click Friendly & Safe Mode Ready**:
  - Auto-elevates via UAC using `HKU\S-1-5-19` (works reliably in Safe Mode Minimal without relying on `LanmanServer`).
  - Guides you smoothly from Normal Mode -> Minimal Safe Mode -> auto-clearing `safeboot` -> Normal Mode, or syncs policies directly in Normal Mode if core services are already `Start = 4` and `STOPPED`.
  - Probes and displays exact status for services, drivers, IFEO entries, policies, scheduled tasks, and BCD `safeboot` after each action; always requires typing `Y` + `Enter` before rebooting.
- **Bilingual UI (`CN` / `EN`)**:
  - Starts in Simplified Chinese (`CP936`) while saving and restoring the caller terminal's active codepage on exit. Press `[L]` anytime to switch between **中文** and **English**.

---

## Quick Start

### Download

1. Download the standalone `WD-Manager.cmd` from the [Releases](../../releases) page (recommended);
2. Or clone via Git (`.gitattributes` enforces `CRLF` line endings on `.cmd` files):
   ```bash
   git clone https://github.com/CMOS4000/WD-Manager.git
   ```

> [!WARNING]
> If copying manually from the browser, save as **GBK (CP936)** with **CRLF (`\r\n`)** line endings. Downloading `WD-Manager.cmd` directly from Releases or cloning via Git avoids encoding/line-ending issues.

---

## Usage

### Disable Windows Defender

1. In **Normal Mode**, double-click `WD-Manager.cmd` and accept the UAC elevation prompt.
2. Enter **`1`** and press `Enter`.
3. When core Defender services/drivers are active, the script prompts to reboot into **Minimal Safe Mode** (and disables Defender scheduled tasks in advance):
   - Type **`Y`** and press `Enter` to arm `safeboot minimal` and reboot.
4. Once on the **Safe Mode desktop**, run `WD-Manager.cmd` again and enter **`1`**:
   - The script writes all disable policies, sets core services/drivers to `Start = 4`, applies IFEO rules, disables ETW logs, hides tray/notifications, and clears the `safeboot` flag.
   - Review the probe summary, then enter **`Y`** + `Enter` to reboot back to Normal Mode.

> [!IMPORTANT]
> Before entering **Minimal Safe Mode**:
> 1. Windows may require your **account password** instead of a PIN to sign in;
> 2. If **BitLocker** is enabled on your OS drive, ensure you have your recovery key backed up.

### Restore Windows Defender

1. Run `WD-Manager.cmd` and enter **`2`**.
2. The script removes `Policies\Windows Defender`, restores service/driver `Start` types, deletes IFEO `Debugger` entries, re-enables ETW logs, tray icon, notifications, and scheduled tasks (when `Schedule` is running).
3. Review the probe summary and enter **`Y`** + `Enter` to reboot.

> [!TIP]
> If you run `[2]` while still in Safe Mode, the Task Scheduler service (`Schedule`) is inactive so scheduled tasks are skipped cleanly. Run `[2]` once more in Normal Mode to re-enable the Defender scheduled tasks.

---

## Menu Options

| Option | Action |
| --- | --- |
| `[1]` | Disable Windows Defender (guides to Safe Mode if core services are active; syncs directly if already disabled) |
| `[2]` | Restore Windows Defender services, drivers, tasks, ETW logs, tray icon, and notifications |
| `[A]` | Arm Minimal Safe Mode (`safeboot minimal`) and reboot |
| `[R]` | Remove `safeboot` flag from BCD and reboot to Normal Mode |
| `[L]` | Toggle UI language instantly (`English` / `中文`) |
| `[0]` | Exit and restore original console codepage |

---

## FAQ

<details>
<summary>1. Why do Windows Settings ("Actions needed") or Protection History ("Threat service has stopped") still show status alerts?</summary>

This is expected behavior from Windows Security Center (`wscsvc`). To preserve Core Isolation / Device Security and Firewall UI, `wscsvc` and `SecurityHealthService` stay running. When `wscsvc` detects no active AV engine running, Settings and Protection History report the stopped status, while desktop toast popups and the system tray icon remain silenced.

</details>

<details>
<summary>2. Does it support running in WinRE offline recovery command prompt?</summary>

No. The script uses `{current}` with `bcdedit`, which refers to the RAM-disk recovery environment inside WinRE rather than the installed OS. Run it from a booted Normal or Safe Mode desktop.

</details>

---

## License

Authors: 太极 & CMOS4000

Licensed under the [MIT License](LICENSE).
