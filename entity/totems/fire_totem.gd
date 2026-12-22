class_name FireTotem
extends Totem

const FIRE_INTERVAL := 2.0
const LIFETIME := 10.0

@onready var fire_timer: Timer = $FireTimer
@onready var life_timer: Timer = $LifeTimer
@onready var flame_root: Node2D = $FlameRoot
@onready var anim: AnimationPlayer = $AnimationPlayer

var has_hit := false # 每次噴火對同一個目標只算一次

func _init() -> void:
	totem_type = "fire"
	damage = 2
	max_health = 5.0
	health = max_health

func _ready() -> void:
	super()
	flame_root.visible = false
	fire_timer.start(FIRE_INTERVAL)
	life_timer.start(LIFETIME)
	if is_enemy():
		$Totem.material = ShaderMaterial.new()
		$Totem.material.shader = Player.OUTLINE_SHADER

# 噴火的時機和方向由 host 決定
func _on_fire_timer_timeout() -> void:
	if not multiplayer.is_server():
		return
	var enemy := PlayerManager.get_opponent(caster_pid)
	var is_enemy_on_left := enemy != null and enemy.global_position.x < global_position.x
	breathe_fire.rpc(is_enemy_on_left)

@rpc("any_peer", "call_local")
func breathe_fire(to_left: bool) -> void:
	has_hit = false
	flame_root.scale.x = -1.0 if to_left else 1.0
	flame_root.visible = true
	anim.play("start_flame")

func hit(hurtbox: HurtboxComponent) -> void:
	if not has_hit:
		has_hit = true
		deal_damage(hurtbox)

func _on_animation_player_animation_finished(_anim_name: StringName) -> void:
	flame_root.visible = false

func _on_life_timer_timeout() -> void:
	request_remove()
