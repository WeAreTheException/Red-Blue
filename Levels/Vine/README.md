# Swinging vine

Instance Vine.tscn in a level. Its root is the fixed ceiling anchor. Set Length
in the Inspector instead of scaling the scene. The stem and leaves preview in
the editor. VineLevel_1 uses this shared vine; keep its placement and length
where they fit your current layout.

Hold GRAB near any part of the rope to catch it, including during a dash.
The hand attaches near the contact point; it does not snap to the tip.
Hold LEFT/RIGHT to pump the swing, UP/DOWN to climb. Release GRAB to let go.
JUMP launches from the swing; DASH detaches and performs the ordinary dash.
A resting jump still works, while a resting release simply drops.

Grab radius is 8 pixels, with a 0.10-second input/late-grab allowance and a
spatial limit so grace cannot teleport you back from far away. Jump also works
for 0.10 seconds after releasing GRAB. Regrabbing the same vine is locked for
0.18 seconds; another vine can be caught immediately. The outward release
direction remains available for 0.12 seconds around an apex reversal.

An empty vine springs quickly back to vertical rather than continuing to swing.
Catching it blends the vine motion with your signed incoming motion: catching
from rest slows it, an opposing catch can reverse it, and moving with it carries
the swing forward. The player's grip height controls the loaded swing period;
climbing up tightens an existing swing and climbing down eases it. Speed caps
still apply.

Swing and releases use a capped pendulum tangent, with an authored jump impulse,
not an endlessly additive launch. Contact with a solid detaches safely. Travel
checks spikes, and resetting the player clears the rider. Grabbing never freezes
the whole game or pulls a player through a wall.

Tune the Vine node:
- Length: reach and swing period.
- Pump Acceleration: how quickly directional input builds swing.
- Damping: how quickly a loaded swing loses energy.
- Empty Return Speed: how quickly the empty vine settles upright (default 12).
- Grab Influence: how much incoming player motion changes a catch (default 0.75).
- Max Tangent Speed / Max Angle: swing limits.
- Climb Speed: movement along the rope.
- Grab Radius: catch range.
- Apex Grace Time / Apex Release Speed: forgiveness at a reversal.

Tune Player's Vine section:
- Vine Grab Grace Time: grab buffer, late catch and release-jump window.
- Vine Attach Time: short attachment ease (default 0.08 seconds).
- Vine Jump Regrab Lock Time: same-vine lock.
- Vine Exit H Speed: horizontal release speed cap (180).
- Vine Jump Boost Y: extra upward jump impulse (-20; more negative jumps higher).
Jump height remains variable while holding JUMP, with upward launch capped at 180.

All levels instancing Vine.tscn inherit the new mechanic; their individual
layouts and placements are retained.
