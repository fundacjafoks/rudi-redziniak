extends SceneTree

const WORLD_RENDERER := preload("res://scripts/world_renderer.gd")
const REQUIRED_TERRAIN := [
	"grass", "flower", "forest", "water", "river",
	"rock", "mountain", "road", "path", "bridge",
	"sand", "sand_variant", "autumn"
]
const REQUIRED_PNG_TEXTURES := [
	"grass", "flower", "forest", "water", "river",
	"rock", "mountain", "road", "path", "bridge",
	"sand", "sand_variant", "autumn"
]

func _initialize() -> void:
	for terrain_name in REQUIRED_TERRAIN:
		assert(WORLD_RENDERER.TERRAIN_TEXTURES.has(terrain_name), "Brak tekstury terenu: " + terrain_name)
		var texture: Texture2D = WORLD_RENDERER.TERRAIN_TEXTURES[terrain_name]
		assert(texture != null, "Nie można wczytać tekstury terenu: " + terrain_name)
		assert(texture.get_width() >= 64 and texture.get_height() >= 64, "Tekstura ma zbyt mały rozmiar: " + terrain_name)

	# Kontrola wszystkich 11 plików PNG, w tym odrębnych wariantów.
	for texture_key in REQUIRED_PNG_TEXTURES:
		var texture: Texture2D = WORLD_RENDERER.TERRAIN_TEXTURES[texture_key]
		assert(texture.resource_path.ends_with(".png"), "Tekstura nie jest PNG: " + texture_key)

	assert(int(ProjectSettings.get_setting("display/window/handheld/orientation")) == 4, "Gra powinna wymuszać orientację poziomą.")
	assert(str(ProjectSettings.get_setting("display/window/stretch/aspect")) == "expand", "Widok powinien rozszerzać obszar gry na ekranach o innych proporcjach.")

	print("TERRAIN_VISUALS_SMOKE_TEST_OK")
	quit()
