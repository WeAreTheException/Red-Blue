# Making a level

Use **Project > Tools > New Level...**, pick a new scene filename, and save. The tool creates and opens an independent copy of LevelTemplate.tscn. If the new tool is not visible in an already-open editor, enable Level Templates in Project Settings > Plugins or reopen the project.

Included: 320x180 CameraBounds, the reusable Spawn.tscn, terrain plus decoration, blue/yellow blocks, neutral/yellow/blue spikes, temporary platforms, and wooden one-way platforms. Tile layers are blank; paint your layout. Select Terrain's Decoration child to paint decorations. Tilesets remain shared; each scene owns its painted cells.

Move Spawn to set the starting/death checkpoint. Resize CameraBounds using its Room Size and Room Origin properties. The room's origin is its top-left corner. There are no entrance/exit trigger boxes or manually placed players.

For chapter travel, instance the room beneath Rooms with BoundaryRoomManager, and place it alongside its neighbours. Small gaps are allowed: the old camera stays active until the player enters the next room. Outside Room Grace Time on Rooms defaults to 0.25 seconds before an unconnected side exit kills the player. Going above a room is allowed; below-room spikes remain the designer's responsibility. Unconnected side exits kill after that grace period. Chapter completion uses a separate authored finish collider.

Without the tool, open LevelTemplate.tscn and use Scene > Save Scene As with a new filename, or duplicate the template in the FileSystem dock. Do not paint directly into the master template unless you want to change all future starting layouts.
