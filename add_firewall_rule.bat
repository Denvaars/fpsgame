@echo off
echo Adding firewall rule for FPS Game...
echo This requires administrator privileges.
echo.

netsh advfirewall firewall add rule name="FPS Game Multiplayer" dir=in action=allow program="%~dp0multitest.exe" enable=yes profile=any protocol=udp localport=7654

netsh advfirewall firewall add rule name="FPS Game Multiplayer TCP" dir=in action=allow program="%~dp0multitest.exe" enable=yes profile=any protocol=tcp localport=7654

echo.
echo Firewall rules added successfully!
echo You can now host or join multiplayer games.
echo.
pause
