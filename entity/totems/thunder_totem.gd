class_name ThunderTotem
extends Totem

# 每秒電一次範圍內的對手和對手的圖騰，被電到的人每次多一層感電。五秒後自己消失

const SHOCK_INTERVAL := 1.0
const SHOCK_TIME := 5.0
const ZAP_TIME := 0.18
const ZAP_COLOR := Color("fff25e")

@onready var field: Area2D = $Field

var shocks_left := 5
var zapped: Array[HurtboxComponent] = [] # 這一次電到誰，用來畫電光
var zap_time := 0.0

func _init() -> void:
	damage = 1
	max_health = 5.0
	health = max_health

func _ready() -> void:
	super()
	outline_if_enemy($Totem)
	$ShockTimer.start(SHOCK_INTERVAL)

func _on_shock_timer_timeout() -> void:
	if shocks_left == 0:
		request_remove()
		return
	zapped = get_targets(field)
	zap_time = ZAP_TIME
	shocks_left -= 1
	if shocks_left == 0:
		$ShockTimer.start(ZAP_TIME) # 等最後一道電光畫完再消失
	if multiplayer.is_server():
		for hurtbox in zapped:
			deal_damage(hurtbox)
			if hurtbox.entity is Player:
				_add_shock(hurtbox.entity)

func _add_shock(player: Player) -> void:
	var shock := player.effect_component.find_effect("shock") as ShockEffect
	var stacks := minf(shock.level + 1.0, ShockEffect.MAX_STACKS) if shock else 1.0
	add_player_effect(player, "shock", SHOCK_TIME, stacks, "shock")

func _process(delta: float) -> void:
	if zap_time > 0.0:
		zap_time -= delta
		queue_redraw()

func _draw() -> void:
	super()
	if zap_time <= 0.0:
		return
	for hurtbox in zapped:
		if is_instance_valid(hurtbox):
			_draw_zap(to_local(hurtbox.global_position))

# 從圖騰到對手的一道折線
func _draw_zap(end: Vector2) -> void:
	var points: PackedVector2Array = [Vector2.ZERO]
	var steps := maxi(int(end.length() / 28.0), 2)
	var side := end.normalized().orthogonal()
	for i in range(1, steps):
		points.append((end * i / steps + side * randf_range(-14.0, 14.0)).snapped(Vector2.ONE * 2.0))
	points.append(end)
	draw_polyline(points, ZAP_COLOR, 5.0)
	draw_polyline(points, Color.WHITE, 2.0)
