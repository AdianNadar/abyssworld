@echo off
rem Dark Goliath test: the full world, beside the first grouper nest in the Dark Caverns, with the Dark Caverns kit
rem (Julium armour + combat accessories worn, Crabplate set in the bag, weapons of every class in the hotbar, 20 Fish Juice, Soul Resonance in the bag
rem in the Potion slot, full tide). Break the eggs to
rem start the fight. "goliath_test.bat now" breaks them for you at once. Nothing is saved.
if "%1"=="now" (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --start=goliath
) else (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --start=nest
)
