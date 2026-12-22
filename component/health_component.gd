class_name HealthComponent
extends Component

@export var health_bar: HealthBar

signal health_changed(new_health: float)

const MAX_HEALTH := 10.0

var health: float = MAX_HEALTH
var is_dead: bool = false

func _ready() -> void:
	health_bar.init_health(health)

func damage(attack: Attack):
	# 去掉浮點誤差，否則剩 0.0000001 也算活著
	health = snappedf(health - attack.damage, 0.01)
	print(health)
	health_bar.health = health
	emit_signal("health_changed", health)
	
	if health <= 0 and not is_dead:
		is_dead = true
		owner.die()
		print("peer ",multiplayer.get_unique_id()," is dead")
		
		
func reset():
	is_dead = false
	health = MAX_HEALTH
	health_bar.health = health
	emit_signal("health_changed", health)
