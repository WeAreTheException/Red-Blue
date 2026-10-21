# Solid terrain tiles

- SolidTerrain.tres is the shared 8 x 8 TileSet. Its tile is exactly #090d11.
- SolidTerrain.tscn is an empty reusable TileMapLayer with that TileSet and collision enabled.
- The tile is fully solid on physics layer 2 (the same layer as ordinary world geometry). It needs no EnvironmentBody script.
- SolidTerrain.svg is the editable vector source. Godot imports it automatically; nearest filtering is set on the layers.
- Hostile and color-reactive objects keep their existing EnvironmentBody / polygon setup.

## Try painting

1. Open res://Levels/Sandbox/TileMapPlayground.tscn.
2. Select SolidTerrain in the scene tree. Open the TileMap panel at the bottom of the editor.
3. Select the single dark tile in the atlas and choose the Paint tool in the TileMap toolbar. Left-click or drag in the 2D view to paint. Right-click to erase. The rectangle tool fills larger areas.
4. Save, then press F6 (Run Current Scene). Walk, jump, dash and grab/climb the tile walls using your existing controls. Press 1 to test death and checkpoint respawn.
5. Stop the game before making more edits. Existing scenes and the project's main scene are unchanged.

## Add terrain to a level

Add a TileMapLayer node to your level. In its Tile Set inspector field, choose Load and select res://Environment/Tiles/SolidTerrain.tres. Set Texture Filter to Nearest, or drag SolidTerrain.tscn into the level and select its root to paint.

Paint on the 8px grid at scale (1, 1). TileMap cells have built-in collision, so you do not add CollisionPolygon2D nodes or attach EnvironmentBody. Keep the layer position aligned to multiples of 8 if you want it to line up with existing terrain.

When replacing old plain terrain, paint the new region, then remove the corresponding old StaticBody2D/collision and visual polygons together. Do not leave both collision systems overlapping. Leave any scripted, hostile, moving, or color-reactive object alone. This change provides the new building tools and playground; it does not rasterize or alter your existing level layouts.

This is a flat solid tile: adjacent cells join seamlessly, so no terrain/autotile rules are needed. To add decorative edges later, add atlas tiles to the shared TileSet; changing a tile's physics affects every level using it.

Godot painting reference: https://docs.godotengine.org/en/stable/tutorials/2d/using_tilemaps.html
