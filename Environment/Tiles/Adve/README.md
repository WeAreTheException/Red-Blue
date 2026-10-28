# Adve source tiles and YATI import

`tiles.png` is the unchanged adve art. `tiles.tsx` contains the corrected 192x168 image dimensions, 24 columns, 504 tiles, and an 8x8 grid.

`map.tmx` is retained because Ch1_L1B currently instances that imported map. `atlas.tmx` and `AdveTiles.tres` expose all tiles for authoring, with YATI's Save Tileset To configured to the native resource. These source files are not a demo gym.

YATI remains installed and enabled under `res://addons/YATI/`. Keep TMX, TSX and referenced image files together. Source TSX has no authored terrain/collision rules; use `res://Environment/Tiles/SnowTerrain/SnowTerrain.tscn` for configured snow/grass smart painting. It has its own authored resource independent of raw atlas reimports.
