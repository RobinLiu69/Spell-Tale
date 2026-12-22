class_name VoidLaser
extends Spell

@export var beam_length := 1000.0
@onready var beam: Line2D = $Beam
@onready var ray_cast: RayCast2D = $RayCast
@onready var laser_end: Sprite2D = $LaserEnd
@onready var timer: Timer = $Timer
@onready var hitbox_component: Node2D = $HitboxComponent


@onready var hitbox: Area2D = $HitboxComponent/Hitbox

const DAMAGE_INTERVAL := 0.1
const SLOW_TIME := 1.5
const SLOW_LEVEL := 0.5 # 移動速度倍率

var damage_timer := 0.0
var has_slowed := false
var has_hit_curtain := false

func _ready() -> void:
	damage = 0.1 # 每 DAMAGE_INTERVAL 秒一次，全程命中約 1 點
	_set_length(beam_length)
	ray_cast.target_position.x = beam_length
	

func cast():
	if ray_cast:
		ray_cast.force_raycast_update()
		_check_laser_hit()


func _physics_process(delta: float) -> void:
	_check_laser_hit()

	if !multiplayer.is_server():
		return
	damage_timer += delta
	if damage_timer >= DAMAGE_INTERVAL:
		damage_timer -= DAMAGE_INTERVAL
		_damage_targets()

func _damage_targets():
	for area in hitbox.get_overlapping_areas():
		var hurtbox = area.get_parent()
		if hurtbox is HurtboxComponent and hurtbox.get_multiplayer_authority() != caster_pid:
			deal_damage(hurtbox)
			# 一次施放只緩速一次
			if not has_slowed and hurtbox.entity is Player:
				has_slowed = true
				add_effect(hurtbox, "slow", SLOW_TIME, SLOW_LEVEL)

func _process(delta: float) -> void:
	if source:
		position = source.spell_con.marker_2d.global_position
		rotation = source.spell_con.marker_2d.global_rotation


func _check_laser_hit():
	# 光束不會被自己的圖騰擋住，但水幕誰的都擋
	var collider = ray_cast.get_collider()
	if collider is WaterCurtain:
		_hit_curtain(collider)
	elif collider is Area2D and collider.get_multiplayer_authority() == caster_pid:
		ray_cast.add_exception(collider)
		ray_cast.force_raycast_update()

	if ray_cast.is_colliding():
		_set_length(to_local(ray_cast.get_collision_point()).x)
	else:
		_set_length(beam_length)

# 光束會一直照著，所以一次施放只算打中水幕一次
func _hit_curtain(curtain: WaterCurtain) -> void:
	if multiplayer.is_server() and not has_hit_curtain:
		has_hit_curtain = true
		curtain.take_hit()

func _set_length(length: float):
	beam.points[1].x = length
	laser_end.position.x = length
	hitbox_component.position.x = length


func _on_timer_timeout() -> void:
	request_remove()
