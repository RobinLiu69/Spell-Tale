extends Component
class_name PassiveComponent

# 角色的被動能力。數值有改的話，data/characters.json 的說明也要一起改
@export var entity: CharacterBody2D

# 兔子：跳躍高度提升 50%
const JUMP_HEIGHT := 1.5

# 猴子的暴走衝擊：受到火傷害後的一段時間內，對敵人的火傷害附帶無屬性傷害和緩速
const RAMPAGE_TIME := 1.0
const RAMPAGE_DAMAGE := 1.0
const RAMPAGE_SLOW_TIME := 1.0
const RAMPAGE_SLOW := 0.8 # 移動速度倍率

# 龍蜥的沙漠貴族：停在原地一段時間獲得護盾，打破之後才能再次獲得
const REST_TIME := 3.0
const REST_SHIELD := 3.0
const REST_SOURCE := "desert_noble"
const REST_TOLERANCE := 1.0 # 移動不到這個距離都算停在原地

var rest_time := 0.0
var rest_position := Vector2.ZERO

func get_jump_multiplier() -> float:
	# 高度和初速的平方成正比
	return sqrt(JUMP_HEIGHT) if entity.character_id == "rabbit" else 1.0

# 海獺的親水性：受到的水緩速會轉為加速
func is_hydrophilic() -> bool:
	return entity.character_id == "otter"

func is_rampaging() -> bool:
	return entity.effect_component.has_effect("rampage")

# 在每一端都會執行，效果由 host 統一發出
func on_damaged(attack: Attack) -> void:
	if entity.character_id == "monkey" and attack.element == "fire" and multiplayer.is_server():
		EffectManager.request_add_effect(entity.get_multiplayer_authority(), "rampage", RAMPAGE_TIME, 1.0, "rampage")

# 護盾由 host 判斷，雙方看到的才會一致
func _physics_process(delta: float) -> void:
	if entity.character_id != "lizard" or not multiplayer.is_server():
		return
	var health: HealthComponent = entity.health_component
	var is_moving := entity.global_position.distance_to(rest_position) > REST_TOLERANCE
	if is_moving or health.is_dead or health.shields.has(REST_SOURCE) or not MatchManager.is_fighting():
		rest_position = entity.global_position
		rest_time = 0.0
		return
	rest_time += delta
	if rest_time >= REST_TIME:
		health.add_shield.rpc(REST_SOURCE, REST_SHIELD, REST_SHIELD)
