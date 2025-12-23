@echo off
setlocal EnableDelayedExpansion

set IP_LIST=ips.txt
set OUTPUT=results.csv
set TMPFILE=%TEMP%\check_tmp.txt

echo IP,PING,SSH,TELNET,RDP > "%OUTPUT%"

for /f "usebackq delims=" %%I in ("%IP_LIST%") do (
    set IP=%%I

    set PING_STATUS=DOWN
    set SSH_STATUS=DOWN
    set TELNET_STATUS=DOWN
    set RDP_STATUS=DOWN

    REM ---------- PING ----------
    ping -n 1 -w 1000 !IP! >nul 2>&1
    if !errorlevel! == 0 set PING_STATUS=UP

    REM ---------- SSH ----------
    ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL vcshunting02@!IP! exit > "%TMPFILE%" 2>&1
    findstr /i "Permission denied" "%TMPFILE%" >nul && set SSH_STATUS=UP
    findstr /i "timed out" "%TMPFILE%" >nul && set SSH_STATUS=TIMEOUT
    findstr /i "refused" "%TMPFILE%" >nul && set SSH_STATUS=REFUSED
    findstr /i "No route" "%TMPFILE%" >nul && set SSH_STATUS=NO_ROUTE

    REM ---------- TELNET ----------
    echo quit | telnet !IP! > "%TMPFILE%" 2>&1
    findstr /i "Connected" "%TMPFILE%" >nul && set TELNET_STATUS=UP
    findstr /i "Could not open" "%TMPFILE%" >nul && set TELNET_STATUS=DOWN
    findstr /i "refused" "%TMPFILE%" >nul && set TELNET_STATUS=REFUSED

    REM ---------- RDP (TCP 3389) ----------
    powershell -command ^
        "if (Test-NetConnection -ComputerName '!IP!' -Port 3389 -InformationLevel Quiet) { exit 0 } else { exit 1 }" >nul 2>&1
    if !errorlevel! == 0 set RDP_STATUS=UP

    echo !IP!,!PING_STATUS!,!SSH_STATUS!,!TELNET_STATUS!,!RDP_STATUS! >> "%OUTPUT%"
)

del "%TMPFILE%" 2>nul
echo Done. Results written to %OUTPUT%
