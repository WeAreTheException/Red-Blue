# Normal camera baseline

Reference: NoelFB/Celeste, Source/Player/Player.cs, CameraTarget getter and camera
update in Update(). https://github.com/NoelFB/Celeste/blob/master/Source/Player/Player.cs

Normal target: player (X,Y), represented as camera center in Godot rather than
Celeste's top-left (X-160,Y-90). Add optional framing offset, clamp target to room
rectangle, then smooth both axes with 1-pow(0.01,delta). No ordinary walking look
ahead, dead zones, stepped movement, or speed-dependent catch-up. Viewport-sized
rooms are naturally fixed. Wide/tall rooms follow only where bounds permit.

Inspector: Camera/Camera.tscn root, Normal Follow. Follow Retention defaults 0.01:
lower follows faster, higher follows slower. Framing Offset defaults (0,0).
Pixel Snap still aligns to output pixels at camera zoom, preserving this game's
high-resolution rendering. This is an engine adaptation, not Celeste's renderer.
Room transition timing/locks remain this game's existing implementation. Celeste's
special-state targeting, cinematic anchors and boss camera locks are not ported.

Previous implementation: vertical up/down dead zones 30/24, vertical damping 8;
horizontal dead zone 12, walking look-ahead 8, look-ahead response/release 24/16;
horizontal damping 4.60517, fast damping 8, step distance 160 and time 1.5;
catch-up distances 115/140 and multipliers 2.25/5. Individual room overrides could
differ. Old per-room properties load as hidden legacy storage and are ignored.

Exact prior CameraFollow.gd, CameraBounds.gd and Camera.tscn are archived in this
chat workspace outputs/camera-before-celeste-follow.zip for comparison/recovery.

## Optional vertical framing tweak

Current Vertical Framing defaults: margin 12 world pixels, upward anticipation
0.2 seconds capped at 32 pixels, soft wiggle room 6 pixels. These are this game's
requested framing adjustments, not values taken from Celeste. They bias a rising
player slightly below the midpoint to compensate for ordinary smoothing lag.
Target still clamps to room bounds, so the player can move higher in the frame
when the top is reached. The band is soft, not a hard player-position constraint.
Set margin, anticipation and wiggle room to zero to reproduce the exact normal
follow baseline. Tallrom has a viewport midpoint/band overlay, toggled with F8.
Before-tweak files: chat workspace outputs/before-vertical-framing-tweak.zip.

Vertical framing now measures the top of the transformed Sprite2D artwork, including its authored scale/offset, rather than the feet-origin. This applies to the optional vertical tweaks; zeroing all three tweaks retains the original player-origin baseline.

Vertical framing is symmetric: rising uses artwork top with a negative margin; descending uses artwork bottom with a positive margin. Signed velocity anticipation applies to both directions. Direction persists while stationary and changes only beyond 5 world pixels/sec to avoid idle chatter. The existing upward-named anticipation settings control both directions.

## Color block travel view

Forced color-block ejection enables an upward 48-world-pixel camera lead, inspired
by Celeste's explicit red-dash 48-pixel directional offset. It is not enabled by
ordinary jumping, falling, plain color swaps or side corrections. Target remains
clamped to room bounds. Enter speed 12 and release speed 4 ease the view; travel
follow retention 0.001 reduces lag while forced motion is active. Regular follow
retention is unchanged. These fades/retention choices are game-specific tuning,
not a verbatim Celeste red-bubble implementation. Set Block Travel Lookahead to
zero and Block Follow Retention to 0.01 to compare with normal follow.
This changes camera only; it does not add travel cancellation or alter ejection.
The cyan diagnostic line remains the ordinary framing reference, not a hard limit.
