# Temporary platforms

Drag `TemporaryPlatforms.tscn` into your level, select it, and paint any of its three 8x8 TileMap variations. The artwork comes from the three gray tiles at sheet coordinates (17, 8), (18, 8), and (19, 8) in Adve/tiles.png. All three share the same collision and crumble behavior, and mixed variations on a connected ledge crumble together. Existing painted platforms use the first variation automatically.

Touching a connected platform from above, either side, or underneath starts gentle warning shakes. The cells disappear with their collision, retain an outline, and return with collision after the respawn delay when the player is clear. Separate islands activate independently. Player respawn restores them. They are solid on every side, so they block side movement and jumps from underneath until they crumble.

Adjust Warning Time, Respawn Time, Tile Stagger, and Shake Frequency in the Inspector. Set Shake Frequency to 0 to disable vibration. See `res://BUILDING_BLOCKS.md` for the other building scenes.
