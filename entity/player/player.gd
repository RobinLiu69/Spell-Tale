extends CharacterBody2D
class_name Player

signal cast_denied(spell_name: String)

const OUTLINE_SHADER := preload("res://resources/ui/outline.gdshader")

@onready var spell_con_component := $SpellConComponent
@onready var cooldown_component := $CooldownComponent
@onready var health_bar := $HealthBar
@onready var health_component := $HealthComponent
@onready var effect_component := $EffectComponent
@onready var camera_2d := $Camera2D
@onready var player_sprite := $PlayerSprite
@onready var spell_con := $SpellConComponent
@onready var hurtbox_component := $HurtboxComponent
@onready var mana_component := $ManaComponent
@onready var behavior_component := $BehaviorComponent
@onready var status_label := $StatusLabel

#Debug Use ------------------------
@onready var text_edit := $TextEdit
@onready var righttex  := $righttex
@onready var lefttex   := $lefttex
#----------------------------------
@export var JUMP_VELOCITY: float = -500.0
@export var SPEED: float = 300.0

@export var spell_1: String = "fireball"
@export var spell_2: String = "fire_aura"
@export var spell_3: String = "void_laser"

var acceleration := 0.0
var speed_multiplier := 1.0
var creep_speed := 150
var confusion_count := 0

var time_moving := 0.0
var mouse_pos
var jump = false

var movement_direction = 0
var body_tween: Tween

# 由 behavior 和效果控制
var disable_input := true
var disable_skill := true

# 由 Game 控制：倒數、回合結束或開著選單時不能操作
var input_locked := false

func _enter_tree() -> void:
	set_multiplayer_authority(int(str(name)))

func _ready() -> void:
	spell_1 = Global.spell_1
	spell_2 = Global.spell_2
	spell_3 = Global.spell_3
	

	PlayerManager.register_player(get_multiplayer_authority(), self)

	PlayerManager.rpc("announce_player", get_multiplayer_authority(), get_path())

	if !is_multiplayer_authority():
		mark_as_enemy()
	else:
		set_character(Global.selected_character)
		disable_input = false
		disable_skill = false
		camera_2d.enabled = true
		camera_2d.make_current()

func set_character(id: String) -> void:
	player_sprite.texture = CharacterRegistry.get_character_texture(id)

func mark_as_enemy() -> void:
	player_sprite.material = ShaderMaterial.new()
	player_sprite.material.shader = OUTLINE_SHADER

func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority():
		return
	
	mouse_pos = get_global_mouse_position()
	cooldown_component.update_component(delta)
	
	component_handler(delta)
	update_movement_timer(delta)
	
	move_and_slide()

func got_hit(attack: Attack):
	if health_component:
		$Lantren.flash()
		#if is_multiplayer_authority():
			#effect_component.applying_effect(attack.effect)
		health_component.damage(attack)

func component_handler(delta):
	var components = [
		get_node_or_null("BehaviorComponent"),
		get_node_or_null("SpellConComponent"),
		get_node_or_null("InputComponent"),
		get_node_or_null("CameraComponent"),
		get_node_or_null("EffectComponent")
	]
	for component in components:
		if is_instance_valid(component):
			component.update_component(delta)

func is_near_ledge() -> bool:
	if movement_direction < 0:
		return !$RayCastLeft.is_colliding()
	elif movement_direction > 0:
		return !$RayCastRight.is_colliding()
	return false

func check_ground_ahead() -> bool:
	if movement_direction < 0:
		return $RayCastLeft.is_colliding()
	elif movement_direction > 0:
		return $RayCastRight.is_colliding()
	return false

func update_movement_timer(delta: float):
	if abs(movement_direction) > 0.1:
		time_moving += delta
	else:
		time_moving = 0.0

func reset_state():
	health_component.reset()
	mana_component.reset()
	cooldown_component.reset()
	effect_component.clear_effects()
	behavior_component.change_behavior(behavior_component.default_behavior.name)
	velocity = Vector2.ZERO
	acceleration = 0.0
	_show_body(true)

func _show_body(is_alive: bool) -> void:
	if body_tween:
		body_tween.kill()
	if is_alive:
		player_sprite.rotation = 0.0
		player_sprite.position = Vector2.ZERO
		player_sprite.modulate = Color.WHITE
		return
	# 往後倒下
	var side := 1.0 if player_sprite.flip_h else -1.0
	body_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	body_tween.tween_property(player_sprite, "rotation", side * PI / 2, 0.35)
	body_tween.tween_property(player_sprite, "position:y", 38.0, 0.35)
	body_tween.tween_property(player_sprite, "modulate", Color(0.6, 0.6, 0.7), 0.35)

func die():
	_show_body(false)
	if is_multiplayer_authority():
		var match_manager = get_node("/root/MatchManager")
		if multiplayer.is_server():
			match_manager._on_player_died(multiplayer.get_unique_id())
		else:
			match_manager.rpc_id(1, "_on_player_died", multiplayer.get_unique_id())
		
		
func request_cast(spell_name, target_pos):
	if disable_skill or input_locked:
		return
	if spell_con_component.request_cast(spell_name, target_pos):
		rpc("lantren_flash")
	else:
		cast_denied.emit(spell_name)

@rpc("any_peer", "call_local")
func lantren_flash():
	$Lantren.flash()
