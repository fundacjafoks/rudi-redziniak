extends RefCounted
## Buduje dodatkowe animacje Rudiego na istniejącym szkielecie.
## Ścieżki są zgodne z hierarchią lisek_rig.tscn.

static func install(animation_player: AnimationPlayer) -> void:
    if animation_player == null:
        return

    var library := animation_player.get_animation_library("")
    if library == null:
        library = AnimationLibrary.new()
        animation_player.add_animation_library("", library)

    _add_run(library)
    _add_sit(library)
    _add_eat(library)
    _add_sleep(library)
    _add_jump(library)
    _add_talk(library)


static func _add_run(library: AnimationLibrary) -> void:
    var animation := _new_animation(0.62, true)
    _track(animation, "Skeleton2D/hip:position", [0.0, 0.155, 0.31, 0.465, 0.62],
        [Vector2(527, 655), Vector2(527, 638), Vector2(527, 655), Vector2(527, 638), Vector2(527, 655)])
    _track(animation, "Skeleton2D/hip/left_upper_leg:rotation", [0.0, 0.155, 0.31, 0.465, 0.62], [0.48, -0.48, 0.48, -0.48, 0.48])
    _track(animation, "Skeleton2D/hip/right_upper_leg:rotation", [0.0, 0.155, 0.31, 0.465, 0.62], [-0.48, 0.48, -0.48, 0.48, -0.48])
    _track(animation, "Skeleton2D/hip/torso/left_upper_arm:rotation", [0.0, 0.31, 0.62], [-0.32, 0.32, -0.32])
    _track(animation, "Skeleton2D/hip/torso/right_upper_arm:rotation", [0.0, 0.31, 0.62], [0.32, -0.32, 0.32])
    _track(animation, "Skeleton2D/hip/tail:rotation", [0.0, 0.31, 0.62], [0.22, -0.18, 0.22])
    _register(library, "run", animation)


static func _add_sit(library: AnimationLibrary) -> void:
    var animation := _new_animation(0.8, true)
    _track(animation, "Skeleton2D/hip:position", [0.0, 0.2, 0.8], [Vector2(527, 655), Vector2(527, 685), Vector2(527, 685)])
    _track(animation, "Skeleton2D/hip/torso:rotation", [0.0, 0.2, 0.8], [0.0, -0.10, -0.10])
    _track(animation, "Skeleton2D/hip/left_upper_leg:rotation", [0.0, 0.2, 0.8], [0.25, 0.78, 0.78])
    _track(animation, "Skeleton2D/hip/right_upper_leg:rotation", [0.0, 0.2, 0.8], [-0.25, -0.78, -0.78])
    _track(animation, "Skeleton2D/hip/left_upper_leg/left_lower_leg:rotation", [0.0, 0.2, 0.8], [0.0, -0.95, -0.95])
    _track(animation, "Skeleton2D/hip/right_upper_leg/right_lower_leg:rotation", [0.0, 0.2, 0.8], [0.0, 0.95, 0.95])
    _track(animation, "Skeleton2D/hip/tail:rotation", [0.0, 0.2, 0.8], [0.06, 0.32, 0.32])
    _register(library, "sit", animation)


static func _add_eat(library: AnimationLibrary) -> void:
    var animation := _new_animation(0.72, true)
    _track(animation, "Skeleton2D/hip/torso/neck/head:rotation", [0.0, 0.18, 0.36, 0.54, 0.72], [0.0, 0.16, 0.02, 0.16, 0.0])
    _track(animation, "Skeleton2D/hip/torso/left_upper_arm:rotation", [0.0, 0.18, 0.36, 0.54, 0.72], [0.0, -0.28, -0.12, -0.28, 0.0])
    _track(animation, "Skeleton2D/hip/torso/right_upper_arm:rotation", [0.0, 0.18, 0.36, 0.54, 0.72], [0.0, 0.28, 0.12, 0.28, 0.0])
    _track(animation, "Skeleton2D/hip/tail:rotation", [0.0, 0.36, 0.72], [0.08, -0.02, 0.08])
    _register(library, "eat", animation)


static func _add_sleep(library: AnimationLibrary) -> void:
    var animation := _new_animation(2.4, true)
    _track(animation, "Skeleton2D/hip:position", [0.0, 1.2, 2.4], [Vector2(527, 655), Vector2(527, 660), Vector2(527, 655)])
    _track(animation, "Skeleton2D/hip/torso:rotation", [0.0, 1.2, 2.4], [0.0, 0.035, 0.0])
    _track(animation, "Skeleton2D/hip/torso/neck/head:rotation", [0.0, 1.2, 2.4], [0.08, 0.12, 0.08])
    _track(animation, "Skeleton2D/hip/tail:rotation", [0.0, 1.2, 2.4], [0.12, 0.16, 0.12])
    _register(library, "sleep", animation)


static func _add_jump(library: AnimationLibrary) -> void:
    # Rig Rudiego jest skalowany w świecie do 0.08, dlatego skok musi mieć
    # wyraźny przesuw w lokalnych współrzędnych szkieletu.
    # Szczyt łuku: 320 jednostek lokalnych = ok. 25.6 jednostki świata.
    var animation := _new_animation(0.72, false)
    var times := [0.0, 0.12, 0.30, 0.50, 0.72]
    _track(animation, "Skeleton2D/hip:position", times, [
        Vector2(520, 700),
        Vector2(520, 500),
        Vector2(520, 380),
        Vector2(520, 455),
        Vector2(520, 700)
    ])
    _track(animation, "Skeleton2D/hip/torso:rotation", times, [0.0, -0.06, -0.10, 0.04, 0.0])
    _track(animation, "Skeleton2D/hip/torso/neck/head:rotation", times, [0.0, 0.04, -0.06, 0.02, 0.0])
    _track(animation, "Skeleton2D/hip/left_upper_leg:rotation", times, [0.0, 0.12, 0.28, 0.18, 0.0])
    _track(animation, "Skeleton2D/hip/right_upper_leg:rotation", times, [0.0, -0.12, -0.28, -0.18, 0.0])
    _track(animation, "Skeleton2D/hip/left_upper_leg/left_lower_leg:rotation", times, [0.0, -0.18, -0.42, -0.22, 0.0])
    _track(animation, "Skeleton2D/hip/right_upper_leg/right_lower_leg:rotation", times, [0.0, -0.18, -0.42, -0.22, 0.0])
    _track(animation, "Skeleton2D/hip/torso/left_upper_arm:rotation", times, [0.0, 0.20, 0.38, 0.24, 0.0])
    _track(animation, "Skeleton2D/hip/torso/right_upper_arm:rotation", times, [0.0, -0.20, -0.38, -0.24, 0.0])
    _track(animation, "Skeleton2D/hip/tail:rotation", times, [0.08, -0.22, -0.48, -0.30, 0.08])
    _register(library, "jump", animation)


static func _add_talk(library: AnimationLibrary) -> void:
    var animation := _new_animation(0.9, true)
    _track(animation, "Skeleton2D/hip/torso/neck/head:rotation", [0.0, 0.22, 0.45, 0.68, 0.9], [0.0, -0.06, 0.02, -0.06, 0.0])
    _track(animation, "Skeleton2D/hip/torso:rotation", [0.0, 0.45, 0.9], [0.0, 0.025, 0.0])
    _track(animation, "Skeleton2D/hip/torso/left_upper_arm:rotation", [0.0, 0.45, 0.9], [0.0, -0.12, 0.0])
    _track(animation, "Skeleton2D/hip/torso/right_upper_arm:rotation", [0.0, 0.45, 0.9], [0.0, 0.12, 0.0])
    _track(animation, "Skeleton2D/hip/tail:rotation", [0.0, 0.45, 0.9], [0.08, -0.04, 0.08])
    _register(library, "talk", animation)


static func _new_animation(duration: float, looping: bool) -> Animation:
    var animation := Animation.new()
    animation.length = duration
    animation.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
    animation.step = 0.02
    return animation


static func _track(animation: Animation, property_path: String, times: Array, values: Array) -> void:
    var track_index := animation.add_track(Animation.TYPE_VALUE)
    animation.track_set_path(track_index, NodePath(property_path))
    animation.value_track_set_update_mode(track_index, Animation.UPDATE_CONTINUOUS)
    for index in range(mini(times.size(), values.size())):
        animation.track_insert_key(track_index, float(times[index]), values[index])


static func _register(library: AnimationLibrary, animation_name: String, animation: Animation) -> void:
    if library.has_animation(animation_name):
        library.remove_animation(animation_name)
    library.add_animation(animation_name, animation)
