@echo off
rem Julium test: Wrecks test world at 10 PM (or pass a biome: julium_test.bat reef). Full Julium armour, Soul
rem Resonance, 200 life (10 Vital Pearls), full tide; the Goliath counts as beaten (post-Goliath spawns on). Nothing saved.
set B=%1
if "%B%"=="" set B=wrecks
"C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=%B% --start=julium
