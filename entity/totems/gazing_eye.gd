class_name GazingEye
extends Totem

# 浮在空中，一直看著離自己最近的人（包含施法者）；中間沒有東西擋住就持續緩速他

const SLOW := 0.7 # 移動速度倍率
const SLOW_TIME := 0.6
const SLOW_INTERVAL := 0.25
const PUPIL_DISTANCE := 9.0
const PUPIL_SPEED := 10.0
const RADIUS := 32.0
const GAZE_COLOR := Color("c9dcff")

@onready var pupil: Sprite2D = $Pupil

var target: Player = null # 正在看著的人
var can_see := false

func _init() -> void:
	max_health = 1.0
	health = max_health

func _ready() -> void:
	super()
	outline_if_enemy($Eye)
	$SlowTimer.start(SLOW_INTERVAL)

# 點在哪裡就浮在哪裡，但不會卡進地面
func _place() -> bool:
	var ground := find_ground(get_world_2d(), global_position, OBSTACLE_LAYERS)
	if ground == Vector2.ZERO:
		return false
	global_position.y = minf(global_position.y, ground.y - RADIUS)
	return true

# 畫面由每一端各自計算，緩速只由 host 發出
func _physics_process(delta: float) -> void:
	target = null
	for player in PlayerManager.get_living_players():
		if target == null or _distance_to(player) < _distance_to(target):
			target = player
	can_see = target != null and _has_line_of_sight()
	var look := global_position.direction_to(target.global_position) * PUPIL_DISTANCE if target else Vector2.ZERO
	pupil.position = pupil.position.lerp(look, minf(PUPIL_SPEED * delta, 1.0))
	queue_redraw()

func _distance_to(player: Player) -> float:
	return global_position.distance_to(player.global_position)

func _has_line_of_sight() -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, target.global_position, OBSTACLE_LAYERS)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _on_slow_timer_timeout() -> void:
	if multiplayer.is_server() and can_see and is_instance_valid(target):
		add_player_effect(target, "water_slow", SLOW_TIME, SLOW, "gazing_eye")

func _draw() -> void:
	super()
	if can_see and is_instance_valid(target):
		var end := to_local(target.global_position)
		var start := end.normalized() * (RADIUS + 6)
		draw_dashed_line(start, end, Color(GAZE_COLOR, 0.35), 4.0, 14.0)
