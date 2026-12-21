@echo off
rem Voltwing test (boss #4): Beginner Reef test world at noon with the expected gear (Julium armour, Soul Resonance,
rem Grouper Egg minion, speed accessories, 150 life, full tide, 20 Fish Juice) and 2 Ray Whistles in slot 1:
rem hold the whistle for 3 s to summon. "voltwing_test.bat now" summons it at once. Nothing is saved.
rem "voltwing_test.bat strong": 20 whistles, Jaws of Death / Tentacle Hell / Bloop Cannon, 5 spare Vital Pearls.
if "%1"=="strong" (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=reef --start=voltwing_strong
) else if "%1"=="full" (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=reef --start=voltwing_full
) else if "%1"=="now" (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=reef --start=voltwing_now
) else (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=reef --start=voltwing
)
