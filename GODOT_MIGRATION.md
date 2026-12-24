# Godot 4 migration

This folder is the new non-Three.js runtime foundation. It reads models/audio only from `res://assets`.

## Required licensed asset pass

Before calling this a finished game, add and record the exact license for:

- anime-style heroine GLB/GLTF + idle/run/fire/hit animations
- enemy creature models + animations
- rifle, shotgun and rocket launcher models
- armored car, base, houses and wasteland environment
- local OGG/WAV weapon, footsteps, enemy and ambience audio

The existing `assets/Soldier.glb` is retained as a project asset, but its upstream license must be verified before redistributing it as a final asset.
