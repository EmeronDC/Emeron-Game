# Development Log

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
- Controls: WASD, arrow keys, gamepad stick and D-pad.
- Walking speed: 90 pixels per second. At 60 frames per second this alternates between
  1 and 2 pixels per frame, which is normal for pixel art. 60 or 120 would be perfectly regular.
- Hunter picture: 16 x 24 pixels, four drawings; diagonals use the side view.
- Everything in `art/` is placeholder art.
- The gamepad stick has one speed, with no slow walk.
