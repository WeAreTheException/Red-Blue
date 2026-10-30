extends Node2D


## Only this test uses room boundaries. Existing chapter scenes are unchanged.
func _ready() -> void:
	_disable_doorway_triggers($Rooms)


func _disable_doorway_triggers(node: Node) -> void:
	if node is RoomGateway:
		node.enabled = false
		node.set_physics_process(false)
		node.destination_room_name = &""
		var trigger := node.get_node("Trigger") as Area2D
		trigger.monitoring = false
		trigger.collision_mask = 0
	for child in node.get_children():
		_disable_doorway_triggers(child)

