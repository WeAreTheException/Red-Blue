# Camera fix for 1920x1080 at 6x zoom

The horizontal follow camera now applies the same look-ahead target to the dead-zone decision and the follow destination. Previously the camera tested the raw player position, then moved toward a different, offset position. Once velocity synchronization activated look-ahead, that disagreement caused repeated stops during steady walking.

Camera position and shake offset now use CameraPixelGrid, which rounds in viewport-pixel coordinates and converts back to world coordinates. At 6x zoom this permits 1/6-world-unit steps instead of whole-world-unit steps. The grid also responds to different X/Y zoom values and temporary zoom changes. The logical follow position remains unrounded, so rounding error is not accumulated.

Camera damping tolerance is now converted from viewport pixels to world units using zoom. Project-wide snap_2d_transforms_to_pixel is disabled so the explicitly managed camera grid can retain its precision. The render viewport remains 1920x1080 and the normal camera zoom remains 6x. Player movement tuning and room-transition logic were not changed in this fix.

## Measured regression

Before: during 90 steady-walking sample frames, camera motion stopped on 45 frames and jumped about 3 world units on the alternating frames.

After: zero stopped frames, with approximately 1.5 world units of camera motion each sample frame, in both directions.

45 new camera checks pass, including steady movement, settling, viewport pixel rounding and shake precision at 6x, 3x/4x, 4.8x and 1x zoom. The camera timing test passes with zero follow mismatches or between-tick moves. The original movement baseline, 83 affordance checks, 38-scene integration, and all 19 previously successful dash-tech cases also pass. Godot editor import and all seven validation runs completed with zero errors; existing environment visual warnings remain.

These checks verify the reproduced stop/start behavior and coordinate precision. Final visual smoothness still needs to be judged in gameplay on the user's display.

The affected camera scripts and prior project settings are backed up in camera-before-highres-fix.zip.
