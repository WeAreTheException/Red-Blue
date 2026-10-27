# Color-block ejection

A successful upward ejection starts with Ejection Hitstop Time (0.04 seconds).
The whole game freezes at the moment the swap triggers ejection, before the
player moves. Time resumes for the upward trip. At the end, Ejection Exit Hitstop
Time (0.03 seconds) briefly freezes the world again before the hop/jump begins.
The exit jump window starts after this freeze; input during it is buffered.
Plain swaps without overlap and shallow side corrections do not add hitstop.

Dash-end rules resolve before block travel. Upward travel starts at entry upward
speed clamped to Max Travel Speed (160), then uses Travel Acceleration to reach
that cap. Entry speed no longer chooses a different exit jump tier.

Horizontal Travel Speed (60) is a steering target, not an injected minimum.
Horizontal movement uses the ordinary Run Accel / Run Reduce and Air Mult rules.
Supported players use ground braking; airborne players use air braking. Real
hitstop freezes simulation time, including braking. Travel resumes ordinary drag.
Hitting a wall or the route limit clears sideways speed. Neutral immediately
stops sideways travel, including during the exit hop and its jump.

Successful upward exits enter HOP (Exit Speed 70) or NO_HOP while holding down.
Both grant one Ejection Jump Window (0.10 seconds), like a dream-block exit's
short jump opportunity. A jump buffered immediately before exit also works;
early presses expire normally rather than staying latched throughout travel.

The exit jump uses the player's ordinary jump routine: Jump Speed, variable jump
height, Jump H Boost with directional input, and normal platform lift rules.
There is no special 260 horizontal launch, entry-speed tier, or repeated boost.
Normal, full-speed and fast entries all get that same controllable jump.
Neutral produces a vertical jump and never substitutes facing direction.

Dash, death/respawn, or expiry cancels the exit jump window. Failed transactions
restore the original movement; swaps without ejection keep existing behavior.
Hazard protection during travel and its short exit grace remain in place.

Tune Ejection Hitstop Time, Ejection Exit Hitstop Time and Ejection Jump Window on PlayerColorEjectionBridge.
Use the player's Jump Speed / Jump H Boost to tune the ordinary exit jump.
Instance overrides take priority; Player.tscn currently sets travel acceleration 400.
