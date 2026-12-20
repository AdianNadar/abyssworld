@echo off
rem Autostack test: the Beginner Reef test world with the balanced weapons, the Julium Pickaxe, doors,
rem chests, blocks and stacks to sort. Two chests beside spawn count as yours (Autostack fills them; each
rem already holds a couple of item kinds); the one named "Generated (ignored)" further right does not.
rem Swim within 8 blocks of yours and press the Autostack button over the diver. Nothing is saved.
"C:\Users\adian_sn4ei98\Godot_v4.6.3-stable_win64_console.exe" --path "%~dp0game" -- --biome=reef --start=autostack
