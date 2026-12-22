class_name ThunderOrb
extends Spell

# 慢慢往前飄的電球。會穿過對手，碰著的時候持續造成傷害；地形、岩石和水幕才擋得住

const SPEED := 170.0
const LIFETIME := 7.0
const DAMAGE_PER_SECOND := 2.0
const HIT_INTERVAL := 0.25
const FRAMES: Array[Texture2D] = [
	preload("res://resources/images/spells/electric/thunder_orb_1.png"),
	preload("res://resources/images/spells/electric/thunder_orb_2.png"),
]
const FRAME_TIME := 0.12

@onready var sprite: Sprite2D = $Sprite2D
@onready var field: Area2D = $Field

var time := 0.0
var damage_timer := 0.0

func _init() -> void:
	damage = DAMAGE_PER_SECOND * HIT_INTERVAL
	is_projectile = true

func _ready() -> void:
	$LifeTimer.start(LIFETIME)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(sprite, "scale", Vector2.ONE, 0.25).from(Vector2.ONE * 0.2)

func _process(delta: float) -> void:
	time += delta
	sprite.texture = FRAMES[int(time / FRAME_TIME) % FRAMES.size()]

func _physics_process(delta: float) -> void:
	position += Vector2.from_angle(rotation) * SPEED * delta
	if not multiplayer.is_server():
		return
	damage_timer += delta
	if damage_timer >= HIT_INTERVAL:
		damage_timer -= HIT_INTERVAL
		for hurtbox in get_targets(field):
			deal_damage(hurtbox)

func hit_body(_body: Node2D) -> void:
	request_remove()

func _on_life_timer_timeout() -> void:
	request_remove()
