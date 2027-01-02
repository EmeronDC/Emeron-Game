# Vendetta

A 2D top-down pixel-art action RPG, made with **Godot 4.8 (stable)** and GDScript.
Right now it holds the whole story: the epilogue, where Eiran wakes up, goes home to the people of Reedwick and gets The Avenger, a weapon with six shapes, and after it an open land with the king's last captains; chapter 4, up to the battle with King Malgrave, where Eiran and everybody who has joined him march on Karrow, the king's castle, General Halvard waits for him on the bridge, a table is laid inside for two hundred guests, and General Quill, the last of the five generals, shoots from the highest tower, the whole of chapter 3, where the king's revenge comes to Greyford, a revolt begins, Eiran takes the stores of General Vane in the golden Kingsfields and faces her, and then looks for a traitor on the Grey Coast, where the blind General Crake listens in the fog, the whole of chapter 2, where Eiran joins the blue guerrillas of the Northstar in the open meadows, learns skills, frees their hideouts in the Fenwood and fights the first of the king's five generals, the whole of chapter 1, where Eiran stops an execution in the village of Greyford, takes an outpost of the king's army together with the people he saved, and gets the power of a green crystal, and the whole prologue: the hunter Eiran hunts deer and wolves on a normal morning, runs back to his village
while the king's soldiers burn it, and buries his people the next day. The start menu lets you begin with any part.
The pictures are original and drawn by the scripts in `tools/art/`. The practice map and the
sounds are still placeholders.

## Run the game

1. Download Godot **4.8 stable** (the standard version, not .NET) from https://godotengine.org/download.
2. Download this project, then open Godot, choose **Import** and pick `project.godot`.
3. Press **F5**.

| Action | Mouse and keyboard | Gamepad (Xbox names) |
| --- | --- | --- |
| Move | WASD or arrow keys | Left stick or D-pad |
| Light attack | Left click, or J | X |
| Heavy attack | Hold left click, or K | Y |
| Dodge | Space | B |
| Power of the crystal, when the green bar is full | E | Right trigger |
| Block (hold) or parry (tap just in time) | Right click or L | LB |
| Switch between sword and bow. With The Avenger: the next shape | Q or mouse wheel | RB |
| The Avenger: sword, axe, spear, daggers, bow, crossbow | 1 to 6 | |
| Pause menu, settings, save and leave | Esc | Start |
| Talk, examine, next line | F (a click or Space also shows the next line) | A |
| Gear: what you wear and own | I | Back |
| Skills: give out points (from chapter 2, part 2 on) | T | (third tab of the gear screen) |
| Glossary of animals and enemies | G | (second tab of the gear screen) |
| Full screen on or off | F11 | |
| Try again after dying, or play again at the end | R or Enter | Start |

Mouse clicks strike towards the pointer. J, K and the gamepad strike the way you are walking.

**The quest:** your task is in the top right corner, and a yellow arrow points to it. Dying costs no
progress: you wake up where you came into the map, and the enemies that are left have healed.

**Gear:** clothes and amulets only help while you wear them. Click something in your bag to put it on, and click
it again on the left to take it off.

**Experience and skills:** from chapter 2, part 2 on, enemies, missions and new places give experience. Every level gives one
point for an attribute and one for a skill. Press T to give them out. You can take all points back at any time.

**Saving:** the game saves by itself at every step of the story, and "Continue" on the start menu goes on from there.
There is one saved game. Leaving in the middle of a fight keeps who was already beaten. On Windows the files are in
`%APPDATA%\Godot\app_userdata\Vendetta`.

**How to fight:** a red area on the ground shows where the enemy will strike, and the
blow lands when it has filled up. Step or dodge out of it, then strike back during the pause. A heavy
attack interrupts an enemy, a light one does not. Attacks, dodges
and guarding use the green stamina bar.

**Block and parry (sword only):** holding right click (or L) blocks most of the damage but drains stamina. Pressing
it just before the blow lands parries it: no damage, and the enemy turns yellow and is open for a
moment. Blocks, parries and hits fill the yellow bar over its head. When it is full the enemy is
stunned and takes more damage.

**Generals:** an orange area can't be blocked or parried, only dodged. When the ground glows in a circle, fire comes out of it a
moment later. Nothing interrupts a general, and one parry does not end his row of strikes: hold on until the last one.
General Morcant's circle is huge: run or roll out of it at once, and don't block his axe for long.
Red circles in a line mean arrows from the sky: run through the line, not along it.
General Crake comes out of the fog with shapes of mist. Mist has no shadow, and one blow is enough for it.
General Halvard's long spear misses whoever stands right in front of him. Get past the point, strike, and expect him to push you away. When he runs along an orange line, step aside: then he is open.
Near his end he thrusts seven times in a row, also at somebody close: keep walking round him, and strike after the last one.

**The Avenger** (from the epilogue on): sword, battleaxe, spear, twin daggers, bow and crossbow in one. Every shape has its own light, heavy and
spectral attack. A change right after a blow makes the blow shorter, so you can strike with the axe and go on with the daggers.

**After the story:** use a signpost to travel between Reedwick and the five open maps. You can't leave while somebody is hunting you.

**Practice fight:** to fight only the soldier, open `scenes/main/practice_fight.tscn` in Godot and press **F6**.

## Where things are

| Folder | What it holds |
| --- | --- |
| `scenes/main/` | The scene that opens first. It joins the maps, the hunter and the quest. Also the practice fight. |
| `scenes/allies/` | The friends who fight beside Eiran. |
| `scenes/world/` | Maps: Eiran's home, the village, the village under attack, the village the morning after, Greyford, the outpost, its treasure room, the wilderness, the open meadows, the Fenwood, Greyford in the night of the attack, and the first version of the burned village. |
| `scenes/player/` | The hunter: body, picture, collision and camera. |
| `scenes/enemies/` | Enemies. |
| `scenes/ui/` | The bars, the task, the story box with the speaker's face and messages. |
| `scripts/` | The code, in matching folders. `scripts/combat/` is shared by the hunter and enemies. |
| `resources/` | The numbers for weapons and enemies, the quest's text and steps, and items. |
| `resources/drawings/` | The pictures of each attack, the guard and the roll, and how many moments each has. |
| `scenes/props/` | Houses, fires, fences and other things to place in a map. |
| `resources/looks/` | The two looks: day and night. Light, shadows, mist, blur and glow. |
| `art/`, `audio/` | Pictures, tiles and sounds. |
| `tools/art/` | The scripts that draw the pictures. The game does not need them to run. |
| `tests/` | Automatic checks of walking, fighting and all three parts of the prologue and the first part of chapter 1. |
| `docs/` | The development log. |

To change the feel, open `scenes/player/player.tscn`. Click **Player** to change
**Move Speed**, or **Camera** to change **Follow Speed**.

To change what people say, the tasks or the reward, double-click
`resources/quests/a_hunters_morning.tres` (part 1) `the_attack.tres` (part 2), `the_morning_after.tres` (part 3) or `the_road_to_greyford.tres` (chapter 1, part 1). Write each line as `Name: text`. What villagers say when the
quest does not need them is in `scenes/world/village.tscn`. Items are in `resources/items/`.

To replace the art, save a new picture over a file in `art/` with the same size and layout. The `_n.png`
picture next to it tells the light which way each pixel faces, so it should match the new shape.

The attack pictures follow the timing in the weapon files, so you can change a timing without redrawing
anything. If you change how far or wide a sword attack reaches, redraw it with the new numbers in
`tools/art/draw_actions.py` (the hunter) or `tools/art/draw_army.py` (the king's army), or the trail will not match what it hits.
What everybody wears is written down in `tools/art/looks.py`. The numbers of each enemy are in `resources/enemies/`.

Skills are in `resources/skills/`, one file per tree. How much experience an enemy gives is in `resources/enemies/`, and the size
of the levels is at the top of `scripts/progress/progress.gd`.

To change how long a day takes or when night falls, open `scenes/main/main.tscn` and click **DayClock**.

To change the fight, double-click `resources/weapons/sword.tres`, `bow.tres`,
`resources/enemies/wolf.tres`, `grey_wolf.tres`, `deer.tres`, `soldier.tres` or `captain.tres`. Inside `player.tscn`, dodge settings are on **Player**, and
blocking and stamina settings are on the **Guard** and **Stamina** nodes.

## Run the automatic checks

```
godot --headless --fixed-fps 60 --path . -s res://tests/foundation_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/combat_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/defence_and_bow_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/prologue_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/attack_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/morning_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/greyford_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/outpost_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/crystal_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/save_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/meadows_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/hideouts_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/general_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/price_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/book_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/star_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/army_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/pictures_test.gd
godot --headless --fixed-fps 60 --path . -s res://tests/mouse_test.gd
```
