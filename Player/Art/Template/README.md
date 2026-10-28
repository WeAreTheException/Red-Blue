# Animated player template

53 native 16x16 frames, exported unchanged from the user-supplied 2DPlatformerCharacterTemplate animation source using Aseprite. Art scale is 1x1; offset is (-8,-16) so the canvas is centered horizontally and anchored at the player's feet. No stretching, resizing, trimming or squashing is applied. The player's existing collision and movement settings are retained.

`CharacterFrames.tres` contains all 12 source tags and their original per-frame durations. PlayerArt remains a Sprite2D for compatibility with the existing death effects, trails, collectibles and color controller; it displays the SpriteFrames textures according to player movement. Jump poses follow ascent/apex/fall/landing. Turns, wall-slide, crouch, and crouch-walk use the supplied artwork. There is no separate climbing animation in the pack, so wall-slide is used when clinging/climbing.

`PlayerTemplate.gdshader` remaps the template's body-part colors to yellow #f2ab37 or blue #72f8ff, with cream #faf5d8 / pale blue #d8ddfa highlights and dark #011424 outlines. The palette is per player. Character CRT and color-block immersion remain supported. The original exported PNG is not recolored or edited.

The original Aseprite project is preserved in `Source/Character.aseprite`. Source/.gdignore prevents duplicate automatic imports by the two installed Aseprite plugins. Open it directly in Aseprite if you want to edit it. No additional plugin is required. The native PNG/JSON exports and editable SpriteFrames resource are outside that ignored source folder.

The original source faces right. PlayerArt flips it when Facing is left; all frames keep the same 16x16 canvas and authored proportions. Change CharacterArt's uniform scale later if you want a different overall size. Crouching does not overwrite or distort your authored scale.

Wall-hang/slide artwork has its own left-facing source orientation and mirrors toward the actual wall. The outside dark border is visible while Dashes > 0, disappears when the last dash is spent, and returns on refill. Internal eye/details remain visible. Dash afterimages keep the border state captured at emission.
