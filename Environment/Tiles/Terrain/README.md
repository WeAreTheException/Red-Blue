# Terrain authoring

Drag Terrain.tscn into a level. Select its root TileMapLayer, open Terrains,
choose Snow, Grass or Dirt (Wood/Stone are also available), then paint with
Connect. Material is selected by the brush, so one scene can mix terrain types.

GrassTerrain.tscn, SnowOnlyTerrain.tscn and DirtTerrain.tscn are optional focused
presets with only that material's ground atlas. Each has a Decoration child.
To paint that child in a scene instance, enable Editable Children in Godot's
right-click menu, select Decoration, then paint from Tiles, not Terrains.
Ground has collision; Decoration never does. Keep grid 8x8 and scale 1.

Decoration includes the source sheet's full surrounding rows and side columns:
dirt y0/6 and x0/6, grass y7/13 and x0/6, snow y14/20 and x0/6.
These are manual decoration stamps; they are not auto-placed with terrain.
The sheet's original background is removed by the existing cutout shader.

Footsteps, landings and wall contact use the actual contacted tile's surface
metadata, not the scene name. Grass uses grass recordings, snow uses snow, and
dirt uses dirt. If two solid TileMapLayers overlap, audio prefers the higher
Z Index, then the later layer in the scene tree. Avoid duplicate overlapping
solid layers when replacing terrain; paint over the existing cells instead.

Existing SnowTerrain scenes and their source IDs remain compatible. No authored
level layouts have been migrated or replaced.
