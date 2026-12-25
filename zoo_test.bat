@echo off
rem Creature gallery: every creature in the game, one per floating tank (nothing is saved). T calm/hunt, \ day/noon/night.
rem zoo_test.bat scatter = the same creatures dropped at random over the reef instead.
if "%~1"=="scatter" (set Z=--zoo) else (set Z=--gallery)
"C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- %Z%
