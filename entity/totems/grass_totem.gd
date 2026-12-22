class_name GrassTotem
extends Totem

# 周圍長出一片草地，站在裡面的人（不分敵我）產生草魔力的速度加倍

const MANA_SPEED := 2.0
const TUFT_SPACING := 16.0
const TUFT_JITTER := 5.0
const GROW_TIME := 0.35
const SPREAD_SPEED := 500.0 # 草從圖騰往兩邊長出去的速度
const SWAY := 0.12
const TUFTS := preload("res://resources/images/totems/grass/grass_tufts.png")
const TUFT_FRAMES := 5

@onready var field: Area2D = $Field
@onready var tufts: Node2D = $Tufts

var time := 0.0

func _init() -> void:
	max_health = 5.0
	health = max_health

func _ready() -> void:
	super()
	outline_if_enemy($Totem)

# 每個人的魔力由自己那一端產生，所以各自判斷自己有沒有站在草地裡
static func is_on_grass(player: Player) -> bool:
	for spell in SpellManager.spell_dict.values():
		if is_instance_valid(spell) and spell is GrassTotem and spell.field.overlaps_area(player.hurtbox_component.hurtbox):
			return true
	return false

func cast() -> bool:
	if not super():
		return false
	var shape: RectangleShape2D = $Field/CollisionShape2D.shape
	var x := -shape.size.x / 2 + TUFT_SPACING / 2
	while x < shape.size.x / 2:
		_plant_tuft(x + randf_range(-TUFT_JITTER, TUFT_JITTER))
		x += TUFT_SPACING
	return true

# 沿著地形長，高低差超出草地範圍的地方就不長
func _plant_tuft(x: float) -> void:
	var ground := find_ground_below(global_position + Vector2(x, -height * 2))
	var offset := to_local(ground)
	if ground == Vector2.ZERO or absf(offset.y) > height * 2:
		return
	var tuft := Sprite2D.new()
	tuft.texture = TUFTS
	tuft.hframes = TUFT_FRAMES
	tuft.frame = randi() % TUFT_FRAMES
	tuft.flip_h = randf() < 0.5
	tuft.offset.y = -TUFTS.get_height() / 2.0
	tuft.position = offset + Vector2.DOWN * 3.0
	tuft.scale.y = 0.0
	tufts.add_child(tuft)
	tuft.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(tuft, "scale:y", 1.0, GROW_TIME).set_delay(absf(x) / SPREAD_SPEED)

func _process(delta: float) -> void:
	time += delta
	for tuft in tufts.get_children():
		tuft.skew = sin(time * 2.0 + tuft.position.x * 0.03) * SWAY
