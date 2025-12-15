@echo off
echo Removing old firewall rules...
netsh advfirewall firewall delete rule name="FPS Game Multiplayer" >nul 2>&1
netsh advfirewall firewall delete rule name="FPS Game Multiplayer TCP" >nul 2>&1
netsh advfirewall firewall delete rule name=all program="%~dp0multitest.exe" >nul 2>&1

echo.
echo Adding new firewall rules for multitest.exe...
echo.

REM Allow the program for all protocols (simpler and more reliable)
netsh advfirewall firewall add rule name="FPS Game - Inbound" dir=in action=allow program="%~dp0multitest.exe" enable=yes profile=any

netsh advfirewall firewall add rule name="FPS Game - Outbound" dir=out action=allow program="%~dp0multitest.exe" enable=yes profile=any

echo.
echo ================================
echo Firewall rules created successfully!
echo Both inbound and outbound rules added.
echo You should now be able to host and join games.
echo ================================
echo.
pause
