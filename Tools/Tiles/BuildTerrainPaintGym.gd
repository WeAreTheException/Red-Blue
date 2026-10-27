extends SceneTree
const OUTPUT := "res://Levels/Sandbox/TerrainPainting/"


func _initialize() -> void:
	call_deferred("build")


func own(node: Node, parent: Node, scene: Node) -> void:
	parent.add_child(node)
	node.owner = scene


func build() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	var scene := Node2D.new()
	scene.name = "TerrainPaintGym"
	var background := Polygon2D.new()
	background.name = "Background"
	background.polygon = PackedVector2Array(
		[Vector2.ZERO, Vector2(320, 0), Vector2(320, 180), Vector2(0, 180)]
	)
	background.color = Color("0e071b")
	background.z_index = -20
	own(background, scene, scene)
	var terrain: TileMapLayer = (
		load("res://Environment/Tiles/SnowTerrain/SnowTerrain.tscn").instantiate()
	)
	own(terrain, scene, scene)
	var cells: Array[Vector2i] = []
	for x in range(40):
		for y in range(19, 23):
			cells.append(Vector2i(x, y))
	for x in range(10, 17):
		for y in range(15, 19):
			cells.append(Vector2i(x, y))
	for x in range(29, 37):
		for y in range(14, 19):
			cells.append(Vector2i(x, y))
	for x in range(22, 29):
		for y in range(7, 10):
			cells.append(Vector2i(x, y))
	for x in range(2, 9):
		for y in range(2, 5):
			cells.append(Vector2i(x, y))
	terrain.set_cells_terrain_connect(cells, 0, 0, false)
	var details: TileMapLayer = (
		load("res://Environment/Tiles/SnowTerrain/SnowDecoration.tscn").instantiate()
	)
	own(details, scene, scene)
	details.set_cell(Vector2i(24, 10), 2, Vector2i(2, 20))
	details.set_cell(Vector2i(25, 10), 2, Vector2i(3, 20))
	var spawn := Area2D.new()
	spawn.name = "Spawn"
	spawn.set_script(load("res://Player/Respawn/RespawnMarker.gd"))
	spawn.position = Vector2(40, 140)
	spawn.collision_layer = 0
	spawn.collision_mask = 1
	own(spawn, scene, scene)
	var spawn_shape := CollisionShape2D.new()
	spawn_shape.name = "CollisionShape2D"
	spawn_shape.shape = RectangleShape2D.new()
	spawn_shape.shape.size = Vector2(12, 16)
	own(spawn_shape, spawn, scene)
	var bounds := Area2D.new()
	bounds.name = "CameraBounds"
	bounds.set_script(load("res://Camera/CameraBounds.gd"))
	bounds.position = Vector2(160, 90)
	own(bounds, scene, scene)
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(320, 180)
	own(shape, bounds, scene)
	bounds.bounds_shape = shape
	var packed := PackedScene.new()
	assert(packed.pack(scene) == OK)
	assert(ResourceSaver.save(packed, OUTPUT + "TerrainPaintGym.tscn") == OK)
	scene.free()
	print("TERRAIN PAINT GYM SAVED")
	quit()
