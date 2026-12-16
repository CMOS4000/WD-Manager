# WD-Manager

[简体中文](README.md) | English

An open-source, transparent **single-file batch script (`.cmd`)** for Windows 11 / Windows 10 that thoroughly disables or restores Microsoft Defender antivirus services, drivers, and notifications without breaking the Windows Security UI.

> [!NOTE]
> Zero third-party binaries, zero external `.ps1` scripts, zero injected drivers or background daemons. `[2]` deletes only the policy values written by this script (preserving other custom policies) and restores modified services, scheduled tasks, and logs to Windows defaults.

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
  - Disables `WinDefend`, `WdFilter`, `WdBoot`, `WdNisSvc`, `WdNisDrv`, `MDCoreSvc`, `MpDefenderCoreService`, and `WdAiNisDrv` (`Start = 4`), while temporarily guarding `SafeBoot\Minimal\WinDefend` during the Safe Mode hop (and restoring it once disabled so no persistent boot modification remains).
  - Sets `IFEO` `Debugger` entries (resolved `%SystemRoot%\System32\taskkill.exe` path) for `MsMpEng.exe`, `MpDefenderCoreService.exe`, `NisSrv.exe`, `ConfigSecurityPolicy.exe`, and `MpCmdRun.exe` as a secondary safeguard.
  - Applies policies hidden inside *Virus & threat protection* (Real-Time/Behavior/IOAV/Script scanning, heuristics & scheduled scans, Cloud Protection, Sample Submission, Controlled Folder Access) along with anti-revive / update-block policies (`ServiceKeepAlive`, `AllowFastServiceStartup`, `PUAProtection`, `Signature Updates`), disables Defender tasks (`\Microsoft\Windows\Windows Defender\*` only, leaving Exploit Guard tasks untouched), ETW logs (`Operational` / `WHC`) & Autologgers, and writes official `Policies\Windows Defender Security Center` entries to hide the tray icon (`HideSystray = 1`) and suppress notifications (`DisableNotifications = 1`, `DisableEnhancedNotifications = 1`).
  - **Leaves untouched** Core Isolation (VBS / Memory Integrity HVCI / Kernel-mode Hardware-enforced Stack Protection), LSA Protection, Firewall (`mpssvc`), Windows Security services (`wscsvc` / `SecurityHealthService`), as well as SmartScreen and Smart App Control.
- **Low False-Positive Profile & Full Transparency**:
  - Written in plain, readable batch code using standard system utilities (`reg.exe`, `bcdedit.exe`, `schtasks.exe`, `sc.exe`) with no obfuscation or process injection. In Normal Mode it simply guides you into Safe Mode before touching protected keys, so active Windows Defender rarely flags or quarantines it.
- **Double-Click Ready & Controlled Flow**:
  - Checks admin rights via `HKU\S-1-5-19` (Safe Mode compatible) with auto-UAC elevation; reports Tamper Protection state and avoids kernel driver locks in Safe Mode; verifies all written policy and logging registry values (distinguishing missing keys from access denied), probes scheduled tasks via language-independent XML along with services, IFEO, and `safeboot` status, and requires `Y` + `Enter` before any reboot.
- **Bilingual UI & Codepage Safety**:
  - Starts in Simplified Chinese (`CP936`), automatically saves and restores the caller terminal's codepage on exit, and toggles instantly between **中文 / English** via `[L]`.

---

## Probe Output & Effect Comparison

### 1. Verification Probe After `[1]` Disable

> Note: UI and probe screenshots on this page were captured on `v1.0.0` (the image below shows `[1]` direct sync in Normal Mode when core services/drivers are already disabled). Subsequent releases removed `DisableAsyncScanOnOpen` (relabeled "Scheduled Scans"), aligned notification policies with the official `Policies` path, excluded the non-AV `ExploitGuard` task, and added `ServiceKeepAlive` checks, Autologger permission diagnostics, and the `SafeBoot` hop guard; running `[1]` in Minimal Safe Mode also appends `safeboot` removal status.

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
3. On the **Safe Mode desktop**, run `WD-Manager.cmd` again and enter **`1`** + `Enter` to disable core components, apply all policies, and clear `safeboot`; verify the probe summary, then enter **`Y`** + `Enter` to return to Normal Mode.

> [!IMPORTANT]
> Before entering Minimal Safe Mode, ensure you know your **account password** (not just PIN) and have your **BitLocker recovery key** backed up if drive encryption is enabled.

### 3. Restore Windows Defender

Run `WD-Manager.cmd` and enter **`2`** + `Enter`. The script removes only the policy values it wrote (pruning empty keys while preserving any custom policies), restores service/driver `Start` values, cleans IFEO/ETW/notification/tray settings, and re-enables scheduled tasks when `Schedule` is running; enter **`Y`** + `Enter` to reboot.

> [!TIP]
> If you run `[2]` while still in Safe Mode, Task Scheduler (`Schedule`) is inactive so task re-enablement is skipped; run `[2]` once more in Normal Mode to finish re-enabling the scheduled tasks.

---

## Menu Options

| Option | Action |
| --- | --- |
| `[1]` | Disable WD services (guides to Safe Mode if core services are active; syncs directly if already disabled) |
| `[2]` | Restore WD services, drivers, scheduled tasks, ETW logs, tray icon, and notifications |
| `[A]` | Set next boot to Minimal Safe Mode and reboot |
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
