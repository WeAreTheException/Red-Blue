# Strawberries

Instance Strawberry.tscn inside the individual level. It replaces the old Turnip
at (96,48) in Levels/Chapter_1/Ch1_L1.tscn; test in the normal CHAPTER1 scene.

Touching a strawberry makes it follow the player, but does not award or save it.
Dying first returns every pending strawberry to its original pickup location.
Completing a forward RoomManager transition banks pending berries from the level
being completed and plays the collect animation. Earned berries stay consumed
through later deaths/revisits during this chapter run. Restarting the scene or
starting the game again restores them. Disk saves from the earlier version are
ignored; this system no longer reads or writes user://strawberries.cfg.
Interrupted transitions never bank a strawberry.

RoomExit > Strawberry Completion defaults to Automatic (Forward Only), using the
Rooms children order, independently of exit direction. Backtracking does not bank
berries. Use Complete Level for a special/nonlinear completion exit, or Do Not
Complete for doors that should never count. Keep chapter levels under Rooms.
For a custom chapter-end flow without RoomManager, call
StrawberryProgress.complete_level(player, completed_level) after success.

Collection Id is namespaced by the level scene path. Set a stable, unique ID per
strawberry if you plan to rename/move its node. With an empty ID, the relative node
path is used. Give duplicated berries distinct IDs. All IDs are scoped to the
current chapter/standalone-level instance, and reset when that run unloads.

StrawberryProgress.earned_count / pending_count and progress_changed can drive UI.
Follow Delay (0.12 seconds) and Follow Smoothing (18) use the original fixed
follow behavior, with no extra high-speed lag. Hover Side Gap and Hover Height
keep the follower behind/above the visible character rather than on the body.
Collected Scale defaults to 0.5; death restores the authored idle size.
Attachment points use the player's actual world-space sprite bounds; no player
scale is written or overridden. Multiple berries form a trail.
The supplied EXOK Celeste PNGs are copied unchanged: idle uses the seven-frame
noFlash animation at 0.10s/frame, collect uses 0.07s/frame. Credits: EXOK.
