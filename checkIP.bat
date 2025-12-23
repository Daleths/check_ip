@echo off
setlocal EnableDelayedExpansion

set IP_LIST=ips.txt
set OUTPUT=results.csv

echo IP,PING,SSH,TELNET > "%OUTPUT%"

for /f "usebackq delims=" %%I in ("%IP_LIST%") do (
    set IP=%%I

    set PING_STATUS=DOWN
    set SSH_STATUS=DOWN
    set TELNET_STATUS=DOWN

    REM ---------- PING ----------
    ping -n 1 -w 1000 !IP! >nul 2>&1
    if !errorlevel! == 0 set PING_STATUS=UP

    REM ---------- SSH ----------
    for /f "delims=" %%S in ('
        ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL vcshunting02@!IP! exit 2^>^&1
    ') do (
        echo %%S | findstr /i "Permission denied" >nul && set SSH_STATUS=UP
        echo %%S | findstr /i "timed out" >nul && set SSH_STATUS=TIMEOUT
        echo %%S | findstr /i "refused" >nul && set SSH_STATUS=REFUSED
        echo %%S | findstr /i "No route" >nul && set SSH_STATUS=NO_ROUTE
    )

    REM ---------- TELNET ----------
    for /f "delims=" %%T in ('
        echo quit ^| telnet !IP! 2^>^&1
    ') do (
        echo %%T | findstr /i "Connected" >nul && set TELNET_STATUS=UP
        echo %%T | findstr /i "Could not open" >nul && set TELNET_STATUS=DOWN
        echo %%T | findstr /i "refused" >nul && set TELNET_STATUS=REFUSED
    )

    echo !IP!,!PING_STATUS!,!SSH_STATUS!,!TELNET_STATUS! >> "%OUTPUT%"
)

echo Done. Results written to %OUTPUT%
