class_name Propagate
extends Spell

# 朝滑鼠飛的草果實，碰到對手或對手的圖騰就在身上種下種籽，之後每秒造成傷害。
# 同一個對象身上只會有一顆種籽，再種一次是重新計時

const SPEED := 620.0
const LIFETIME := 3.0
const DURATION := 3 # 秒，每秒受傷一次

@onready var fruit: Sprite2D = $Fruit
@onready var sprout: Sprite2D = $Sprout

var target: HurtboxComponent = null # 種在誰身上，還在飛的時候是 null
var ticks_left := DURATION

func _init() -> void:
	damage = 1
	is_projectile = true

func _ready() -> void:
	sprout.visible = false
	$LifeTimer.start(LIFETIME)

func _physics_process(delta: float) -> void:
	if is_projectile:
		position += Vector2.from_angle(rotation) * SPEED * delta

func _process(_delta: float) -> void:
	if is_projectile:
		return
	if is_instance_valid(target) and not _has_target_fallen():
		global_position = target.global_position
	else:
		request_remove()

# 圖騰被打掉會直接消失，人倒下之後還在
func _has_target_fallen() -> bool:
	return target.entity is Player and target.entity.health_component.is_dead

func hit(hurtbox: HurtboxComponent) -> void:
	if not is_projectile:
		return
	for spell in SpellManager.spell_dict.values():
		if is_instance_valid(spell) and spell is Propagate and spell.target == hurtbox and spell.caster_pid == caster_pid:
			spell.regrow.rpc()
			request_remove()
			return
	plant.rpc(hurtbox.get_path())

func hit_body(_body: Node2D) -> void:
	if is_projectile:
		request_remove()

@rpc("any_peer", "call_local")
func plant(path: NodePath) -> void:
	target = get_node_or_null(path)
	is_projectile = false
	rotation = 0.0
	$HitboxComponent/Hitbox/CollisionShape2D.set_deferred("disabled", true)
	$LifeTimer.stop()
	$DamageTimer.start()
	fruit.visible = false
	sprout.visible = true
	_show_growth()
	_process(0.0)

# 傷害的節奏不變，只是重新數三下
@rpc("any_peer", "call_local")
func regrow() -> void:
	ticks_left = DURATION
	_show_growth()

# 每受一次傷就長大一點
func _show_growth() -> void:
	sprout.frame = clampi(DURATION - ticks_left, 0, sprout.hframes - 1)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(sprout, "scale", Vector2.ONE, 0.25).from(Vector2.ONE * 0.6)

func _on_damage_timer_timeout() -> void:
	ticks_left -= 1
	_show_growth()
	if not multiplayer.is_server():
		return
	if is_instance_valid(target) and not _has_target_fallen():
		deal_damage(target)
	if ticks_left <= 0:
		request_remove()

func _on_life_timer_timeout() -> void:
	request_remove()
