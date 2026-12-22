extends Node

# 角色的圖放在 folder 指定的資料夾，檔名是「動畫_第幾張.png」，從 1 開始，有幾張就播幾張。
# 只有 idle_1 是必要的，缺少的動畫會改用 FALLBACKS 裡寫的那張圖
const DEFAULT_CHARACTER := "rabbit"
const FALLBACKS := {"idle": "idle_1", "walk": "idle_1", "jump": "idle_1", "fall": "walk_2"}
const FPS := 10.0

const CANVAS_SIZE := 192 # 補過邊的畫布，中心就是角色的位置
const FEET := 65 # 角色中心到腳底的距離

var characters: Dictionary = {}
var _textures: Dictionary = {}
var _frames: Dictionary = {}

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

# 頭像是角色圖的一部分，portrait 為 [x, y, 寬, 高]，以面向右邊的圖為準
func get_portrait(id: String) -> Texture2D:
	return make_portrait(get_character_texture(id), get_character_info(id)["portrait"])

func make_portrait(texture: Texture2D, area: Array) -> Texture2D:
	var portrait := AtlasTexture.new()
	portrait.atlas = texture
	portrait.region = Rect2(area[0], area[1], area[2], area[3])
	return portrait

# 選單用的站姿，一律面向右邊
func get_character_texture(id: String) -> Texture2D:
	if not characters.has(id):
		id = DEFAULT_CHARACTER
	if not _textures.has(id):
		var info: Dictionary = characters[id]
		var texture: Texture2D = load(info["folder"] + "idle_1.png")
		if info.get("faces_left", false):
			var image: Image = texture.get_image().duplicate() # 不要翻到原圖
			image.flip_x()
			texture = ImageTexture.create_from_image(image)
		_textures[id] = texture
	return _textures[id]

# 遊戲中的動畫，一律面向右邊，flip_h 才會代表同一個方向
func get_character_frames(id: String) -> SpriteFrames:
	if not characters.has(id):
		id = DEFAULT_CHARACTER
	if not _frames.has(id):
		var info: Dictionary = characters[id]
		_frames[id] = make_frames(info["folder"], info["feet"], info.get("faces_left", false))
	return _frames[id]

# feet 是圖上兩腳中間、貼著地面的那一點
func make_frames(folder: String, feet: Array, faces_left: bool) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for animation in FALLBACKS:
		frames.add_animation(animation)
		frames.set_animation_speed(animation, FPS)
		for path in _find_images(folder, animation):
			frames.add_frame(animation, _load_centered(path, feet, faces_left))
	return frames

func _find_images(folder: String, animation: String) -> Array[String]:
	var paths: Array[String] = []
	var path := folder + animation + "_1.png"
	while ResourceLoader.exists(path):
		paths.append(path)
		path = folder + "%s_%d.png" % [animation, paths.size() + 1]
	if paths.is_empty():
		path = folder + FALLBACKS[animation] + ".png"
		paths.append(path if ResourceLoader.exists(path) else folder + "idle_1.png")
	return paths

# 把圖擺到畫布上，讓腳剛好踩在地面、身體在正中間，左右翻面時才不會偏掉
func _load_centered(path: String, feet: Array, faces_left: bool) -> Texture2D:
	var image: Image = load(path).get_image()
	image.convert(Image.FORMAT_RGBA8)
	var canvas := Image.create_empty(CANVAS_SIZE, CANVAS_SIZE, false, Image.FORMAT_RGBA8)
	var ground := Vector2i(CANVAS_SIZE / 2, CANVAS_SIZE / 2 + FEET)
	canvas.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), ground - Vector2i(feet[0], feet[1]))
	if faces_left:
		canvas.flip_x()
	return ImageTexture.create_from_image(canvas)
