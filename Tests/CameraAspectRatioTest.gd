extends Node
func _ready() -> void:
    var window := get_window()
    for size in [Vector2i(1920,1080), Vector2i(960,540), Vector2i(800,800), Vector2i(1600,600), Vector2i(600,900), Vector2i(1280,720)]:
        window.size = size
        for i in range(3):
            await get_tree().process_frame
        var view := get_viewport().get_visible_rect().size
        print("ASPECT CHECK window=", size, " viewport=", view)
        assert(view.is_equal_approx(Vector2(1920,1080)))
        assert(window.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP)
    print("ASPECT RATIO PASS: all 6 window shapes retain 1920x1080")
    get_tree().quit()
