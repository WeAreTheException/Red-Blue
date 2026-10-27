# YATI import example

YATI 2.2.7 is installed under `res://addons/YATI/` and enabled in Project Settings > Plugins.

`map.tmx` is the original adve example map; `tiles.png` is the unchanged source image. The copied `tiles.tsx` has its outdated image dimensions, column count and tile count corrected to 192x168, 24 columns and 504 tiles. Original files in Downloads are unchanged.

Open `map.tmx` from Godot's FileSystem to inspect its imported scene. The importer reads the external `tiles.tsx` automatically. Keep the TMX, TSX and their referenced image together, preserving relative paths. You do not need to import the TSX separately.

Select the TMX in FileSystem and use the Import dock for YATI settings. `Map Wangset To Terrain` imports authored terrain rules when present. `Save Tileset To` can write the generated TileSet to a `.tres` for native Godot painting. This particular pack has no authored collision or terrain rules, so importing it does not invent either. Add those in Tiled or Godot before using the art as solid terrain.

Existing chapter terrain, color blocks, spikes and the temporary-platform gym are unchanged by installing the importer. This map is an isolated art/import example, not a replacement level.

Open `res://Levels/Sandbox/TiledImport/TiledImportPreview.tscn` and press F6 for a framed art preview.

`atlas.tmx` lays out every tile ID in sequence using the corrected external TSX. YATI exports its complete 504-tile atlas to `AdveTiles.tres`, which can be assigned to a normal Godot TileMapLayer for painting. Select atlas.tmx > Import to see the configured Save Tileset To path. Avoid editing the generated resource directly if you will reimport, because regeneration replaces it; duplicate it to author game-specific collisions or terrain rules.
