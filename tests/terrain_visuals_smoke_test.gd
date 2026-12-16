extends SceneTree

const WORLD_RENDERER := preload("res://scripts/world_renderer.gd")
const REQUIRED_TERRAIN := [
	"grass", "flower", "forest", "water", "river",
	"rock", "mountain", "road", "path", "bridge"
]

func _initialize() -> void:
	for terrain_name in REQUIRED_TERRAIN:
		assert(WORLD_RENDERER.TERRAIN_TEXTURES.has(terrain_name), "Brak tekstury terenu: " + terrain_name)
		var texture: Texture2D = WORLD_RENDERER.TERRAIN_TEXTURES[terrain_name]
		assert(texture != null, "Nie można wczytać tekstury terenu: " + terrain_name)
		assert(texture.get_width() >= 64 and texture.get_height() >= 64, "Tekstura ma zbyt mały rozmiar: " + terrain_name)

	assert(int(ProjectSettings.get_setting("display/window/handheld/orientation")) == 4, "Gra powinna wymuszać orientację poziomą.")
	assert(str(ProjectSettings.get_setting("display/window/stretch/aspect")) == "expand", "Widok powinien rozszerzać obszar gry na ekranach o innych proporcjach.")

	print("TERRAIN_VISUALS_SMOKE_TEST_OK")
	quit()
