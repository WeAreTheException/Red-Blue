# Movement forgiveness upgrade

Implemented in `C:/Users/Public/Games/red&blue`.

## What changed

- Jump and dash presses are buffered for 0.1 seconds. Input events also capture short taps between physics updates. Successful jumps, wall jumps, hyper/wavedashes, spring bounces, vine actions and color-ejection paths consume their input consistently. Holding a button cannot repeatedly reactivate it after landing, refilling or respawning. The dash-start jump workaround is replaced by the shared buffer.
- Corner correction distinguishes destination overlap from swept movement, checks the correction route, and continues the remaining movement after a successful correction. One-way platforms are distinguished from solid geometry. A blocked movement now clears its fractional remainder, preventing an unintended reverse step afterward.
- Wall slides use one-pixel contact while wall jumps keep their existing three-pixel reach.
- Climb slipping uses two hand-height point probes. Ledge hops wait until the body clears the wall before releasing horizontal hop speed, follow a moving wall during that wait, and cancel cleanly when another action takes over.
- Ducking now changes the real collider from its original 11-pixel height to six pixels, keeping the feet fixed. Each instance owns its collider resources. Headroom checks prevent standing or forcing a jump into a ceiling. Grounded ducking uses friction; normal jumps stand immediately when space permits. Respawn restores the normal collider and visual height.
- Moving floors and climbable walls carry the player, with collision against other geometry. Platform velocity transfers into jumps, wall jumps and climb exits. Horizontal lift is capped at 250 pixels/second, upward lift at 130, downward velocity does not weaken a jump, and lift remains available briefly after leaving or stopping. Static conveyor velocities are supported. Platform lift remains separate from the existing color-ejection boost.

The new helpers are `Player/Movement/PlayerPosture.gd` and `Player/Movement/PlayerPlatformMotion.gd`. Their tuning is exported on PlayerRoot under Forgiveness, Ducking and Platform Momentum. Original movement tuning, including every one of the 79 screenshot defaults, is retained.

The launch setting still opens the same Level4 room; its resource reference now uses the explicit scene path to avoid a UID-cache lookup error. Run `Main.tscn` for the full existing room-manager setup.

## Preserved baseline

Measured before editing, then checked after the upgrade at 60 movement updates per second:

| Measurement | Before | After |
|---|---:|---:|
| Held-jump height | 30.075 px | 30.075 px |
| Held-jump airtime | 44 updates | 44 updates |
| Short-jump height | 17.075 px | 17.075 px |
| Short-jump airtime | 25 updates | 25 updates |
| Run distance over 30 updates | 42 px | 42 px |
| Run speed | 90 px/s | 90 px/s |
| Stopping distance | 3 px | 3 px |
| Dash displacement over eight updates after startup | 31 px | 31 px |
| Dash ending horizontal speed | 160 px/s | 160 px/s |

A separate copy of the pre-upgrade project was used to compare 60 grounded/airborne dash-and-jump timing patterns. All 19 previously successful hyper/wavedash cases retain their phase, speed and dash-refill result. The upgraded implementation succeeds in 42 patterns, reflecting the intended broader input forgiveness rather than a change to technique speed.

## Verification

Godot 4.6 editor import completed without errors. The following test scenes passed with zero runtime errors:

- `Tests/MovementFeelProbe.tscn`: recorded movement baseline regression.
- `Tests/MovementAffordanceTest.tscn`: 68 checks covering timing, input consumption, mirrored corners, low ceilings, ledge hops, moving walls, platform carry, momentum caps/grace, conveyors, deleted supports and one-way surfaces.
- `Tests/MovementDashTechProbe.tscn`: 60 timing patterns, preserving all 19 previously successful cases.
- `Tests/PlayerSceneSmokeTest.tscn`: all 38 game scenes, all original screenshot defaults, respawn/camera/color and room-transition integration.

Run a test with `godot --headless --path . res://Tests/MovementAffordanceTest.tscn`, substituting another scene as needed.

Existing warnings about environment bodies without direct Polygon2D visual children remain. The measurements protect basic movement, but a human playtest is still needed to judge subjective feel. Real ducking and platform momentum deliberately enable interactions that the former boolean-only ducking and missing platform lift could not support, so those routes deserve playtesting.

A complete pre-upgrade backup is saved alongside this report as `red-blue-before-movement-upgrade.zip`. No Git commit was created.
