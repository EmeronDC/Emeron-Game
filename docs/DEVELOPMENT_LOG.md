# Development Log

## Milestone 27: The epilogue, and an open land (2027-01-02)

**Built:** the end of the story, and the time after it. Asked for by the person who plays: Eiran is still alive, the spirits of his village thank
him and leave, he cries, a crystal hums, and it becomes The Avenger, a weapon that turns into all six kinds. Then he can go on exploring.

- Part 1, "Nineteen days": he wakes up in the yard of Karrow and says goodbye to his friends.
- Part 2, "Reedwick": home, the graves, the spirits, The Avenger, and the last torches. Then THE END.
- "A land without a king": five last captains, five people who get something back, a supper, and then nothing that he has to do.

**How it fits together**
- `resources/quests/nineteen_days.tres`, `reedwick.tres` and `the_open_land.tres` follow `the_third_song.tres`. A part can now show its ending
  and still have a next part. Whoever stopped at the end of chapter 4 goes on here with "Continue".
- `scenes/world/village_home.tscn` is Reedwick a year later. In every map, the event `Peace` shows the group `PeaceLife` and hides the war.
- The Avenger: `Player.avenger_shapes` holds six `WeaponData` files (`resources/weapons/avenger_*.tres`). `take_avenger()` gives it to him, and
  `QuestData.has_avenger` and `QuestStep.unlocks_avenger` say when. Changing is also allowed while he recovers from a blow. `ShapeRow` shows the shapes.
- `TravelPost` opens `TravelMenu`. A way takes three hours. Enemies closer than 400 pixels stop him. When nothing in a map is left to do, the arrow
  points to the signpost. A step with the target `free` never ends.
- `Spirit` and `spirit.gdshader` draw the spirits, `SceneSound` fades a sound in and out with its place.
- Sounds: `tools/make_sounds.py`. Pictures: `tools/art/draw_avenger.py` and `own_chair` in `draw_art.py`.

**Measured** with the simple simulated player who attacks the captain first and ignores his men: it loses about 400 to 2400 health against each of
the last captains, and about 2000 against King Malgrave alone. Captains Keld and Thorne were weakened after the first measurement (2900 and 4200).

**Tested** in Godot 4.8 stable on Linux: all automatic checks, with the new `tests/epilogue_test.gd` and `tests/open_land_test.gd`, and the exported game
with `tests/export_check.gd`.

**Not tested:** a real Windows PC, and the three new sounds by ear.

**Temporary guesses, not final design:** all texts, why Eiran lives, the words of the song, the names of the captains, the gifts, every number.

## Milestone 26: Chapter 4, part 3, "The third song" (2027-01-02)

**Built:** the last battle. The king's army has forced the gate, and everybody fights in the yard of Karrow. Eiran fights his way to the
gate beside his friends, helps three people to hold out in any order, closes the gate, and faces King Malgrave in the middle of the battle.

**King Malgrave.** Asked for by the person who plays: all six weapons in a random order, as hard as one general at full health and as two at
low health, a sword and a bow like Eiran's own power, an axe with a cone, a spear like Halvard, daggers like Crake, a crossbow with a
piercing bolt.

| Weapon | What he does | Answer |
| --- | --- | --- |
| Sword | Two full turns, like the hunter's own power, in red | orange: dodge |
| Battleaxe | The ground breaks open in a cone. Most damage, longest stagger | orange: dodge |
| Crossbow | A bolt that goes through every guard, but not through stone | orange: dodge, or the fountain and the pillars |
| Bow | 5, 7 or 9 arrows that find the hunter | red: parry |
| Spear | 4, 5 or 6 thrusts in a row, the last one slow | red: parry |
| Daggers | He disappears and comes back behind the hunter, 2, 3 or 4 times | red: parry |

**How it fits together**
- `resources/quests/the_third_song.tres` holds the story. It follows `the_last_general.tres` at once.
- `scenes/world/castle_yard.tscn`: the groups `Battle`, `Shut`, `Waiting` and `End` are shown and hidden by the story.
- `King` adds to `General`. Each weapon comes once before any of them comes again (`_next_weapon`). He rests after one weapon in the first phase,
  after two in the second and after three in the third (`BEFORE_REST`, `REST`). `pace()` makes everything up to a quarter faster.
- In the last phase `Echo`, a red shape of him, uses another weapon at the same time. One blow or one parry is enough for it.
- If the hunter keeps running away from a short weapon, he takes one that reaches him.
- `AttackData.light` colours the arrows of the star, `AttackData.breaks_ground` shows `GroundCracks`. Both are only pictures.
- `Skirmish`: two people who fight each other at the edge of the picture. Nobody can touch them.
- Pictures: `draw_art.py castle_yard` and `draw_army.py malgrave`.

**After the first play** (2027-01-02): the person liked the fight, but found it a little easy and asked for 20% more movement and attack speed
during the whole fight. `King.QUICKNESS` makes every attack a fifth faster, his echo's too, and he walks at 110 instead of 92. How long he rests,
his damage and the flight of his arrows are unchanged. Also fixed: with the crossbow in his hand he could stand behind the fountain forever
without attacking. Now he takes the bow or the daggers instead. The simulated player loses as much health as before (48 instead of 47 for
every 100 points over the whole fight, eight fights each), because it reacts at once. Only a person can tell how much harder it is.

**Measured before that change** with a simulated player who never dies. Health lost for every 100 points of damage that he deals: about 22 on average against the
five generals (from 12 against Halvard to 33 against Vane), 23 against the king at full health, 40 in the middle and 59 near his end.

**Tested** in Godot 4.8 stable on Linux: all automatic checks, with the new `tests/yard_test.gd`.

**Not tested:** a real Windows PC.

**Temporary guesses, not final design:** all texts, that his weapons are one piece of the star, the echo, the gifts, every number of the fight.

## Milestone 25: Chapter 4, part 2, "Two hundred chairs" (2027-01-02)

**Built:** the inside of Karrow. The table of the feast is laid again, and the king's guard waits behind it. In three places, in any order, Eiran
finds out who General Quill is, and what the king is paying for with other people's villages. He runs through the long gallery while she
shoots, and faces her on the highest tower. All five generals have fallen, and the king's whole army closes the road.

**How it fits together**
- `resources/quests/the_last_general.tres` holds the story. It follows `the_gatekeeper.tres` at once.
- `scenes/world/castle.tscn` is one map with all the rooms, `scenes/world/castle_tower.tscn` the top of the tower. The groups `Before`, `Bars`,
  `After`, `Waiting`, `Archer` and `End` are shown and hidden by the story.
- `Sharpshooter` is Quill at the end of the gallery. She can't be reached. She aims as soon as nothing stands between her and the hunter.
- `Markswoman` adds to `General`: a blow with the bow for whoever is close, then a leap away. A parried arrow flies back to her and breaks off
  her row, so the sword alone is enough. From time to time she draws the bow all the way: that arrow can't be parried, but stone stops it.
- After the first play-through ("pretty easy", "chasing her was fun") she got faster: `Markswoman.hurry()` goes from 1 at full health to 0.5, and all
  her pauses and the times between her leaps, heavy arrows and arrow rains are multiplied by it. In the second phase she also shoots when she lands.
  The best simulated player won 2 of 8 fights before, and wins 0 of 8 now, with about 380 of her 1300 health left (median).
- `AttackData.fan`, `fan_degrees` and `bounces`: several arrows at once, and arrows that walls throw back. `Arrow.way_of` works out the corners, for
  the arrow and for the line on the ground.
- Pictures: `draw_art.py castle_inside castle_tower_top castle_things` and `draw_army.py quill`.

**Problems found and fixed**
- General Vane, General Crake and General Halvard were missing in the glossary, so nobody could read how to fight them.
- `tests/gatekeeper_test.gd` failed from time to time, when the last shield fell next to the bridge.

**Tested** in Godot 4.8 stable on Linux: all automatic checks, with the new `tests/castle_test.gd`. Simulated players: see the pull request.

**Not tested:** a real Windows PC.

**Temporary guesses, not final design:** all texts and names, why the king burns villages, the life of Quill, the gifts, every number of the fights.

## Milestone 24: Chapter 4, part 1, "The gatekeeper" (2027-01-02)

**Built:** the march on Karrow, the king's castle. A new open map with a lake, a bridge and seven places to find. Eiran cuts the ropes of
three bolt throwers in any order, listens to a soldier who gives up, sits by the fire with his friends, fights on the road beside four of
them, and faces General Halvard, the fourth of the five generals, alone on the bridge.

**How it fits together**
- `resources/quests/the_gatekeeper.tres` holds the story. It follows `the_star.tres` at once.
- `scenes/world/karrow.tscn`: `Day`, `DayGuard`, `Night`, `Battle`, `Watching` and `End` are groups that the story shows and hides.
- `Gatekeeper` adds to `General`: he pushes away whoever is too close, jumps back and thrusts again. Every 9 seconds he runs along a line.
  If he misses, he is open for 2.2 seconds. In the last phase he turns round and runs again first.
- In the last phase `Gatekeeper.storm` is a row of seven thrusts, also against somebody who is close. Each goes where the hunter is at
  that moment, so walking round him avoids them.
- `AttackData.inner_reach`: whoever is closer than this is not hit. The red area on the ground has a gap there.
- `Captain.row_distance` was a fixed number. A spear needs more.
- Pictures: `draw_art.py karrow_ground karrow` and `draw_army.py halvard`.

**Changed after playing (2027-01-02)**
- Halvard was good but a little underwhelming with the sword. New: a long thrust from up to 150 pixels away, the storm of thrusts, and a
  shorter rest after a row.
- The deserter at the toll house had the same name as Tobin from the prologue, and still wore the king's armour. He is now called Emmet
  and has thrown his armour into the lake.

**Tested** in Godot 4.8 stable on Linux: all automatic checks, with the new `tests/gatekeeper_test.gd`. Simulated players: see the pull request.

**Not tested:** a real Windows PC.

**Temporary guesses, not final design:** all texts and names, what Halvard did two years ago, the gifts, every number of the fights.

## Milestone 23: Generals who fight like their weapons (2027-01-02)

Asked for by the person who plays, after playing. The numbers are in the files of each general.

| General | Weapon | Style |
| --- | --- | --- |
| Morcant | battleaxe | Slow. Most damage, longest stagger, and a block costs twice the stamina. |
| Vane | thin sword | In the middle of everything: fast and slow thrusts, cuts, a lunge, arrows. |
| Crake | twin daggers | Very fast, in longer rows. Little damage, short stagger, easy to block. |
| Halvard | spear | Longest reach, medium speed and damage. Holds the hunter at a distance and is weak up close. |
| Quill | bow | Strong from far away, hardly any stagger. Keeps running away, and is weak up close. |

- `AttackData.guard_weight`: how much stamina a block costs. `flinch_time` is how long the hunter is staggered.
- Morcant's fire is one huge circle with the hunter in its middle (`fire_circle.tscn`). It warns for 1.3 seconds
  instead of 0.95, because the way out is longer. The ring around him between two phases is still made of small fires.

**Tested** in Godot 4.8 stable on Linux: all automatic checks, and simulated fights.
**Temporary guesses:** all exact numbers, and the styles of the bow and the spear.

## Milestone 22: Chapter 3, part 3, "The star" (2027-01-02)

**Built:** the end of chapter 3. A new open map, the Grey Coast, with eight places to find. Eiran looks for the person who
sold the hideouts, sets a trap with one last letter, and faces General Crake, the third of the five generals.

**How it fits together**
- `Listener` adds to `General`: he steps into the fog and comes back near the hunter. In the second phase, `Shade`s come back
  with him. They are light enemies without a shadow that strike once. In the last phase the `Lighthouse` is lit, its bell
  rings, and he comes back alone but faster.
- `AttackData.missile` lets an attack throw something else than an arrow. `Crake` throws knives.
- `General.call_every` makes a general call his circles again after this many seconds, from any distance.
- The ground can have a sea (`sea=True` in `draw_art.py`, `is_sea` in `river.gdshader`).

**Changed after playing (2027-01-02)**
- General Vane was slightly easier than General Morcant. Close to her, her arrows never came in the first two phases. Now
  they come every 9 seconds or a bit later, from any distance.
- General Morcant fights with a battleaxe. Timing, reach and damage are the same as before.
- Decided: every general has another kind of weapon. The last two get a bow and a spear.

**Problems found and fixed**
- People who were not there yet already had shadows on the ground. This was so in all parts of the story.

**Tested** in Godot 4.8 stable on Linux: all automatic checks, with the new `tests/star_test.gd`. The strength of Crake was
measured with simulated players: the careful one loses 1 of 4 fights, the one who only parries and strikes loses all.

**Not tested:** a real Windows PC, and the sounds by ear.

**Temporary guesses, not final design:** all texts and names, the gifts, the numbers of Crake, and the 9 seconds of Vane.

## Milestone 21: Chapter 3, part 2, the book (2027-01-02)

**Built:** Eiran takes the stores of General Vane, in any order, on a new open map. She answers by burning Larkmoor. Corvin holds the
door of the burning windmill and dies, and Eiran fights the general inside a ring of shields. Her book shows that somebody in the
Northstar has sold the hideouts. The story of the traitor is still open.

**How it fits together**
- `resources/quests/the_book.tres` holds the story. It follows `the_price.tres` at once.
- `scenes/world/kingsfields.tscn`: seven places to discover, two small finds, guards at the three stores. `Day`, `Evening`, `Lark` and
  `Attack` are groups of things that the story shows and hides. The map is `draw_art.py kingsfields_ground kingsfields`.

**General Vane** (`vane.tscn`, `vane.tres`) uses the script of the generals, which can do more now:
- `burst` is what the attacks with `fires` call down. Hers is `arrow_rain.tscn`, the same script as the fire with other pictures.
- `bursts_in_line`: the circles come all at once in a line across the way.
- `second_helpers`, `third_helpers`: soldiers who step in when a phase begins. They fall with the general and are gone after a retry.
- Measured alone at 195 health: the simulated player who reads every warning just wins, or just loses (1 of 4 tries). Against Morcant
  the same player keeps 30 to 80 health. The player with good but simple tactics loses with about 40% of her health left, like against Morcant.

**Tested** in Godot 4.8 stable on Linux: all eighteen automatic checks pass, `tests/book_test.gd` is new. The exported game was
checked with `tests/export_check.gd`. Not tried on a real Windows PC.

**Guesses:** all texts and new names, the death of Corvin, the traitor, the four gifts, every number of the fights.

## Milestone 20: Chapter 3, part 1, the price (2027-01-01)

**Built:** the revolt begins. Refugees come to the open camp at the Singing Stones, General Vane burns Greyford, Eiran opens the locked
doors and holds the bridge with Rowan, Wenna and Garrick, Rowan dies, and the village pulls down the statue of the king.

**How it fits together**
- `resources/quests/the_price.tres` holds the story. It follows `the_burning_meadows.tres` at once.
- The camp is a part of the meadows: the event `RainCame` shows `Star` and hides the fires. The burned grass has uncovered a small find.
- `scenes/world/greyford_burns.tscn` is Greyford again. `Night` and `Dawn` are two groups of things in the same map; kneeling beside Rowan swaps them.
- After the volley the bridge is replaced by a broken one that nobody can cross.
- Enemies who live in a map leave when their place disappears (`_dismiss_locals` in `main.gd`).

**Captain Brode** uses the script of the other captains. His wide swings can be parried, his last blow is orange and must be dodged.
Alone, a simulated player who reads every warning loses 32 of 195 health. One who only dodges loses. In the story three friends help.

**General Vane** only stands and walks so far. Her fight belongs to a later part.

**Tested** in Godot 4.8 stable on Linux: all seventeen automatic checks pass, `tests/price_test.gd` is new. The exported game was
checked with `tests/export_check.gd`. Not tried on a real Windows PC.

**Guesses:** all texts and new names (Vane, Brode, Ysmay, Odo, Pell, Ayla, Greta, the villages), the death of Rowan, the two gifts, every number of the fights.

## Milestone 19: Chapter 2, part 3, General Morcant (2027-01-01)

**Built:** the end of chapter 2. The Long Meadows burn. Eiran looks for the people who are left, says goodbye to Hale, and fights
General Morcant alone inside a ring of fire. The developer wanted generals to be a real challenge, so that captains look weak.

**The general** (`scripts/enemies/general.gd`, numbers in `morcant.tscn` and `morcant.tres`)
- Three phases, at two thirds and one third of his health. The rows get longer, and more fire breaks out of the ground.
- Nothing interrupts him while he strikes. A parry in the middle of a row only adds stagger. After the last strike he is out of breath.
- `AttackData.must_be_dodged`: an orange warning that goes through block and parry. `AttackData.fires` starts `FireBurst` circles near the target.
- From far away he charges or calls fire, so shooting from a distance is no way out.
- `BossBar` shows his name and health. `QuestStep.halfway_dialogue` and `last_phase_dialogue` are his words at a new phase.
- The next general can use the same script with other attacks.

**How hard he is:** measured alone with simulated players at level 6. One who beats Osric unhurt and Varrek with most of his health
left loses against Morcant when he still has about half of his health. One who reads every warning nearly perfectly wins, but loses more than half of his health.

**The burning meadows** are the same map: the event `Burn` shows and hides things, through `QuestData.already_happened`. Places for
enemies and people who wait in sight now only count when they are visible. A victory can change the map, with an event that has the same id as the fight.

**Tested** in Godot 4.8 stable on Linux: all sixteen automatic checks pass, `tests/general_test.gd` is new. The exported game was
checked with `tests/export_check.gd`. Not tried on a real Windows PC.

**Guesses:** all texts, the name of the village (Reedwick), the death of Hale, the two gifts, every number of the fight.

## Milestone 18: Chapter 2, part 2, the hideouts (2027-01-01)

**Built:** experience, levels, attributes and skills, and the Fenwood, a second open map (2048 x 1472) behind the toll gate.
Eiran frees the hideout at the old mill, burns the supplies in the quarry at night and beats Captain Osric.

**Experience and skills**
- `Progress` on the player holds experience, 4 attributes and the learned skills. The 4 trees with 3 skills each are `SkillTree` files in `resources/skills/`. A skill needs the one above it.
- It is locked until Brannoch teaches him (`QuestStep.unlocks_skills`). Before that nothing counts, so the approved fights of the earlier parts are unchanged.
- Level 2 takes 100 experience, and each level after it 50 more than the one before. He begins this part with at least 470, which is level 4.
- `WeaponAttack.adjust` changes a copy of the attack when it hits. The weapon files are never changed.
- The skill screen is the third tab of the gear screen. The story step `spend_point` is done when the screen is closed.

**Maps that are connected**
- `main.gd` remembers for each map what was changed and who is beaten, also in the saved game.
- `QuestData.already_happened` lists what earlier parts changed, so the meadows look right when this part is chosen on the start menu.
- `Doorway.opens_in` opens a door only in certain parts. `Level.is_open_map`: after dying he wakes up where he came in.
- The Fenwood has six places: the old mill, the quarry, the silent chapel, the wolves' den, the drowned village and the lookout. Three of them hold a gift.

**Captain Osric** uses the script of Captain Varrek with other attacks: a row of spear thrusts that ends with a wide sweep.

**Tested** in Godot 4.8 stable on Linux: all fifteen automatic checks pass, `tests/hideouts_test.gd` is new. The exported game was
checked with `tests/export_check.gd`. Not tried on a real Windows PC.

**Guesses:** all texts and names (Marek, Yrsa, Osric), every number of the skills and levels, the gifts, the strength of Osric, the T key.

## Milestone 17: Chapter 2, part 1, the Northstar (2027-01-01)

**Built:** the Long Meadows, the first large open map (2560 x 1472), and the blue guerrillas. They surround Eiran on the road,
their leader stops both sides, and they fight the king together. First mission: free three prisoners from a wagon.

**The open map**
- Five places to discover: the Singing Stones, the Crooked Goose, a burned farm, the king's toll gate and the hidden camp. `Discovery` marks a place, `Explorer` remembers which ones he knows.
- `MonsterSpawn.lives_here` puts enemies into the map who attack without a quest. Who is beaten stays away, also after saving.
- `Interactable.gives` lets him find something once: goose-down boots at the inn, a singing stone at the stones. The blue coat is the reward of the mission.

**Friends in the map**
- `RoamingAlly` walks his own way and fights soldiers on it. Two guerrillas patrol the road.
- `AidPlace`: when a fight begins at an important place, a horn sounds and two friends come with a chance of 40 %. Afterwards they leave.
- Isolde, Tamsin and Corvin follow him on the mission, like the friends in the outpost.

**The ambush**
- `Interactable.happens_by_itself` changes the map when the quest gets to a place or an event. `Arrival` is a person who walks to his place in such a scene.
- `SpectralPower.stays_in`: he presses E, and the voice of the leader stops him before the power is released (step target `power_held`).
- When time passes on the black screen, night and day now change at once, not slowly afterwards. This also holds for the earlier parts.

**The looks:** the developer wanted hooded guerrillas in long blue coats. They are in `tools/art/looks.py` (`rebel`), drawn by `draw_army.py northstar`. The map is `draw_art.py meadows_ground meadows`.

**Tested** in Godot 4.8 stable on Linux: all fourteen automatic checks pass, `tests/meadows_test.gd` is new. Going on was tried
from every step of the new part. The exported game was checked with `tests/export_check.gd`. Not tried on a real Windows PC.

**Guesses:** all texts and names (the Northstar, Brannoch, Isolde, Tamsin, Corvin, Hale, General Morcant), the chance of 40 %, the gifts and their numbers.

## Milestone 16: Saving and a pause menu (2027-01-01)

**Built:** the game saves by itself at every step of the story, and the start menu offers to continue. Esc opens a pause menu
with settings for the volume and the full screen. The start menu now has pages for chapters and parts, so there is room for chapter 2.

**How it fits together**
- `SaveGame` writes and reads one small text file, `save.json`: part, step, time, place, gear, power, glossary and what has changed in the level. It holds names and numbers only, so a broken or foreign file can do no harm and is ignored.
- `main.gd` saves when a step starts, when a part of it is done, when the map changes and when the player leaves. It never saves in the middle of a talk or a fight. `_restore_level` puts the map back to how it was.
- If a step was changed or moved in a newer version of the game, the part begins again with all gear. New kinds of progress, such as experience, have to be added to `hunter_state` and `restore_hunter`.
- `GameSettings` keeps the volume and the full screen in `settings.cfg`, apart from the saved game.
- `MenuScreen` is the shared base of `StartMenu` and `PauseMenu`.
- The automatic checks save in their own folder and never touch a real saved game.

**Tested** in Godot 4.8 stable on Linux: all thirteen automatic checks pass, `tests/save_test.gd` is new. Going on was also
tried once from every step of all six parts. The exported game was checked with `tests/export_check.gd`. Not tried on a real Windows PC.

**Guesses:** one saved game instead of several, enemies come back to their places when he leaves in the middle of a fight, and full health after continuing.

## Milestone 15: Chapter 1, part 3, the crystal (2027-01-01)

**Built:** the treasure room under the outpost, the green crystal, the book that explains it, and three days in the
wilderness where Eiran practises. This is the end of chapter 1. It brings the spectral powers, a new core part of fighting.

**The spectral powers**
- A green bar fills by hitting, parrying, blocking, dodging through an attack and being hit. When it is full, E releases the power of the weapon in his hand, and the bar is empty again. It costs no stamina, and nothing can hurt him meanwhile.
- Sword: he spins around two times and hits everybody within reach once, when the blade comes round to them (`AttackData.turns`).
- Bow: at least six arrows rise into the air and find the enemies by themselves, two or more for each (`AttackData.volley`, `HomingArrow`). Straw men only count when nobody else is there.
- Crossbow: one strong arrow flies through everybody in a line (`AttackData.pierces`). The crossbow itself can't be chosen yet, but its power is ready and tested.
- Shields and assassins can't stop any of them. The developer decided on these three powers after playing the first version.
- `SpectralPower` holds the bar and what fills it. `SpectralVisual` shows the eyes, sparks and light. The power of a weapon is its `spectral_attack`, so a new weapon only needs a new one there (`resources/weapons/`).

**How it fits together**
- `QuestStep.unlocks_power` gives him the power with a green flash. `dialogue_after` is said after a night or a change. `rests_until` lets time pass until an hour. `QuestData.has_power` is for later parts that start with the power.
- Steps can wait for `power_full`, `power_melee` and `power_ranged`.
- `StrawMan` takes every hit and never falls. `MonsterSpawn.hunts` makes an enemy come from any distance.
- After a defeat the bar is full, if he has the power.
- `draw_art.py hall crystal hunter_eyes wilds_ground` and `draw_actions.py sword_spin bow_volley` draw the new pictures.

**Tested** in Godot 4.8 stable on Linux: all twelve automatic checks pass, and the exported game was checked with
`tests/export_check.gd`. `tests/crystal_test.gd` is new and plays this part to the end. Not tried on a real Windows PC.

**Decided by the developer:** the three powers, the same reach for the sword as before (66 pixels), the book as a rhyme, and that the last fight stays as hard as it is.

**Guesses:** the words of the rhyme, the button E, the damage of the powers, how fast the bar fills, and that he can walk slowly while he spins.

## Milestone 14: Chapter 1, part 2, the outpost (2027-01-01)

**Built:** the outpost in the hills at night. Rowan, Wenna and Garrick fight beside Eiran. They take the gate and the camp,
open three cages, and hear from Finn about the green crystal. Then Eiran meets Captain Varrek alone. The part ends at
the door of the hall, where the crystal is.

**How it fits together**
- `Ally` is an `Enemy` that fights for the hunter. It keeps close to him and only attacks soldiers who are already awake. A beaten ally goes down for 7 seconds and gets up again. The numbers are in `resources/allies/`.
- An enemy now picks the nearest opponent (`foe`). The hunter counts as closer than he is, so he still gets most of the attention.
- `Captain` is the new Varrek. His sword stops light attacks between his own. He strikes two times in a row, below half of his health four times, and then he is out of breath and open. The prologue keeps its own Varrek.
- `QuestPlace.retry_here` lets the hunter wake up there after dying. `QuestStep.halfway_dialogue` is said in the middle of a fight.
- `EnemyData.same_as` gives both Varreks one page in the glossary.
- `draw_art.py outpost` and `outpost_ground` draw the camp, `draw_army.py rowan wenna garrick` draws the three friends.

**Tested** in Godot 4.8 stable on Linux: all eleven automatic checks pass, and the exported game was checked with
`tests/export_check.gd`. `tests/outpost_test.gd` is new and plays this part to the end. Not tried on a real Windows PC.

**Guesses:** all texts, the names Finn, Maud and Bram, that Varrek dies, that the friends can't die, and all numbers.

## Milestone 13: The story box, and words in the finished game (2027-01-01)

**Problem:** the developer played the Windows game and nobody said a word. Exporting had dropped every line of story text.
Godot 4.8 turned the text scenes and resources into binary files and lost some of their values on the way: the talk, the quest
openings and some positions. The project itself was fine, so the automatic checks did not see it.

**Fixed:** `editor/export/convert_text_resources_to_binary` is off in `project.godot`. Leave it off. All 4858 stored values
in the exported game are now the same as in the project.

**Built:** a story box across the bottom of the screen with the name and face of the speaker. The words appear letter by letter.
A click or F shows the whole line, the next one goes on. The faces are cut from the walking pictures. A new speaker needs one entry in `faces` in
`scenes/ui/dialogue_box.tscn`.

**Tested:** all ten automatic checks pass on Linux. `tests/export_check.gd` is new: it plays the exported game and talks to
the people in the levels. Run it after every export. Not tried on a real Windows PC.

## Milestone 12: The king's army (2027-01-01)

**Built:** four new enemies and new looks for Eiran and King Malgrave, all from the developer's own designs. Each enemy
asks for another way of fighting. Greyford uses all four.

| Enemy | Health | What he does | What beats him |
| --- | --- | --- | --- |
| Pikeman | 130 | Hits from three tiles away, pushes you back when you are close | Dodge past the point |
| Archer | 60 | Shoots, and steps back | Leave the red line, then close in |
| Shieldbearer | 190 | Stops arrows and light attacks | A heavy attack knocks the shield aside for 4 seconds |
| Assassin | 65 | Steps aside from 85 percent of all hits | A parry, then every hit lands |

**How it fits together**
- `Enemy` can now shoot, keep a distance and step back. The numbers are in `EnemyData`. `Shieldbearer` and `Assassin` add their own skill to it.
- `Hurtbox.judge` lets an enemy decide what happens to a hit. `AttackData.breaks_shields` marks attacks that knock a shield aside.
- `FighterSprite` shows attack pictures for the hunter and for enemies.
- `tools/art/looks.py` holds what everybody wears, `tools/art/draw_army.py` draws the army.
- `Interactable.tells_about` opens a page in the glossary. That is how the hunter learns about the king.

**Tested** in Godot 4.8 stable on Linux: all ten automatic checks pass. `tests/army_test.gd` is new. It checks each skill and wins
three fights against each enemy. Every picture was also looked at in the game.

**Not tested:** how hard the fights feel to a person, a real gamepad and a real Windows PC.

**Temporary guesses, not final design**
- All numbers except the 85 percent.
- The soldier with the sword from the prologue stays, and wears the new armour. So does Captain Varrek, with gold.
- Eiran's eyes do not glow yet. They glow in the design, and that fits the moment when he gets the spectral powers.
- A statue of King Malgrave in Greyford.

## Milestone 11: Chapter 1, part 1: the road to Greyford (2027-01-01)

**Built:** chapter 1 begins. Eiran follows the army to a bridge with a guard, asks three frightened villagers about the king,
stops an execution in the village square, frees three prisoners and hears about the outpost. Four soldiers, in three fights.

**How it fits together**
- The map is `greyford.tscn`. Its ground is painted from `tools/art/greyford_ground.png`, where blue is a river and light grey is paving.
- `river.gdshader` lets light drift down the water. The river is closed with collision boxes, except at the bridge.
- Each prisoner is two things in the level: the kneeling one **Hides** itself and **Shows** the standing one.
- Every part now begins with full health and stamina.
- The prologue no longer stops with its own end screen. It leads into chapter 1.

**After playing part 3,** the developer found everything good so far.

**Tested** in Godot 4.8 stable on Linux: all nine automatic checks pass. `tests/greyford_test.gd` is new and plays this part to the end.
Every scene was also looked at.

**Not tested:** a real gamepad and a real Windows PC.

**Temporary guesses, not final design**
- All texts and names: Oswin, Hanne, Jory, Rowan, Wenna, Garrick.
- The king's past: raiders killed his family, he found iron in his mountains, and red stands for his family's blood.
- The covered wagon with a green light, as a first hint at the crystal.

## Milestone 10: Prologue, part 3: the morning after (2027-01-01)

**Built:** the prologue is complete. Eiran wakes up in the ruins, searches the village, hears from the dying chief why the king
did this, and gets his ring. He stops two soldiers who came back, buries the dead, makes his vow and leaves by the forest road.

**How it fits together**
- `QuestData`: **Starts Lying** lets the hunter wake up on the ground.
- `QuestStep`: with a **Count** above 1, each thing counts once. Without dialogue, each thing says its own lines.
  **Hours Pass** turns the screen black and moves the clock.
- `Interactable`: **Shows** and **Hides** change the level when a step is done, for example new graves.

**After playing part 2,** the developer found it good and saw no slow movement near the fires.

**Tested** in Godot 4.8 stable on Linux: all eight automatic checks pass. `tests/morning_test.gd` is new and plays part 3 to the end.
Every scene was also looked at.

**Not tested:** a real gamepad.

**Temporary guesses, not final design**
- All texts. Mira and Tobin survive and point to the next village, Greyford.
- The ring: +10 health and +10 stamina.
- The two soldiers who come back, so that this part also has a fight.
- The fallen villagers are the same pictures as the living ones, lying down. There is no blood.

## Milestone 9: Prologue, part 2: the attack (2027-01-01)

**Built:** part 1 now leads straight into part 2. Eiran runs back at sunset, meets Mira at the edge of the forest, fights two
soldiers on the road, saves Tobin and stands against Captain Varrek. Nobody can win that fight. The captain knocks him
out and lets him live. New: the burning village, pictures for the soldier and the captain, and a start menu to choose the part.

**How it fits together**
- `QuestData` says where and when a part starts, what the hunter wears, and which part follows. `StartMenu` lists the parts in `main.tscn`.
- `QuestPlace` completes a step when the hunter gets there.
- A `QuestStep` can heal the hunter. **Is Hopeless** marks a fight that the story decides. It ends when the hunter
  is almost dead, or when his enemy has lost 40 percent of his health.
- `MonsterSpawn` with **Waits In Sight** stands in the level before its step begins. Until then it can't be hurt.
- **Fire Factor** on `Atmosphere` makes the fires less bright where many burn close together.

**Tested** in Godot 4.8 stable on Linux: all seven automatic checks pass. `tests/attack_test.gd` is new and plays part 2 from
the start menu to the end, including losing once. The start menu and every scene were also looked at.

**Not tested:** a real Windows PC, a slow computer with this many fires, and a real gamepad on the start menu.

**Temporary guesses, not final design**
- All texts, and the captain's name.
- The part starts at 19:00, so that night falls during the fight. The clock still decides the look.
- Three soldiers, one at a time, with the same strength as in the practice fight. Tobin's drink gives back all health.
- The captain's numbers.

## Milestone 8: Prologue, part 1: before the attack (2027-01-01)

**Built:** the game now starts on a normal morning. Eiran wakes up at home, opens his chest, puts on his
clothes, chooses his weapons, talks to Chief Aldric, hunts three deer and two grey wolves, and kills the
great wolf at its den. It ends when he sees smoke over the village. New: two maps with a door between them, five
villagers who talk, the gear screen (I), the glossary (G) and the weapon choice.

This replaces the first quest, "The Great Wolf". Its burned village is kept as `burned_village.tscn` for a later part.

**After playing this version,** the developer liked it and asked to remove E as a key for blocking and parrying.
Right click, L and the gamepad's LB still do it.

**How it fits together**
- `main.gd` changes the map (`Level`) when a `Doorway` is used. The arrow points to the door when the goal is in another map.
- A `QuestStep` can now need several targets, give items and show a hint. The quest is `resources/quests/a_hunters_morning.tres`.
- `Belongings` knows what is owned and what is worn. Only worn items count. `ItemData` says where an item is worn.
- `Glossary` notes an animal once it is near, and its advice appears after the first one is beaten. The texts are in `resources/enemies/`.
- `Prey` is an `Enemy` that runs away instead of attacking.
- A weapon file with **Available** off is shown in grey and can't be chosen.

**Fixed:** the hunter could slip between the trees at the left and right edge and leave the map. `Level` now has a closed edge.

**Tested** in Godot 4.8 stable on Linux: all six automatic checks pass. `tests/prologue_test.gd` replaces `quest_test.gd` and
plays this part from start to finish with simulated keys and mouse. Every new screen was also looked at.

**Not tested:** a real Windows PC, and a real gamepad on the new screens.

**Temporary guesses, not final design**
- All names except Eiran, and all texts.
- The bonuses: hood +5 health, jacket +10 health, trousers +5 health, boots +10 stamina, amulet +20 health.
- Number of animals and their strength. Deer have 26 health, so one strong arrow is enough. Grey wolves have 60.
- The game starts at 7:00.
- Clothes do not change how the hunter looks yet.
- Only the sword and bow can be chosen, because the other four weapons are not built.

## Milestone 7: Attack animations (2027-01-01)

**Built:** drawn pictures for the light and heavy sword attacks, both bow shots, blocking, parrying
and the dodge, which is now a roll. They replace the plain lines. The arrow has a picture too.
Damage, reach and attack timing are unchanged.

**Controls changed at the developer's request:** on the mouse, a left click is a light attack and holding left
is a heavy one. Right click parries and holding right blocks. Keys and gamepad work as before. A light attack by
mouse now starts when the button is let go, and a heavy one after holding for 0.2 seconds (**Hold Time**
on the CombatInput node in `player.tscn`).

**After playing this version,** the developer approved the new controls and the hold time, and asked for a
longer parry: a hit is now parried for 0.3 seconds after raising the guard, instead of 0.2.

**How it fits together**
- `HunterSprite` shows what the hunter is doing. It follows the attack's clock and decides nothing.
- `ActionDrawings` (files in `resources/drawings/`) describes one sheet: 16 directions, one row each.
- The trail of the blade and the glints are in a second sheet (`_e.png`) that shines at night.
- The sword and bow are part of the hunter's picture, so they also throw a shadow.
- `tools/art/draw_actions.py` draws all of it.

**Tested** in Godot 4.8 stable on Linux: all six automatic checks pass. `tests/pictures_test.gd` and `mouse_test.gd` are new.
The attacks were also looked at in the village by day and by night.

**Not tested:** a real Windows PC.

**Temporary guesses, not final design**
- A glint on the blade or arrowhead shows that a heavy attack is about to go off.
- The hunter is less see-through while dodging than before (75 percent instead of 50), or the roll is hard to see.
- The sword is in hand only while fighting, not while walking.
- The soldier's sword is still a plain line.

## Milestone 6: Day and night (2027-01-01)

**Built:** a clock that decides the look. Morning and afternoon use `resources/looks/day.tres`, and
night uses `night.tres`. Story scenes follow the clock. This replaces the night that the wolf hunt
switched on in milestone 5. The word under the weapon shows the time of day.

**How it fits together:** `DayClock` in the main scene counts the hours and tells `Atmosphere` when
night begins or ends. It stands still during talks.

**Tested** in Godot 4.8 stable on Linux: all four automatic checks pass, with new ones for the clock.

**Decided by the developer:** a whole day takes 24 real minutes, so one minute is one game hour.

**Approved by the developer after playing milestone 5:** the look and the speed on their PC.

**Temporary guesses, not final design**
- Morning is 6:00 to 12:00, afternoon 12:00 to 20:00, night 20:00 to 6:00. A new game starts at 15:00.
- Dusk and dawn fade over one game hour.
- Time changes only the look so far, not monsters or people.

## Milestone 5: The art style (2027-01-01)

**Built:** the look the developer chose: clear top-down pixel art with warm evening light, long
shadows, mist, glow and a camera lens that blurs what is far from the hunter. Night falls when the
wolf hunt begins, and the evening light comes back on the way home. New pictures for the hunter,
survivor, wolf, houses, forest and ground. The chapel ruin, garden and carts are new in the village.

**How it fits together**
- `scenes/world/atmosphere.tscn` holds the light, shadows, mist and lens. It never affects the game.
- A mood is a file in `resources/looks/`. A quest step can name one, and `main.gd` then fades to it.
- Every picture has a second one (`_n.png`) that tells the light which way each pixel faces.
- Pictures in the group `still_shadow` or `moving_shadow` get a shadow from `ShadowLayer`.
- Trees and houses turn see-through where they would hide the hunter (`standing.gdshader`).
- Houses are now solid things in `scenes/props/` instead of rooms built from wall tiles.
- The window now draws at full sharpness (`canvas_items`), so light is smooth over sharp pixels.
- `tools/art/draw_art.py` draws all the pictures.

**Tested** in Godot 4.8 stable on Linux: all four automatic checks pass.

**Not tested:** a real Windows PC, and speed on a real graphics card.

**Temporary guesses, not final design**
- Night during the wolf hunt, and evening again afterwards.
- The amount of blur, mist and darkness. All of it can be changed in `resources/looks/`.
- The soldier and the practice map still have placeholder art. Sword and bow are still drawn as simple
  lines, and there are no attack drawings yet.
- The village ground is one painted picture. To change a road, edit `tools/art/village_ground.png`
  (one pixel is one tile) and draw it again.

## Milestone 4: The first quest, "The Great Wolf" (2027-01-01)

**Built:** a burned village, a forest and a wolf's den; one quest from start to finish (talk to the
survivor, find the tracks, kill the great wolf, return); the wolf as a second enemy with a bite and a
long pounce; talk box, task display and arrow; a reward of 30 coins and an amulet (+20 health).

**How it fits together**
- `resources/quests/the_great_wolf.tres` holds the whole quest as data: texts, steps and reward.
  Each step names a `target`.
- In `scenes/world/village.tscn`, an `Interactable` (person or thing) or `MonsterSpawn` has the same
  name as its `id`. That is how a step finds its place.
- `QuestLog` remembers the step, `Interaction` notices the talk key, `DialogueBox` shows the talk and
  `QuestDisplay` shows the task. `main.gd` connects them.
- `Belongings` on the hunter holds coins and items.
- The soldier fight moved to `scenes/main/practice_fight.tscn`. Its rules did not change.

**Tested** in Godot 4.8 stable on Linux: `tests/quest_test.gd` (new) plays the quest with simulated
keys, including a death, a win and the reward. The three older checks also pass.

**Not tested:** a real gamepad, the new sounds by ear, and this version on a real Windows PC.

**Problems found and fixed**
- The wolf first attacked so often that dodging left no time to strike back, while hammering one
  attack won. It now pauses longer, but has more health and bites harder.

**Temporary guesses, not final design**
- The story texts, the unnamed survivor, and the great wolf as the first monster.
- F (gamepad A) to talk. The game holds still during a talk.
- All wolf numbers, the reward, and that the amulet works without being put on.
- Dying sends the hunter back to the village without losing progress.
- All new art and sounds are placeholders.

**Not in this milestone:** saving, experience, shops, an inventory screen, choices in talks, and more
quests. Coins can't be spent yet.

## Milestone 3: Bow, block, parry, stagger and stun (2027-01-01)

**Built:** a bow with a quick and a strong shot, switching between sword and bow, blocking,
parrying, and a stagger bar that leads to a stun.

**How it fits together**
- `Guard` decides whether a hit is taken, blocked or parried. `Stagger` holds the yellow bar.
- `MeleeAttack` is now called `WeaponAttack`, because it also shoots the bow. `Arrow` is the
  flying arrow. The bow is another settings file, `resources/weapons/bow.tres`.

**Tested** in Godot 4.8 stable on Linux: `tests/defence_and_bow_test.gd` (new),
`tests/combat_test.gd` and `tests/foundation_test.gd` pass. They include a full win by parrying.

**Not tested:** a real gamepad, the new sounds by ear, and this version on a real Windows PC.

**Problems found and fixed**
- A parry pushed the soldier out of reach of the counter-attack. He now only steps back a little.
- The simulated mouse in the checks was stuck in a corner, so the old aiming check proved little.
  It now checks the exact direction. The game itself was fine.

**Temporary guesses, not final design**
- The keys and the parry timing were approved after playing on 2027-01-01.
- Blocking works from every side. Blocking removes 80 percent of the damage, as the design asks.
- All other numbers for the bow, guarding, stagger and stun. Arrows are unlimited, as the design asks.
- A heavy attack still interrupts the soldier, besides filling the stagger bar.
- Water stops arrows, because it counts as solid ground.

**Not in this milestone:** spectral powers, enemies who block or shoot, and deflecting arrows.

## Milestone 2: First sword fight (2027-01-01)

**Built:** light and heavy sword attacks, dodge with a safe moment, health, stamina, and one
soldier who chases, warns, and uses a slash up close and a lunge from further away. The fight can
be won or lost and then restarted. Hit feedback: white flash, short freeze, push back, sparks,
camera shake and sound.

**How it fits together**
- `scripts/combat/` holds small parts used by both the hunter and the soldier: `Health`,
  `MeleeAttack` (windup, active, recovery), `Hurtbox` (what can be hit) and `HitReaction`.
- `AttackData`, `WeaponData` and `EnemyData` hold only numbers, saved under `resources/`.
- `player.gd` and `enemy.gd` decide what to do. `main.gd` connects them to the screen display.

**Tested** in Godot 4.8 stable on Linux: `tests/combat_test.gd` and `tests/foundation_test.gd`
pass. The combat check includes a full win and a full loss with simulated key presses and clicks.

**Not tested:** a real gamepad, the sound by ear, and the exported program on a real Windows PC.

**Problems found and fixed**
- Rolling past the soldier dragged him along. Their bodies now ignore each other during a roll.
- The soldier got stuck behind a tree trunk. He now sidesteps it.
- Mashing one attack won too safely, so the soldier got more health and damage.

**Temporary guesses, not final design**
- The soldier as the first enemy. The controls, aiming, difficulty and 16 x 24 character size
  were approved after playing on 2027-01-01.
- A heavy attack always interrupts the soldier. This stands in for the real stagger system.
- The soldier, the drawn sword, all sounds and the screen display are placeholders.

**Not in this milestone:** bow, blocking, parrying, stagger build-up, stun and spectral powers.
The soldier sidesteps small things like trees, but does not find a way around long walls.

## Milestone 1: Project foundation (2027-01-01)

**Built:** project settings (480 x 270, 16 x 16 tiles, nearest-neighbour, whole-number
scaling, 960 x 540 window), test map, player with eight-directional movement, wall
collision, and a following camera with limits set by each map.

**Tested** in Godot 4.8 stable on Linux. The game opens without script or scene errors, and
`tests/foundation_test.gd` passes: same speed in all eight directions, solid walls,
sliding along walls, camera stays on the map, no camera jitter.

**Not tested:** the exported program on a real Windows PC, and a physical gamepad
(only simulated stick input).

**Problems found and fixed**
- The hunter drifted sideways when walking straight into a wall, caused by a tiny rounding error.
- The camera could shift by one pixel late in a straight walk.

**Technical choices**
- The renderer is Compatibility, which suits 2D and runs on older PCs.
- The camera uses its own small smoothing script, because Godot's built-in smoothing
  rounds the camera and player separately and makes the player shake.

**Temporary guesses, not final design**
- Controls: WASD, arrow keys, gamepad stick and D-pad (approved on 2027-01-01).
- Walking speed: 90 pixels per second (approved after playing on 2027-01-01, as was the camera). At 60 frames per second this alternates between
  1 and 2 pixels per frame, which is normal for pixel art. 60 or 120 would be perfectly regular.
- Hunter picture: 16 x 24 pixels, four drawings; diagonals use the side view.
- Everything in `art/` is placeholder art.
- The gamepad stick has one speed, with no slow walk.
