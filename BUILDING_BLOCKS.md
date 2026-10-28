# Scenes to build levels

Drag these scenes from Godot's FileSystem into your level. TileMap layers start empty: select the layer and paint in the TileMap panel.

| Piece | Scene |
|---|---|
| Player (your authored settings) | `res://Player.tscn` |
| Automatic spawn / checkpoint | `res://Player/Respawn/Spawn.tscn` |
| Room camera bounds / outside-room death | `res://Camera/RoomBounds.tscn` |
| Room exit / transition trigger | `res://Levels/RoomTransition/RoomExit.tscn` |
| Chapter room container | `res://Levels/RoomTransition/Rooms.tscn` |
| Plain solid terrain | `res://Environment/Tiles/SolidTerrain.tscn` |
| Smart snow, grass, dirt, wood or stone terrain | `res://Environment/Tiles/SnowTerrain/SnowTerrain.tscn` |
| Plants / icicle decoration | `res://Environment/Tiles/SnowTerrain/SnowDecoration.tscn` |
| Temporary crumble platforms | `res://Environment/Tiles/TemporaryPlatforms/TemporaryPlatforms.tscn` |
| Yellow color blocks | `res://Color/PaintedBlocks/YellowBlocks.tscn` |
| Blue color blocks | `res://Color/PaintedBlocks/BlueBlocks.tscn` |
| Neutral spikes | `res://Environment/Tiles/Spikes/NormalSpikes.tscn` |
| Yellow spikes | `res://Environment/Tiles/Spikes/YellowSpikes.tscn` |
| Blue spikes | `res://Environment/Tiles/Spikes/BlueSpikes.tscn` |
| Swinging vine | `res://Levels/Vine/Vine.tscn` |
| Strawberry | `res://Collectibles/Strawberry/Strawberry.tscn` |

For native smart terrain, select **TileMap > Terrains**, choose **Snow**, **Grass**, **Dirt**, **Wood** or **Stone**, and paint with **Connect**. Each brush stays its own material. Color blocks, spikes, and crumble platforms use their own TileMap brushes.

Place Spawn at the player's feet. Its default spawn ID is `default`; a player is created only when none exists. RoomBounds starts as a 320x180 room measured from its top-left origin; resize its shape for other room sizes.

For a chapter, instance Rooms under a Node2D chapter root and put your level instances directly under Rooms. The first child level supplies the initial spawn. Keep Spawn, RoomBounds, RoomExit and terrain inside each individual level. Set each RoomExit's Destination Room Name to the destination level's name under Rooms, and Destination Spawn Id to its entry marker. Resize the exit collision shape for the doorway. Camera and ColorSystem already autoload; do not instance extra copies.

Your authored chapters, standalone levels, and existing gameplay systems are retained. The old demo gyms, regression-test scenes, mock rooms, and one-off builders were removed from the game project.
