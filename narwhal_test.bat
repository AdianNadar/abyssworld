@echo off
rem Narwhal King test: the Arctic test world at noon, Voltwing-level gear, "after the Goliath" (crowned calves spawn).
rem A narwhal pod with a crowned Royal Narwhal Calf swims beside you: kill the calf to summon the Narwhal King.
rem "narwhal_test.bat now" summons the King at once. "narwhal_test.bat spoils": Royal Sea Fur armour on, the Royal
rem Lance, Icebreaker, Dash Potions and the materials to craft them again. Nothing is saved.
if "%1"=="now" (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=arctic --start=narwhal_now
) else if "%1"=="spoils" (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=arctic --start=narwhal_spoils
) else (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=arctic --start=narwhal
)
