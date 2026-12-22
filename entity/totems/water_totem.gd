class_name WaterTotem
extends Totem

# 浮在半空中，下方是一道水幕：擋住水以外的彈幕，穿過去的人（包含自己）會被緩速

const CURTAIN_HEIGHT := 192.0
const SLOW := 0.4 # 移動速度倍率
const SLOW_TIME := 2.0
const SLOW_INTERVAL := 0.5
const FLOW_SPEED := 160.0
const RISE_TIME := 0.25

@onready var curtain: WaterCurtain = $Curtain
@onready var water: Sprite2D = $Curtain/Water

func _init() -> void:
	max_health = 5.0
	health = max_health

func _ready() -> void:
	super()
	outline_if_enemy($Totem)
	$SlowTimer.start(SLOW_INTERVAL)
	# 水幕從地面往上升
	water.scale.y = 0.0
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(water, "scale:y", 1.0, RISE_TIME)

func _place() -> bool:
	var ground := find_ground_below(global_position)
	if ground == Vector2.ZERO:
		return false
	global_position = ground + Vector2.UP * (CURTAIN_HEIGHT + height / 2)
	return true

func _process(delta: float) -> void:
	water.region_rect.position.y = fposmod(water.region_rect.position.y - FLOW_SPEED * delta, water.texture.get_height())

func _on_curtain_area_entered(area: Area2D) -> void:
	_slow(area)

# 待在水幕裡的人會一直被緩速
func _on_slow_timer_timeout() -> void:
	for area in curtain.get_overlapping_areas():
		_slow(area)

func _slow(area: Area2D) -> void:
	var hurtbox := area.get_parent() as HurtboxComponent
	if hurtbox and multiplayer.is_server():
		add_effect(hurtbox, "water_slow", SLOW_TIME, SLOW, "water_curtain")
