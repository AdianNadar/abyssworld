@echo off
rem Reef Colossus test: the Kelp Forest test world at noon, Voltwing-level gear plus the Narwhal King's weapons,
rem "after the Goliath" (Primal Kelp grows; one is grown right beside you - break it for its fruit). 3 Primal Kelp
rem Fruits in slot 1: hold one up for 3 s to summon the Colossus. "colossus_test.bat now" summons it at once.
rem "colossus_test.bat spoils": Verdant armour on (Turtle Guardian), Colossus's Helm, Sweet Leaves, the Shell Slam,
rem the reworked maces, Ultra Training Dummies and the materials to craft again. Nothing is saved.
if "%1"=="now" (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=kelp --start=colossus_now
) else if "%1"=="spoils" (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=kelp --start=colossus_spoils
) else (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=kelp --start=colossus
)
