class_name CoordinateGridNumbers extends Node2D

@export var player: CharacterBody2D
var active_labels: Dictionary = {} # "key" -> Label
const GRID_SIZE = 32.0
const SPACING = GRID_SIZE * 5.0 # 160 pixels (a cada 5 quadrados)

func _ready() -> void:
    if not player:
        player = get_node_or_null("../Player") as CharacterBody2D

func _process(_delta: float) -> void:
    if not player:
        player = get_node_or_null("../Player") as CharacterBody2D
        return
        
    var p_pos = player.global_position
    var current_keys = []
    
    # Exibe números no chão SOMENTE quando alinhado aos eixos (X: y=0 ou Y: x=0)
    var start_coord = -40
    var end_coord = 40
    
    for i in range(start_coord, end_coord + 1):
        if i == 0: continue
        var val = i * 5 # a cada 5 unidades
        
        # 1. Eixo X (y = 0, world_y = 0) -> Mostra número (val, 0)
        var pos_x_axis = Vector2(val * GRID_SIZE, 0.0)
        if abs(p_pos.x - pos_x_axis.x) < 1200.0:
            var key_x = "x_%d" % val
            current_keys.append(key_x)
            if not active_labels.has(key_x):
                var lbl = Label.new()
                lbl.text = "(%d, 0)" % val
                lbl.add_theme_color_override("font_color", Color(0.8, 0.2, 0.2, 0.9))
                lbl.add_theme_font_size_override("font_size", 13)
                lbl.global_position = pos_x_axis + Vector2(4, 4)
                add_child(lbl)
                active_labels[key_x] = lbl
            else:
                active_labels[key_x].global_position = pos_x_axis + Vector2(4, 4)
                
        # 2. Eixo Y (x = 0, world_x = 0) -> Mostra número (0, val)
        var math_y = val # coordenada matemática Y
        var world_y = -math_y * GRID_SIZE
        var pos_y_axis = Vector2(0.0, world_y)
        if abs(p_pos.y - pos_y_axis.y) < 800.0:
            var key_y = "y_%d" % val
            current_keys.append(key_y)
            if not active_labels.has(key_y):
                var lbl = Label.new()
                lbl.text = "(0, %d)" % math_y
                lbl.add_theme_color_override("font_color", Color(0.2, 0.4, 0.85, 0.9))
                lbl.add_theme_font_size_override("font_size", 13)
                lbl.global_position = pos_y_axis + Vector2(4, 4)
                add_child(lbl)
                active_labels[key_y] = lbl
            else:
                active_labels[key_y].global_position = pos_y_axis + Vector2(4, 4)
                
    # Remove labels distantes
    var to_remove = []
    for key in active_labels.keys():
        if not key in current_keys:
            to_remove.append(key)
    for key in to_remove:
        active_labels[key].queue_free()
        active_labels.erase(key)
