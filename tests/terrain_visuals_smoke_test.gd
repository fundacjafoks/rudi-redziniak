extends SceneTree

const WORLD_RENDERER := preload("res://scripts/world_renderer.gd")
const EXPECTED_TEXTURES := {
	"grass": "res://assets/world/Terrain/grass_ground.png",
	"flower": "res://assets/world/Terrain/grass_flowers.png",
	"forest": "res://assets/world/Terrain/forest_ground.png",
	"water": "res://assets/world/Terrain/water_ground.png",
	"river": "res://assets/world/Terrain/water_ground.png",
	"rock": "res://assets/world/Terrain/rock_ground.png",
	"mountain": "res://assets/world/Terrain/rock_ground.png",
	"road": "res://assets/world/Terrain/dirty_ground.png",
	"path": "res://assets/world/Terrain/02_dirty_ground.png",
	"bridge": "res://assets/world/Terrain/cobblestone_ground.png",
	"sand": "res://assets/world/Terrain/sand_ground.png",
	"sand_variant": "res://assets/world/Terrain/02_sand_ground.png",
	"autumn": "res://assets/world/Terrain/grass_autumn.png"
}

func _initialize() -> void:
	for terrain_key in EXPECTED_TEXTURES:
		assert(WORLD_RENDERER.TERRAIN_TEXTURES.has(terrain_key), "Brak tekstury terenu: " + terrain_key)
		var expected_path := str(EXPECTED_TEXTURES[terrain_key])
		assert(ResourceLoader.exists(expected_path), "Brak pliku PNG: " + expected_path)
		var texture: Texture2D = WORLD_RENDERER.TERRAIN_TEXTURES[terrain_key]
		assert(texture != null, "Nie można wczytać tekstury: " + terrain_key)
		assert(texture.resource_path == expected_path, "Nieprawidłowa ścieżka tekstury: " + terrain_key)
		assert(texture.get_width() >= 64 and texture.get_height() >= 64, "Tekstura ma zbyt mały rozmiar: " + terrain_key)

	assert(int(ProjectSettings.get_setting("display/window/handheld/orientation")) == 4, "Gra powinna wymuszać orientację poziomą.")
	assert(str(ProjectSettings.get_setting("display/window/stretch/aspect")) == "expand", "Widok powinien rozszerzać obszar gry na ekranach o innych proporcjach.")

	print("TERRAIN_VISUALS_SMOKE_TEST_OK")
	quit()
