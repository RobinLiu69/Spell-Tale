extends CharacterBody2D
class_name Player

signal cast_denied(spell_name: String, reason: String)
signal seals_changed

const OUTLINE_SHADER := preload("res://resources/ui/outline.gdshader")

@onready var spell_con_component := $SpellConComponent
@onready var cooldown_component := $CooldownComponent
@onready var health_bar := $HealthBar
@onready var health_component := $HealthComponent
@onready var effect_component := $EffectComponent
@onready var camera_2d := $Camera2D
@onready var player_sprite: AnimatedSprite2D = $PlayerSprite
@onready var spell_con := $SpellConComponent
@onready var hurtbox_component := $HurtboxComponent
@onready var mana_component := $ManaComponent
@onready var behavior_component := $BehaviorComponent
@onready var passive_component: PassiveComponent = $PassiveComponent
@onready var status_label := $StatusLabel
@onready var aim_guide: AimGuide = $AimGuide
@onready var recover_timer: Timer = $RecoverTimer
@onready var shield_sprite: Sprite2D = $ShieldSprite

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

var character_id := ""
var fireball_growth := 0 # 火焰彈命中過幾次，整場決鬥都會保留
var sealed_spells: Array[String] = [] # 被限能封鎖封住的法術，這一回合都不能再用
var held_spell := "" # 正按著按鍵的法術，只有可以按住持續施放的才會記錄

var acceleration := 0.0
var speed_multiplier := 1.0:
	set(value):
		speed_multiplier = value
		player_sprite.speed_scale = value # 腳步跟著變慢或變快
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
	# 對手的動畫名稱在 _ready 之前就會同步過來，所以先放好一套圖，等知道他選了誰再換
	$PlayerSprite.sprite_frames = CharacterRegistry.get_character_frames(CharacterRegistry.DEFAULT_CHARACTER)

func _ready() -> void:
	set_spells([Global.spell_1, Global.spell_2, Global.spell_3])

	PlayerManager.register_player(get_multiplayer_authority(), self)

	PlayerManager.rpc("announce_player", get_multiplayer_authority(), get_path())
	recover_timer.timeout.connect(recover)
	health_component.shield_changed.connect(_on_shield_changed)

	if !is_multiplayer_authority():
		player_sprite.play()
		mark_as_enemy()
	else:
		set_character(Global.selected_character)
		disable_input = false
		disable_skill = false
		camera_2d.enabled = true
		camera_2d.make_current()

func set_character(id: String) -> void:
	character_id = id
	set_frames(CharacterRegistry.get_character_frames(id))
	var lantern_at: Array = CharacterRegistry.get_character_info(id)["lantern"]
	$Lantren.offset = Vector2(lantern_at[0], lantern_at[1])

func set_spells(spells: Array) -> void:
	spell_1 = spells[0]
	spell_2 = spells[1]
	spell_3 = spells[2]

# 帶了哪些法術，空著的欄位不算
func get_spells() -> Array[String]:
	var spells: Array[String] = [spell_1, spell_2, spell_3]
	return spells.filter(func(spell_name: String) -> bool: return spell_name != "")

func set_frames(frames: SpriteFrames) -> void:
	player_sprite.sprite_frames = frames
	player_sprite.play() # 換圖會停下來，接著播原本的動畫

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
	_update_animation()

# 動畫名稱會同步給對手，對手那邊不用自己判斷
func _update_animation() -> void:
	var animation := "idle"
	if not is_on_floor():
		animation = "jump" if velocity.y < 0.0 else "fall"
	elif velocity.x != 0.0:
		animation = "walk"
	if player_sprite.animation != animation:
		player_sprite.play(animation)

func _on_shield_changed(shield: float) -> void:
	shield_sprite.visible = shield > 0.0

# 位置由這一端決定的角色：自己，或是訓練用的木樁
func is_controlled_here() -> bool:
	return is_multiplayer_authority()

func got_hit(attack: Attack):
	if health_component:
		$Lantren.flash()
		#if is_multiplayer_authority():
			#effect_component.applying_effect(attack.effect)
		health_component.damage(attack)
		passive_component.on_damaged(attack)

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
	recover_timer.stop()
	health_component.reset()
	mana_component.reset()
	cooldown_component.reset()
	effect_component.clear_effects()
	clear_seals()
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
		player_sprite.z_index = 0
		player_sprite.modulate = Color.WHITE
		return
	# 往前倒下，並畫到地面後面，插進土裡的部分才不會露出來
	player_sprite.z_index = -1
	var side := -1.0 if player_sprite.flip_h else 1.0
	body_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	body_tween.tween_property(player_sprite, "rotation", side * deg_to_rad(80.0), 0.35)
	body_tween.tween_property(player_sprite, "position:y", 34.0, 0.35)
	body_tween.tween_property(player_sprite, "modulate", Color(0.6, 0.6, 0.7), 0.35)

func die():
	_show_body(false)
	if multiplayer.get_peers().is_empty():
		recover_timer.start() # 訓練或還在等對手，不計勝負
	elif multiplayer.is_server():
		MatchManager.on_player_died(get_multiplayer_authority())

# 倒下後自己站起來，只有不計勝負的時候才會用到
func recover() -> void:
	health_component.reset()
	clear_seals()
	_show_body(true)

func can_cast() -> bool:
	return not disable_skill and not input_locked and confusion_count == 0

# facing 是法術朝左 (-1) 或朝右 (1)，0 代表朝著遠離自己的方向
func request_cast(spell_name, target_pos, facing := 0.0):
	if not can_cast():
		return
	if facing == 0.0:
		facing = -1.0 if target_pos.x < global_position.x else 1.0
	var denied_reason: String = spell_con_component.request_cast(spell_name, target_pos, facing)
	if denied_reason == "":
		rpc("lantren_flash")
	else:
		cast_denied.emit(spell_name, denied_reason)

@rpc("any_peer", "call_local")
func grow_fireball() -> void:
	fireball_growth += 1

func get_unsealed_spells() -> Array[String]:
	return get_spells().filter(func(spell_name: String) -> bool: return not spell_name in sealed_spells)

@rpc("any_peer", "call_local")
func seal_spell(spell_name: String) -> void:
	sealed_spells.append(spell_name)
	seals_changed.emit()

func clear_seals() -> void:
	sealed_spells.clear()
	seals_changed.emit()

@rpc("authority", "call_local")
func set_held_spell(spell_name: String) -> void:
	held_spell = spell_name

@rpc("any_peer", "call_local")
func lantren_flash():
	$Lantren.flash()
