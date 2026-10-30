extends Node2D


## Isolate the two authored rooms without altering their chapter connections.
func _ready() -> void:
	var first := get_node("Rooms/Starting/Navigation/Exit") as RoomGateway
	var second := get_node("Rooms/Ch1_L0/Navigation/Entrance") as RoomGateway
	first.destination_room_name = &"Ch1_L0"
	first.destination_doorway = &"Entrance"
	second.destination_room_name = &"Starting"
	second.destination_doorway = &"Exit"
	# Side crossings retain their height instead of pulling toward checkpoint Y.
	first.preserve_crossing_height = true
	second.preserve_crossing_height = true
	var unused := get_node("Rooms/Ch1_L0/Navigation/Exit") as RoomGateway
	unused.enabled = false
	unused.destination_room_name = &""
