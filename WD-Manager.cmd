@echo off
setlocal EnableExtensions
set "_OLDCP="
for /f "tokens=2 delims=:" %%C in ('%SystemRoot%\System32\chcp.com 2^>nul ^<nul') do set "_OLDCP=%%C"
if defined _OLDCP set "_OLDCP=%_OLDCP: =%"
if defined _OLDCP for /f "tokens=1 delims=. 	" %%D in ("%_OLDCP%") do set "_OLDCP=%%D"
if defined _OLDCP for /f "delims=0123456789" %%X in ("%_OLDCP%") do set "_OLDCP="
if "%_OLDCP%"=="936" set "_OLDCP="
%SystemRoot%\System32\chcp.com 936 <nul >nul 2>&1

:: 自动检测并请求管理员权限 (兼容安全模式，不依赖 LanmanServer/net session)
reg.exe query "HKU\S-1-5-19" >nul 2>&1
if %errorlevel% equ 0 goto :is_admin

if /i "%~1"=="--elevated" (
    echo [错误] 无法获取管理员权限，请右键选择“以管理员身份运行”。
    pause
    call :restore_cp
    exit /b 1
)
echo 正在请求管理员权限...
set "_SELF=%~f0"
powershell.exe -NoProfile -Command "try { Start-Process -FilePath $env:_SELF -ArgumentList '--elevated' -Verb RunAs -ErrorAction Stop } catch { exit 1 }"
if %errorlevel% neq 0 (
    echo [已取消] 未授予管理员权限，脚本已退出。
    ping.exe -n 3 127.0.0.1 >nul
    call :restore_cp
    exit /b 1
)
call :restore_cp
exit /b 0

:is_admin
setlocal EnableExtensions EnableDelayedExpansion

set "DEFPOL=HKLM\SOFTWARE\Policies\Microsoft\Windows Defender"
set "DEFLOC=HKLM\SOFTWARE\Microsoft\Windows Defender"
set "SCPOL=HKLM\SOFTWARE\Policies\Microsoft\Windows Defender Security Center"
set "IFEO=HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options"
set "BAD_INPUT=0"
set "UI_LANG=CN"

:menu
cls
set "IN_SAFEMODE=0"
if defined SAFEBOOT_OPTION set "IN_SAFEMODE=1"

call :refresh_status

echo ============================================================================
call :cecho "                  Windows Defender 快捷开关工具 v1.0.0" "                  Windows Defender Quick Toggle Tool v1.0.0"
if "!IN_SAFEMODE!"=="1" (
    call :cecho "                  [当前环境: 安全模式 !SAFEBOOT_OPTION!]" "                  [Environment: Safe Mode !SAFEBOOT_OPTION!]"
) else (
    call :cecho "                  [当前环境: 正常启动模式]" "                  [Environment: Normal Boot Mode]"
)
call :cecho "                  作者：太极 & CMOS4000" "                  Author: 太极 & CMOS4000"
call :cecho "                  脚本遵循MIT协议开源。" "                  Open-sourced under the MIT License."
echo ============================================================================
echo.
call :cecho "  当前状态：" "  Current Status:"
call :cecho "    - 核心服务与驱动 [WinDefend/WdFilter] : !ST_CORE!" "    - Core Services & Drivers [WinDefend/WdFilter]  : !ST_CORE!"
call :cecho "    - 实时防护/云保护/样本/开发驱动保护   : !ST_RTP!" "    - Real-Time / Cloud / Samples / Dev Drive       : !ST_RTP!"
call :cecho "    - 勒索软件防护 [受控文件夹访问]       : !ST_CFA!" "    - Ransomware [Controlled Folder Access]         : !ST_CFA!"
call :cecho "    - Defender 日志通道 [Operational/WHC] : !ST_ETW!" "    - Defender Event Logs [Operational/WHC]         : !ST_ETW!"
call :cecho "    - 杀毒关闭弹窗与托盘图标              : !ST_NOTIF!" "    - AV Notifications & System Tray Icon           : !ST_NOTIF!"
echo.
echo ----------------------------------------------------------------------------
call :cecho "  说明：SmartScreen 与智能应用控制等可直接于安全中心手动开关，本脚本不干预。" "  Note: SmartScreen & Smart App Control can be toggled manually in Settings."
echo ----------------------------------------------------------------------------
call :cecho "  [1] 关闭WD服务" "  [1] Disable Windows Defender"
call :cecho "  [2] 恢复WD服务" "  [2] Restore Windows Defender"
call :cecho "  [A] 进入安全模式" "  [A] Enter Safe Mode"
call :cecho "  [R] 进入正常启动" "  [R] Enter Normal Boot"
if /i "!UI_LANG!"=="EN" (
    echo   [L] 中文
) else (
    echo   [L] English
)
call :cecho "  [0] 退出" "  [0] Exit"
echo ============================================================================
echo.
call :ask_line CHOICE "请输入选项编号并回车 [1 / 2 / A / R / L / 0]: " "Enter option and press Enter [1 / 2 / A / R / L / 0]: "

if /i "!CHOICE!"=="0" (
    call :restore_cp
    exit /b 0
)
if /i "!CHOICE!"=="1" goto :action_disable_wd
if /i "!CHOICE!"=="2" goto :action_restore_wd
if /i "!CHOICE!"=="A" goto :action_safemode
if /i "!CHOICE!"=="R" goto :action_normalmode
if /i "!CHOICE!"=="L" goto :toggle_lang
set /a "BAD_INPUT+=1"
if !BAD_INPUT! geq 10 (
    echo.
    call :cecho "[提示] 连续 !BAD_INPUT! 次未收到有效选项，可能处于非交互环境或输入已结束，脚本退出。" "[Notice] No valid option after !BAD_INPUT! attempts (non-interactive or EOF). Exiting."
    call :restore_cp
    exit /b 1
)
goto :menu

:toggle_lang
set "BAD_INPUT=0"
if /i "!UI_LANG!"=="EN" (
    set "UI_LANG=CN"
) else (
    set "UI_LANG=EN"
)
goto :menu

:: ============================================================================
:: 工具函数：语言输出 / 输入清理 / 读 DWORD / 探测 BCD safeboot
:: ============================================================================
:restore_cp
if defined _OLDCP %SystemRoot%\System32\chcp.com %_OLDCP% <nul >nul 2>&1
exit /b 0

:cecho
if /i "!UI_LANG!"=="EN" (
    set "_MSG=%~2"
) else (
    set "_MSG=%~1"
)
echo(!_MSG!
exit /b 0

:tstr
if /i "!UI_LANG!"=="EN" (
    set "%~1=%~3"
) else (
    set "%~1=%~2"
)
exit /b 0

:ask_line
if /i "!UI_LANG!"=="EN" (
    set "_PMT=%~3"
) else (
    set "_PMT=%~2"
)
set "%~1="
set /p "%~1=!_PMT!"
call :sanitize_var %~1
exit /b 0

:arm_safemode
set "SB_ARM_OK=1"
bcdedit.exe /set "{current}" safeboot minimal >nul 2>&1
if errorlevel 1 set "SB_ARM_OK=0"
call :has_safeboot_bcd SB_CHK
if "!SB_CHK!"=="0" set "SB_ARM_OK=0"
if "!SB_ARM_OK!"=="0" (
    call :cecho "%~1" "%~2"
    pause
    exit /b 1
)
exit /b 0

:sanitize_var
if defined %~1 set "%~1=!%~1: =!"
if defined %~1 set "%~1=!%~1:	=!"
if defined %~1 set "%~1=!%~1:　=!"
exit /b 0

:read_dword
set "%~3=UNSET"
for /f "tokens=3" %%A in ('reg.exe query "%~1" /v "%~2" 2^>nul ^| findstr.exe /i /r /c:"^[ 	]*%~2[ 	][ 	]*REG_DWORD"') do (
    set /a "%~3=%%A" 2>nul
)
exit /b 0

:has_safeboot_bcd
set "%~1=0"
bcdedit.exe /enum "{current}" 2>nul | findstr.exe /i /r /c:"^safeboot[ 	]" /c:"^[ 	][ 	]*safeboot[ 	]" >nul && set "%~1=1"
exit /b 0

:: ============================================================================
:: 实时读取当前状态
:: ============================================================================
:refresh_status
call :read_dword "HKLM\SYSTEM\CurrentControlSet\Services\WinDefend" "Start" WD_START
call :read_dword "HKLM\SYSTEM\CurrentControlSet\Services\WdFilter" "Start" WF_START
call :tstr ST_CORE "[已开启] [WinDefend=!WD_START!, WdFilter=!WF_START!]" "[Enabled] [WinDefend=!WD_START!, WdFilter=!WF_START!]"
if "!WD_START!"=="4" if "!WF_START!"=="4" call :tstr ST_CORE "[已关闭] [Start=4]" "[Disabled] [Start=4]"

call :read_dword "%DEFPOL%\Real-Time Protection" "DisableRealtimeMonitoring" RTP_DIS
if "!RTP_DIS!"=="1" (
    call :tstr ST_RTP "[已关闭]" "[Disabled]"
) else (
    call :tstr ST_RTP "[未限制/默认开启]" "[Unrestricted / Default On]"
)

call :read_dword "%DEFPOL%\Windows Defender Exploit Guard\Controlled Folder Access" "EnableControlledFolderAccess" CFA_VAL
call :tstr ST_CFA "[未策略限制]" "[Not Configured]"
if "!CFA_VAL!"=="0" call :tstr ST_CFA "[已关闭] [策略禁用]" "[Disabled] [Policy Off]"
if "!CFA_VAL!"=="1" call :tstr ST_CFA "[已启用] [策略阻止]" "[Enabled] [Block Mode]"
if "!CFA_VAL!"=="2" call :tstr ST_CFA "[已启用] [仅审核]" "[Enabled] [Audit Mode]"

call :read_dword "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-Windows Defender/Operational" "Enabled" ETW_OP
call :read_dword "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-Windows Defender/WHC" "Enabled" ETW_WHC
call :tstr ST_ETW "[已开启/部分开启]" "[Enabled / Partial]"
if "!ETW_OP!"=="0" if "!ETW_WHC!"=="0" call :tstr ST_ETW "[已关闭]" "[Disabled]"

call :read_dword "%DEFPOL%\UX Configuration" "Notification_Suppress" NOTIF_SUP
call :read_dword "%SCPOL%\Systray" "HideSystray" HS_VAL
call :tstr HS_STR "托盘显示" "Tray Visible"
if "!HS_VAL!"=="1" call :tstr HS_STR "托盘隐藏" "Tray Hidden"
if "!NOTIF_SUP!"=="1" (
    call :tstr ST_NOTIF "[已抑制弹窗 / !HS_STR!]" "[Suppressed / !HS_STR!]"
) else (
    call :tstr ST_NOTIF "[正常允许弹窗 / !HS_STR!]" "[Allowed / !HS_STR!]"
)
exit /b 0

:: ============================================================================
:: [1] 关闭 WD 服务（默认在安全模式进行；若核心服务驱动均已停用则可在正常模式同步）
:: ============================================================================
:action_disable_wd
set "BAD_INPUT=0"
echo.
if "!IN_SAFEMODE!"=="1" goto :disable_in_safemode

set "CAN_DIRECT=1"
for %%S in (WinDefend WdFilter MpDefenderCoreService) do (
    reg.exe query "HKLM\SYSTEM\CurrentControlSet\Services\%%S" >nul 2>&1
    if !errorlevel! equ 0 (
        call :read_dword "HKLM\SYSTEM\CurrentControlSet\Services\%%S" "Start" TMP_ST
        if not "!TMP_ST!"=="4" set "CAN_DIRECT=0"
        sc.exe query %%S 2>nul | findstr.exe /r /c:"1  *STOPPED" >nul || set "CAN_DIRECT=0"
    )
)

if "!CAN_DIRECT!"=="1" (
    call :cecho "[正常模式] 检测到核心服务与驱动均已禁用且未运行，正在直接同步全部屏蔽项..." "[Normal Mode] Core services and drivers are already disabled and stopped. Syncing all policies..."
    call :apply_disable_all
    echo.
    call :cecho "==================== 关闭操作结果探测 ====================" "==================== Disable Result Probe ===================="
    call :probe_services_disable
    call :probe_policies_disable
    echo ==========================================================
    echo.
    call :ask_line RB "请核对以上状态。输入 Y 并按回车立即重启 [直接回车或输入其他返回菜单]: " "Verify status above. Enter Y to reboot now [or Enter to return]: "
    if /i "!RB!"=="Y" call :do_reboot
    goto :menu
)

:disable_enter_safemode
call :cecho "[提示] 当前处于正常启动模式，WD 核心服务或 WdFilter 驱动正在运行或未彻底禁用。" "[Notice] Running in Normal Mode; WinDefend or WdFilter is active or not fully disabled."
call :cecho "       彻底关闭 WD 核心服务与驱动需要在【安全模式】下进行。" "       Disabling core Defender services and drivers requires booting into Safe Mode."
call :cecho "       [提醒] 最小安全模式下可能需要输入账户密码而非 PIN 码；若开启 BitLocker 请先确认恢复密钥。" "       [Reminder] Minimal Safe Mode may require your account password instead of PIN; back up BitLocker recovery key if enabled."
echo.
call :ask_line CONFIRM "是否现在就设置安全模式、提前禁用计划任务并重启？[输入 Y 按回车确认 / 其他回车返回菜单]: " "Configure Safe Mode, disable Defender tasks, and reboot now? [Y + Enter to confirm / other to cancel]: "
if /i not "!CONFIRM!"=="Y" goto :menu

echo.
call :arm_safemode "[错误] bcdedit 设置安全模式失败，已取消操作与重启！请检查引导配置或手动进入安全模式。" "[Error] bcdedit failed to set Safe Mode. Aborted operation and reboot. Check boot config or enter Safe Mode manually."
if errorlevel 1 goto :menu
call :cecho "正在提前禁用 Defender 计划任务（因安全模式不运行任务计划服务）..." "Disabling Defender scheduled tasks in advance (Task Scheduler is inactive in Safe Mode)..."
call :set_defender_tasks DISABLE
echo.
call :cecho "[已设置] 下次启动将进入最小安全模式。" "[Configured] Next boot will enter Minimal Safe Mode."
call :cecho "         进入安全模式桌面后，请再次运行本脚本并选择 [1]！" "         Once on the Safe Mode desktop, run this script again and select [1]."
call :do_reboot
goto :menu

:disable_in_safemode
call :cecho "[安全模式] 正在彻底关闭 WD 核心服务、各项防护开关、计划任务与日志..." "[Safe Mode] Disabling WD core services, protection policies, scheduled tasks, and event logs..."
call :apply_disable_all
bcdedit.exe /deletevalue "{current}" safeboot >nul 2>&1
call :has_safeboot_bcd SB_LEFT

echo.
call :cecho "==================== 关闭操作结果探测 ====================" "==================== Disable Result Probe ===================="
call :probe_services_disable
call :probe_policies_disable
if "!SB_LEFT!"=="0" (
    call :cecho "  - 安全模式引导项 [safeboot] : 已清除，下次重启回到正常桌面" "  - Safe Mode Boot Flag [safeboot] : Cleared; next reboot returns to normal desktop"
) else (
    call :cecho "  - 安全模式引导项 [safeboot] : [警告] 未能自动清除，重启前请手动运行 [R] 或检查 BCD" "  - Safe Mode Boot Flag [safeboot] : [Warning] Failed to clear automatically; run [R] or check BCD before rebooting"
)
echo ==========================================================
echo.
call :ask_line RB "请核对以上状态。输入 Y 并按回车立即重启 [直接回车或输入其他返回菜单]: " "Verify status above. Enter Y to reboot now [or Enter to return]: "
if /i "!RB!"=="Y" call :do_reboot
goto :menu

:: ============================================================================
:: [2] 恢复 WD 服务
:: ============================================================================
:action_restore_wd
set "BAD_INPUT=0"
echo.
call :cecho "正在恢复 WD 核心服务、驱动、计划任务、ETW 日志、托盘与通知..." "Restoring WD core services, drivers, scheduled tasks, ETW logs, tray icon, and notifications..."

reg.exe delete "%DEFPOL%" /f >nul 2>&1
reg.exe add "%DEFLOC%" /v DisableAntiSpyware /t REG_DWORD /d 0 /f >nul 2>&1
reg.exe add "%DEFLOC%" /v DisableAntiVirus /t REG_DWORD /d 0 /f >nul 2>&1

for %%E in (MsMpEng.exe MpDefenderCoreService.exe NisSrv.exe ConfigSecurityPolicy.exe MpCmdRun.exe MpCopyAccelerator.exe MpDlpCmd.exe MpDlpService.exe) do (
    reg.exe delete "%IFEO%\%%E" /v Debugger /f >nul 2>&1
)

reg.exe add "HKLM\SYSTEM\CurrentControlSet\Services\WinDefend" /v Start /t REG_DWORD /d 2 /f >nul 2>&1
reg.exe add "HKLM\SYSTEM\CurrentControlSet\Services\WdFilter" /v Start /t REG_DWORD /d 0 /f >nul 2>&1
reg.exe add "HKLM\SYSTEM\CurrentControlSet\Services\WdBoot" /v Start /t REG_DWORD /d 0 /f >nul 2>&1
reg.exe add "HKLM\SYSTEM\CurrentControlSet\Services\WdNisSvc" /v Start /t REG_DWORD /d 3 /f >nul 2>&1
reg.exe add "HKLM\SYSTEM\CurrentControlSet\Services\WdNisDrv" /v Start /t REG_DWORD /d 3 /f >nul 2>&1
reg.exe query "HKLM\SYSTEM\CurrentControlSet\Services\MDCoreSvc" >nul 2>&1 && reg.exe add "HKLM\SYSTEM\CurrentControlSet\Services\MDCoreSvc" /v Start /t REG_DWORD /d 2 /f >nul 2>&1
reg.exe query "HKLM\SYSTEM\CurrentControlSet\Services\MpDefenderCoreService" >nul 2>&1 && reg.exe add "HKLM\SYSTEM\CurrentControlSet\Services\MpDefenderCoreService" /v Start /t REG_DWORD /d 2 /f >nul 2>&1
reg.exe query "HKLM\SYSTEM\CurrentControlSet\Services\Sense" >nul 2>&1 && reg.exe add "HKLM\SYSTEM\CurrentControlSet\Services\Sense" /v Start /t REG_DWORD /d 3 /f >nul 2>&1

call :set_etw_logging 1

sc.exe query Schedule 2>nul | findstr.exe /r /c:"4  *RUNNING" >nul && call :set_defender_tasks ENABLE

reg.exe add "HKLM\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications" /v DisableNotifications /t REG_DWORD /d 0 /f >nul 2>&1
reg.exe add "HKLM\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications" /v DisableEnhancedNotifications /t REG_DWORD /d 0 /f >nul 2>&1
reg.exe delete "%SCPOL%\Systray" /f >nul 2>&1
reg.exe query "%SCPOL%" /s 2>nul | findstr.exe /i /r /c:"[ 	]REG_" /c:"Windows Defender Security Center[\\]" >nul || reg.exe delete "%SCPOL%" /f >nul 2>&1

set "SB_LEFT=0"
if "!IN_SAFEMODE!"=="1" (
    bcdedit.exe /deletevalue "{current}" safeboot >nul 2>&1
    call :has_safeboot_bcd SB_LEFT
)

echo.
call :cecho "==================== 恢复操作结果探测 ====================" "==================== Restore Result Probe ===================="
call :probe_services_restore
call :probe_policies_restore
if "!IN_SAFEMODE!"=="1" (
    if "!SB_LEFT!"=="0" (
        call :cecho "  - 安全模式引导项 [safeboot] : 已清除，下次重启回到正常桌面" "  - Safe Mode Boot Flag [safeboot] : Cleared; next reboot returns to normal desktop"
    ) else (
        call :cecho "  - 安全模式引导项 [safeboot] : [警告] 未能清除，请手动运行 [R]" "  - Safe Mode Boot Flag [safeboot] : [Warning] Failed to clear; please run [R] manually"
    )
)
echo ==========================================================
echo.
call :ask_line RB "请核对以上状态。输入 Y 并按回车立即重启使服务生效 [直接回车或输入其他返回菜单]: " "Verify status above. Enter Y to reboot now for services to take effect [or Enter to return]: "
if /i "!RB!"=="Y" call :do_reboot
goto :menu

:: ============================================================================
:: [A] 进入安全模式 / [R] 进入正常启动
:: ============================================================================
:action_safemode
set "BAD_INPUT=0"
echo.
if "!IN_SAFEMODE!"=="1" call :cecho "[提示] 当前已处于安全模式。" "[Notice] Already running in Safe Mode."
call :cecho "[提醒] 最小安全模式下可能需要输入账户密码而非 PIN 码；若开启 BitLocker 请先确认恢复密钥。" "[Reminder] Minimal Safe Mode may require your account password instead of PIN; back up BitLocker recovery key if enabled."
call :ask_line CONFIRM "确定设置下次启动进入最小安全模式并重启吗？[输入 Y 按回车确认 / 其他回车返回菜单]: " "Set next boot to Minimal Safe Mode and reboot now? [Y + Enter to confirm / other to cancel]: "
if /i not "!CONFIRM!"=="Y" goto :menu

call :arm_safemode "[错误] bcdedit 设置安全模式失败，已取消重启！" "[Error] bcdedit failed to set Safe Mode. Reboot aborted."
if errorlevel 1 goto :menu
call :cecho "已设置最小安全模式，正在重启..." "Minimal Safe Mode configured. Rebooting..."
call :do_reboot
goto :menu

:action_normalmode
set "BAD_INPUT=0"
echo.
call :has_safeboot_bcd SB_CUR
if "!IN_SAFEMODE!"=="0" if "!SB_CUR!"=="0" (
    call :cecho "[提示] 当前已是正常启动模式，且 BCD 中未检测到 safeboot 引导项。" "[Notice] Already in Normal Boot Mode and no safeboot entry was found in BCD."
)
call :ask_line CONFIRM "确定清除安全模式引导项并重启回到正常启动吗？[输入 Y 按回车确认 / 其他回车返回菜单]: " "Clear Safe Mode boot flag and reboot to Normal Mode? [Y + Enter to confirm / other to cancel]: "
if /i not "!CONFIRM!"=="Y" goto :menu

bcdedit.exe /deletevalue "{current}" safeboot >nul 2>&1
call :has_safeboot_bcd SB_LEFT
if "!SB_LEFT!"=="1" (
    call :cecho "[错误] 未能清除安全模式引导项，已取消重启！请检查 BCD 权限。" "[Error] Failed to clear Safe Mode boot flag. Reboot aborted; check BCD permissions."
    pause
    goto :menu
)
call :cecho "已清除安全模式引导项，正在重启进入正常桌面..." "Safe Mode boot flag cleared. Rebooting to normal desktop..."
call :do_reboot
goto :menu

:do_reboot
shutdown.exe /r /t 2 >nul 2>&1
if %errorlevel% neq 0 (
    call :cecho "[警告] 自动重启命令执行失败，请手动重启电脑。" "[Warning] Auto-reboot command failed. Please reboot manually."
    pause
    exit /b 1
)
ping.exe -n 4 127.0.0.1 >nul
exit /b 0

:: ============================================================================
:: 内部关闭逻辑（服务 + 病毒和威胁防护全套子项 + 勒索软件防护 + ETW + 托盘与弹窗）
:: ============================================================================
:apply_disable_all
reg.exe add "%DEFPOL%" /v DisableAntiSpyware /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%" /v DisableAntiVirus /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%" /v DisableRoutinelyTakingAction /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFLOC%" /v DisableAntiSpyware /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFLOC%" /v DisableAntiVirus /t REG_DWORD /d 1 /f >nul 2>&1

:: 实时保护 + 行为监控 + IOAV + 脚本扫描 + 开发人员驱动器保护
reg.exe add "%DEFPOL%\Real-Time Protection" /v DisableRealtimeMonitoring /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Real-Time Protection" /v DisableBehaviorMonitoring /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Real-Time Protection" /v DisableOnAccessProtection /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Real-Time Protection" /v DisableIOAVProtection /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Real-Time Protection" /v DisableIntrusionPreventionSystem /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Real-Time Protection" /v DisableScanOnRealtimeEnable /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Real-Time Protection" /v DisableRawWriteNotification /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Real-Time Protection" /v DisableScriptScanning /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Real-Time Protection" /v DisableAsyncScanOnOpen /t REG_DWORD /d 1 /f >nul 2>&1

:: 各类计划与触发扫描
reg.exe add "%DEFPOL%\Scan" /v DisableHeuristics /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Scan" /v DisableArchiveScanning /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Scan" /v DisableEmailScanning /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Scan" /v DisableRemovableDriveScanning /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Scan" /v DisablePackedExeScanning /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Scan" /v DisableScanningNetworkFiles /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Scan" /v DisableScanningMappedNetworkDrivesForFullScan /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Scan" /v DisableCatchupFullScan /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Scan" /v DisableCatchupQuickScan /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Scan" /v ScheduleDay /t REG_DWORD /d 8 /f >nul 2>&1

:: 云提供的保护 + 自动提交样本
reg.exe add "%DEFPOL%\Spynet" /v DisableBlockAtFirstSeen /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\Spynet" /v SpynetReporting /t REG_DWORD /d 0 /f >nul 2>&1
reg.exe add "%DEFPOL%\Spynet" /v SubmitSamplesConsent /t REG_DWORD /d 2 /f >nul 2>&1

reg.exe add "%DEFPOL%\MpEngine" /v MpEnablePus /t REG_DWORD /d 0 /f >nul 2>&1
reg.exe add "%DEFPOL%\MpEngine" /v MpCloudBlockLevel /t REG_DWORD /d 0 /f >nul 2>&1
reg.exe add "%DEFPOL%\MpEngine" /v EnableFileHashComputation /t REG_DWORD /d 0 /f >nul 2>&1

:: 勒索软件防护 - 受控文件夹访问
reg.exe add "%DEFPOL%\Windows Defender Exploit Guard\Controlled Folder Access" /v EnableControlledFolderAccess /t REG_DWORD /d 0 /f >nul 2>&1

:: 杀毒关闭弹窗抑制与隐藏托盘图标
reg.exe add "%DEFPOL%\UX Configuration" /v Notification_Suppress /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%DEFPOL%\UX Configuration" /v SuppressRebootNotification /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "HKLM\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications" /v DisableNotifications /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "HKLM\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications" /v DisableEnhancedNotifications /t REG_DWORD /d 1 /f >nul 2>&1
reg.exe add "%SCPOL%\Systray" /v HideSystray /t REG_DWORD /d 1 /f >nul 2>&1

:: 关闭 Defender ETW 日志通道与 Autologger
call :set_etw_logging 0

:: 若任务计划服务正在运行，禁用 Defender 计划任务
sc.exe query Schedule 2>nul | findstr.exe /r /c:"4  *RUNNING" >nul && call :set_defender_tasks DISABLE

:: 进程 IFEO 屏蔽与核心服务/驱动禁用
for %%E in (MsMpEng.exe MpDefenderCoreService.exe NisSrv.exe ConfigSecurityPolicy.exe MpCmdRun.exe) do (
    reg.exe add "%IFEO%\%%E" /v Debugger /t REG_SZ /d "%SystemRoot%\System32\taskkill.exe" /f >nul 2>&1
)

for %%S in (WinDefend WdFilter WdBoot WdNisSvc WdNisDrv MDCoreSvc MpDefenderCoreService) do (
    reg.exe query "HKLM\SYSTEM\CurrentControlSet\Services\%%S" >nul 2>&1
    if !errorlevel! equ 0 (
        reg.exe add "HKLM\SYSTEM\CurrentControlSet\Services\%%S" /v Start /t REG_DWORD /d 4 /f >nul 2>&1
    )
)
exit /b 0

:set_etw_logging
set "ETW_VAL=%~1"
for %%C in (
    "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-Windows Defender/Operational"
    "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-Windows Defender/WHC"
) do (
    reg.exe query %%C >nul 2>&1 && reg.exe add %%C /v Enabled /t REG_DWORD /d !ETW_VAL! /f >nul 2>&1
)
for %%A in (
    "HKLM\SYSTEM\CurrentControlSet\Control\WMI\Autologger\DefenderApiLogger"
    "HKLM\SYSTEM\CurrentControlSet\Control\WMI\Autologger\DefenderAuditLogger"
) do (
    reg.exe query %%A >nul 2>&1 && reg.exe add %%A /v Start /t REG_DWORD /d !ETW_VAL! /f >nul 2>&1
)
exit /b 0

:set_defender_tasks
set "TASK_OP=%~1"
for %%T in (
    "\Microsoft\Windows\Windows Defender\Windows Defender Cache Maintenance"
    "\Microsoft\Windows\Windows Defender\Windows Defender Cleanup"
    "\Microsoft\Windows\Windows Defender\Windows Defender Scheduled Scan"
    "\Microsoft\Windows\Windows Defender\Windows Defender Verification"
    "\Microsoft\Windows\ExploitGuard\ExploitGuard MDM policy Refresh"
) do (
    schtasks.exe /Query /TN %%T >nul 2>&1 && schtasks.exe /Change /TN %%T /!TASK_OP! >nul 2>&1
)
exit /b 0

:: ============================================================================
:: 探测并列出结果
:: ============================================================================
:probe_services_disable
call :cecho "  [1] 核心服务与驱动探测：" "  [1] Core Services & Drivers:"
for %%S in (WinDefend WdFilter WdBoot WdNisSvc WdNisDrv MDCoreSvc MpDefenderCoreService) do (
    reg.exe query "HKLM\SYSTEM\CurrentControlSet\Services\%%S" >nul 2>&1
    if !errorlevel! equ 0 (
        call :read_dword "HKLM\SYSTEM\CurrentControlSet\Services\%%S" "Start" TMP_ST
        if "!TMP_ST!"=="4" (
            call :cecho "      [已关闭] %%S : Start=4" "      [Disabled] %%S : Start=4"
        ) else (
            call :cecho "      [未成功] %%S : Start=!TMP_ST! [期望 4]" "      [Failed]   %%S : Start=!TMP_ST! [Expected 4]"
        )
    )
)
call :cecho "  [2] 进程 IFEO 屏蔽探测：" "  [2] Process IFEO Hijack:"
for %%E in (MsMpEng.exe MpDefenderCoreService.exe NisSrv.exe ConfigSecurityPolicy.exe MpCmdRun.exe) do (
    reg.exe query "%IFEO%\%%E" /v Debugger 2>nul | findstr.exe /i /c:"%SystemRoot%\System32\taskkill.exe" >nul
    if !errorlevel! equ 0 (
        call :cecho "      [已屏蔽] %%E" "      [Blocked]   %%E"
    ) else (
        call :cecho "      [未屏蔽] %%E" "      [Unblocked] %%E"
    )
)
exit /b 0

:probe_policies_disable
call :cecho "  [3] 防护策略、计划任务与日志探测：" "  [3] Policies, Scheduled Tasks & Logs:"
call :show_pol "%DEFPOL%" "DisableAntiSpyware" "1" "策略总开关 DisableAntiSpyware" "Policy Master Switch DisableAntiSpyware"
call :show_pol "%DEFPOL%\Real-Time Protection" "DisableRealtimeMonitoring" "1" "实时保护" "Real-Time Protection"
call :show_pol "%DEFPOL%\Real-Time Protection" "DisableAsyncScanOnOpen" "1" "开发人员驱动器保护" "Dev Drive Protection"
call :show_pol "%DEFPOL%\Spynet" "SpynetReporting" "0" "云提供的保护" "Cloud-Delivered Protection"
call :show_pol "%DEFPOL%\Spynet" "SubmitSamplesConsent" "2" "自动提交样本" "Automatic Sample Submission"
call :show_pol "%DEFPOL%\Windows Defender Exploit Guard\Controlled Folder Access" "EnableControlledFolderAccess" "0" "勒索软件防护-受控文件夹访问" "Ransomware - Controlled Folder Access"
call :show_pol "%DEFPOL%\Scan" "DisableHeuristics" "1" "启发式与定时扫描" "Heuristics & Scheduled Scans"
call :show_pol "%DEFPOL%\UX Configuration" "Notification_Suppress" "1" "杀毒关闭警告弹窗抑制" "AV Warning Suppression"
call :show_pol "%SCPOL%\Systray" "HideSystray" "1" "任务栏安全中心托盘图标隐藏" "Hide Security Center Tray Icon"
call :show_pol "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-Windows Defender/Operational" "Enabled" "0" "Defender Operational 事件日志" "Defender Operational Event Log"
call :show_pol "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-Windows Defender/WHC" "Enabled" "0" "Defender WHC 事件日志" "Defender WHC Event Log"
call :probe_tasks_status DISABLE
exit /b 0

:probe_services_restore
call :cecho "  [1] 核心服务与驱动恢复探测：" "  [1] Core Services & Drivers:"
for %%S in (WinDefend WdFilter WdBoot WdNisSvc WdNisDrv MDCoreSvc MpDefenderCoreService Sense) do (
    reg.exe query "HKLM\SYSTEM\CurrentControlSet\Services\%%S" >nul 2>&1
    if !errorlevel! equ 0 (
        call :read_dword "HKLM\SYSTEM\CurrentControlSet\Services\%%S" "Start" TMP_ST
        if "!TMP_ST!"=="4" (
            call :cecho "      [仍为禁用] %%S : Start=4" "      [Still Disabled] %%S : Start=4"
        ) else (
            call :cecho "      [已恢复]   %%S : Start=!TMP_ST!" "      [Restored]       %%S : Start=!TMP_ST!"
        )
    )
)
call :cecho "  [2] 进程 IFEO 清理探测：" "  [2] Process IFEO Cleanup:"
for %%E in (MsMpEng.exe MpDefenderCoreService.exe NisSrv.exe ConfigSecurityPolicy.exe MpCmdRun.exe) do (
    reg.exe query "%IFEO%\%%E" /v Debugger >nul 2>&1
    if !errorlevel! equ 0 (
        call :cecho "      [仍有劫持] %%E" "      [Still Hijacked] %%E"
    ) else (
        call :cecho "      [已清除]   %%E" "      [Cleared]        %%E"
    )
)
exit /b 0

:probe_policies_restore
call :cecho "  [3] 组策略、计划任务与日志恢复探测：" "  [3] Policies, Scheduled Tasks & Logs:"
reg.exe query "%DEFPOL%" /s 2>nul | findstr.exe /i /r /c:"[ 	]REG_" >nul
if %errorlevel% equ 0 (
    call :cecho "      [注意]   Policies\Windows Defender 仍有残留键值" "      [Notice]   Remaining values under Policies\Windows Defender"
) else (
    call :cecho "      [已清空] Policies\Windows Defender 策略已全部清除" "      [Cleared]  Policies\Windows Defender policies removed"
)
call :read_dword "%DEFLOC%" "DisableAntiSpyware" LOC_AS
if "!LOC_AS!"=="0" (
    call :cecho "      [已恢复] DisableAntiSpyware=0" "      [Restored] DisableAntiSpyware=0"
) else (
    call :cecho "      [当前值] DisableAntiSpyware=!LOC_AS!" "      [Value]    DisableAntiSpyware=!LOC_AS!"
)
call :read_dword "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-Windows Defender/Operational" "Enabled" E_OP
call :read_dword "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-Windows Defender/WHC" "Enabled" E_WHC
if "!E_OP!:!E_WHC!"=="1:1" (
    call :cecho "      [已恢复] Defender Operational 与 WHC 事件日志已开启" "      [Restored] Defender Operational & WHC event logs enabled"
) else (
    call :cecho "      [当前值] Defender 日志 Operational=!E_OP!, WHC=!E_WHC!" "      [Value]    Defender logs Operational=!E_OP!, WHC=!E_WHC!"
)
call :read_dword "%SCPOL%\Systray" "HideSystray" HS_VAL
if "!HS_VAL!"=="UNSET" (
    call :cecho "      [已恢复] 任务栏安全中心托盘图标已恢复显示" "      [Restored] Security Center tray icon restored"
) else (
    call :cecho "      [注意]   Systray HideSystray=!HS_VAL!" "      [Notice]   Systray HideSystray=!HS_VAL!"
)
call :read_dword "HKLM\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications" "DisableNotifications" N_VAL
call :read_dword "HKLM\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications" "DisableEnhancedNotifications" NE_VAL
if "!N_VAL!:!NE_VAL!"=="0:0" (
    call :cecho "      [已恢复] 安全中心通知允许弹窗" "      [Restored] Security Center notifications allowed"
) else (
    call :cecho "      [当前值] 安全中心通知 DisableNotifications=!N_VAL!, Enhanced=!NE_VAL!" "      [Value]    Security Center notifications DisableNotifications=!N_VAL!, Enhanced=!NE_VAL!"
)
call :probe_tasks_status ENABLE
exit /b 0

:probe_tasks_status
set "EXPECT_TASK=%~1"
sc.exe query Schedule 2>nul | findstr.exe /r /c:"4  *RUNNING" >nul
if %errorlevel% neq 0 (
    call :cecho "      [提示]   任务计划服务未运行 [如当前为安全模式属正常]，无法在线查询计划任务状态" "      [Notice]   Task Scheduler service is not running [normal in Safe Mode]; skipping online task query"
    exit /b 0
)
set "TASK_CNT=0"
set "TASK_OK=1"
for %%T in (
    "\Microsoft\Windows\Windows Defender\Windows Defender Cache Maintenance"
    "\Microsoft\Windows\Windows Defender\Windows Defender Cleanup"
    "\Microsoft\Windows\Windows Defender\Windows Defender Scheduled Scan"
    "\Microsoft\Windows\Windows Defender\Windows Defender Verification"
    "\Microsoft\Windows\ExploitGuard\ExploitGuard MDM policy Refresh"
) do (
    schtasks.exe /Query /TN %%T >nul 2>&1
    if !errorlevel! equ 0 (
        set /a TASK_CNT+=1
        schtasks.exe /Query /TN %%T /FO LIST 2>nul | findstr.exe /i "Disabled 已禁用" >nul
        set "IS_DIS=!errorlevel!"
        if "!EXPECT_TASK!"=="DISABLE" (
            if not "!IS_DIS!"=="0" set "TASK_OK=0"
        ) else (
            if "!IS_DIS!"=="0" set "TASK_OK=0"
        )
    )
)
if "!TASK_CNT!"=="0" (
    call :cecho "      [提示]   未在本机发现上述 Defender 计划任务" "      [Notice]   No matching Defender scheduled tasks found"
) else if "!EXPECT_TASK!"=="DISABLE" (
    if "!TASK_OK!"=="1" (
        call :cecho "      [已关闭] !TASK_CNT! 个 Defender 计划任务均已禁用" "      [Disabled] All !TASK_CNT! Defender scheduled tasks disabled"
    ) else (
        call :cecho "      [异常]   部分 Defender 计划任务未能禁用" "      [Warning]  Some Defender scheduled tasks could not be disabled"
    )
) else (
    if "!TASK_OK!"=="1" (
        call :cecho "      [已恢复] !TASK_CNT! 个 Defender 计划任务均已启用" "      [Restored] All !TASK_CNT! Defender scheduled tasks enabled"
    ) else (
        call :cecho "      [异常]   部分 Defender 计划任务仍为禁用状态" "      [Warning]  Some Defender scheduled tasks are still disabled"
    )
)
exit /b 0

:show_pol
call :read_dword "%~1" "%~2" P_VAL
if "!P_VAL!"=="%~3" (
    call :cecho "      [已关闭] %~4" "      [Disabled] %~5"
) else (
    call :cecho "      [异常]   %~4 : 当前值=!P_VAL! [期望 %~3]" "      [Mismatch] %~5 : Value=!P_VAL! [Expected %~3]"
)
exit /b 0
