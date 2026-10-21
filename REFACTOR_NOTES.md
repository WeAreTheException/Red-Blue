# Player scene and script organization

`Player/Player.tscn` is the shared player scene. Its root is the actual `PlayerRoot` CharacterBody2D, with collision, visuals, respawn, death feedback, color, sound and melee children. All 21 scenes that contained duplicated scripted players now instance it, retaining the old node names, transforms, collision settings and external checkpoint links. Level-specific visual and combat differences remain as instance overrides. Movement tuning comes from `PlayerRoot.gd`; all 79 visible reference screenshot values are checked by the smoke test. The collapsed Climb Jump and Ledge Hop settings retain their previous script defaults.

The root-level `Player.tscn` is a compatibility instance of the shared scene. Prefer `Player/Player.tscn` for new instances. To change the player everywhere, edit the shared scene, its scripts or their exported defaults. Keep room spawn markers and camera bounds in the level.

## Script folders

- `Player/Movement`: movement controller, state, input, collision, jumping, dash, climb and vine behavior.
- `Player/Visuals`: outline, trails and dash animation support.
- `Player/Audio`: movement sound effects.
- `Player/Color`: player-side color control and ejection bridge.
- `Player/Services`: player discovery autoload.
- `Player/Death` and `Player/Respawn`: death feedback and checkpoint handling.
- `Combat/Melee`: melee scene and scripts, with the redundant nested Melee directory removed.

Script UID sidecars moved with their scripts, and scene resource paths were updated. Third-party addons were left intact. All game scripts were parsed and formatted with gdformat's safety checks.

## Integration changes

PlayerRoot registers in the players group. Camera follow, color ejection and bullet targeting use the existing PlayerLocator service rather than repeating searches or relying on level-specific player paths. Shared player accessors expose death and ejection components. Standalone instances respawn at their initial position until given a checkpoint. Respawn resets movement and camera bounds.

Movement speed is synchronized to CharacterBody2D.velocity, and room exits and transitions use the actual movement state. Transition velocity preserve/clear modes update that state. Movement helper ownership cycles are released when a player is destroyed. Two duplicate approach helpers now use move_toward.

The bullet shooter's cadence now uses one countdown rather than overlapping async loops and a separate UI countdown. Its existing ATTACK action is defined on left mouse / right shoulder. Eight platform nodes were changed from StaticBody2D to the AnimatableBody2D required by their attached script. Turnip monitoring changes are deferred during physics signals. An unused ejection effect that referenced nonexistent events, inert effect placeholders, an unconfigured standalone dash visual node, and BirthPlace's duplicate global color system were removed.

## Verification

Run `godot --headless --path . res://Tests/PlayerSceneSmokeTest.tscn` from this project, or run the test scene in the editor. The test loads every game script and all 38 game scenes, verifies all screenshot defaults on every player, checks respawn links and positions, and exercises jump, bounce, dash hitstop, color switching, camera discovery, room transitions in both velocity modes, and a complete animated death/respawn cycle. A timeout fails the test if a sequence stalls.

Godot 4.6 validation passed with zero assertion failures and zero runtime errors. Some older environment bodies still warn that they have no direct Polygon2D visual child. These level-authoring warnings were preserved. Automated checks do not replace a manual movement-feel and art review.

The existing project launch setting points to `Levels/Chapter_1/Level4.tscn`, a room without a player; run `Main.tscn` for the existing complete room-manager setup.


See `MOVEMENT_UPGRADE.md` for the subsequent input-buffer, collision, ledge, ducking and platform-momentum upgrade and its regression tests.
