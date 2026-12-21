@echo off
rem S.E.A.P. test: the Beginner Reef test world, inside the titanium lab beside the broken beacon, with
rem 3 Ocean's Bolts and post-Colossus gear. Click the beacon with a bolt to summon S.E.A.P.
rem "seap_test.bat now" summons it at once. "seap_test.bat spoils": titanium armour, Sea Jetpack, Thermal
rem Diving Gear, the Pressure Jet and every titanium weapon / tool. Nothing is saved.
if "%1"=="now" (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=reef --start=seap_now
) else if "%1"=="spoils" (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=reef --start=seap_spoils
) else (
  "C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=reef --start=seap
)
