extends Node

const DEFAULT_CHARACTER := "rabbit"

var characters: Dictionary = {}
var _textures: Dictionary = {}

func _ready() -> void:
	var file := FileAccess.open("res://data/characters.json", FileAccess.READ)
	if file:
		characters = JSON.parse_string(file.get_as_text())
		file.close()
	else:
		push_error("Failed to load res://data/characters.json")

func get_character_list() -> Array:
	return characters.keys()

func get_character_info(id: String) -> Dictionary:
	return characters.get(id, characters[DEFAULT_CHARACTER])

func get_character_name(id: String) -> String:
	return get_character_info(id)["name"]

# 頭像是角色圖的一部分，portrait 為 [x, y, 寬, 高]
func get_portrait(id: String) -> Texture2D:
	var area: Array = get_character_info(id)["portrait"]
	var portrait := AtlasTexture.new()
	portrait.atlas = get_character_texture(id)
	portrait.region = Rect2(area[0], area[1], area[2], area[3])
	return portrait

# 一律回傳面向右邊的圖，flip_h 才會代表同一個方向
func get_character_texture(id: String) -> Texture2D:
	if not characters.has(id):
		id = DEFAULT_CHARACTER
	if not _textures.has(id):
		var texture: Texture2D = load(characters[id]["texture_path"])
		if characters[id].get("faces_left", false):
			var image := texture.get_image()
			image.flip_x()
			texture = ImageTexture.create_from_image(image)
		_textures[id] = texture
	return _textures[id]
