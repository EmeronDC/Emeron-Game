# Vendetta

A 2D top-down pixel-art action RPG, made with **Godot 4.8 (stable)** and GDScript.
Right now it is a first sword fight: a hunter against one of the king's soldiers on a small test map.
All art is temporary placeholder art.

## Run the game

1. Download Godot **4.8 stable** (the standard version, not .NET) from https://godotengine.org/download.
2. Download this project, then open Godot, choose **Import** and pick `project.godot`.
3. Press **F5**.

| Action | Mouse and keyboard | Gamepad (Xbox names) |
| --- | --- | --- |
| Move | WASD or arrow keys | Left stick or D-pad |
| Light attack | Left click, or J | X |
| Heavy attack | Right click, or K | Y |
| Dodge | Space | B |
| Fight again, after the fight | R or Enter | Start |

Mouse clicks strike towards the pointer. J, K and the gamepad strike the way you are walking.

**How to fight:** a red area on the ground shows where the soldier will strike, and he strikes
when it has filled up. Step or dodge out of it, then hit him while he recovers. A heavy attack
interrupts him, a light one does not. Attacks and dodges use the green stamina bar.

## Where things are

| Folder | What it holds |
| --- | --- |
| `scenes/main/` | The scene that opens first. It joins the map and the player. |
| `scenes/world/` | Maps. |
| `scenes/player/` | The hunter: body, picture, collision and camera. |
| `scenes/enemies/` | Enemies. |
| `scenes/ui/` | The bars and messages on the screen. |
| `scripts/` | The code, in matching folders. `scripts/combat/` is shared by the hunter and enemies. |
| `resources/` | The numbers for weapons and enemies: damage, speed, reach, costs. |
| `art/`, `audio/` | Pictures, tiles and sounds. |
| `tests/` | Automatic checks of walking and of the fight. |
| `docs/` | The development log. |

To change the feel, open `scenes/player/player.tscn`. Click **Player** to change
**Move Speed**, or **Camera** to change **Follow Speed**.

To change the fight, double-click `resources/weapons/sword.tres` or
`resources/enemies/soldier.tres`. Dodge settings are on **Player**, and stamina settings are on
the **Stamina** node inside `player.tscn`.

## Run the automatic checks

```
godot --headless --fixed-fps 60 --path . -s res://tests/foundation_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/combat_test.gd
```
