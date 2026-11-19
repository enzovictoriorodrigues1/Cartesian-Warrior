class_name ObjectPool extends Node

@export var scene: PackedScene
@export var initial_size: int = 150

var pool: Array[Node2D] = []

func _ready() -> void:
	if scene == null:
		return
	for i in range(initial_size):
		var inst = scene.instantiate() as Node2D
		_deactivate(inst)
		add_child(inst)
		pool.append(inst)

func get_object(pos: Vector2 = Vector2.ZERO) -> Node2D:
	var inst: Node2D
	if pool.size() > 0:
		inst = pool.pop_back()
	else:
		inst = scene.instantiate() as Node2D
		add_child(inst)
	
	inst.global_position = pos
	_activate(inst)
	return inst

func return_object(inst: Node2D) -> void:
	_deactivate(inst)
	if not pool.has(inst):
		pool.append(inst)

func _activate(inst: Node2D) -> void:
	inst.show()
	inst.set_process(true)
	inst.set_physics_process(true)
	if inst.has_method("on_spawn"):
		inst.on_spawn()

func _deactivate(inst: Node2D) -> void:
	inst.hide()
	inst.set_process(false)
	inst.set_physics_process(false)
	if inst.has_method("on_despawn"):
		inst.on_despawn()
