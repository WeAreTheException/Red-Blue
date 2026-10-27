# Snowball burst

Original Celeste snowball break animation by EXOK, supplied by the user from
PC _ Computer - Celeste - Hazards - Snowball. PNG frames are copied unchanged.
Five frames at 0.04 seconds each, including the final transparent frame.
Used for cosmetic color-block travel pulses; no displacement shader or damage.

Player/Player.tscn includes BlockTravelBursts. Tune Burst Interval (0.04 seconds),
Burst Scale (0.5), Burst Opacity (0.8), or Enabled in its Inspector. Emission runs
only on moving frames inside a color block and during actual upward ejection;
start/end hitstop pauses it. Bursts remain in world space, finish once, then free.

BlockBurstTint.gdshader remaps the original three blue shades to the containing
block palette. Painted blocks supply their actual gradient at each burst position;
legacy blocks use the corresponding yellow/blue palette. Alpha and animation
frames stay unchanged, and each puff keeps its spawn color as it animates.
