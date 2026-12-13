# CS16 Remake

A Godot 4 first-person shooter prototype for Windows, inspired by classic tactical FPS gameplay.

## Current prototype
- 3D first-person movement and mouse look
- Small greybox training arena
- Basic damageable enemy dummies
- 30-round rifle magazine and reload
- AK-47 model slot: `res://assets/weapons/ak47_anarchy.glb`

## Controls
- WASD: move
- Mouse: look
- Left mouse: fire
- R: reload
- Space: jump
- Esc: release mouse

## Asset note
Place the supplied AK-47 Anarchy GLB at `assets/weapons/ak47_anarchy.glb`. Its accompanying textures must remain in the relative paths expected by the GLB export. The current player script uses a placeholder mesh until that asset is present.

Open `project.godot` with Godot 4.x.
