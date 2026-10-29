Tutorial.tscn uses TutorialPrompts.gd for its six action lessons. Move the existing
Label nodes to reposition prompts. Resize or move each trigger CollisionShape2D
to change its activation zone; these edits are preserved at runtime. WalkTrigger
is the added starting zone. Prompt labels preview the title in the editor;
runtime presentation draws the button icons and a small backing panel instead.

TutorialPrompts Inspector: Icon Size, Text Size, Controller Deadzone.
Bindings come from Project Settings > Input Map. Keyboard/mouse/controller
switch on actual button input or significant stick/trigger motion. Sony device
names use PS4 art, otherwise controller prompts use Xbox art. Disconnecting the
active controller restores keyboard. The Kenney Pixel 16 asset license is
kept in KenneyPixel16/License.txt.

A prompt fades when leaving its area, and completes only for its corresponding
action inside that area. Horizontal and diagonal dash lessons check actual dash
direction. Color-switch checks a successful color change. Death re-arms lessons;
there is no permanent tutorial save flag. Existing level geometry is retained.

Icons now use Kenney's packed 16x16 atlas through named AtlasTexture resources.
Wide keyboard keys preserve their complete multi-tile shape. The earlier Buttons
folder is retained as unused source assets; runtime prompts use KenneyPixel16 only.
