# WD-Manager

简体中文 | [English](README_EN.md)

一款开源、透明的 Windows 11 / Windows 10 **单文件纯批处理脚本（`.cmd`）**，用于彻底禁用 Microsoft Defender 杀毒服务、驱动及弹窗通知，或将其一键重置为默认状态，同时不影响 Windows 安全中心界面的正常打开。

> [!NOTE]
> 零第三方二进制、零外置 `.ps1` 脚本、零注入驱动或常驻后台进程；`[2]` 清除本脚本管理的策略键值与 IFEO 劫持（**并非运行前全量快照恢复**，不触碰其他独立自定义配置），并将所涉主要服务、计划任务与日志重置为 Windows 默认目标状态。

---

## 界面预览

<table>
  <tr>
    <td align="center"><b>中文主菜单（默认）</b></td>
    <td align="center"><b>英文主菜单（按 [L] 即时切换）</b></td>
  </tr>
  <tr>
    <td><img src="assets/menu-cn.jpg" alt="中文主菜单" /></td>
    <td><img src="assets/menu-en.jpg" alt="英文主菜单" /></td>
  </tr>
</table>

---

## 核心特性

- **彻底关闭杀毒，不干预其他安全特性**：
  - **服务与驱动禁用**：将 `WinDefend`、`WdFilter`、`WdBoot`、`WdNisSvc`、`WdNisDrv`、`MDCoreSvc`、`MpDefenderCoreService`、`WdAiNisDrv` 设为 `Start = 4`；通过 `[1]` 进入最小安全模式期间临时摘除 `SafeBoot\Minimal\WinDefend` 防止引擎抢跑并在完成后自动还原。重置默认时还原前 7 项核心组件，`WdAiNisDrv` 保持原版 Win11 默认 `Start = 4` 不强改。
  - **无闪窗 IFEO 兜底**：为 `MsMpEng.exe`、`MpDefenderCoreService.exe`、`NisSrv.exe`、`ConfigSecurityPolicy.exe`、`MpCmdRun.exe` 配置 `IFEO` `Debugger`，优先采用无控制台窗口的微软官方 GUI 存根 `%SystemRoot%\System32\systray.exe`（缺失时回退 `taskkill.exe`）；`[2]` 仅当 `Debugger` 精确等于 `%SystemRoot%\System32\systray.exe` 或 `taskkill.exe` 时才移除并裁剪空键，保留用户原有自定义调试器。
  - **策略、任务、日志与通知**：写入 40 项策略/本地配置（实时/行为/IOAV/脚本/启发式与定时扫描、云保护、样本提交、受控文件夹访问、`ServiceKeepAlive`、`AllowFastServiceStartup`、`PUAProtection`、`Signature Updates`，以及官方 `Policies\Windows Defender Security Center` 托盘隐藏 `HideSystray = 1` 与弹窗抑制）；停用 Defender 计划任务（仅 `\Microsoft\Windows\Windows Defender\*`，不涉及 Exploit Guard）、ETW 日志通道（`Operational` / `WHC`）与 Autologger。
  - **不干预**：内核隔离（VBS / 内存完整性 HVCI / 内核模式硬件强制堆栈保护）、LSA 保护、防火墙（`mpssvc`）、安全中心服务（`wscsvc` / `SecurityHealthService`），以及可在 Windows 安全中心手动开关的 SmartScreen 与智能应用控制。
- **双击即用 & 安全闭环**：
  - **入口与提权**：顶部显式关闭延迟扩展保护特殊路径；自动识别 32 位 WoW64 环境并安全跳转原生 64 位 `cmd.exe`（兼容空格、括号及 `&`、`^`、`!`、`%VAR%` 路径），基于 `HKU\S-1-5-19` 判定权限并经 `cmd.exe /d /s /c` 自动发起 UAC 提权（兼容含空格、括号及 `&`、`^`、`!` 常见特殊路径）。
  - **写入校验与引导防错**：提示篡改防护（Tamper Protection）状态并在安全模式下脱离驱动锁写入；操作后校验 40 项策略/本地值与存在的 Autologger（最多 42 项），通过父键枚举以语言无关方式区分 `ETW`/`Autologger` 缺失与拒绝访问；探测服务 `Start` 与实时运行态并给出引导提醒，以语言无关 XML 检查计划任务（查询失败判为未知而非误报已启用）。配置或清除 `safeboot` 采用单次 `bcdedit` 枚举与退出码校验——写入后校验失败自动回滚 `safeboot`，正常/安全模式下只要残留或无法校验 `safeboot` 即禁止自动重启（`[2]` 亦会在正常模式下顺带清除残留 `safeboot`；其余重启均需输入 `Y` + 回车确认）。
- **低误报、透明且双语可控**：
  - 纯明文 `.cmd` 调用系统原生工具（`reg.exe`、`bcdedit.exe`、`schtasks.exe`、`sc.exe`），零混淆、零驻留进程与注入驱动；正常模式下先引导进安全模式再改核心项，实测基本不会被运行中的 Defender 误报隔离。
  - 默认简体中文（`CP936`），自动保存并在退出时还原终端原代码页；按 `[L]` 即时切换 **中文 / English**。

---

## 效果与探测示例

### 1. 执行 `[1]` 关闭后的状态探测

> 注：本页界面与探测截图录制于 `v1.1.4`（下图为底层服务已停用时，正常模式下运行 `[1]` 直通同步并校验的输出；安全模式下首次执行 `[1]` 末尾还会附加 `safeboot` 清除状态）。`v1.1.5` 进一步加固了精确 IFEO 匹配、提权路径转义、正常模式残留 `safeboot` 清理与多语言 `Autologger` 检测，主菜单排版与功能一致。

<img src="assets/disable-probe.jpg" alt="关闭操作结果探测" width="760" />

### 2. 安全中心效果对比（杀毒已停用 + 内核隔离未受影响）

<table>
  <tr>
    <td align="center"><b>病毒和威胁防护：已由策略接管禁用</b></td>
    <td align="center"><b>设备安全性 → 内核隔离：未受影响</b></td>
  </tr>
  <tr>
    <td><img src="assets/virus-threat-managed.png" alt="病毒和威胁防护由组织管理" /></td>
    <td><img src="assets/core-isolation-intact.png" alt="内核隔离未受脚本干预" /></td>
  </tr>
</table>

---

## 快速开始

### 1. 下载

前往 [Releases](https://github.com/CMOS4000/WD-Manager/releases) 下载 `WD-Manager.cmd`（推荐），或通过 Git 克隆（`.gitattributes` 已锁定 `.cmd` 为 `CRLF`）：

```bash
git clone https://github.com/CMOS4000/WD-Manager.git
```

> [!WARNING]
> 若手动复制网页源码保存，请务必使用 **GBK（CP936）** 编码与 **CRLF（`\r\n`）** 换行符，以免出现乱码或批处理解析异常。

### 2. 关闭 Windows Defender

1. 在**正常桌面**双击 `WD-Manager.cmd` 并同意 UAC 提权，输入 **`1`** 回车。
2. 若检测到核心服务/驱动仍在运行，脚本会提醒确认密码与 BitLocker 密钥；输入 **`Y`** 回车后将自动设置最小安全模式、禁用计划任务并重启。
3. 进入**安全模式桌面**后再次运行 `WD-Manager.cmd` 并输入 **`1`** 回车，脚本完成核心禁用与策略写入；确认 `safeboot` 清除无误后，输入 **`Y`** 回车即可重启回正常桌面。

> [!IMPORTANT]
> - 进入最小安全模式前请先确认：登录可能需要**账户密码**（而非 PIN 码）；若开启了 **BitLocker**，请先备份恢复密钥。
> - 禁用流程请务必从正常模式下选择 **`[1]`**（进入最小安全模式），**不要手动选择“带网络的安全模式”**，也建议不要跳过 `[1]` 仅用 `[A]` 进安全模式（因 `[1]` 会预先禁用计划任务并临时摘除 `SafeBoot\Minimal\WinDefend`；若通过 `[A]` 或手动方式进入安全模式再禁用，回到正常桌面后建议再运行一次 `[1]` 同步）。

### 3. 重置 Windows Defender 为默认状态

在**正常桌面**运行 `WD-Manager.cmd` 并输入 **`2`** 回车，脚本将清除自身管理的 40 项策略/本地禁用值（并额外兼容清除旧版本地通知残留，仅裁剪 `Policies` 与 IFEO 空键，不删其他自定义或受系统保护的项）、精确移除脚本写入的 IFEO 劫持、重置核心服务/驱动启动类型与 ETW/通知/托盘设置、清理残留 `safeboot`，并在 `Schedule` 运行时启用计划任务；核对后输入 **`Y`** 回车重启生效。

> [!TIP]
> 在安全模式下运行 `[2]` 时因任务计划服务（`Schedule`）未启动，计划任务启用会被跳过并提示提醒；回到正常桌面后再次运行一次 `[2]` 即可补全启用。

---

## 菜单选项

| 选项 | 功能 |
| --- | --- |
| `[1]` | 关闭 WD 服务（正常模式未停用核心服务时引导进安全模式；已停用则直通同步策略） |
| `[2]` | 重置WD为默认状态（服务、驱动、计划任务、ETW 日志、托盘图标与通知） |
| `[A]` | 设置下次启动进入最小安全模式并重启（关闭 WD 请优先直接使用 `[1]`） |
| `[R]` | 清除 BCD `safeboot` 引导项并重启回到正常启动 |
| `[L]` | 即时切换界面语言（`English` / `中文`） |
| `[0]` | 退出并恢复原终端代码页 |

---

## 已知局限与常见问题（FAQ）

### 1. 保护历史记录“威胁服务已经停止。立即重启。”与设置红叉提示（无负面影响）

<img src="assets/protection-history-note.png" alt="保护历史记录显示威胁服务已停止" width="760" />

- **原因**：为避免影响设备安全性（内核隔离）与防火墙界面的正常打开，本脚本不停止也不干预 `wscsvc` 与 `SecurityHealthService`；当无第三方杀毒接管时，`wscsvc` 仍会在“保护历史记录”与“设置 → Windows 安全中心”提示无活跃威胁服务。
- **影响**：**无任何负面影响**——核心服务（`Start = 4`）与 `IFEO` 兜底会阻止杀毒在后台拉起（即使点击“立即重新启动”也无效），无持续资源占用，且桌面弹窗与托盘图标（`HideSystray = 1`、`DisableNotifications = 1`、`DisableEnhancedNotifications = 1`）均已屏蔽。
- **取舍说明**：若不使用二进制注入向 `wscsvc` 伪装第三方杀毒，唯一消除方式是停用 `wscsvc`，但这会导致安全中心与内核隔离页面无法打开。

### 2. 为什么较新 Windows 11 更新后安全中心左侧出现了“新出现的风险”页面？

这是微软新版 `Microsoft.SecHealthUI` 新增的内置模块（Emerging risks），与本脚本无冲突；因杀毒与遥测已关闭，该页仅显示“风险信息不可用”占位提示，可忽略。

### 3. 支持在 WinRE 离线恢复命令行中运行吗？

不支持。脚本内的 `bcdedit` 使用 `{current}` 标识符（在 WinRE 中指向临时恢复 RAM 盘），请在已启动的正常桌面或安全模式桌面下运行。

---

## 开源协议

作者：太极 & CMOS4000

基于 [MIT License](LICENSE) 开源。
