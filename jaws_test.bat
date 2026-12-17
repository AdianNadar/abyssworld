@echo off
rem Jaws of Death test: The Wrecks test world (surface): Jaws of Death (slot 1), Crabarang (2), Tentacle Hell (3), Bloop Cannon (4), full tide.
rem "jaws_test.bat nest": beside the grouper nest with the Goliath kit, Jaws of Death (slot 1), Tentacle Hell (2), Bloop Cannon (3).
rem Turn on Settings > God Mode if you don't want to take damage. Nothing is saved.
if "%1"=="nest" (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --start=jaws_nest
) else (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=wrecks --start=jaws
)
