class_name CoordinateFloorMarkers extends Node2D

@export var player: CharacterBody2D
var spawned_markers: Dictionary = {}
const GRID_SIZE = 32.0
const SPACING = GRID_SIZE * 5.0 # A cada 5 unidades (160 pixels)

# Classe interna para desenhar círculos médios perfeitos e suaves
class CircleMarker extends Node2D:
    var color: Color = Color(0.15, 0.15, 0.15, 1.0)
    var radius: float = 5.0
    
    func _draw() -> void:
        draw_circle(Vector2.ZERO, radius, color)

func _ready() -> void:
    if not player:
        player = get_node_or_null("../Player") as CharacterBody2D

func _process(_delta: float) -> void:
    if not player:
        player = get_node_or_null("../Player") as CharacterBody2D
        return
        
    var p_pos = player.global_position
    
    # Alcance visível
    var min_x = p_pos.x - 1400.0
    var max_x = p_pos.x + 1400.0
    var min_y = p_pos.y - 1000.0
    var max_y = p_pos.y + 1000.0
    
    var start_u = int(floor(min_x / SPACING))
    var end_u = int(ceil(max_x / SPACING))
    var start_v = int(floor(min_y / SPACING))
    var end_v = int(ceil(max_y / SPACING))
    
    var current_keys = []
    
    # 1. Marcas presas ao EIXO X (world_y = 0 exatamente na linha preta do eixo)
    for i in range(start_u, end_u + 1):
        var val = i * 5
        if val == 0: continue
        
        var world_x = float(val) * GRID_SIZE
        var key = "x_%d" % val
        current_keys.append(key)
        
        if not spawned_markers.has(key):
            var container = Node2D.new()
            # Ancorado estritamente na linha do Eixo X (Y = 0)
            container.global_position = Vector2(world_x, 0.0)
            
            # Círculo médio desenhado exatamente centralizado no eixo
            var circle = CircleMarker.new()
            circle.radius = 5.0 # Círculo médio de diâmetro 10px
            container.add_child(circle)
            
            # Número logo abaixo do ponto
            var lbl = Label.new()
            lbl.text = "%d" % val
            lbl.add_theme_color_override("font_color", Color(0.15, 0.15, 0.15, 0.95))
            lbl.add_theme_font_size_override("font_size", 13)
            # Centraliza o texto horizontalmente sob o círculo
            lbl.position = Vector2(-10, 8)
            container.add_child(lbl)
            
            add_child(container)
            spawned_markers[key] = container
        else:
            spawned_markers[key].global_position = Vector2(world_x, 0.0)
            
    # 2. Marcas presas ao EIXO Y (world_x = 0 exatamente na linha preta do eixo)
    for j in range(start_v, end_v + 1):
        var math_y = -j * 5
        if math_y == 0: continue
        
        var world_y = -float(math_y) * GRID_SIZE
        var key = "y_%d" % math_y
        current_keys.append(key)
        
        if not spawned_markers.has(key):
            var container = Node2D.new()
            # Ancorado estritamente na linha do Eixo Y (X = 0)
            container.global_position = Vector2(0.0, world_y)
            
            # Círculo médio desenhado exatamente centralizado no eixo
            var circle = CircleMarker.new()
            circle.radius = 5.0 # Círculo médio de diâmetro 10px
            container.add_child(circle)
            
            # Número logo à direita do ponto
            var lbl = Label.new()
            lbl.text = "%d" % math_y
            lbl.add_theme_color_override("font_color", Color(0.15, 0.15, 0.15, 0.95))
            lbl.add_theme_font_size_override("font_size", 13)
            # Posiciona logo à direita do círculo
            lbl.position = Vector2(10, -11)
            container.add_child(lbl)
            
            add_child(container)
            spawned_markers[key] = container
        else:
            spawned_markers[key].global_position = Vector2(0.0, world_y)
            
    var to_remove = []
    for key in spawned_markers.keys():
        if not key in current_keys:
            to_remove.append(key)
            
    for key in to_remove:
        spawned_markers[key].queue_free()
        spawned_markers.erase(key)
