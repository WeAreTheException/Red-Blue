# Dash refill feedback

Player/Player.tscn > DashRefillEffect is inherited by the player instances.
Animation Variant chooses Charge 01 (default) or Charge 02. Both original blue
sheets contain 20 frames at 50 ms per frame. Frame dimensions are respectively
167x187 and 183x163; sheets are sliced using their own dimensions, not assumed
equal canvases. Other color variants in the source pack differ in layout/size.

The shader replaces blue palette tones with the current character body/highlight
palette: yellow f2ab37/faf5d8 or blue 72f8ff/d8ddfa. It preserves the source alpha
and brightness hierarchy; it does not multiply the source blue into the result.

Effect Size defaults to 24 player-local pixels (0.75 of the original), Frame Time to 0.025 seconds and
Opacity to 0.9. Position follows PlayerArt.effect_origin; player scale is inherited.
No sprite scale or collision dimensions are changed.

Only a transition from zero available dashes to a positive count plays the
animation, covering ground, bounce, and color-ejection refills. The observation
runs after player movement. It ignores initial spawn and resets on respawn/death.
Spending the dash again hides the effect, so it cannot suggest availability after
it has been used. The existing outline remains unchanged. No audio or shake edits.

The effect renders behind the character. Player/CharacterArt exposes Outline
Refill Time (0.25 seconds). Its border restores in whole source-pixel rows from
bottom to top; dash can be used immediately, before this presentation finishes.
Exact texel-center sampling avoids interpolation fringes, and CRT modulation
is skipped on exterior outline pixels. The body and eyes remain unchanged.
