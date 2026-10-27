# Temporary platform TileMap

Open `res://Levels/Sandbox/TemporaryPlatforms/TemporaryPlatformsTest.tscn` and press F6.

Select TemporaryPlatforms, then use the TileMap Paint tool to paint the single 8x8 placeholder tile. Connected tiles crumble together when the player lands on top. They shake for 0.35 seconds, disappear, leave an outline, and return after 2 seconds when the player is clear. You can jump through them from below. Separate islands activate independently. Player respawn resets them.

For another level, instance `res://Environment/Tiles/TemporaryPlatforms/TemporaryPlatforms.tscn` and paint. Keep scale at 1. Adjust Warning Time, Respawn Time, and Tile Stagger, and Shake Frequency in the Inspector. Shake Frequency defaults to 4 gentle nudges per second; set it to 0 to disable shaking. The placeholder is a solid gray-blue 8x8 square, with no highlight or texture. No downloaded tileset art is used.

Existing environment, color blocks, and spikes retain their original tilesets.
