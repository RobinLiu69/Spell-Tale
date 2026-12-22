class_name Fireball
extends Spell

@onready var anim: AnimationPlayer = $AnimationPlayer

const GROWTH_SIZE := 0.15 # 每命中一次變大多少
const MAX_SIZE := 2.5

var speed: int = 750
var existing_time: float = 6
var velocity = Vector2.RIGHT

func _init() -> void:
	spell_name = "fireball"
	damage = 1
	mana_cost = 1
	is_projectile = true

func _ready():
	# 每命中一次，之後的火焰彈永久多 1 點傷害，也變大一點
	damage += source.fireball_growth
	scale = Vector2.ONE * minf(1.0 + source.fireball_growth * GROWTH_SIZE, MAX_SIZE)
	$ExisitingTimer.set_wait_time(existing_time)
	$ExisitingTimer.start()

func _process(delta):
	position += transform.x.normalized() * speed * delta

func hit(hurtbox: HurtboxComponent):
	deal_damage(hurtbox)
	# 打中圖騰不算
	if hurtbox.entity is Player and is_instance_valid(source):
		source.grow_fireball.rpc()
	request_remove()

func hit_body(body):
	request_remove()

func _on_exisiting_timer_timeout() -> void:
	request_remove()
