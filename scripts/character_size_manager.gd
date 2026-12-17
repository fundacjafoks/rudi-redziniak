extends RefCounted
## Wspólny system rozmiarów postaci. Wysokość jest liczona z rzeczywistych
## granic warstw Sprite2D, a nie z rozmiaru pliku PNG ani założenia 1024 px.

static func measure_height(rig: Node2D) -> float:
    if rig == null:
        return 0.0
    return maxf(_measure_bounds(rig).size.y, 0.0)

static func fit_to_height(rig: Node2D, reference_height: float, species_factor: float = 1.0) -> bool:
    if rig == null or reference_height <= 0.0:
        return false
    var bounds := _measure_bounds(rig)
    if bounds.size.y <= 0.001:
        push_warning("Nie można zmierzyć wysokości riga: " + rig.name)
        return false
    var uniform_scale := (reference_height * maxf(species_factor, 0.05)) / bounds.size.y
    rig.scale = Vector2.ONE * uniform_scale
    rig.position = Vector2(-bounds.get_center().x * uniform_scale, -bounds.end.y * uniform_scale)
    return true

static func fit_sprite_to_height(sprite: Sprite2D, reference_height: float, species_factor: float = 1.0) -> bool:
    if sprite == null or sprite.texture == null or reference_height <= 0.0:
        return false
    var source_height := maxf(sprite.get_rect().size.y, 1.0)
    var uniform_scale := (reference_height * maxf(species_factor, 0.05)) / source_height
    sprite.scale = Vector2.ONE * uniform_scale
    return true

static func _measure_bounds(rig: Node2D) -> Rect2:
    var has_bounds := false
    var bounds := Rect2()
    var inverse_root := rig.global_transform.affine_inverse()
    for node in rig.find_children("*", "Sprite2D", true, false):
        var sprite := node as Sprite2D
        if sprite == null or sprite.texture == null or not sprite.visible:
            continue
        var rect := sprite.get_rect()
        var transform_to_root := inverse_root * sprite.global_transform
        var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
        for corner in corners:
            var point: Vector2 = transform_to_root * corner
            if not has_bounds:
                bounds = Rect2(point, Vector2.ZERO)
                has_bounds = true
            else:
                bounds = bounds.expand(point)
    return bounds if has_bounds else Rect2()
