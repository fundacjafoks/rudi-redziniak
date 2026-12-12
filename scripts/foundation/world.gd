extends Node2D

const TILE := 64
const WORLD_SIZE := Vector2i(40, 28)

func _draw() -> void:
    for y in range(WORLD_SIZE.y):
        for x in range(WORLD_SIZE.x):
            var noise_value := int((x * 17 + y * 31 + x * y * 7) % 13)
            var tint := Color("#7da66b") if noise_value > 2 else Color("#86ad72")
            draw_rect(Rect2(Vector2(x, y) * TILE, Vector2.ONE * TILE), tint)
            if noise_value == 0:
                draw_circle(Vector2(x * TILE + 18, y * TILE + 20), 3.0, Color("#e8d98b"))
                draw_circle(Vector2(x * TILE + 43, y * TILE + 45), 2.0, Color("#f1e7b5"))
    var path_rect := Rect2(Vector2(0, 13 * TILE), Vector2(WORLD_SIZE.x * TILE, TILE * 2))
    draw_rect(path_rect, Color("#c6ae7d"))
    draw_rect(Rect2(Vector2(0, 14 * TILE), Vector2(WORLD_SIZE.x * TILE, 5)), Color("#b69a69"))
    draw_circle(Vector2(8 * TILE, 8 * TILE), 75, Color("#6e9a5c"))
    draw_circle(Vector2(31 * TILE, 7 * TILE), 92, Color("#6e9a5c"))
    draw_rect(Rect2(Vector2(5 * TILE, 5 * TILE), Vector2(6 * TILE, 4 * TILE)), Color("#6e9a5c"))
    draw_rect(Rect2(Vector2(28 * TILE, 4 * TILE), Vector2(7 * TILE, 5 * TILE)), Color("#6e9a5c"))
