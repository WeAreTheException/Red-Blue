# Color-block ejection

A successful upward ejection starts with Ejection Hitstop Time (0.04 seconds).
The whole game freezes at the moment the swap triggers ejection, before the
player moves. Time resumes for the upward trip and exit; there is no exit hitstop.
The exit jump window begins immediately at the end of travel.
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
Exit Jump H Boost adds another 20 horizontal speed in the held direction, once
per exit jump. Exit Jump V Boost adds 15 upward speed, including with neutral
input. Variable jump height uses the boosted speed, so holding/releasing jump
still controls the rise. Both are fixed additions, not multipliers. There is no special
260 horizontal launch, entry-speed tier, or repeated boost.
Normal, full-speed and fast entries all get that same controllable jump.
Neutral produces a vertical jump and never substitutes facing direction.

Dash, death/respawn, or expiry cancels the exit jump window. Failed transactions
restore the original movement; swaps without ejection keep existing behavior.
Upward routes are not rejected or shifted sideways to avoid overhead solids or
spikes. Upward travel uses collision sweeps: hitting a solid ceiling kills the
player instead of passing through it. Active spike strips kill on contact during
forced upward travel, including contact from the back; the usual directional
spike rules remain unchanged during ordinary movement. There is no ejection
hazard immunity or exit grace. Inactive colored hazards remain harmless.
Horizontal steering still respects immediate walls, but does not look ahead to
avoid a ceiling. Death ends forced travel and does not grant the exit hop/jump.

Tune Ejection Hitstop Time and Ejection Jump Window on PlayerColorEjectionBridge.
Tune Exit Jump H Boost (default 20) and Exit Jump V Boost (default 15) on
the same bridge. Larger positive V values jump higher; zero disables that extra
boost. The ordinary Jump Speed remains the base for exit and regular jumps.
Instance overrides take priority; Player.tscn currently sets travel acceleration 400.

## Ejection audio

Player/EjectionLoop plays Sound/ColorBlock1.wav as one continuous forward loop
while forced upward travel is active. It begins after the start hitstop, fades
out over 0.035 seconds on exit/cancel, and stops immediately on death or scene
removal. Plain color swaps and shallow side corrections do not start the loop.
Playback pauses during hitstop and uses a private AudioStreamWAV loop resource,
so the source sound and unrelated audio are unchanged.

Tune Loop Volume Db (default +4), Fade In Time (0.015), Fade Out Time (0.035),
and the AudioStreamPlayer's normal Pitch Scale (1.0) on Player/EjectionLoop.
There is no automatic pitch ramp or added echo/reverb bus. Any existing texture
or ambience baked into the user's sample is preserved.

## Ejection corner forgiveness and launch grace

Upward travel now tries the smallest swept horizontal correction (default maximum
4 world pixels total per transaction) before treating a solid ceiling as lethal.
Both directions are tried, with held horizontal direction/facing breaking ties.
The sideways path and upward step must both be clear. The correction is carried
into subsequent travel bounds, so steering does not snap back into the ceiling.
Hazards remain checked on each sideways/vertical pixel. A sealed ceiling or a
required correction beyond the budget still blocks travel and remains lethal.

After successful upward travel completes, Exit Invulnerability Time grants 0.08
seconds of protection, including the small commit/hop boundary. Failed travel,
plain color swaps and side corrections do not grant it. A new color transaction
clears old protection. The timer uses game delta, and death becomes active again
when it expires. This supersedes earlier no-exit-grace notes in this document.

Tune Player/Color/PlayerColorEjectionBridge > Ejection Forgiveness:
Ejection Corner Correction (4) and Exit Invulnerability Time (0.08).
