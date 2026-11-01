# Temporary platforms

Drag TemporaryPlatforms.tscn into your level and paint its 8x8 tile variations. Every painted tile reacts independently; contact never spreads through the rest of a connected ledge. If the player's body touches multiple tiles, each touched tile gets its own timer.

Continuous top or side contact for Warning Time makes that tile disappear with its collision. Leaving early resets only that tile's timer. Touching the underside alone does not trigger it. Once a tile disappears, its outline stays until it respawns with collision after Respawn Time, when the player is clear. Player respawn resets all tiles.

Tune Warning Time, Respawn Time and Shake Frequency in the Inspector. Existing scene overrides are preserved. Set Shake Frequency to zero to disable vibration. Tile Stagger is obsolete because tiles no longer disappear as a connected group.
