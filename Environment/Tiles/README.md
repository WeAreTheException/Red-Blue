# Environment terrain

Use `SolidTerrain.tscn` for the original flat 8x8 solid terrain, or `SnowTerrain/SnowTerrain.tscn` for the native Snow and Grass smart brushes. Both have world collision built in; no extra collision bodies or EnvironmentBody script are needed.

Drag a terrain scene into your level, select it and paint in the TileMap panel. For snow/grass choose Terrains > Snow or Grass > Connect. Keep layers at scale 1 unless deliberately changing world proportions.

Color blocks, spikes, and temporary platforms remain separate reusable scenes. See `res://BUILDING_BLOCKS.md` for every ready-to-use piece. The adve source art and YATI import files live in `res://Environment/Tiles/Adve/`.
