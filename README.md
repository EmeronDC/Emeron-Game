# Vendetta

A 2D top-down pixel-art action RPG, made with **Godot 4.8 (stable)** and GDScript.
Right now it is only the foundation: a hunter who walks around a small test map.
All art is temporary placeholder art.

## Run the game

1. Download Godot **4.8 stable** (the standard version, not .NET) from https://godotengine.org/download.
2. Download this project, then open Godot, choose **Import** and pick `project.godot`.
3. Press **F5**.

Move with **WASD**, the **arrow keys** or a **gamepad**.

## Where things are

| Folder | What it holds |
| --- | --- |
| `scenes/main/` | The scene that opens first. It joins the map and the player. |
| `scenes/world/` | Maps. |
| `scenes/player/` | The hunter: body, picture, collision and camera. |
| `scripts/` | The code, in matching folders. |
| `art/` | Pictures and tiles. |
| `tests/` | An automatic check of movement, walls and camera. |
| `docs/` | The development log. |

To change the feel, open `scenes/player/player.tscn`. Click **Player** to change
**Move Speed**, or **Camera** to change **Follow Speed**.

## Run the automatic check

```
godot --headless --fixed-fps 60 --path . -s res://tests/foundation_test.gd
```
