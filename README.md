# WD-Manager

简体中文 | [English](README_EN.md)

一款纯净、透明的 Windows 11 / Windows 10 **单文件纯批处理脚本（`.cmd`）**，用于在**完整保留内核隔离等系统硬件安全特性与安全中心 UI** 的前提下，彻底关闭或一键恢复 Microsoft Defender 杀毒引擎、实时防护驱动及各类后台扫描与弹窗通知。

> [!NOTE]
> 本脚本开源、零二进制依赖、无外部 PowerShell 落地脚本、无注入驱动或常驻后台进程，所有操作均可通过自带的 `[2]` 选项完整可逆恢复。

---

## 核心特性

- **精准停用杀毒，不破坏系统硬件硬保护**：
  - 彻底禁用 `WinDefend`、`WdFilter`、`WdBoot`、`WdNisSvc`、`WdNisDrv`、`MDCoreSvc`、`MpDefenderCoreService`（`Start = 4`）。
  - 为 `MsMpEng.exe`、`MpDefenderCoreService.exe`、`NisSrv.exe`、`ConfigSecurityPolicy.exe`、`MpCmdRun.exe` 配置 `IFEO` 进程镜像劫持（指向 `%SystemRoot%\System32\taskkill.exe` 的展开路径）作为第二道兜底防线。
  - 同步写入隐藏于“病毒和威胁防护”内部的策略开关（实时监控、行为监控、IOAV、脚本扫描、开发人员驱动器保护 `DisableAsyncScanOnOpen`、计划/触发扫描、云保护、自动提交样本、勒索软件“受控文件夹访问”）。
  - 禁用 Defender 计划任务、ETW 日志通道（`Operational` / `WHC`）与 Autologger，并隐藏任务栏安全中心托盘图标（`HideSystray = 1`）与警告弹窗。
- **不干预可手动关闭及硬件级防护项**：
  - **完整保留** 内核隔离（VBS / 内存完整性 HVCI / 内核模式硬件强制堆栈保护）、LSA 保护、Windows 防火墙（`mpssvc`）以及 Windows 安全中心 UI（`wscsvc` / `SecurityHealthService`）。
  - **不强行接管** SmartScreen、基于声誉的保护、智能应用控制等可在安全中心手动开关并持久保持关闭的项目。
- **双击即用 & 安全模式无缝协同**：
  - 使用不依赖 `LanmanServer` 的 `HKU\S-1-5-19` 权限探测，正常模式与安全模式下均可自动提权运行。
  - 正常模式下检测到底层核心服务或驱动未停用时，引导重启进入最小安全模式完成修改并自动清理 `safeboot` 引导项；若核心服务已停用，支持在正常桌面下直通同步策略。
  - 所有开关操作结束后均会打印完整的服务、IFEO、策略、计划任务与 `safeboot` 状态探测结果；所有重启均需手动输入 `Y` + 回车确认。
- **中英文双语界面**：
  - 默认简体中文（`CP936`），运行前自动保存并在退出时恢复调用方终端代码页；主菜单支持 `[L]` 一键切换 **中文 / English**。

---

## 快速开始

### 下载方式

1. 前往本仓库 [Releases](../../releases) 页面下载最新版的 `WD-Manager.cmd`（推荐，无需 Git 环境）；
2. 或者使用 Git 克隆（仓库已通过 `.gitattributes` 锁定 `.cmd` 文件的 `CRLF` 换行符）：
   ```bash
   git clone https://github.com/CMOS4000/WD-Manager.git
   ```

> [!WARNING]
> 若直接从网页手动复制代码另存，请务必使用 **GBK（CP936）编码** 与 **CRLF（`\r\n`）换行符** 保存，否则中文字符在 `cmd.exe` 下会出现乱码或语法异常。直接下载本仓库中的 `WD-Manager.cmd` 即可直接使用。

---

## 使用步骤

### 关闭 Windows Defender（推荐流程）

1. **在正常启动桌面下**，直接双击运行 `WD-Manager.cmd`（按提示同意 UAC 管理员权限请求）。
2. 在主菜单中输入 **`1`** 并按回车。
3. 正常模式下检测到核心服务/驱动处于运行或未停用状态，脚本会提示需要在安全模式下完成，并提醒确认账户密码与 BitLocker 恢复密钥：
   - 输入 **`Y`** 并按回车，脚本将设置下次启动进入最小安全模式、提前禁用 Defender 计划任务（因安全模式不运行任务计划服务），随后自动重启。
4. **进入安全模式桌面后**，再次双击运行 `WD-Manager.cmd` 并输入 **`1`** 回车：
   - 脚本将写入全套禁用配置、将核心服务与驱动设为 `Start = 4`、写入 IFEO 屏蔽、关闭 ETW 日志并抑制弹窗与托盘图标，同时自动清除 `safeboot` 引导项。
   - 核对底部探测输出确认无误后，输入 **`Y`** 并按回车重启回到正常桌面。

> [!IMPORTANT]
> 进入**最小安全模式**前请提前确认两点：
> 1. 最小安全模式可能要求输入 **Microsoft 账户/本地账户密码** 而非 PIN 码；
> 2. 若系统盘启用了 **BitLocker 加密**，请务必预先备份恢复密钥。

### 恢复 Windows Defender

1. 运行 `WD-Manager.cmd` 并输入 **`2`** 回车。
2. 脚本会清除 `Policies\Windows Defender` 策略、还原 `WinDefend`/`WdFilter` 等全部服务与驱动启动类型、移除 `IFEO` 调试器劫持、恢复 ETW 日志、托盘图标与通知，并在任务计划服务运行时重新启用 Defender 计划任务。
3. 核对探测结果后输入 **`Y`** 回车重启系统使服务重新加载生效。

> [!TIP]
> 若在安全模式下执行 `[2]` 恢复，由于安全模式未运行 `Schedule`（任务计划程序）服务，计划任务启用会被自动跳过；回到正常桌面后再次运行一次 `[2]` 即可补全启用。

---

## 菜单功能一览

| 选项 | 说明 |
| --- | --- |
| `[1]` | 关闭 WD 服务（正常模式未停用核心服务时引导进安全模式；已停用则原地同步策略） |
| `[2]` | 恢复 WD 服务、驱动、计划任务、ETW 日志、托盘图标与安全中心通知 |
| `[A]` | 设置下次启动进入最小安全模式并重启 |
| `[R]` | 清除 BCD 中的 `safeboot` 安全模式引导项并重启回到正常桌面 |
| `[L]` | 即时切换界面语言（中文显示 `English`，英文显示 `中文`） |
| `[0]` | 退出脚本并恢复原终端代码页 |

---

## 常见问题（FAQ）

<details>
<summary>1. 为什么禁用后，Windows 设置里“病毒和威胁防护”会显示红叉（需要执行操作），或者保护历史记录里出现“威胁服务已经停止”？</summary>

这是 Windows 安全中心监控服务（`wscsvc`）的正常行为。为了完整保留**设备安全性（内核隔离 / VBS / HVCI）**与防火墙管理界面，脚本没有停掉 `wscsvc` 和 `SecurityHealthService`。当 `wscsvc` 在运行但底层没有活跃的杀毒引擎时，安全中心内部状态页会如实显示无威胁服务运行（这不会重新拉起 Defender，也不影响日常桌面弹出提醒，因脚本已隐藏托盘图标并开启 `DisableNotifications` / `DisableEnhancedNotifications`）。

</details>

<details>
<summary>2. 为什么安全中心“病毒和威胁防护”只显示“你的‘病毒和威胁防护’由你的组织管理”，或者更新后多了“新出现的风险”页面？</summary>

- 显示“由你的组织管理”说明组策略总开关 `DisableAntiSpyware = 1` 已正常接管并隐藏原生杀毒控件，属于预期效果。
- 部分较新版本 Windows 11 的 `Microsoft.SecHealthUI` 更新会在侧边栏新增“新出现的风险（Emerging risks）”占位页面，属于安全中心前端更新特性，与脚本屏蔽状态无关。

</details>

<details>
<summary>3. 支持在 WinRE 离线恢复命令行中运行吗？</summary>

不支持。脚本内的 `bcdedit` 使用 `{current}` 标识符操作当前正在运行的系统引导项，而在 WinRE RAM 盘中 `{current}` 指向临时恢复环境。请在已进入正常桌面或安全模式桌面后运行。

</details>

---

## 开源协议

作者：太极 & CMOS4000

本项目基于 [MIT License](LICENSE) 开源。
