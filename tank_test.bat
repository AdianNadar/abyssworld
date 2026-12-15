@echo off
rem Creature tank: an empty Beginner Reef test world. [ ] change creature, Enter add one, Backspace clear, T calm/hunt, \ day/noon/night (nothing is saved).
rem Start with a creature: tank_test.bat frilled_shark
if "%~1"=="" (set T=--tank) else (set T=--tank=%~1)
"C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- %T%
