extends ColorRect

@onready var camera: Camera2D = get_node_or_null("../Player/Camera2D")

func _process(_delta: float) -> void:
	if not camera:
		camera = get_node_or_null("../Player/Camera2D")
	
	if camera:
		# Mantém o ColorRect centrado na câmera para cobrir a visão inteira
		global_position = camera.global_position - size / 2.0
