# Paintable spikes

Open `res://Levels/Sandbox/SpikeTilesTest.tscn` and press F6.

Select NormalSpikes, YellowSpikes, or BlueSpikes. In the TileMap panel choose a source named Standard Up, Standard Right, Standard Down, or Standard Left, select its single tile, then paint. Right-click erases. The grid is 8 x 8, matching terrain and color blocks. Flip/transpose paint controls also change the hazard direction correctly.

For your own level, drag one or more of these empty layers into it:

- `res://Environment/Tiles/Spikes/NormalSpikes.tscn`
- `res://Environment/Tiles/Spikes/YellowSpikes.tscn`
- `res://Environment/Tiles/Spikes/BlueSpikes.tscn`

Place layers at scale (1, 1), aligned to the same grid as your terrain. Paint floor spikes in the cell directly above the floor, ceiling spikes directly below the ceiling, and wall spikes in the cell beside the wall. No separate EnvironmentBody script, area, or hand-drawn collision is needed.

Normal spikes always kill on contact. Yellow and blue spikes are solid and lethal while their color matches the player; otherwise they are dim and passable. Their tint uses #f2ab37 and #72f8ff. Normal retains the original grayscale art. The full supplied Celeste sheet is stored in CelesteSpikes.png unchanged; the TileSet selects only its four standard/default spike regions, excluding labels and teal background.

Damage Rule defaults to Any touch, matching the existing EnvironmentBody default. Into spike face enables the existing directional behavior: moving into the tips kills, moving away does not. Existing death, respawn, and color-ejection hazard protection are reused. Each painted orientation generates one EnvironmentBody with a collider per tile, instead of a new gameplay script or body for every spike. Native TileMap collision is deliberately disabled to avoid duplicate colliders.

The test room includes normal, yellow and blue floor strips, and all four orientations of each. Existing hand-built level spikes have been left in place; these paintable layers are ready to use in chapter rooms.

Art source supplied by the user: PC _ Computer - Celeste - Hazards - Spikes.png (Celeste standard/default spikes). Keep the original game's attribution when distributing these borrowed art assets.
