class_name FireTotem
extends Totem

const FIRE_INTERVAL := 2.0 # 每次吐火持續 1 秒，由動畫決定

@onready var fire_timer: Timer = $FireTimer
@onready var flame_root: Node2D = $FlameRoot
@onready var anim: AnimationPlayer = $AnimationPlayer

var hit_targets: Array[HurtboxComponent] = [] # 每次噴火對同一個目標只算一次

func _init() -> void:
	damage = 2
	max_health = 5.0
	health = max_health

func _ready() -> void:
	super()
	# 朝向在放置時就決定了
	flame_root.scale.x = facing
	flame_root.visible = false
	fire_timer.start(FIRE_INTERVAL)
	outline_if_enemy($Totem)

func _on_fire_timer_timeout() -> void:
	if multiplayer.is_server():
		breathe_fire.rpc()

@rpc("any_peer", "call_local")
func breathe_fire() -> void:
	hit_targets.clear()
	flame_root.visible = true
	anim.play("start_flame")

func hit(hurtbox: HurtboxComponent) -> void:
	if not hurtbox in hit_targets:
		hit_targets.append(hurtbox)
		deal_damage(hurtbox)

func _on_animation_player_animation_finished(_anim_name: StringName) -> void:
	flame_root.visible = false

# 旁邊的小三角形標示朝哪一邊噴火
func _draw() -> void:
	super()
	var tip := Vector2(facing * 50, 0)
	draw_colored_polygon([tip + Vector2(facing * 4, 0), tip + Vector2(-facing * 14, -15), tip + Vector2(-facing * 14, 15)], Color("0b0d1a"))
	draw_colored_polygon([tip, tip + Vector2(-facing * 11, -10), tip + Vector2(-facing * 11, 10)], Elements.COLORS["fire"])
