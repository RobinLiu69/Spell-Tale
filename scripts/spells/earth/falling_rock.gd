class_name FallingRock
extends Spell

# 巨岩從天而降，砸到的對手會受傷並暈眩，落地之後留在原地當掩體，再施放一次才會消失

const FALL_HEIGHT := 760.0
const FALL_TIME := 0.8
const STUN_TIME := 1.5
const SIZE := Vector2(132, 118) # 落地後擋路的範圍
const PLAYER_HALF_WIDTH := 17.0
const FEET := 65.0 # 角色中心到腳底的距離

@onready var rock: Node2D = $Rock
@onready var body_shape: CollisionShape2D = $StaticBody2D/CollisionShape2D
@onready var hitbox_shape: CollisionShape2D = $Rock/Hitbox/CollisionShape2D

var hit_targets: Array[HurtboxComponent] = []

func _init() -> void:
	damage = 3

func cast() -> bool:
	var ground := find_ground_below(global_position)
	if ground == Vector2.ZERO:
		request_remove()
		return false
	global_position = ground
	if multiplayer.is_server():
		remove_previous()

	rock.position.y = -FALL_HEIGHT
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(rock, "position:y", 0.0, FALL_TIME)
	tween.tween_property($Shadow, "scale", Vector2.ONE, FALL_TIME).from(Vector2.ONE * 0.2)
	tween.chain().tween_callback(_land)
	return true

func hit(hurtbox: HurtboxComponent) -> void:
	if not hurtbox in hit_targets:
		hit_targets.append(hurtbox)
		deal_damage(hurtbox)
		add_effect(hurtbox, "stun", STUN_TIME, 1.0, "falling_rock")

func _land() -> void:
	$Shadow.visible = false
	hitbox_shape.disabled = true
	body_shape.disabled = false
	$Dust.restart()
	for player in PlayerManager.get_living_players():
		if player.is_controlled_here():
			_push_out(player)

# 站在落點上的人會被擠到旁邊，不然會卡在石頭裡
func _push_out(player: Player) -> void:
	var offset := player.global_position - global_position
	var reach := SIZE.x / 2 + PLAYER_HALF_WIDTH
	if absf(offset.x) >= reach or offset.y + FEET < -SIZE.y or offset.y > FEET:
		return
	var side := -1.0 if offset.x < 0.0 else 1.0
	player.global_position.x = global_position.x + side * (reach + 1.0)
	var ground := find_ground_below(player.global_position + Vector2.UP * FEET)
	if ground != Vector2.ZERO:
		player.global_position.y = minf(player.global_position.y, ground.y - FEET)
