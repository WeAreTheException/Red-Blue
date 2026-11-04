# Temporary platforms

Drag TemporaryPlatforms.tscn into your level and paint its 8x8 tile variations. Every painted tile reacts independently; contact never spreads through the rest of a connected ledge. If the player's body touches multiple tiles, each touched tile gets its own timer.

Continuous top or side contact for Warning Time makes that tile disappear with its collision. Leaving early resets only that tile's timer. Touching the underside alone does not trigger it. Once a tile disappears, its outline stays until it respawns with collision after Respawn Time, when the player is clear. Player respawn resets all tiles.

Tune Warning Time, Respawn Time and Shake Frequency in the Inspector. Existing scene overrides are preserved. Set Shake Frequency to zero to disable vibration. Tile Stagger is obsolete because tiles no longer disappear as a connected group.


Looping temporary rows: use LoopingTemporaryPlatforms.tscn and paint the pattern
normally. Each tile retains the standard independent contact/crumble/respawn
behavior. Horizontal Loop > Move Speed is pixels/second; Direction chooses
Left/Right. Loop Left and Loop Width describe the local horizontal room strip.
Two finite copies repeat the pattern, with inactive off-strip copies hidden
and non-solid. Wrapping never teleports the rider. Speed changes apply live.

Demo_L4 has TopMovingPlatforms (left) and BottomMovingPlatforms (right), both
starting at 24 px/s. Each spans the room's 384px width. Change Move Speed on
either row independently; keep Warning Time / Respawn Time for crumble timing.
The original stationary TemporaryPlatforms scene is unchanged.
