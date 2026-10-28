# Temporary platforms

Drag `TemporaryPlatforms.tscn` into your level, select it, and paint its single TileMap brush. The placeholder is a flat-color 8x8 tile.

Landing on a connected platform starts gentle warning shakes. The cells disappear with their collision, retain an outline, and return with collision after the respawn delay when the player is clear. Separate islands activate independently. Player respawn restores them. They are one-way platforms, so you can jump through them from below.

Adjust Warning Time, Respawn Time, Tile Stagger, and Shake Frequency in the Inspector. Set Shake Frequency to 0 to disable vibration. See `res://BUILDING_BLOCKS.md` for the other building scenes.
