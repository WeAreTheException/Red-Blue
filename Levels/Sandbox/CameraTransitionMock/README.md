# Camera transition mock

Open `res://Levels/Sandbox/CameraTransitionMock/CameraTransitionMock.tscn` in Godot and press **F6** (Run Current Scene). F5 still runs your original main scene.

- Room 1: one-screen fixed camera.
- Room 2: wide room with smooth horizontal follow, clamped to its bounds.
- Room 3: tall room with vertical follow. Grab and climb the outer right wall to test upward scrolling. Return along the lower floor.
- Walk or dash through the gold vertical doorway marks. Keep holding your direction to continue after the pan. Room entry restores your dash and clears its cooldown, including airborne crossings; an active dash retains its speed and remaining duration.
- Normal movement controls are unchanged. **1** tests death/checkpoint respawn. **R** resets this mock to Room 1.
- The rotating pointers demonstrate the freeze: they stop while the camera and player move through the transition. The HUD shows PLAY, FREEZE, PAN, and SETTLE.

Select the CameraTransitionMock root to tune these inspector values:

| Setting | Default | Purpose |
| --- | --- | --- |
| Freeze Time | 0.04 seconds | Brief hold before panning |
| Pan Time | 0.45 seconds | Smooth camera/player handoff |
| Settle Time | 0.02 seconds | Brief hold before resuming |
| Exit Inset | 16 world units | Begin before the player leaves the screen |
| Entrance Inset | 24 world units | Finish safely inside the next room |
| Follow Response | 10 | Follow speed within scrolling rooms |

Room rectangles come from each room root's `room_size` metadata and its chapter position. The scene uses your 1920x1080 viewport and camera zoom 6, giving a 320x180 world view. Camera coordinates use the existing subpixel pixel-grid helper. Gameplay uses one persistent shared player; the pan does not respawn it or reset its movement state.

This is an isolated prototype. The three levels are separate .tscn files, preloaded beside one another for testing. Existing level layouts, RoomManager, CameraFollow, and the project's main scene are unchanged. Dynamic level loading/unloading and integration into your real chapter come after you have tried this transition feel.

Validated: 73 checks including four direction changes, keeping the player visible, no camera teleport, frozen room animations, preserved momentum, checkpoint respawn, cancellation, and repeated crossings driven by real player physics.
