# WD-Manager

[简体中文](README.md) | English

An open-source, transparent **single-file batch script (`.cmd`)** for Windows 11 / Windows 10 that thoroughly disables Microsoft Defender antivirus services, drivers, and notifications, or resets them to default states—without breaking the Windows Security UI.

> [!NOTE]
> Zero third-party binaries, zero external `.ps1` scripts, zero injected drivers or background daemons. `[2]` clears the policy values and IFEO hijacks managed by this script (**not a pre-run snapshot restore**, leaving unrelated custom settings untouched) and resets modified core services, scheduled tasks, and event logs to Windows defaults.

---

## Interface Preview

<table>
  <tr>
    <td align="center"><b>Chinese Main Menu (Default)</b></td>
    <td align="center"><b>English Main Menu (Press [L] to Toggle)</b></td>
  </tr>
  <tr>
    <td><img src="assets/menu-cn.jpg" alt="Chinese Main Menu" /></td>
    <td><img src="assets/menu-en.jpg" alt="English Main Menu" /></td>
  </tr>
</table>

---

## Key Features

- **Targeted Antivirus Disablement, Zero Interference Elsewhere**:
  - **Services & SafeBoot Transition**: Disables `WinDefend`, `WdFilter`, `WdBoot`, `WdNisSvc`, `WdNisDrv`, `MDCoreSvc`, `MpDefenderCoreService`, and `WdAiNisDrv` (`Start = 4`), temporarily removing `SafeBoot\Minimal\WinDefend` during `[1]`'s Minimal Safe Mode transition to prevent premature engine startup and restoring it afterward. On `[2]` reset, reverts the 7 core components while leaving `WdAiNisDrv` untouched (`Start = 4` by default on stock Windows 11).
  - **Windowless IFEO Safeguard**: Sets `IFEO` `Debugger` entries for `MsMpEng.exe`, `MpDefenderCoreService.exe`, `NisSrv.exe`, `ConfigSecurityPolicy.exe`, and `MpCmdRun.exe`, preferring Microsoft's windowless GUI stub `%SystemRoot%\System32\systray.exe` to avoid black console flashes (falling back to `taskkill.exe` if absent); `[2]` removes `Debugger` only when it **exactly matches** `%SystemRoot%\System32\systray.exe` or `taskkill.exe` and prunes empty IFEO subkeys, preserving any custom debuggers.
  - **Policies, Tasks, Logs & Notifications**: Applies 40 policy/local settings (Real-Time/Behavior/IOAV/Script scanning, heuristics & scheduled scans, Cloud Protection, Sample Submission, Controlled Folder Access, `ServiceKeepAlive`, `AllowFastServiceStartup`, `PUAProtection`, `Signature Updates`, plus official `Policies\Windows Defender Security Center` tray hide `HideSystray = 1` & notification suppression); disables Defender scheduled tasks (`\Microsoft\Windows\Windows Defender\*` only, leaving Exploit Guard untouched), ETW channels (`Operational` / `WHC`), and Autologgers.
  - **Leaves Untouched**: Core Isolation (VBS / HVCI Memory Integrity / Kernel-mode Hardware-enforced Stack Protection), LSA Protection, Firewall (`mpssvc`), Windows Security UI services (`wscsvc` / `SecurityHealthService`), SmartScreen, and Smart App Control (toggled directly in Windows Security).
- **Double-Click Ready & Controlled Flow**:
  - **Arch & Elevation**: Explicitly disables delayed expansion at startup to protect special paths; auto-detects 32-bit WoW64 launchers and safely re-execs under native 64-bit `cmd.exe` (supporting spaces, parentheses, `&`, `^`, `!`, and `%VAR%` paths); checks admin rights via `HKU\S-1-5-19` (Safe Mode compatible) and elevates via `cmd.exe /d /s /c` (handling spaces, parentheses, `&`, `^`, and `!` paths safely).
  - **Verification & Boot Safety**: Reports Tamper Protection state and bypasses kernel driver locks in Safe Mode; after operations, verifies all 40 policy/local items plus existing Autologgers (up to 42 entries total), distinguishes `ETW`/`Autologger` missing vs access denied language-independently via parent key enumeration, probes service `Start` + runtime `STATE` with actionable remediation hints, and checks tasks via language-independent XML (treating unreadable XML as `UNKNOWN` rather than `ENABLED`). Uses single-pass `bcdedit` checks with exit-code validation—rolling back failed `safeboot` writes, clearing leftover `safeboot` in Normal Mode `[2]`, and blocking auto-reboot whenever `safeboot` remains set or unverified (`Y` + `Enter` required before allowed reboots).
- **Low False-Positive Profile, Transparent & Bilingual**:
  - Plain `.cmd` using standard system tools (`reg.exe`, `bcdedit.exe`, `schtasks.exe`, `sc.exe`) with zero obfuscation, daemons, or injected drivers; Normal Mode guides you into Safe Mode before touching protected keys, so active Defender rarely flags it.
  - Starts in Simplified Chinese (`CP936`), automatically restores the caller terminal's codepage on exit, and toggles instantly between **中文 / English** via `[L]`.

---

## Probe Output & Effect Comparison

### 1. Verification Probe After `[1]` Disable

> Note: UI and probe screenshots below were captured on `v1.1.4` (showing `[1]` direct sync and full verification in Normal Mode when core services/drivers are already disabled; running `[1]` in Minimal Safe Mode also appends `safeboot` removal status). `v1.1.5` hardens exact IFEO matching, elevation path escaping, Normal Mode leftover `safeboot` cleanup, and locale-independent Autologger detection while keeping the UI unchanged.

<img src="assets/disable-probe.jpg" alt="Disable Result Probe" width="760" />

### 2. Windows Security Result (Antivirus Disabled + Core Isolation Untouched)

<table>
  <tr>
    <td align="center"><b>Virus &amp; Threat Protection: Managed &amp; Disabled by Policy</b></td>
    <td align="center"><b>Device Security &rarr; Core Isolation: Untouched</b></td>
  </tr>
  <tr>
    <td><img src="assets/virus-threat-managed.png" alt="Virus and threat protection managed" /></td>
    <td><img src="assets/core-isolation-intact.png" alt="Core isolation untouched by script" /></td>
  </tr>
</table>

---

## Quick Start

### 1. Download

Download `WD-Manager.cmd` from [Releases](https://github.com/CMOS4000/WD-Manager/releases) (recommended), or clone via Git (`.gitattributes` locks `.cmd` files to `CRLF`):

```bash
git clone https://github.com/CMOS4000/WD-Manager.git
```

> [!WARNING]
> If saving copied source manually from the web, use **GBK (CP936)** encoding and **CRLF (`\r\n`)** line endings to avoid display corruption or batch parse errors.

### 2. Disable Windows Defender

1. On your **normal desktop**, double-click `WD-Manager.cmd`, accept UAC elevation, enter **`1`**, and press `Enter`.
2. If core services/drivers are still active, confirm your password and BitLocker key notice, then enter **`Y`** + `Enter` to arm Minimal Safe Mode, pre-disable Defender tasks, and reboot.
3. On the **Safe Mode desktop**, run `WD-Manager.cmd` again and enter **`1`** + `Enter` to disable core components, apply all policies, and clear `safeboot`; once `safeboot` removal is verified, enter **`Y`** + `Enter` to return to Normal Mode.

> [!IMPORTANT]
> - Before entering Minimal Safe Mode, ensure you know your **account password** (not just PIN) and have your **BitLocker recovery key** backed up if drive encryption is enabled.
> - Always start disabling from **`[1]`** in Normal Mode (Minimal Safe Mode)—**do not choose Safe Mode with Networking manually**, and avoid entering via `[A]` alone before `[1]` (because `[1]` pre-disables scheduled tasks and temporarily removes `SafeBoot\Minimal\WinDefend`; if you entered manually or via `[A]`, run `[1]` once more back in Normal Mode to sync scheduled tasks).

### 3. Reset Windows Defender to Default

On your **normal desktop**, run `WD-Manager.cmd` and enter **`2`** + `Enter`. The script clears all 40 managed policy/local override values (also clearing any legacy local notification leftovers, pruning empty `Policies` & IFEO keys without deleting other custom or OS-protected keys), exactly removes only the script's IFEO hijacks, resets core service/driver `Start` values along with ETW/notification/tray settings, clears any leftover `safeboot`, and re-enables scheduled tasks when `Schedule` is running; enter **`Y`** + `Enter` to reboot.

> [!TIP]
> When running `[2]` in Safe Mode, Task Scheduler (`Schedule`) is inactive so task re-enablement is skipped with a reminder; run `[2]` once more in Normal Mode to finish re-enabling scheduled tasks.

---

## Menu Options

| Option | Action |
| --- | --- |
| `[1]` | Disable WD services (guides to Safe Mode if core services are active; syncs directly if already disabled) |
| `[2]` | Reset Windows Defender to default (services, drivers, scheduled tasks, ETW logs, tray icon, and notifications) |
| `[A]` | Set next boot to Minimal Safe Mode and reboot (use `[1]` directly when disabling WD) |
| `[R]` | Clear BCD `safeboot` entry and reboot to Normal Mode |
| `[L]` | Toggle UI language instantly (`English` / `中文`) |
| `[0]` | Exit and restore original terminal codepage |

---

## Known Limitations & FAQ

### 1. Protection History ("Threat service has stopped. Restart now.") & Settings Alert (No Negative Impact)

<img src="assets/protection-history-note.png" alt="Protection History notice" width="760" />

- **Cause**: To avoid breaking the Device Security (Core Isolation) and Firewall UI, this script does not stop or interfere with `wscsvc` and `SecurityHealthService`. With no active third-party antivirus, `wscsvc` still lists *"Threat service has stopped. Restart now."* in Protection History and marks *Virus & threat protection* in Windows Settings.
- **Impact**: **No negative side effects**—`Start = 4` plus `IFEO` prevent Defender from re-starting (even clicking *Restart now* fails), it causes no continuous CPU usage, and desktop popups and the tray icon (`HideSystray = 1`, `DisableNotifications = 1`, `DisableEnhancedNotifications = 1`) are already suppressed.
- **Trade-off**: Without using a binary injector to spoof a dummy third-party AV into `wscsvc`, stopping `wscsvc` is the only way to suppress this check—which breaks the Windows Security and Core Isolation UI.

### 2. Why did an "Emerging risks" section appear in Windows Security after an update?

This is a built-in UI panel added in newer `Microsoft.SecHealthUI` updates and does not conflict with this script. Because Defender and its telemetry are disabled, it simply displays *"Risk information not available"* and can be safely ignored.

### 3. Does it support running inside WinRE offline recovery command prompt?

No. The script passes `{current}` to `bcdedit` (which points to the temporary RAM-disk recovery OS in WinRE). Run it from a booted Normal or Safe Mode desktop.

---

## License

Authors: 太极 & CMOS4000

Licensed under the [MIT License](LICENSE).
