# Rooms and chapters

Each level owns its terrain, CameraBounds, entry/respawn markers, RoomExit areas,
and the CollisionShape2D children of those exits. Edit doorway positions and shapes
in the individual level scene.

The chapter contains room instances, RoomManager, and chapter-wide music/settings.
Room instances do not need Editable Children. Edit each RoomExit in its own level:
set Destination Room Name to the destination's direct child name under Rooms, and
Destination Spawn Id to that level's entry marker ID. Existing direct references
and PackedScene destinations remain supported for older scenes.

RoomManager starts in the first child under Rooms. It finds that room's default
spawn, creates the authored res://Player.tscn only if no player already exists,
and binds the initial checkpoint/camera. Reordering Rooms changes the starting
level automatically. If a room has no default marker, the first marker is used.
Edit player size in Player.tscn; the chapter does not supply a scale override.

## Automatic room boundary death

CameraBounds is also the playable rectangle. Kill Outside Room is enabled by default.
The player dies and respawns when their entire collision body leaves this rectangle.
Boundary Margin optionally allows extra world pixels outside it; zero is the default.
Turn Kill Outside Room off for a room that needs unrestricted exits.

The rectangle covers the whole room, including scrolling rooms. The moving camera
view and camera lag do not cause deaths. Chapter checks use the active room and
pause during the freeze/pan crossing. Connected exits transition before leaving;
unconnected exits are inert when a level is run alone, so its boundary remains lethal.

No perimeter spikes or extra exterior collision walls are needed for out-of-bounds
protection. Keep authored terrain collision for actual walls, floors, and platforms.
