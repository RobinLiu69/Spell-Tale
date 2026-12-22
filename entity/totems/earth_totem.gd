class_name EarthTotem
extends Totem

# 周圍是一塊長方形的土場：裡面的所有人都會被緩速，但每秒獲得護盾

const SLOW := 0.7 # 移動速度倍率
const SLOW_TIME := 0.75
const SLOW_INTERVAL := 0.25
const SHIELD_PER_SECOND := 1.0
const SHIELD_LIMIT := HealthComponent.MAX_HEALTH / 4.0
const SHIELD_SOURCE := "earth_totem"

@onready var field: Area2D = $Field

func _init() -> void:
	max_health = 5.0
	health = max_health

func _ready() -> void:
	super()
	outline_if_enemy($Totem)
	$SlowTimer.start(SLOW_INTERVAL)
	$ShieldTimer.start(1.0)

func _get_players_inside() -> Array[Player]:
	var players: Array[Player] = []
	for hurtbox in get_targets(field, true):
		if hurtbox.entity is Player:
			players.append(hurtbox.entity)
	return players

func _on_slow_timer_timeout() -> void:
	if multiplayer.is_server():
		for player in _get_players_inside():
			add_player_effect(player, "slow", SLOW_TIME, SLOW, SHIELD_SOURCE)

func _on_shield_timer_timeout() -> void:
	if multiplayer.is_server():
		for player in _get_players_inside():
			player.health_component.add_shield.rpc(SHIELD_SOURCE, SHIELD_PER_SECOND, SHIELD_LIMIT)
