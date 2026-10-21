# Paintable color blocks

## Try the test room

Open **res://Levels/Sandbox/ColorBlocksTest.tscn** and press **F6**. The room contains yellow and blue rectangles, an L-shape, and an arch. Use your normal movement and color-swap controls. Bright blocks are solid; dim blocks are passable. Press 1 to test respawning.

## Paint your own shapes

1. Stop the running game and open ColorBlocksTest.tscn.
2. Select **YellowBlocks** or **BlueBlocks** in the scene tree.
3. Open the bottom **TileMap** panel and select the single square brush tile. The palette tile is white; the selected layer gives it its yellow or blue color.
4. Choose Paint and left-click/drag in the 2D view. Right-click/drag erases. Use the Rectangle tool for larger areas.
5. Save and press F6 again. Collision and switching behavior are generated automatically from the painted cells.

The grid is 8 x 8 world units, matching the ordinary terrain tiles. Paint only the shapes: no hand-made StaticBody2D or CollisionShape2D nodes, material, shader, or EnvironmentBody script is required.

## Use it in another level

Drag **res://Color/PaintedBlocks/YellowBlocks.tscn** and **BlueBlocks.tscn** into the level. Each is an empty ready-to-paint layer. Select its root and paint normally. Keep the layers at scale (1,1), with positions aligned to your tile grid. The shared player and existing ColorSystem autoload supply the gameplay behavior.

You can change a layer's affiliation, editor preview colors, and inactive opacity in the Inspector. The brush TileSet intentionally has no collision: the layer generates color-reactive collision regions when the level runs. Collision Enabled on the native TileMapLayer stays off to prevent duplicate colliders. Use Debug > Visible Collision Shapes while running if you want to inspect generated collision.

Touching cells of one color become one connected block. Large rectangles merge into one collision rectangle; L-shapes and arches use several rectangles without filling their gaps. Cells touching only at corners remain separate blocks. Erasing cells changes the resulting shapes the next time you run the level.

## Behavior included

- The existing yellow/blue solid-color rules.
- Active/inactive opacity.
- Wall jumping, grabbing, and climbing against solid blocks.
- Existing side correction and upward ejection when a block activates around the player.
- A safe rollback if no escape is available.
- Registration and cleanup through the existing color system.

This is an isolated test. BirthPlace, existing colored objects, ordinary terrain, movement tuning, and the chapter camera setup have not been migrated or modified. Each connected island gets a single continuous shader surface using the yellow/blue BirthPlace material presets: gradient, diamonds, halftones, distortion, and borders. Rectangle islands use the original rounded rectangle silhouette; joined shapes use a generated distance field to preserve their openings. Edit YellowBlockMaterial.tres or BlueBlockMaterial.tres to change the runtime effects. Painting remains plain tinted tiles in the editor; press F6 to see the effects. The old RedBlocks.tscn prefab remains a compatibility alias for yellow. Internal color ID 0 is still named RED to preserve existing serialized scenes.

Validation checks cover exact merging (including a ring with a hole), disconnected regions, standing/climbing, color collision swaps, repeated switches, ejection, failed-ejection rollback, rebuilding after cell edits, and cleanup.

Godot's painting controls: https://docs.godotengine.org/en/stable/tutorials/2d/using_tilemaps.html
