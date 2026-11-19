shader_type canvas_item;

varying vec2 world_position;

uniform float grid_size = 32.0;
uniform vec4 background_color : source_color = vec4(0.97, 0.97, 0.99, 1.0);
uniform vec4 grid_line_color : source_color = vec4(0.85, 0.85, 0.90, 1.0);
uniform vec4 axis_color : source_color = vec4(0.15, 0.15, 0.15, 1.0);

void vertex() {
    // Calcula a posição real do mundo de cada vértice e interpola para os fragmentos
    world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
    // world_position é a coordenada exata no mundo 2D (chão real)
    vec2 grid_uv = world_position / grid_size;
    vec2 grid = abs(fract(grid_uv - 0.5) - 0.5);
    
    vec2 fw = fwidth(grid_uv);
    vec2 line_aa = smoothstep(vec2(0.0), fw * 1.5, grid);
    float grid_mask = min(line_aa.x, line_aa.y);
    
    vec4 col = mix(grid_line_color, background_color, grid_mask);
    
    // Eixos X (y = 0) e Y (x = 0) na cor preta, travados no chão do mundo real
    float axis_thickness = 3.0;
    
    if (abs(world_position.y) < axis_thickness) {
        float blend = smoothstep(0.0, axis_thickness, abs(world_position.y));
        col = mix(axis_color, col, blend);
    }
    
    if (abs(world_position.x) < axis_thickness) {
        float blend = smoothstep(0.0, axis_thickness, abs(world_position.x));
        col = mix(axis_color, col, blend);
    }
    
    // Origem (0,0)
    if (length(world_position) < 16.0) {
        float orig_dist = length(world_position);
        if (orig_dist < 8.0) {
            col = mix(vec4(0.05, 0.05, 0.05, 1.0), col, orig_dist / 8.0);
        }
    }
    
    COLOR = col;
}
