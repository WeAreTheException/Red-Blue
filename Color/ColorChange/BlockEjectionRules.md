# Color-block ejection

The entry tier is determined once from upward entry speed, after normal dash-end
velocity rules. Accelerating through a block never promotes the tier. A dash and
swap during startup also resolve through the same dash-end rules.

- Upward speed below Max Travel Speed: NORMAL tier.
- Equal to Max Travel Speed: FULL tier.
- Above it: FAST tier. Remember that entry speed but cap travel inside the block.

Travel starts at entry upward speed clamped to the cap and accelerates toward it.
Horizontal momentum above Horizontal Travel Speed is retained. Moving below that
speed gets the minimum. With no entry motion and no horizontal input there is no
forced sideways drift. Reversing direction gives up the fast momentum.

Successful upward exits enter HOP or, while holding down, NO_HOP. Both allow one
jump during Ejection Jump Window. Exit Speed controls only the small hop, not the
inside travel speed. A buffered jump near exit is accepted too.

- NORMAL_JUMP: Normal Jump Up Speed and ordinary horizontal jump boost.
- SUPER_JUMP: Super Jump Up Speed, with horizontal speed at least Super Jump Horizontal Speed.
- FAST_SUPER_JUMP: upward speed is the greater of remembered entry upward speed and
  Super Jump Up Speed. Faster horizontal momentum is never reduced to the minimum.

No automatic launch bonus, additive ejection lift, or conversion of internal travel
speed into launch energy. Shallow corrections and swaps without overlap do not hop.
Dash, death/respawn, or expiry cancels the exit window.

Shared defaults: cap 160, acceleration 750, horizontal minimum 60, hop 70,
normal jump 110, super jump 160, super horizontal minimum 260, window 0.10 seconds.
Instance overrides in the Inspector take priority; Player.tscn currently overrides
Travel Acceleration to 400.
