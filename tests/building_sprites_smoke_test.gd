extends SceneTree

const SPRITE_NAMES := [
	"cottage", "workshop", "school", "fire_station", "shop", "barn",
	"clinic", "town_hall", "shed", "coop", "well", "windmill"
]

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	for sprite_name in SPRITE_NAMES:
		var path := "res://assets/world/buildings/" + sprite_name + ".svg"
		if not ResourceLoader.exists(path):
			push_error("Brak sprite'a budynku: " + path)
			quit(1)
			return
		var texture := load(path) as Texture2D
		if texture == null or texture.get_width() < 128 or texture.get_height() < 128:
			push_error("Nie można załadować poprawnej tekstury budynku: " + path)
			quit(1)
			return
	print("BUILDING_SPRITES_SMOKE_TEST_OK: 12 sprite'ów SVG załadowanych")
	quit(0)
