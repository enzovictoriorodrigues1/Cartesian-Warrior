extends ColorRect

var coefficients: Array[int] = []
var solutions: Array[int] = []
var answered := false
var was_correct := false
var equation: Label
var answer: LineEdit
var feedback: Label
var action_button: Button
var manager: WeaponManager
var target: Sprite2D
var title: Label
var instructions: Label
var icon: TextureRect
var station_reward: Callable

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color(0.07, 0.06, 0.13, 0.88)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Keep the challenge over the minimap and all other HUD elements.
	z_index = 110

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 520.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#27243a")
	style.border_color = Color("#ffcb59")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 26
	style.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)
	icon = TextureRect.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	content.add_child(icon)
	title = _label("", 30)
	content.add_child(title)
	instructions = _label("", 20)
	content.add_child(instructions)
	equation = _label("", 36)
	content.add_child(equation)
	answer = LineEdit.new()
	answer.custom_minimum_size.y = 48.0
	answer.placeholder_text = "Valor de x"
	answer.alignment = HORIZONTAL_ALIGNMENT_CENTER
	answer.add_theme_font_size_override("font_size", 24)
	answer.max_length = 12
	answer.text_submitted.connect(_submit)
	content.add_child(answer)
	feedback = _label("", 18)
	content.add_child(feedback)
	action_button = Button.new()
	action_button.custom_minimum_size.y = 46.0
	action_button.add_theme_font_size_override("font_size", 20)
	action_button.pressed.connect(_on_action_pressed)
	content.add_child(action_button)
	hide()

func _label(value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label

func start(weapon_manager: WeaponManager, opened_chest: Sprite2D) -> void:
	manager = weapon_manager
	target = opened_chest
	station_reward = Callable()
	title.text = "Desafio do mimic"
	instructions.text = "Encontre um valor inteiro de x."
	icon.texture = opened_chest.texture
	answer.placeholder_text = "Valor de x"
	equation.add_theme_font_size_override("font_size", 36)
	_generate_equation()
	_open("Uma tentativa. Acertar concede poder ×10 por 30 segundos.")

func start_station(kind: String, station: Sprite2D, reward: Callable) -> void:
	manager = null
	target = station
	station_reward = reward
	icon.texture = station.texture
	answer.placeholder_text = "Resposta inteira"
	equation.add_theme_font_size_override("font_size", 30)
	_generate_station_problem(kind)
	_open("Uma tentativa. Acertar concede 1 ponto de habilidade.")

func _open(reward_text: String) -> void:
	answered = false
	was_correct = false
	feedback.text = reward_text
	answer.clear()
	answer.editable = true
	action_button.text = "Responder"
	get_tree().paused = true
	show()
	answer.grab_focus()

func _generate_station_problem(kind: String) -> void:
	match kind:
		"coordinates":
			title.text = "Plano cartesiano"
			instructions.text = "Qual é o novo valor de y após o deslocamento?"
			var x := randi_range(-8, 8)
			var y := randi_range(-8, 8)
			var move_x := randi_range(-6, 6)
			var move_y := randi_range(2, 7) * (-1 if randi_range(0, 1) == 0 else 1)
			equation.text = "(%d, %d) + (%d, %d)" % [x, y, move_x, move_y]
			solutions = [y + move_y]
		"pythagoras":
			title.text = "Teorema de Pitágoras"
			instructions.text = "Qual é a hipotenusa deste triângulo retângulo?"
			var triplet: Vector3i = [Vector3i(3, 4, 5), Vector3i(5, 12, 13), Vector3i(8, 15, 17)].pick_random()
			var scale := randi_range(1, 3)
			equation.text = "Catetos de %d e %d" % [triplet.x * scale, triplet.y * scale]
			solutions = [triplet.z * scale]
		"progression":
			title.text = "Progressão aritmética"
			instructions.text = "Qual é o próximo termo da sequência?"
			var first := randi_range(-10, 12)
			var step := randi_range(2, 8) * (-1 if randi_range(0, 1) == 0 else 1)
			equation.text = "%d, %d, %d, %d, …" % [first, first + step, first + 2 * step, first + 3 * step]
			solutions = [first + 4 * step]
		"system":
			title.text = "Sistema de equações"
			instructions.text = "Qual é o valor inteiro de x?"
			var x := randi_range(-9, 9)
			var y := randi_range(-9, 9)
			equation.text = "x + y = %d\nx − y = %d" % [x + y, x - y]
			solutions = [x]

func _generate_equation() -> void:
	var first_root := randi_range(-8, 8)
	if randi_range(0, 1) == 0:
		var factor := randi_range(2, 9)
		coefficients = [0, factor, -factor * first_root]
		solutions = [first_root]
		equation.text = "%dx%s = 0" % [factor, _term(coefficients[2])]
	else:
		var second_root := wrapi(first_root + randi_range(1, 16), -8, 9)
		coefficients = [1, -(first_root + second_root), first_root * second_root]
		solutions = [first_root, second_root]
		equation.text = "x²%s%s = 0" % [_term(coefficients[1], "x"), _term(coefficients[2])]

func _term(coefficient: int, suffix: String = "") -> String:
	if coefficient == 0:
		return ""
	var magnitude := absi(coefficient)
	var value := "" if magnitude == 1 and not suffix.is_empty() else str(magnitude)
	return (" − " if coefficient < 0 else " + ") + value + suffix

func _submit(text: String) -> void:
	if answered or not visible:
		return
	var value := text.strip_edges().replace("−", "-")
	if not value.is_valid_int():
		feedback.text = "Digite um número inteiro, como −3, 0 ou 5."
		answer.grab_focus()
		return
	answered = true
	was_correct = solutions.has(value.to_int())
	if was_correct:
		var shop := MetaShop.new()
		shop.load_data()
		shop.grant_knowledge()
		shop.free()
		if is_instance_valid(manager):
			manager.grant_mimic_boost()
			feedback.text = "Resposta certa! Seus poderes estão ×10 por 30 segundos."
		else:
			feedback.text = "Resposta certa! Você ganhou 1 ponto de habilidade."
	elif solutions.size() == 1:
		feedback.text = "Resposta incorreta. A resposta era %d." % solutions[0]
	else:
		feedback.text = "Resposta incorreta. As soluções eram %d e %d." % solutions
	answer.editable = false
	action_button.text = "Continuar"
	action_button.grab_focus()

func _on_action_pressed() -> void:
	if answered:
		_continue()
	else:
		_submit(answer.text)

func _continue() -> void:
	if not answered:
		return
	if not visible:
		return
	var reward := station_reward
	var consume_target := was_correct or not reward.is_valid()
	if is_instance_valid(target) and consume_target:
		target.queue_free()
	target = null
	manager = null
	station_reward = Callable()
	hide()
	get_tree().paused = false
	if was_correct and reward.is_valid():
		reward.call()
