class_name Thunderbolt
extends Spell

# 在滑鼠指的地方標出落點，一秒後一道閃電從天而降，打中圈裡的對手

const DELAY := 1.0
const RING_SIZE := 1.8 # 一開始的圈是落點的幾倍大，倒數時慢慢縮到剛好
const FRAMES: Array[Texture2D] = [
	preload("res://resources/images/spells/electric/thunderbolt_1.png"),
	preload("res://resources/images/spells/electric/thunderbolt_2.png"),
	preload("res://resources/images/spells/electric/thunderbolt_3.png"),
	preload("res://resources/images/spells/electric/thunderbolt_4.png"),
]
const FRAME_TIMES := [0.06, 0.08, 0.14, 0.12]

@onready var ring: ThunderRing = $Ring
@onready var bolt: Sprite2D = $Bolt
@onready var hitbox: Area2D = $Hitbox

func _init() -> void:
	damage = 4

# 會打在岩石上面，所以岩石可以當掩體
func cast() -> bool:
	bolt.visible = false
	var ground := find_ground(get_world_2d(), global_position, OBSTACLE_LAYERS)
	if ground == Vector2.ZERO:
		request_remove()
		return false
	global_position = ground
	create_tween().tween_property(ring, "scale", ring.scale, DELAY).from(ring.scale * RING_SIZE)
	$StrikeTimer.start(DELAY)
	return true

func _on_strike_timer_timeout() -> void:
	ring.visible = false
	bolt.visible = true
	var tween := create_tween()
	for i in FRAMES.size():
		tween.tween_callback(bolt.set_texture.bind(FRAMES[i]))
		tween.tween_interval(FRAME_TIMES[i])
	tween.tween_callback(request_remove)
	if multiplayer.is_server():
		for hurtbox in get_targets(hitbox):
			deal_damage(hurtbox)
