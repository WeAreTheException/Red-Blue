# Wooden one-way platforms

Paint One-way Wood in the terrain palette, or drag OneWayPlatforms.tscn into a level for a separate dedicated layer. New Level templates already include that layer.

Use the terrain Connect brush to place a horizontal strip with end caps and varied middle planks. The five pieces come directly from atlas cells (17,2) through (21,2). Each cell is 8x8, with a thin, native one-way collider aligned to the plank top. Jump through from below and land from above. Surface sound is wood.

The atlas background is removed by the existing decoration cutout shader. No player movement tuning is changed. Dropping through on Down+Jump is not implemented by this tile asset.

End braces now appear only beside a solid tile. Unsupported ends stay flat. PlankSupports.gd handles this in the editor and runtime, across adjacent terrain layers. Painting/removing a supporting tile refreshes the end automatically.
