# Rooms and chapters

Each level owns its terrain, CameraBounds, entry/respawn markers, RoomExit areas,
and the CollisionShape2D children of those exits. Edit doorway positions and shapes
in the individual level scene.

The chapter owns room placement, RoomManager, and destination references on each
instanced room's exits. Select an exit through Editable Children and set its
Destination Room Node to the other room instance. Destination Spawn Id must match
an entry marker in that room. Keep one shared player; a spawn can create it if absent.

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
