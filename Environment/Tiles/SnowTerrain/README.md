# Native snow and grass terrain painting

## Try it

1. Open `res://Levels/Sandbox/TerrainPainting/TerrainPaintGym.tscn`.
2. Select **SnowTerrain** in the scene tree.
3. In the bottom **TileMap** panel, choose **Terrains** (rather than picking individual atlas tiles).
4. Select **Snow** or **Grass** and use **Connect** painting. Drag to draw ground; right-click to erase. The rectangle tool can fill larger shapes.
5. Save and press **F6** to play the gym. A Spawn marker creates your normal player; CameraBounds frames the room.

Edges and outside corners follow neighboring cells automatically. Interior tiles and flat top caps choose visual variants within your selected biome. Snow always paints snow; Grass always paints grass. There is no automatic mixing between them. Choose the other brush only when you want to change the material. Each biome has independent terrain rules, with no invented snow-to-grass transition artwork. Random choices are saved in the scene, so the artwork doesn't shuffle every time you run the game. Repainting an already valid tile may preserve its current variant; erase and repaint a patch to reroll it.

## Use in another level later

Instance `res://Environment/Tiles/SnowTerrain/SnowTerrain.tscn`, or assign `SnowTerrain.tres` to a new TileMapLayer. Keep the grid at 8x8 and the layer scale at 1. It has full-cell solid collision on world layer 2 and requires no EnvironmentBody script or extra collision nodes. This setup has not been applied to your existing chapter levels.

For decoration, instance `SnowDecoration.tscn`. Select source **Decoration only - plants and icicles** in the Tiles palette and paint plants above ground or icicles below it. Decorations have no collision. Their shader removes only the source sheet's flat background; it doesn't recolor the artwork. Decoration placement is manual and independent of solid terrain painting.

## Adjust variation

Select a tile in the TileSet editor and adjust its **Probability** to control variation within that biome. Snow and Grass are separate terrain sets, so no probability setting causes snow to become grass. Keep the imported `AdveTiles.tres` separate: this authored terrain resource is not overwritten by YATI reimports.

## Source and rule coverage

The setup uses the unchanged adve PNG through the YATI-imported atlas. Snow uses atlas x=1..5, y=15..19. Grass uses x=1..5, y=8..12. Plants use y=7; snow icicles use y=20. Indices start at zero.

Godot's built-in **Match Sides** mode fits this pack's four-way border artwork. All 16 cardinal neighbor patterns have rules. The original sheet has no dedicated complete set of one-cell-thin strip tiles or diagonal inside-corner pieces; thin strips use the closest existing caps, and diagonal-only corners don't add bespoke art. Use thicker ground for the cleanest border appearance. No missing artwork has been fabricated or recolored.

`Tools/Tiles/BuildSnowTerrain.gd` is an optional offline authoring tool, not a runtime system. Rerunning it overwrites SnowTerrain.tres, so don't rerun it after hand-editing probabilities or rules unless you intend to rebuild those settings. The gym and the ground layer need no custom gameplay script.

Color blocks, spikes, temporary platforms, existing levels, and the project's main scene are unchanged.
