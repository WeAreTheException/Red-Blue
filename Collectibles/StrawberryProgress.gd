extends Node

signal progress_changed(earned: int, pending: int)
signal strawberry_earned(collection_key: String)

var _earned: Dictionary = {}
var _pending: Array[Node] = []
var _run_root: WeakRef
var earned_count: int:
	get:
		return _earned.size()
var pending_count: int:
	get:
		return _pending.filter(is_instance_valid).size()


func begin_run(root: Node) -> void:
	if _run_root != null and _run_root.get_ref() == root:
		return
	_earned.clear()
	_pending.clear()
	_run_root = weakref(root)
	root.tree_exiting.connect(_end_run.bind(root.get_instance_id()), CONNECT_ONE_SHOT)
	_notify()


func _end_run(instance_id: int) -> void:
	var root: Node = _run_root.get_ref() if _run_root != null else null
	if root == null or root.get_instance_id() != instance_id:
		return
	_earned.clear()
	_pending.clear()
	_run_root = null
	_notify()


func is_earned(collection_key: String) -> bool:
	return _earned.has(collection_key)


func track_pending(berry: Node) -> bool:
	_pending = _pending.filter(is_instance_valid)
	if is_earned(berry.collection_key):
		return false
	for other in _pending:
		if other.collection_key == berry.collection_key:
			return false
	_pending.append(berry)
	_notify()
	return true


func forget_pending(berry: Node) -> void:
	_pending.erase(berry)
	_notify()


func follow_slot(berry: Node, carrier: Node) -> int:
	var slot := 0
	for other in _pending:
		if is_instance_valid(other) and other.carrier == carrier:
			if other == berry:
				return slot
			slot += 1
	return 0


func complete_level(carrier: Node, source_room: Node) -> void:
	if not is_instance_valid(carrier) or carrier.get_death().is_dead:
		return
	var changed := false
	for berry in _pending.duplicate():
		if not is_instance_valid(berry):
			_pending.erase(berry)
			continue
		if berry.carrier != carrier or berry.origin_room != source_room:
			continue
		_earned[berry.collection_key] = true
		_pending.erase(berry)
		berry.bank()
		strawberry_earned.emit(berry.collection_key)
		changed = true
	if changed:
		_notify()


func _notify() -> void:
	progress_changed.emit(earned_count, pending_count)
