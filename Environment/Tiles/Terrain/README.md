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


Aquatic terrain: the shared Terrain scene now has an Aquatic Connect brush.
AquaticTerrain.tscn is a focused preset with ground, Decoration and WaterSurface
layers. The full aquatic perimeter (sheet x8/14, y7/13) is in the shared
Decoration palette and AquaticDecoration.tres. Aquatic solids use stone sounds.

Select WaterSurface and paint Terrains > Water Surface > Connect. It has no
collision; it is the decorative top line of water. Its original blue artwork
is preserved in blue mode, and turns #f2ab37 / #cd5f2a in yellow/orange mode.
It can also be instanced separately from ../WaterSurface/WaterSurface.tscn.

One-way plank ends automatically hide their diagonal braces when the side
has no solid tile. Supports may be on the same layer or a separate terrain
layer. Use the Terrain, SnowTerrain, or OneWayPlatforms scene so the editor
and runtime support check is present. Collision remains one-way.
