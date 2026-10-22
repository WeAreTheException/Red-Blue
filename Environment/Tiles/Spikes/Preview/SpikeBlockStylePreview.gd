extends Node2D

const PRESET = preload("res://Color/PaintedBlocks/YellowBlockMaterial.tres")
const ORIGINAL = preload("res://Shaders/Spike2Yellow.png")
const JOINED = preload("res://Environment/Tiles/Spikes/Preview/JoinedSpike.svg")

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("141c24"))
	var camera := Camera2D.new()
	camera.zoom = Vector2(6, 6)
	add_child(camera)
	camera.make_current()
	var ui := CanvasLayer.new()
	add_child(ui)
	var title := Label.new()
	title.text = "AUTHORED PNG / PREVIOUS C"
	title.position = Vector2(48, 36)
	title.add_theme_font_size_override("font_size", 28)
	ui.add_child(title)
	var titles := ["Your PNG", "Previous C"]
	var notes := ["Original PNG colors, border and base", "Previous generated outline / base"]
	for index in range(2):
		var x := -70.0 + index * 140.0
		var block := ColorRect.new()
		block.mouse_filter = Control.MOUSE_FILTER_IGNORE
		block.position = Vector2(x - 17, -21)
		block.size = Vector2(34, 72)
		var effect := PRESET.duplicate() as ShaderMaterial
		effect.set_shader_parameter("content_size", Vector2(32, 70))
		block.material = effect
		add_child(block)
		for spike_x in [-8, 0, 8]:
			var spike := Sprite2D.new()
			spike.texture = [ORIGINAL, JOINED][index]
			spike.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spike.centered = false
			spike.offset = Vector2(-4, [-8, -10][index])
			spike.position = Vector2(x + spike_x, -20)
			spike.modulate = Color.WHITE if index == 0 else Color("f2ab37")
			spike.z_index = 2
			if index > 0:
				var outline := ShaderMaterial.new()
				outline.shader = preload("res://Environment/Tiles/Spikes/Preview/SpikeOutlineTint.gdshader")
				spike.material = outline
			add_child(spike)
		var label := Label.new()
		label.text = titles[index]
		label.position = Vector2((x + 160) * 6 - 115, 180)
		label.add_theme_font_size_override("font_size", 26)
		ui.add_child(label)
		var note := Label.new()
		note.text = notes[index]
		note.position = Vector2((x + 160) * 6 - 205, 900)
		note.add_theme_font_size_override("font_size", 23)
		ui.add_child(note)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture="):
			for frame in range(6):
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(argument.trim_prefix("--capture="))
			get_tree().quit()
