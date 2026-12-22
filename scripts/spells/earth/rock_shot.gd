class_name RockShot
extends Spell

# 從頭頂上方射出，所以可以越過自己的岩柱

const SPEED := 700.0
const LIFETIME := 3.0
const SPAWN_HEIGHT := 100.0
const SHIELD_DAMAGE := 2.0 # 施放時身上有護盾，額外造成的傷害
const SHIELD_TINT := Color(1.35, 1.2, 0.8)

func _init() -> void:
	damage = 2
	is_projectile = true

func _ready() -> void:
	$LifeTimer.start(LIFETIME)
	if source.health_component.get_shield() > 0.0:
		damage += SHIELD_DAMAGE
		modulate = SHIELD_TINT
		scale = Vector2.ONE * 1.25

func cast() -> bool:
	global_position += Vector2.UP * SPAWN_HEIGHT
	rotation = global_position.angle_to_point(target_pos)
	return true

func _physics_process(delta: float) -> void:
	position += Vector2.from_angle(rotation) * SPEED * delta

func hit(hurtbox: HurtboxComponent) -> void:
	deal_damage(hurtbox)
	request_remove()

func hit_body(_body: Node2D) -> void:
	request_remove()

func _on_life_timer_timeout() -> void:
	request_remove()
