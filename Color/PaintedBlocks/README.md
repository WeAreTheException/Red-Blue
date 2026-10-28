# Color block layers

Drag `YellowBlocks.tscn` or `BlueBlocks.tscn` into a level. Select the layer and paint with its single brush tile in the TileMap panel. The shared ColorSystem and player provide switching and ejection; collision regions are generated from your painted cells. Do not add duplicate collision shapes.

Keep the layer at scale 1 on the 8x8 grid. Touching cells merge into regions; holes and separated islands are preserved. Visual settings and affiliation are in the Inspector. `RedBlocks.tscn` remains a compatibility alias for yellow.

See `res://BUILDING_BLOCKS.md` for the other building pieces. Ejection rules are documented in `res://Color/ColorChange/BlockEjectionRules.md`.
