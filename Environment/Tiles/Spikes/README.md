# Paintable spikes

Open `res://Levels/Sandbox/SpikeTilesTest.tscn` and press F6.

Select NormalSpikes, YellowSpikes, or BlueSpikes. In the TileMap panel choose a source named Standard Up, Standard Right, Standard Down, or Standard Left, select its single tile, then paint. Right-click erases. The grid is 8 x 8, matching terrain and color blocks. Flip/transpose paint controls also change the hazard direction correctly.

For your own level, drag one or more of these empty layers into it:

- `res://Environment/Tiles/Spikes/NormalSpikes.tscn`
- `res://Environment/Tiles/Spikes/YellowSpikes.tscn`
- `res://Environment/Tiles/Spikes/BlueSpikes.tscn`

Place layers at scale (1, 1), aligned to the same grid as your terrain. Paint floor spikes in the cell directly above the floor, ceiling spikes directly below the ceiling, and wall spikes in the cell beside the wall. No separate EnvironmentBody script, area, or hand-drawn collision is needed.

Normal spikes are always active. Yellow and blue spikes are active while their color matches the player; otherwise they are dim. Every spike uses the same velocity-based contact rules below. Their tint uses #f2ab37 and #72f8ff. Normal retains the original grayscale art. The full supplied Celeste sheet is stored in CelesteSpikes.png unchanged; the TileSet selects only its four standard/default spike regions, excluding labels and teal background.

Spikes have one behavior, matching Celeste's standard spike checks. Their non-solid rectangular hazard strip is three world pixels thick at the mounting edge. Actual player velocity determines safety: moving in the direction the tips point is safe; moving toward them, parallel to them, or standing still can kill. Upward spikes also require the player's physical feet to be at or above the strip's bottom. The hazard uses Celeste's player hurtbox: the normal collider with its bottom two pixels excluded (including crouching). Artwork shape and transparent gaps do not change the strip. Checks run after player movement and continuously during overlap. Colored activation and the game's ejection hazard protection remain supported; activating spikes does not eject the player.

Each painted orientation generates one CelesteSpike body containing a separate hazard strip for each tile. Native TileMap collision and authored body colliders stay disabled. The four source IDs select up, right, down and left; flip/transpose painting controls also affect facing.

The test room includes normal, yellow and blue floor strips, and all four orientations of each. Existing hand-built spike nodes now use the same CelesteSpike behavior; their artwork and placements remain unchanged.

Art source supplied by the user: PC _ Computer - Celeste - Hazards - Spikes.png (Celeste standard/default spikes). 


## Body color matching

Keep the spike body a single flat #f2ab37 in Spike2Yellow.png. Keep the needle and outline their own distinct colors. No mask image is required: SpikeBodyGradient.gdshader changes only pixels matching the body's original yellow. The needle and outline retain their exact RGB values.

On the YellowSpikes layer, Match Block Gradient is enabled by default. Paint spikes directly adjacent to matching painted color blocks; their mounting edge must touch the block's grid boundary. At runtime the layer finds the block at each spike base and copies that connected block's top/bottom colors and attachment height. Top spikes match the yellow top, bottom spikes match the orange bottom, and side spikes match their height. This also works when the spike and block layers have different positions, as long as their cells actually touch in world space. Changes to painted cells refresh the links. A spike without a matching block keeps its authored PNG colors. Turn Match Block Gradient off to restore authored colors for the whole layer.

The editor still shows the authored PNG; run the scene to see automatic matching. Collision and Celeste spike rules are independent of these visual materials.
