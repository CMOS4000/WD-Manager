@echo off
setlocal EnableExtensions DisableDelayedExpansion
if not defined PROCESSOR_ARCHITEW6432 goto :arch_ok
if not exist "%SystemRoot%\Sysnative\cmd.exe" goto :arch_ok
set "_WOW_SELF=%~f0"
set "_WOW_ARG=%~1"
if defined _WOW_ARG (
    "%SystemRoot%\Sysnative\cmd.exe" /d /s /c ""%%_WOW_SELF%%" "%%_WOW_ARG%%""
) else (
    "%SystemRoot%\Sysnative\cmd.exe" /d /s /c ""%%_WOW_SELF%%""
)
exit /b %errorlevel%

:arch_ok
set "_WOW_SELF="
set "_WOW_ARG="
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
powershell.exe -NoProfile -Command "try { Start-Process -FilePath \"$env:SystemRoot\System32\cmd.exe\" -ArgumentList ('/d /s /c \"\"' + $env:_SELF + '\" --elevated\"') -Verb RunAs -ErrorAction Stop } catch { exit 1 }"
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

:: 单一集中清单（关闭、重置默认、探测严格对齐）
set "SVC_DISABLE_LIST=WinDefend WdFilter WdBoot WdNisSvc WdNisDrv MDCoreSvc MpDefenderCoreService WdAiNisDrv"
:: 注：Win11 原厂默认通常保持 WdAiNisDrv 为 Start=4，恢复清单不强行将其设为 3
set "SVC_RESTORE_LIST=WinDefend:2 WdFilter:0 WdBoot:0 WdNisSvc:3 WdNisDrv:3 MDCoreSvc:2 MpDefenderCoreService:2"
set "IFEO_LIST=MsMpEng.exe MpDefenderCoreService.exe NisSrv.exe ConfigSecurityPolicy.exe MpCmdRun.exe"

set "TASK_COUNT=4"
set "TASK_1=\Microsoft\Windows\Windows Defender\Windows Defender Cache Maintenance"
set "TASK_2=\Microsoft\Windows\Windows Defender\Windows Defender Cleanup"
set "TASK_3=\Microsoft\Windows\Windows Defender\Windows Defender Scheduled Scan"
set "TASK_4=\Microsoft\Windows\Windows Defender\Windows Defender Verification"

set "POL_COUNT=40"
set "P1=%DEFPOL%|DisableAntiSpyware|1|DEL"
set "P2=%DEFPOL%|DisableAntiVirus|1|DEL"
set "P3=%DEFPOL%|DisableRoutinelyTakingAction|1|DEL"
set "P4=%DEFPOL%\Real-Time Protection|DisableRealtimeMonitoring|1|DEL"
set "P5=%DEFPOL%\Real-Time Protection|DisableBehaviorMonitoring|1|DEL"
set "P6=%DEFPOL%\Real-Time Protection|DisableOnAccessProtection|1|DEL"
set "P7=%DEFPOL%\Real-Time Protection|DisableIOAVProtection|1|DEL"
set "P8=%DEFPOL%\Real-Time Protection|DisableIntrusionPreventionSystem|1|DEL"
set "P9=%DEFPOL%\Real-Time Protection|DisableScanOnRealtimeEnable|1|DEL"
set "P10=%DEFPOL%\Real-Time Protection|DisableRawWriteNotification|1|DEL"
set "P11=%DEFPOL%\Real-Time Protection|DisableScriptScanning|1|DEL"
set "P12=%DEFPOL%\Scan|DisableHeuristics|1|DEL"
set "P13=%DEFPOL%\Scan|DisableArchiveScanning|1|DEL"
set "P14=%DEFPOL%\Scan|DisableEmailScanning|1|DEL"
set "P15=%DEFPOL%\Scan|DisableRemovableDriveScanning|1|DEL"
set "P16=%DEFPOL%\Scan|DisablePackedExeScanning|1|DEL"
set "P17=%DEFPOL%\Scan|DisableScanningNetworkFiles|1|DEL"
set "P18=%DEFPOL%\Scan|DisableScanningMappedNetworkDrivesForFullScan|1|DEL"
set "P19=%DEFPOL%\Scan|DisableCatchupFullScan|1|DEL"
set "P20=%DEFPOL%\Scan|DisableCatchupQuickScan|1|DEL"
set "P21=%DEFPOL%\Scan|ScheduleDay|8|DEL"
set "P22=%DEFPOL%\Spynet|DisableBlockAtFirstSeen|1|DEL"
set "P23=%DEFPOL%\Spynet|SpynetReporting|0|DEL"
set "P24=%DEFPOL%\Spynet|SubmitSamplesConsent|2|DEL"
set "P25=%DEFPOL%\MpEngine|MpEnablePus|0|DEL"
set "P26=%DEFPOL%\MpEngine|MpCloudBlockLevel|0|DEL"
set "P27=%DEFPOL%\MpEngine|EnableFileHashComputation|0|DEL"
set "P28=%DEFPOL%\Windows Defender Exploit Guard\Controlled Folder Access|EnableControlledFolderAccess|0|DEL"
set "P29=%DEFPOL%\UX Configuration|Notification_Suppress|1|DEL"
set "P30=%DEFPOL%\UX Configuration|SuppressRebootNotification|1|DEL"
set "P31=%SCPOL%\Systray|HideSystray|1|DEL"
set "P32=%DEFLOC%|DisableAntiSpyware|1|DEL"
set "P33=%DEFLOC%|DisableAntiVirus|1|DEL"
set "P34=%SCPOL%\Notifications|DisableNotifications|1|DEL"
set "P35=%SCPOL%\Notifications|DisableEnhancedNotifications|1|DEL"
set "P36=%DEFPOL%|ServiceKeepAlive|0|DEL"
set "P37=%DEFPOL%|AllowFastServiceStartup|0|DEL"
set "P38=%DEFPOL%|PUAProtection|0|DEL"
set "P39=%DEFPOL%\Signature Updates|DisableUpdateOnStartupWithoutEngine|1|DEL"
set "P40=%DEFPOL%\Signature Updates|DisableScanOnUpdate|1|DEL"

set "BAD_INPUT=0"
set "UI_LANG=CN"
set "REG_FAIL=0"
set "TASK_FAIL=0"
set "RESTORE_FAIL=0"

:menu
cls
set "IN_SAFEMODE=0"
if defined SAFEBOOT_OPTION set "IN_SAFEMODE=1"

call :refresh_status

echo ============================================================================
call :cecho "                  Windows Defender 快捷开关工具 v1.1.5" "                  Windows Defender Quick Toggle Tool v1.1.5"
if "!IN_SAFEMODE!"=="1" (
    call :cecho "                  [当前环境: 安全模式 !SAFEBOOT_OPTION!]" "                  [Environment: Safe Mode !SAFEBOOT_OPTION!]"
) else (
    call :cecho "                  [当前环境: 正常启动模式]" "                  [Environment: Normal Boot Mode]"
)
call :cecho "                  作者：太极 & CMOS4000" "                  Authors: 太极 & CMOS4000"
call :cecho "                  脚本遵循MIT协议开源。" "                  Open-sourced under the MIT License."
echo ============================================================================
echo.
call :cecho "  当前状态：" "  Current Status:"
call :cecho "    - 核心服务与驱动 [WinDefend/WdFilter] : !ST_CORE!" "    - Core Services & Drivers [WinDefend/WdFilter]  : !ST_CORE!"
call :cecho "    - 实时防护/云保护/样本/计划扫描       : !ST_RTP!" "    - Real-Time / Cloud / Samples / Scheduled Scans : !ST_RTP!"
call :cecho "    - 勒索软件防护 [受控文件夹访问]       : !ST_CFA!" "    - Ransomware [Controlled Folder Access]         : !ST_CFA!"
call :cecho "    - Defender 日志通道 [Operational/WHC] : !ST_ETW!" "    - Defender Event Logs [Operational/WHC]         : !ST_ETW!"
call :cecho "    - 杀毒关闭弹窗与托盘图标              : !ST_NOTIF!" "    - AV Notifications & System Tray Icon           : !ST_NOTIF!"
echo.
echo ----------------------------------------------------------------------------
call :cecho "  说明：SmartScreen 与智能应用控制等可直接于安全中心手动开关，本脚本不干预。" "  Note: SmartScreen & Smart App Control can be toggled manually in Windows Security (untouched by this script)."
echo ----------------------------------------------------------------------------
call :cecho "  [1] 关闭WD服务" "  [1] Disable Windows Defender"
call :cecho "  [2] 重置WD为默认状态" "  [2] Reset Windows Defender to Default"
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
:: 工具函数：语言输出 / 输入清理 / 注册表 / 空键裁剪 / 计划任务 XML 探测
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
call :has_safeboot_bcd _SB_PRE
if "!_SB_PRE!"=="ERR" (
    call :cecho "%~1" "%~2"
    pause
    exit /b 1
)
set "SB_ARM_OK=1"
bcdedit.exe /set "{current}" safeboot minimal >nul 2>&1
if errorlevel 1 set "SB_ARM_OK=0"
call :has_safeboot_bcd SB_CHK
if not "!SB_CHK!"=="1" set "SB_ARM_OK=0"
if "!SB_ARM_OK!"=="0" (
    if "!_SB_PRE!"=="0" (
        bcdedit.exe /deletevalue "{current}" safeboot >nul 2>&1
        call :has_safeboot_bcd _SB_RB
        if not "!_SB_RB!"=="0" call :cecho "[警告] 回滚 safeboot 失败或无法确认，重启前请运行 [R] 检查 BCD！" "[Warning] Failed to verify safeboot rollback. Run [R] to check BCD before rebooting!"
    )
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
set "_SB_RES=0"
set "_SB_LINES=0"
for /f "usebackq eol=# tokens=1" %%K in (`bcdedit.exe /enum "{current}" 2^>nul ^|^| echo __BCD_ERR__`) do (
    set "_SB_LINES=1"
    if /i "%%K"=="__BCD_ERR__" (
        set "_SB_RES=ERR"
    ) else if /i "%%K"=="safeboot" (
        if not "!_SB_RES!"=="ERR" set "_SB_RES=1"
    )
)
if "!_SB_LINES!"=="0" set "_SB_RES=ERR"
set "%~1=!_SB_RES!"
exit /b 0

:ask_reboot_after_probe
if not "%~1"=="0" (
    call :cecho "[错误] 因 BCD 中 safeboot 未清除或无法校验，已禁止自动重启！请先运行 [R] 或检查 BCD 权限。" "[Error] Auto-reboot blocked because safeboot is still set or could not be verified. Run [R] or check BCD permissions."
    pause
    exit /b 1
)
call :ask_line RB "%~2" "%~3"
if /i "!RB!"=="Y" call :do_reboot
exit /b 0

:read_svc_runstate
set "%~2=UNKNOWN"
for /f "tokens=4" %%A in ('sc.exe query "%~1" 2^>nul ^| findstr.exe /i /r /c:"^[ 	]*STATE[ 	]*:"') do (
    set "%~2=%%A"
)
exit /b 0

:report_safeboot_clear
if "%~1"=="0" (
    call :cecho "  - 安全模式引导项 [safeboot] : 已清除，下次重启回到正常桌面" "  - Safe Mode Boot Flag [safeboot] : Cleared; next reboot returns to normal desktop"
) else if "%~1"=="ERR" (
    call :cecho "  - 安全模式引导项 [safeboot] : [警告] bcdedit 读取 BCD 失败，无法确认 safeboot 是否已清除，请手动运行 [R]" "  - Safe Mode Boot Flag [safeboot] : [Warning] Failed to query BCD; verify safeboot manually or run [R]"
) else (
    call :cecho "  - 安全模式引导项 [safeboot] : [警告] 未能自动清除，重启前请手动运行 [R] 或检查 BCD" "  - Safe Mode Boot Flag [safeboot] : [Warning] Failed to clear automatically; run [R] or check BCD before rebooting"
)
exit /b 0

:ensure_safeboot_windefend
reg.exe query "HKLM\SYSTEM\CurrentControlSet\Control\SafeBoot\Minimal\WinDefend" >nul 2>&1
if errorlevel 1 reg.exe add "HKLM\SYSTEM\CurrentControlSet\Control\SafeBoot\Minimal\WinDefend" /ve /t REG_SZ /d "Service" /f >nul 2>&1
exit /b 0

:query_key_status
set "%~1=MISSING"
reg.exe query "%~2\%~3" >nul 2>&1
if not errorlevel 1 (
    set "%~1=OK"
    exit /b 0
)
reg.exe query "%~2" 2>nul | findstr.exe /i /e /c:"\%~3" >nul
if not errorlevel 1 (
    set "%~1=DENIED"
    exit /b 0
)
reg.exe query "%~2\%~3" 2>&1 | findstr.exe /i /c:"Access is denied" /c:"拒绝访问" >nul
if not errorlevel 1 set "%~1=DENIED"
exit /b 0

:is_script_ifeo
set "_IFE_DBG="
for /f "tokens=2,*" %%A in ('reg.exe query "%IFEO%\%~1" /v Debugger 2^>nul ^| findstr.exe /i /r /c:"^[ 	]*Debugger[ 	][ 	]*REG_"') do (
    set "_IFE_DBG=%%B"
)
if not defined _IFE_DBG exit /b 1
if /i "!_IFE_DBG!"=="%SystemRoot%\System32\systray.exe" exit /b 0
if /i "!_IFE_DBG!"=="%SystemRoot%\System32\taskkill.exe" exit /b 0
exit /b 1

:reg_add_dword
reg.exe add "%~1" /v "%~2" /t REG_DWORD /d %~3 /f >nul 2>&1
if not errorlevel 1 exit /b 0
call :read_dword "%~1" "%~2" _RAD_CUR
if "!_RAD_CUR!"=="%~3" exit /b 0
if not "%~4"=="" set /a "%~4+=1"
exit /b 1

:del_value_if_exists
reg.exe query "%~1" /v "%~2" >nul 2>&1
if errorlevel 1 exit /b 0
reg.exe delete "%~1" /v "%~2" /f >nul 2>&1
if errorlevel 1 (
    if not "%~3"=="" set /a "%~3+=1"
    exit /b 1
)
exit /b 0

:prune_key_if_empty
reg.exe query "%~1" >nul 2>&1
if errorlevel 1 exit /b 0
reg.exe query "%~1" 2>nul | findstr.exe /i /r /c:"[ 	]REG_" /c:"^HKEY_" >nul
if not errorlevel 1 exit /b 0
reg.exe delete "%~1" /f >nul 2>&1
if errorlevel 1 (
    if not "%~2"=="" set /a "%~2+=1"
    exit /b 1
)
exit /b 0

:prune_empty_policy_keys
for %%K in (
    "%DEFPOL%\Real-Time Protection"
    "%DEFPOL%\Scan"
    "%DEFPOL%\Signature Updates"
    "%DEFPOL%\Spynet"
    "%DEFPOL%\MpEngine"
    "%DEFPOL%\Windows Defender Exploit Guard\Controlled Folder Access"
    "%DEFPOL%\Windows Defender Exploit Guard"
    "%DEFPOL%\UX Configuration"
    "%DEFPOL%"
    "%SCPOL%\Systray"
    "%SCPOL%\Notifications"
    "%SCPOL%"
) do call :prune_key_if_empty %%K %~1
exit /b 0

:task_state
set "%~1=MISSING"
schtasks.exe /Query /TN "%~2" >nul 2>&1
if errorlevel 1 exit /b 0
set "_TS_IN="
set "_TS_DIS=0"
set "_TS_GOT=0"
for /f "usebackq delims=" %%L in (`schtasks.exe /Query /TN "%~2" /XML 2^>nul`) do (
    set "_TS_GOT=1"
    set "_TS_L=%%L"
    if "!_TS_L:<Settings>=!" neq "!_TS_L!" set "_TS_IN=1"
    if defined _TS_IN if "!_TS_L:<Enabled>false</Enabled>=!" neq "!_TS_L!" set "_TS_DIS=1"
    if "!_TS_L:</Settings>=!" neq "!_TS_L!" set "_TS_IN="
)
if "!_TS_GOT!"=="0" (
    set "%~1=UNKNOWN"
) else if "!_TS_DIS!"=="1" (
    set "%~1=DISABLED"
) else (
    set "%~1=ENABLED"
)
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
call :read_dword "%SCPOL%\Notifications" "DisableNotifications" SC_NOTIF
call :read_dword "%SCPOL%\Systray" "HideSystray" HS_VAL
call :tstr HS_STR "托盘显示" "Tray Visible"
if "!HS_VAL!"=="1" call :tstr HS_STR "托盘隐藏" "Tray Hidden"
if "!NOTIF_SUP!:!SC_NOTIF!"=="1:1" (
    call :tstr ST_NOTIF "[已抑制弹窗 / !HS_STR!]" "[Suppressed / !HS_STR!]"
) else if "!NOTIF_SUP!"=="1" (
    call :tstr ST_NOTIF "[部分抑制 / !HS_STR!]" "[Partial / !HS_STR!]"
) else if "!SC_NOTIF!"=="1" (
    call :tstr ST_NOTIF "[部分抑制 / !HS_STR!]" "[Partial / !HS_STR!]"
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
for %%S in (%SVC_DISABLE_LIST%) do (
    reg.exe query "HKLM\SYSTEM\CurrentControlSet\Services\%%S" >nul 2>&1
    if !errorlevel! equ 0 (
        call :read_dword "HKLM\SYSTEM\CurrentControlSet\Services\%%S" "Start" TMP_ST
        if not "!TMP_ST!"=="4" set "CAN_DIRECT=0"
        call :read_svc_runstate "%%S" _SVC_RUN
        if /i not "!_SVC_RUN!"=="STOPPED" set "CAN_DIRECT=0"
    )
)

if "!CAN_DIRECT!"=="1" (
    call :cecho "[正常模式] 检测到核心服务与驱动均已禁用且未运行，正在直接同步全部屏蔽项..." "[Normal Mode] Core services and drivers are already disabled and stopped. Syncing all policies..."
    call :apply_disable_all
    call :has_safeboot_bcd SB_DIR
    echo.
    call :cecho "==================== 关闭操作结果探测 ====================" "==================== Disable Result Probe ===================="
    call :probe_services_disable
    call :probe_policies_disable
    if not "!SB_DIR!"=="0" call :cecho "  - 安全模式引导项 [safeboot] : [警告] 检测到 BCD 中仍存在 safeboot 或读取失败，请先运行 [R] 处理后再重启" "  - Safe Mode Boot Flag [safeboot] : [Warning] safeboot is active or unreadable in BCD; run [R] before rebooting"
    echo ==========================================================
    echo.
    call :ask_reboot_after_probe "!SB_DIR!" "请核对以上状态。输入 Y 并按回车立即重启 [直接回车或输入其他返回菜单]: " "Verify status above. Enter Y to reboot now [or Enter to return]: "
    goto :menu
)

call :cecho "[提示] 当前处于正常启动模式，WD 核心服务或 WdFilter 驱动正在运行或未彻底禁用。" "[Notice] Running in Normal Mode; core Defender services or drivers are active or not fully disabled."
call :cecho "       彻底关闭 WD 核心服务与驱动需要在【安全模式】下进行。" "       Disabling core Defender services and drivers requires booting into Safe Mode."
call :read_dword "%DEFLOC%\Features" "TamperProtection" TP_VAL
if not "!TP_VAL!"=="UNSET" (
    set /a "_TP_BIT=!TP_VAL! & 1" 2>nul
    if "!_TP_BIT!"=="1" (
        call :cecho "       [提示] 检测到篡改防护已启用（TamperProtection=!TP_VAL!），进入安全模式后可脱离驱动锁写入。" "       [Notice] Tamper Protection appears active (TamperProtection=!TP_VAL!); Safe Mode avoids driver locks."
    )
)
call :cecho "       [提醒] 最小安全模式下可能需要输入账户密码而非 PIN 码；若开启 BitLocker 请先确认恢复密钥。" "       [Reminder] Minimal Safe Mode may require your account password instead of PIN; back up BitLocker recovery key if enabled."
echo.
call :ask_line CONFIRM "是否现在就设置安全模式、提前禁用计划任务并重启？[输入 Y 按回车确认 / 其他回车返回菜单]: " "Configure Safe Mode, disable Defender tasks, and reboot now? [Y + Enter to confirm / other to cancel]: "
if /i not "!CONFIRM!"=="Y" goto :menu

echo.
call :arm_safemode "[错误] bcdedit 设置安全模式失败，已取消操作与重启！请检查引导配置或手动进入安全模式。" "[Error] bcdedit failed to set Safe Mode. Aborted operation and reboot. Check boot config or enter Safe Mode manually."
if errorlevel 1 goto :menu
reg.exe delete "HKLM\SYSTEM\CurrentControlSet\Control\SafeBoot\Minimal\WinDefend" /f >nul 2>&1
set "TASK_FAIL=0"
call :cecho "正在提前禁用 Defender 计划任务（因安全模式不运行任务计划服务）..." "Disabling Defender scheduled tasks in advance (Task Scheduler is inactive in Safe Mode)..."
call :set_defender_tasks DISABLE TASK_FAIL
echo.
call :cecho "[已设置] 下次启动将进入最小安全模式。" "[Configured] Next boot will enter Minimal Safe Mode."
if !TASK_FAIL! gtr 0 call :cecho "[警告]   部分 Defender 计划任务禁用失败，进入安全模式完成关闭后可再检查。" "[Warning]  Some Defender scheduled tasks failed to disable; re-check after completing disablement in Safe Mode."
call :cecho "         进入安全模式桌面后，请再次运行本脚本并选择 [1]！" "         Once on the Safe Mode desktop, run this script again and select [1]."
call :do_reboot
if errorlevel 1 call :cecho "[提醒] BCD 中 safeboot 仍生效，下次手动重启会进入安全模式；如需取消请先运行 [R]。" "[Reminder] safeboot remains armed in BCD; next manual reboot enters Safe Mode. Run [R] to cancel."
goto :menu

:disable_in_safemode
call :cecho "[安全模式] 正在彻底关闭 WD 核心服务、各项防护开关与日志..." "[Safe Mode] Disabling WD core services, protection policies, and event logs..."
call :apply_disable_all
call :ensure_safeboot_windefend
bcdedit.exe /deletevalue "{current}" safeboot >nul 2>&1
call :has_safeboot_bcd SB_LEFT

echo.
call :cecho "==================== 关闭操作结果探测 ====================" "==================== Disable Result Probe ===================="
call :probe_services_disable
call :probe_policies_disable
call :report_safeboot_clear "!SB_LEFT!"
echo ==========================================================
echo.
call :ask_reboot_after_probe "!SB_LEFT!" "请核对以上状态。输入 Y 并按回车立即重启 [直接回车或输入其他返回菜单]: " "Verify status above. Enter Y to reboot now [or Enter to return]: "
goto :menu

:: ============================================================================
:: [2] 重置 WD 为默认状态（清除脚本管理项并按默认目标重置服务、日志与任务）
:: ============================================================================
:action_restore_wd
set "BAD_INPUT=0"
set "RESTORE_FAIL=0"
echo.
call :cecho "正在重置 WD 核心服务、驱动、计划任务、ETW 日志、托盘与通知为默认状态..." "Resetting WD core services, drivers, scheduled tasks, ETW logs, tray icon, and notifications to default..."

for /l %%I in (1,1,!POL_COUNT!) do call :pol_restore_item %%I
for %%N in (DisableNotifications DisableEnhancedNotifications) do (
    call :read_dword "HKLM\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications" "%%N" _OLD_N
    if "!_OLD_N!"=="1" call :del_value_if_exists "HKLM\SOFTWARE\Microsoft\Windows Defender Security Center\Notifications" "%%N" RESTORE_FAIL
)
call :prune_empty_policy_keys RESTORE_FAIL

for %%E in (%IFEO_LIST%) do (
    call :is_script_ifeo "%%E"
    if !errorlevel! equ 0 (
        call :del_value_if_exists "%IFEO%\%%E" "Debugger" RESTORE_FAIL
        call :prune_key_if_empty "%IFEO%\%%E" RESTORE_FAIL
    )
)

for %%P in (%SVC_RESTORE_LIST%) do (
    for /f "tokens=1,2 delims=:" %%U in ("%%P") do (
        reg.exe query "HKLM\SYSTEM\CurrentControlSet\Services\%%U" >nul 2>&1
        if !errorlevel! equ 0 (
            call :reg_add_dword "HKLM\SYSTEM\CurrentControlSet\Services\%%U" "Start" "%%V" RESTORE_FAIL
        )
    )
)

call :set_etw_logging 1 RESTORE_FAIL
call :ensure_safeboot_windefend

sc.exe query Schedule 2>nul | findstr.exe /r /c:"4  *RUNNING" >nul && call :set_defender_tasks ENABLE RESTORE_FAIL

call :has_safeboot_bcd _SB_PRE_R
set "SB_LEFT=0"
set "SB_SHOW=0"
if "!IN_SAFEMODE!"=="1" set "SB_SHOW=1"
if not "!_SB_PRE_R!"=="0" set "SB_SHOW=1"
if "!SB_SHOW!"=="1" (
    bcdedit.exe /deletevalue "{current}" safeboot >nul 2>&1
    call :has_safeboot_bcd SB_LEFT
)

echo.
call :cecho "==================== 重置默认操作结果探测 ====================" "==================== Reset-to-Default Probe ===================="
call :probe_services_restore
call :probe_policies_restore
if "!SB_SHOW!"=="1" call :report_safeboot_clear "!SB_LEFT!"
echo ==========================================================
echo.
call :ask_reboot_after_probe "!SB_LEFT!" "请核对以上状态。输入 Y 并按回车立即重启使服务生效 [直接回车或输入其他返回菜单]: " "Verify status above. Enter Y to reboot now for services to take effect [or Enter to return]: "
goto :menu

:pol_restore_item
set "_PDEF=!P%~1!"
for /f "tokens=1-4 delims=|" %%A in ("!_PDEF!") do (
    if /i "%%D"=="DEL" (
        call :del_value_if_exists "%%A" "%%B" RESTORE_FAIL
    ) else (
        call :reg_add_dword "%%A" "%%B" "%%D" RESTORE_FAIL
    )
)
exit /b 0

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
if errorlevel 1 call :cecho "[提醒] BCD 中 safeboot 仍生效，下次手动重启会进入安全模式；如需取消请先运行 [R]。" "[Reminder] safeboot remains armed in BCD; next manual reboot enters Safe Mode. Run [R] to cancel."
goto :menu

:action_normalmode
set "BAD_INPUT=0"
echo.
call :has_safeboot_bcd SB_CUR
if "!SB_CUR!"=="ERR" (
    call :cecho "[警告] 无法读取当前 BCD（bcdedit 查询失败），以下操作将尝试清除 safeboot 并重新校验。" "[Warning] Failed to query BCD via bcdedit; proceeding will attempt removal and re-check."
) else if "!IN_SAFEMODE!"=="0" if "!SB_CUR!"=="0" (
    call :cecho "[提示] 当前已是正常启动模式，且 BCD 中未检测到 safeboot 引导项。" "[Notice] Already in Normal Boot Mode and no safeboot entry was found in BCD."
)
call :ask_line CONFIRM "确定清除安全模式引导项并重启回到正常启动吗？[输入 Y 按回车确认 / 其他回车返回菜单]: " "Clear Safe Mode boot flag and reboot to Normal Mode? [Y + Enter to confirm / other to cancel]: "
if /i not "!CONFIRM!"=="Y" goto :menu

bcdedit.exe /deletevalue "{current}" safeboot >nul 2>&1
call :has_safeboot_bcd SB_LEFT
if not "!SB_LEFT!"=="0" (
    if "!SB_LEFT!"=="ERR" (
        call :cecho "[错误] bcdedit 读取或校验 BCD 失败，已取消自动重启！请检查 BCD 权限。" "[Error] bcdedit failed to read or verify BCD. Auto-reboot aborted; check BCD permissions."
    ) else (
        call :cecho "[错误] 未能清除安全模式引导项，已取消重启！请检查 BCD 权限。" "[Error] Failed to clear Safe Mode boot flag. Reboot aborted; check BCD permissions."
    )
    pause
    goto :menu
)
call :ensure_safeboot_windefend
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
set "REG_FAIL=0"
set "TASK_FAIL=0"

for /l %%I in (1,1,!POL_COUNT!) do call :pol_disable_item %%I

:: 关闭 Defender ETW 日志通道与 Autologger
call :set_etw_logging 0 REG_FAIL

:: 若任务计划服务正在运行，禁用 Defender 计划任务
sc.exe query Schedule 2>nul | findstr.exe /r /c:"4  *RUNNING" >nul && call :set_defender_tasks DISABLE TASK_FAIL

:: 进程 IFEO 屏蔽（优先选用 GUI 无窗口存根 systray.exe，避免闪黑框）与核心服务/驱动禁用
set "_IFEO_DBG=%SystemRoot%\System32\systray.exe"
if not exist "!_IFEO_DBG!" set "_IFEO_DBG=%SystemRoot%\System32\taskkill.exe"
for %%E in (%IFEO_LIST%) do (
    reg.exe add "%IFEO%\%%E" /v Debugger /t REG_SZ /d "!_IFEO_DBG!" /f >nul 2>&1
    if errorlevel 1 set /a "REG_FAIL+=1"
)

for %%S in (%SVC_DISABLE_LIST%) do (
    reg.exe query "HKLM\SYSTEM\CurrentControlSet\Services\%%S" >nul 2>&1
    if !errorlevel! equ 0 (
        call :reg_add_dword "HKLM\SYSTEM\CurrentControlSet\Services\%%S" "Start" "4" REG_FAIL
    )
)
exit /b 0

:pol_disable_item
set "_PDEF=!P%~1!"
for /f "tokens=1-4 delims=|" %%A in ("!_PDEF!") do (
    call :reg_add_dword "%%A" "%%B" "%%C" REG_FAIL
)
exit /b 0

:set_etw_logging
set "ETW_VAL=%~1"
set "ETW_ERR_VAR=%~2"
set "_ETW_PAR=HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels"
for %%C in (
    "Microsoft-Windows-Windows Defender/Operational"
    "Microsoft-Windows-Windows Defender/WHC"
) do (
    call :query_key_status _QST "!_ETW_PAR!" "%%~C"
    if "!_QST!"=="OK" (
        call :reg_add_dword "!_ETW_PAR!\%%~C" "Enabled" "!ETW_VAL!" !ETW_ERR_VAR!
    ) else if "!_QST!"=="DENIED" (
        if defined ETW_ERR_VAR set /a "!ETW_ERR_VAR!+=1"
    )
)
set "_AG_PAR=HKLM\SYSTEM\CurrentControlSet\Control\WMI\Autologger"
for %%A in (DefenderApiLogger DefenderAuditLogger) do (
    call :query_key_status _QST "!_AG_PAR!" "%%A"
    if "!_QST!"=="OK" (
        call :reg_add_dword "!_AG_PAR!\%%A" "Start" "!ETW_VAL!" !ETW_ERR_VAR!
    ) else if "!_QST!"=="DENIED" (
        if defined ETW_ERR_VAR set /a "!ETW_ERR_VAR!+=1"
    )
)
exit /b 0

:set_defender_tasks
set "TASK_OP=%~1"
set "TASK_ERR_VAR=%~2"
for /l %%I in (1,1,!TASK_COUNT!) do call :task_exec %%I
exit /b 0

:task_exec
set "_TNAME=!TASK_%~1!"
schtasks.exe /Query /TN "!_TNAME!" >nul 2>&1
if !errorlevel! equ 0 (
    schtasks.exe /Change /TN "!_TNAME!" /!TASK_OP! >nul 2>&1
    if errorlevel 1 if defined TASK_ERR_VAR set /a "!TASK_ERR_VAR!+=1"
)
exit /b 0

:: ============================================================================
:: 探测并列出结果
:: ============================================================================
:probe_services_disable
set "SVC_MIS=0"
set "SVC_PEND=0"
set "IFEO_MIS=0"
call :cecho "  [1] 核心服务与驱动探测：" "  [1] Core Services & Drivers:"
for %%S in (%SVC_DISABLE_LIST%) do (
    reg.exe query "HKLM\SYSTEM\CurrentControlSet\Services\%%S" >nul 2>&1
    if !errorlevel! equ 0 (
        call :read_dword "HKLM\SYSTEM\CurrentControlSet\Services\%%S" "Start" TMP_ST
        call :read_svc_runstate "%%S" _SVC_RUN
        if "!TMP_ST!"=="4" (
            if /i "!_SVC_RUN!"=="STOPPED" (
                call :cecho "      [已关闭] %%S : Start=4 (STOPPED)" "      [Disabled] %%S : Start=4 (STOPPED)"
            ) else (
                set /a "SVC_PEND+=1"
                call :cecho "      [待重启] %%S : Start=4 (当前 !_SVC_RUN!，重启后生效)" "      [Pending]  %%S : Start=4 (Currently !_SVC_RUN!; reboot required)"
            )
        ) else (
            set /a "SVC_MIS+=1"
            call :cecho "      [未成功] %%S : Start=!TMP_ST! (!_SVC_RUN!) [期望 4]" "      [Failed]   %%S : Start=!TMP_ST! (!_SVC_RUN!) [Expected 4]"
        )
    )
)
call :cecho "  [2] 进程 IFEO 屏蔽探测：" "  [2] Process IFEO Hijack:"
for %%E in (%IFEO_LIST%) do (
    call :is_script_ifeo "%%E"
    if !errorlevel! equ 0 (
        call :cecho "      [已屏蔽] %%E" "      [Blocked]   %%E"
    ) else (
        set /a "IFEO_MIS+=1"
        call :cecho "      [未屏蔽] %%E" "      [Unblocked] %%E"
    )
)
exit /b 0

:probe_policies_disable
call :cecho "  [3] 防护策略、计划任务与日志探测：" "  [3] Policies, Scheduled Tasks & Logs:"
call :show_pol "%DEFPOL%" "DisableAntiSpyware" "1" "策略禁用标志 DisableAntiSpyware" "Policy Flag DisableAntiSpyware"
call :show_pol "%DEFPOL%" "ServiceKeepAlive" "0" "防自愈保活 ServiceKeepAlive" "Anti-Revive ServiceKeepAlive"
call :show_pol "%DEFPOL%\Real-Time Protection" "DisableRealtimeMonitoring" "1" "实时保护" "Real-Time Protection"
call :show_pol "%DEFPOL%\Spynet" "SpynetReporting" "0" "云提供的保护" "Cloud-Delivered Protection"
call :show_pol "%DEFPOL%\Spynet" "SubmitSamplesConsent" "2" "自动提交样本" "Automatic Sample Submission"
call :show_pol "%DEFPOL%\Windows Defender Exploit Guard\Controlled Folder Access" "EnableControlledFolderAccess" "0" "勒索软件防护-受控文件夹访问" "Ransomware - Controlled Folder Access"
call :show_pol "%DEFPOL%\Scan" "DisableHeuristics" "1" "启发式与定时扫描" "Heuristics & Scheduled Scans"
call :show_pol "%DEFPOL%\UX Configuration" "Notification_Suppress" "1" "杀毒关闭警告弹窗抑制" "AV Warning Suppression"
call :show_pol "%SCPOL%\Notifications" "DisableNotifications" "1" "安全中心通知抑制" "Security Center Notification Suppression"
call :show_pol "%SCPOL%\Systray" "HideSystray" "1" "任务栏安全中心托盘图标隐藏" "Hide Security Center Tray Icon"
set "_ETW_PAR=HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels"
call :show_etw_pol "!_ETW_PAR!" "Microsoft-Windows-Windows Defender/Operational" "Defender Operational 事件日志" "Defender Operational Event Log"
call :show_etw_pol "!_ETW_PAR!" "Microsoft-Windows-Windows Defender/WHC" "Defender WHC 事件日志" "Defender WHC Event Log"
call :verify_disable_policies
if !REG_FAIL! gtr 0 call :cecho "      [警告]   注册表写入过程有 !REG_FAIL! 项返回失败，请检查上述异常项" "      [Warning]  !REG_FAIL! registry write operation(s) returned errors; check details above"
if !TASK_FAIL! gtr 0 call :cecho "      [警告]   计划任务禁用过程有 !TASK_FAIL! 项返回失败" "      [Warning]  !TASK_FAIL! scheduled task disable operation(s) failed"
call :probe_tasks_status DISABLE
if !SVC_MIS! gtr 0 (
    if "!IN_SAFEMODE!"=="1" (
        call :cecho "      [提醒]   部分服务或驱动仍未设为 Start=4，请检查权限后重试。" "      [Notice]   Some services/drivers could not be set to Start=4; check permissions."
    ) else (
        call :cecho "      [提醒]   部分服务或驱动未完全禁用（可能受驱动锁拦截），请进入【安全模式】重新运行 [1]！" "      [Notice]   Some services/drivers failed to disable (driver locks); re-run [1] in Safe Mode!"
    )
) else if !IFEO_MIS! gtr 0 (
    call :cecho "      [提醒]   部分进程 IFEO 未成功写入，建议进入【安全模式】重新运行 [1]。" "      [Notice]   Some IFEO entries failed; re-running [1] in Safe Mode is recommended."
) else if !SVC_PEND! gtr 0 (
    call :cecho "      [提醒]   仍有核心服务或驱动在内存中运行，重启后将彻底停用。" "      [Notice]   Core services/drivers are still active in memory; reboot to finish stopping them."
)
exit /b 0

:verify_disable_policies
set "POL_CHK=0"
set "POL_MIS=0"
for /l %%I in (1,1,!POL_COUNT!) do call :verify_one_disable_pol %%I
set "_AG_PAR=HKLM\SYSTEM\CurrentControlSet\Control\WMI\Autologger"
for %%A in (DefenderApiLogger DefenderAuditLogger) do (
    call :query_key_status _QST "!_AG_PAR!" "%%A"
    if "!_QST!"=="OK" (
        set /a "POL_CHK+=1"
        call :read_dword "!_AG_PAR!\%%A" "Start" _AG_ST
        if not "!_AG_ST!"=="0" (
            set /a "POL_MIS+=1"
            call :cecho "      [异常]   %%A : Start=!_AG_ST! [期望 0]" "      [Mismatch] %%A : Start=!_AG_ST! [Expected 0]"
        )
    ) else if "!_QST!"=="DENIED" (
        set /a "POL_CHK+=1"
        set /a "POL_MIS+=1"
        call :cecho "      [受限]   %%A : 拒绝访问 [权限不足或受驱动锁拦截]" "      [Denied] %%A : Access denied [permissions or driver lock]"
    )
)
if "!POL_MIS!"=="0" (
    call :cecho "      [已校验] 全部 !POL_CHK! 项策略与 Autologger 注册表值一致（核心服务停用后生效）" "      [Verified] All !POL_CHK! policy and Autologger registry values match target (effective once core services stop)"
) else (
    call :cecho "      [警告]   共有 !POL_MIS! 项策略或 Autologger 配置未达到期望值" "      [Warning]  !POL_MIS! policy or Autologger entry value(s) did not match target"
)
exit /b 0

:verify_one_disable_pol
set "_PDEF=!P%~1!"
for /f "tokens=1-4 delims=|" %%A in ("!_PDEF!") do (
    set /a "POL_CHK+=1"
    call :read_dword "%%A" "%%B" _GOT
    if not "!_GOT!"=="%%C" (
        set /a "POL_MIS+=1"
        call :cecho "      [异常]   %%B : 当前值=!_GOT! [期望 %%C]" "      [Mismatch] %%B : Value=!_GOT! [Expected %%C]"
    )
)
exit /b 0

:probe_services_restore
set "SVC_MIS=0"
set "IFEO_MIS=0"
call :cecho "  [1] 核心服务与驱动默认态探测：" "  [1] Core Services & Drivers:"
for %%P in (%SVC_RESTORE_LIST%) do (
    for /f "tokens=1,2 delims=:" %%U in ("%%P") do (
        reg.exe query "HKLM\SYSTEM\CurrentControlSet\Services\%%U" >nul 2>&1
        if !errorlevel! equ 0 (
            call :read_dword "HKLM\SYSTEM\CurrentControlSet\Services\%%U" "Start" TMP_ST
            call :read_svc_runstate "%%U" _SVC_RUN
            if "!TMP_ST!"=="4" (
                set /a "SVC_MIS+=1"
                call :cecho "      [仍为禁用] %%U : Start=4 (!_SVC_RUN!)" "      [Still Disabled] %%U : Start=4 (!_SVC_RUN!)"
            ) else if "!TMP_ST!"=="%%V" (
                call :cecho "      [已重置]   %%U : Start=!TMP_ST! (当前 !_SVC_RUN!)" "      [Default]        %%U : Start=!TMP_ST! (Currently !_SVC_RUN!)"
            ) else (
                set /a "SVC_MIS+=1"
                call :cecho "      [异常]     %%U : Start=!TMP_ST! (!_SVC_RUN!) [期望 %%V]" "      [Mismatch]       %%U : Start=!TMP_ST! (!_SVC_RUN!) [Expected %%V]"
            )
        )
    )
)
call :cecho "  [2] 进程 IFEO 清理探测：" "  [2] Process IFEO Cleanup:"
for %%E in (%IFEO_LIST%) do (
    reg.exe query "%IFEO%\%%E" /v Debugger >nul 2>&1
    if !errorlevel! equ 0 (
        call :is_script_ifeo "%%E"
        if !errorlevel! equ 0 (
            set /a "IFEO_MIS+=1"
            call :cecho "      [仍有劫持] %%E" "      [Still Hijacked] %%E"
        ) else (
            call :cecho "      [已保留]   %%E [非本脚本 Debugger]" "      [Preserved]      %%E [Custom Debugger]"
        )
    ) else (
        call :cecho "      [已清除]   %%E" "      [Cleared]        %%E"
    )
)
exit /b 0

:probe_policies_restore
call :cecho "  [3] 组策略、计划任务与日志默认态探测：" "  [3] Policies, Scheduled Tasks & Logs:"
call :verify_restore_policies
call :read_dword "%DEFLOC%" "DisableAntiSpyware" LOC_AS
call :read_dword "%DEFLOC%" "DisableAntiVirus" LOC_AV
if "!LOC_AS!:!LOC_AV!"=="UNSET:UNSET" (
    call :cecho "      [已重置] 本地 DisableAntiSpyware / DisableAntiVirus 已清除" "      [Default]  Local DisableAntiSpyware / DisableAntiVirus cleared"
) else (
    call :cecho "      [注意]   本地 DisableAntiSpyware=!LOC_AS!, DisableAntiVirus=!LOC_AV! [期望清除]" "      [Notice]   Local DisableAntiSpyware=!LOC_AS!, DisableAntiVirus=!LOC_AV! [Expected cleared]"
)
call :read_dword "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-Windows Defender/Operational" "Enabled" E_OP
call :read_dword "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WINEVT\Channels\Microsoft-Windows-Windows Defender/WHC" "Enabled" E_WHC
if "!E_OP!:!E_WHC!"=="1:1" (
    call :cecho "      [已重置] Defender Operational 与 WHC 事件日志已开启" "      [Default]  Defender Operational & WHC event logs enabled"
) else (
    call :cecho "      [当前值] Defender 日志 Operational=!E_OP!, WHC=!E_WHC!" "      [Value]    Defender logs Operational=!E_OP!, WHC=!E_WHC!"
)
call :read_dword "%SCPOL%\Systray" "HideSystray" HS_VAL
if "!HS_VAL!"=="UNSET" (
    call :cecho "      [已重置] 任务栏安全中心托盘图标已恢复默认显示" "      [Default]  Security Center tray icon reset to default"
) else (
    call :cecho "      [注意]   Systray HideSystray=!HS_VAL!" "      [Notice]   Systray HideSystray=!HS_VAL!"
)
set "_AG_PAR=HKLM\SYSTEM\CurrentControlSet\Control\WMI\Autologger"
for %%A in (DefenderApiLogger DefenderAuditLogger) do (
    call :query_key_status _QST "!_AG_PAR!" "%%A"
    if "!_QST!"=="OK" (
        call :read_dword "!_AG_PAR!\%%A" "Start" _AG_ST
        if not "!_AG_ST!"=="1" (
            call :cecho "      [注意]   %%A : Start=!_AG_ST! [期望 1]" "      [Notice]   %%A : Start=!_AG_ST! [Expected 1]"
        )
    ) else if "!_QST!"=="DENIED" (
        call :cecho "      [受限]   %%A : 拒绝访问，未能校验默认态" "      [Denied]   %%A : Access denied during default check"
    )
)
call :read_dword "%SCPOL%\Notifications" "DisableNotifications" N_VAL
call :read_dword "%SCPOL%\Notifications" "DisableEnhancedNotifications" NE_VAL
if "!N_VAL!:!NE_VAL!"=="UNSET:UNSET" (
    call :cecho "      [已重置] 安全中心通知策略已清除 [允许弹窗]" "      [Default]  Security Center notification policies cleared [allowed]"
) else (
    call :cecho "      [注意]   安全中心通知策略仍有残留 DisableNotifications=!N_VAL!, Enhanced=!NE_VAL!" "      [Notice]   Security Center notification policies remain: DisableNotifications=!N_VAL!, Enhanced=!NE_VAL!"
)
if !RESTORE_FAIL! gtr 0 call :cecho "      [警告]   重置过程有 !RESTORE_FAIL! 项操作返回失败" "      [Warning]  !RESTORE_FAIL! reset operation(s) returned errors"
call :probe_tasks_status ENABLE
if !SVC_MIS! gtr 0 (
    call :cecho "      [提醒]   部分核心服务或驱动未能完全重置，若受驱动锁保护请尝试进入【安全模式】重新运行 [2]。" "      [Notice]   Some services/drivers failed to reset; retry [2] in Safe Mode if locked."
) else if !IFEO_MIS! gtr 0 (
    call :cecho "      [提醒]   部分 IFEO 劫持项未能清除，请尝试进入【安全模式】重新运行 [2]。" "      [Notice]   Some IFEO hijacks remain; retry [2] in Safe Mode."
) else if !RESTORE_FAIL! gtr 0 (
    call :cecho "      [提醒]   部分配置未完全写入（如受篡改防护拦截），重启或进入【安全模式】后可再运行一次 [2]。" "      [Notice]   Some reset operations failed (possibly Tamper Protection); re-run [2] after reboot or in Safe Mode."
)
exit /b 0

:verify_restore_policies
set "LEFT_DEFPOL=0"
for /l %%I in (1,1,!POL_COUNT!) do call :check_one_restore_pol %%I
if "!LEFT_DEFPOL!"=="0" (
    reg.exe query "%DEFPOL%" >nul 2>&1
    if errorlevel 1 (
        call :cecho "      [已清空] Policies\Windows Defender 策略已全部清除" "      [Cleared]  Policies\Windows Defender policies removed"
    ) else (
        call :cecho "      [已重置] 脚本管理的策略键值已全部清除（未删其他已有或受保护子键）" "      [Default]  Managed policy values cleared (other existing or protected keys untouched)"
    )
) else (
    call :cecho "      [注意]   仍有 !LEFT_DEFPOL! 项脚本写入的策略键值未清除" "      [Notice]   !LEFT_DEFPOL! script policy value(s) still remain"
)
exit /b 0

:check_one_restore_pol
set "_PDEF=!P%~1!"
for /f "tokens=1-4 delims=|" %%A in ("!_PDEF!") do (
    if /i "%%D"=="DEL" if /i not "%%A"=="%SCPOL%\Systray" if /i not "%%A"=="%SCPOL%\Notifications" if /i not "%%A"=="%DEFLOC%" (
        call :read_dword "%%A" "%%B" _R_VAL
        if not "!_R_VAL!"=="UNSET" (
            set /a "LEFT_DEFPOL+=1"
            call :cecho "      [未清]   %%B=!_R_VAL!" "      [Remain]   %%B=!_R_VAL!"
        )
    )
)
exit /b 0

:probe_tasks_status
set "EXPECT_TASK=%~1"
sc.exe query Schedule 2>nul | findstr.exe /r /c:"4  *RUNNING" >nul
if %errorlevel% neq 0 (
    call :cecho "      [提示]   任务计划服务未运行 [如当前为安全模式属正常]，无法在线查询计划任务状态" "      [Notice]   Task Scheduler service is not running [normal in Safe Mode]; skipping online task query"
    if /i "!EXPECT_TASK!"=="DISABLE" (
        call :cecho "      [提醒]   若本次经 [A] 或手动方式进入安全模式，回正常桌面后建议再运行一次 [1] 以禁用计划任务" "      [Reminder] If you entered Safe Mode via [A] or manually, run [1] once more in Normal Mode to disable tasks"
    ) else (
        call :cecho "      [提醒]   安全模式下无法启用计划任务，回到正常桌面后请再运行一次 [2] 以同步启用计划任务" "      [Reminder] Task Scheduler is inactive in Safe Mode; run [2] once more in Normal Mode to re-enable tasks"
    )
    exit /b 0
)
set "TASK_CNT=0"
set "TASK_OK=1"
for /l %%I in (1,1,!TASK_COUNT!) do call :probe_one_task %%I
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
        call :cecho "      [已重置] !TASK_CNT! 个 Defender 计划任务均已启用" "      [Default]  All !TASK_CNT! Defender scheduled tasks enabled"
    ) else (
        call :cecho "      [异常]   部分 Defender 计划任务未能确认启用（仍禁用或查询失败）" "      [Warning]  Some Defender scheduled tasks are still disabled or unverified"
    )
)
exit /b 0

:probe_one_task
set "_TNAME=!TASK_%~1!"
call :task_state _TS "!_TNAME!"
if "!_TS!"=="MISSING" exit /b 0
set /a "TASK_CNT+=1"
if /i "!EXPECT_TASK!"=="DISABLE" (
    if not "!_TS!"=="DISABLED" set "TASK_OK=0"
) else (
    if not "!_TS!"=="ENABLED" set "TASK_OK=0"
)
exit /b 0

:show_etw_pol
call :query_key_status _ETW_ST "%~1" "%~2"
if "!_ETW_ST!"=="MISSING" (
    call :cecho "      [未安装] %~3 : 日志通道键不存在 [已跳过]" "      [Absent]   %~4 : Event channel key not found [skipped]"
) else if "!_ETW_ST!"=="DENIED" (
    call :cecho "      [受限]   %~3 : 拒绝访问" "      [Denied]   %~4 : Access denied"
) else (
    call :show_pol "%~1\%~2" "Enabled" "0" "%~3" "%~4"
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
