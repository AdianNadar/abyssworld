@echo off
rem Ecosystem watch world: a normal test world with the spawner running, you can't be hurt.
rem   eco_test.bat [reef|kelp|rocky|arctic|wrecks] [--under|--up]   (default reef; --under starts in its caves, --up in the blue water at the top)
rem Keys: \ day / night, . clock x1 / x5, , show / hide the niche table (starts hidden), G spawn a creature beside you, F make the nearest one leave. Nothing is saved.
if "%~1"=="" (set B=reef) else (set B=%~1)
"C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=%B% --start=eco %2
