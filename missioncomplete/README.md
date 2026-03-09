# Level 2 Mission Complete Screen

This folder contains the dynamic ending screen for Level 2 of the Hunger Games project.

## Purpose
The `missioncomplete` screen provides a grand, cinematic transition after the player finishes all the tasks in Level 2. Depending on whether they succeeded or failed to complete Level 2 within the time limit, this screen will display appropriate visual and textual feedback.

## Files
- **`end_screen.tscn`**: A dynamic Godot UI Scene that contains the base structure (TextureRect, ColorRect, Label nodes, and a CPUParticles2D system).
- **`end_screen.gd`**: The script driving the scene. It programmatically assigns the appropriate grand background, updates the cinematic text ("MISSION COMPLETED" vs "MISSION FAILED"), applies custom fonts, configures the magical or eerie particle effects, and manages the smooth Tween animations.

## How to Test
1. Open up `end_screen.tscn` in Godot.
2. Open `end_screen.gd` and find the boolean variable `is_success` at the top of the file.
3. Set `is_success = true` to test the golden, triumphant Success screen.
4. Set `is_success = false` to test the gloomy, dark fantasy Failure screen.
5. Press **F6** (Run Current Scene) to preview the cinematic sweep and bounce animations.

## Assets Used
This screen automatically pulls files from the main project root:
- `assets/images/success_bg.png`
- `assets/images/failure_bg.png`
- `assets/fonts/Creepster-Regular.ttf`
