class_name VoidLaser
extends Spell

# 會穿過對手和圖騰的光束，只有地形、岩石和水幕擋得住

@export var beam_length := 1000.0
@onready var beam: Line2D = $Beam
@onready var ray_cast: RayCast2D = $RayCast
@onready var laser_end: Sprite2D = $LaserEnd
@onready var hitbox: Area2D = $HitboxComponent/Hitbox
@onready var hitbox_shape: CollisionShape2D = $HitboxComponent/Hitbox/CollisionShape2D

const SPELL_NAME := "void_laser"
const DAMAGE_INTERVAL := 0.1
const SLOW_TIME := 1.5
const SLOW_LEVEL := 0.5 # 移動速度倍率

# 1 點魔力照 1 秒，按住按鍵就會一秒一秒接下去。以下兩個每一秒重新計算
var has_slowed := false
var has_hit_curtain := false
var damage_timer := DAMAGE_INTERVAL / 2 # 從半格開始算，每一秒才會剛好打十次

func _ready() -> void:
	damage = 0.1 # 每 DAMAGE_INTERVAL 秒一次，全程命中每秒約 1 點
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
	for hurtbox in get_targets(hitbox):
		deal_damage(hurtbox)
		if not has_slowed and hurtbox.entity is Player:
			has_slowed = true
			add_effect(hurtbox, "slow", SLOW_TIME, SLOW_LEVEL, SPELL_NAME)

func _process(delta: float) -> void:
	if source:
		position = source.spell_con.marker_2d.global_position
		rotation = source.spell_con.marker_2d.global_rotation
	queue_redraw()

# 被光束穿過的目標身上也有火花
func _draw() -> void:
	var size := laser_end.texture.get_size()
	for hurtbox in get_targets(hitbox):
		var at := Vector2(to_local(hurtbox.global_position).x, 0.0)
		draw_texture_rect(laser_end.texture, Rect2(at + (laser_end.offset - size / 2) * laser_end.scale, size * laser_end.scale), false)

func _check_laser_hit():
	var collider = ray_cast.get_collider()
	if collider is WaterCurtain:
		_hit_curtain(collider)

	if ray_cast.is_colliding():
		_set_length(to_local(ray_cast.get_collision_point()).x)
	else:
		_set_length(beam_length)

# 光束會一直照著，所以每一秒只算打中水幕一次
func _hit_curtain(curtain: WaterCurtain) -> void:
	if multiplayer.is_server() and not has_hit_curtain:
		has_hit_curtain = true
		curtain.take_hit()

func _set_length(length: float):
	length = maxf(length, 0.0) # 貼著牆的時候，碰撞點可能在手的後面
	beam.points[1].x = length
	laser_end.position.x = length
	hitbox_shape.position.x = length / 2
	hitbox_shape.shape.size.x = length


func _on_timer_timeout() -> void:
	if not multiplayer.is_server():
		return
	if _can_continue():
		extend.rpc()
	else:
		request_remove()

# 按鍵還按著，而且付得出下一秒的魔力。魔力由施法者那一端同步過來
func _can_continue() -> bool:
	return is_instance_valid(source) and source.held_spell == SPELL_NAME \
			and not SPELL_NAME in source.sealed_spells and not MatchManager.is_round_over \
			and source.mana_component.has_enough_multi(SpellRegistry.get_spell_info(SPELL_NAME)["mana_cost"])

@rpc("any_peer", "call_local")
func extend() -> void:
	has_slowed = false
	has_hit_curtain = false
	if source.is_multiplayer_authority():
		source.spell_con_component.pay_for(SPELL_NAME)
