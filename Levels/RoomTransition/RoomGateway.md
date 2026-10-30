# Bidirectional doorways

Each chapter level has Navigation/Entrance and Navigation/Exit. These names describe their usual role; either doorway works in both directions. They are plain level-owned Node2D nodes, not scene instances.

Each doorway contains:

- Trigger: one Area2D with a freely editable CollisionShape2D, used both for entering/checkpoint activation and leaving the room.
- Spawn: a freely editable Node2D marking where the player arrives or respawns. Place it slightly inside the room, clear of solids and spikes.

To connect doorways, select the parent and set Destination Room Name to the destination child's name under the chapter's Rooms node, and Destination Doorway to its doorway node name. Example: Starting/Exit connects to Ch1_L0/Entrance. All ten current rooms are connected as one linear route. Return travel uses the same pair of doorways. A single connection also supplies the return route if the other doorway has no explicit destination; do not connect multiple source doorways to the same target doorway.

Outward Direction points out of the room: right (1, 0), left (-1, 0), up (0, -1), down (0, 1). It prevents entering a trigger from immediately counting as leaving. Set (0, 0) to accept any direction. Arrival/start/respawn also suppress the doorway until the player has left its trigger, so overlapping spawn points cannot cause a bounce back. Doorway positions and shape offsets are independent of Spawn.

Enabled disables departure while keeping the arrival/checkpoint available. The first room's Entrance is disabled for departure because no preceding room exists. An enabled doorway with no connection finishes the chapter using the existing results screen. A named destination that cannot be found warns and remains inert. Running a level alone still spawns the player but needs the chapter for transitions/results.

The first child under Rooms determines the starting room, using its Entrance/Spawn (from_left). Reordering rooms changes where the run begins; existing connections remain explicitly authored.

For an optional branch later, duplicate a whole doorway, give it a unique node name, move Trigger and Spawn, and connect it to the branch room's doorway. Destination markers are passed directly, so copied Spawn Id values do not redirect the transition to a different doorway. Preserve Crossing Height and Strawberry Completion remain available on the doorway parent. Automatic strawberry completion uses chapter child order; override it for branches or loops as needed.

Freeze timing, camera pans, dash refill, strawberry banking, chapter timer and results retain their existing behavior. The chapter Finish node owns results and replay without requiring a separate trigger.
