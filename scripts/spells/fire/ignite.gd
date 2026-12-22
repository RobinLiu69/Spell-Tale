class_name Ignite
extends Spell

# 鎖定範圍內的一個人，燒他三秒。也可以鎖定自己（猴子會用來觸發暴走衝擊）

const RANGE := 600.0 # 離施法者多遠以內可以鎖定
const AIM_RADIUS := 160.0 # 滑鼠要指在對象多近的地方
const DURATION := 3 # 秒，每秒燒一次

var target: Player = null
var ticks_left := DURATION

func _init() -> void:
	damage = 1

func _ready() -> void:
	visible = false

static func find_target(caster: Player, aim: Vector2) -> Player:
	var target := _find_nearest(aim)
	if target == null or target.global_position.distance_to(aim) > AIM_RADIUS:
		return null
	return target if target.global_position.distance_to(caster.global_position) <= RANGE else null

static func _find_nearest(aim: Vector2) -> Player:
	var nearest: Player = null
	for player in PlayerManager.get_living_players():
		if nearest == null or player.global_position.distance_to(aim) < nearest.global_position.distance_to(aim):
			nearest = player
	return nearest

# 施法者已經確認過距離，host 只要決定是誰，雙方看到的才會是同一個人
func cast() -> bool:
	if multiplayer.is_server():
		var nearest := _find_nearest(target_pos)
		if nearest == null:
			request_remove()
			return false
		attach.rpc(nearest.get_multiplayer_authority())
	return true

@rpc("any_peer", "call_local")
func attach(pid: int) -> void:
	target = PlayerManager.get_player(pid)
	visible = true
	_process(0.0)
	$DamageTimer.start()

func _process(_delta: float) -> void:
	if is_instance_valid(target):
		global_position = target.global_position

func _on_damage_timer_timeout() -> void:
	if not multiplayer.is_server():
		return
	if not is_instance_valid(target) or target.health_component.is_dead:
		request_remove()
		return
	deal_damage(target.hurtbox_component)
	ticks_left -= 1
	if ticks_left == 0:
		request_remove()
