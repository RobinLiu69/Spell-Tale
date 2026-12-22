class_name WaterPrison
extends Spell

# 水泡成形時，範圍內移動速度不到一半的對手會被關住（定身）

const SPEED_LIMIT := 0.5 # 移動速度倍率
const ROOT_TIME := 2.0
const FORM_TIME := 0.35
const POP_TIME := 0.2

@onready var bubble: Sprite2D = $Bubble
@onready var hitbox: Area2D = $Hitbox

var prisoner: Player = null

func _ready() -> void:
	bubble.scale = Vector2.ONE * 0.2
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(bubble, "scale", Vector2.ONE, FORM_TIME)
	$FormTimer.start(FORM_TIME)

func _process(_delta: float) -> void:
	if is_instance_valid(prisoner):
		global_position = prisoner.global_position

func _on_form_timer_timeout() -> void:
	if not multiplayer.is_server():
		return
	for hurtbox in get_targets(hitbox):
		var player := hurtbox.entity as Player
		if player and player.speed_multiplier < SPEED_LIMIT:
			add_player_effect(player, "root", ROOT_TIME, 1.0, "water_prison")
			trap.rpc(player.get_multiplayer_authority())
			$HoldTimer.start(ROOT_TIME)
			return
	pop.rpc()
	$HoldTimer.start(POP_TIME)

@rpc("any_peer", "call_local")
func trap(pid: int) -> void:
	prisoner = PlayerManager.get_player(pid)

# 沒有關到人，水泡直接破掉
@rpc("any_peer", "call_local")
func pop() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(bubble, "scale", Vector2.ONE * 1.25, POP_TIME)
	tween.tween_property(bubble, "modulate:a", 0.0, POP_TIME)

func _on_hold_timer_timeout() -> void:
	request_remove()
