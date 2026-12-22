class_name BattleUI
extends Control

const SPELL_COUNT := 3
const UNKNOWN_SPELL := preload("res://resources/icons/hidden_spell.png")
const LOCK := preload("res://resources/images/ui_assets/lock.png")
const SEALED_COLOR := Color(0.4, 0.42, 0.55)
const ROUND_EMPTY := preload("res://resources/images/ui_assets/round_empty.png")
const ROUND_WON := preload("res://resources/images/ui_assets/round_won.png")
const ROUND_LOST := preload("res://resources/images/ui_assets/round_lost.png")
const ARROW_MARGIN := 70.0
const CAST_HINT_TIME := 1.2

@onready var skill_slots: Array[SkillSlot] = [%QSkill, %WSkill, %ESkill]

var local_player: Player = null
var remote_player: Player = null
var mana_rows: Dictionary = {} # 元素 -> ManaRow
var hint_tween: Tween

func _ready() -> void:
	visible = false
	hide_enemy()

func show_player(player: Player) -> void:
	local_player = player
	visible = true
	%PlayerPortrait.texture = CharacterRegistry.get_portrait(Global.selected_character)
	_connect_health(player, %PlayerHealth)
	player.cast_denied.connect(_on_cast_denied)

	mana_rows.clear()
	_clear(%PlayerMana)
	for element in player.mana_component.regen_elements:
		mana_rows[element] = _add_mana_row(%PlayerMana, element, player.mana_component.max_mana[element])

	var spells := [player.spell_1, player.spell_2, player.spell_3]
	for i in SPELL_COUNT:
		skill_slots[i].visible = spells[i] != ""
		if spells[i] != "":
			skill_slots[i].show_spell(spells[i])

# 可以重複呼叫，對手的角色和元素晚一步才會知道
func show_enemy(enemy: Player) -> void:
	remote_player = enemy
	%EnemyPanel.visible = true
	_connect_health(enemy, %EnemyHealth)
	_clear(%EnemyMana)

	%TrainingHint.visible = enemy is TrainingDummy
	if enemy is TrainingDummy:
		%TrainingHint.text = "%s / %s to move, %s to jump\nSpells fly toward your mouse" % [Global.keybindings["left"], Global.keybindings["right"], Global.keybindings["jump"]]
		%EnemyName.text = "Training dummy"
		%EnemyPortrait.texture = enemy.get_portrait()
		return
	%EnemyName.text = CharacterRegistry.get_character_name(Global.enemy_character)
	%EnemyPortrait.texture = CharacterRegistry.get_portrait(Global.enemy_character)
	if Elements.COLORS.has(Global.enemy_element):
		_add_mana_row(%EnemyMana, Global.enemy_element, enemy.mana_component.max_mana[Global.enemy_element]).mirrored = true
	if not enemy.seals_changed.is_connected(_on_enemy_seals_changed):
		enemy.seals_changed.connect(_on_enemy_seals_changed)
	_update_enemy_spells()
	%Score.visible = true

func _connect_health(player: Player, bar: StatBar) -> void:
	var health: HealthComponent = player.health_component
	bar.set_value(health.health)
	bar.set_shield(health.get_shield())
	if not health.health_changed.is_connected(bar.set_value):
		health.health_changed.connect(bar.set_value)
		health.shield_changed.connect(bar.set_shield)

func hide_enemy() -> void:
	remote_player = null
	%Score.visible = false
	%EnemyPanel.visible = false
	%EnemyArrow.visible = false

func _add_mana_row(container: Control, element: String, max_mana: int) -> ManaRow:
	var row := ManaRow.new()
	row.setup(element, max_mana)
	container.add_child(row)
	return row

func _process(_delta: float) -> void:
	if is_instance_valid(local_player):
		var mana: ManaComponent = local_player.mana_component
		for element in mana_rows:
			mana_rows[element].show_mana(mana.current_mana[element], mana.get_regen_progress(element))
		for slot in skill_slots:
			if slot.visible:
				slot.update_state(local_player)
				slot.show_bonus(local_player.fireball_growth if slot.spell_name == "fireball" else 0)
	if is_instance_valid(remote_player):
		for row in %EnemyMana.get_children():
			row.show_mana(remote_player.mana_component.current_mana[row.element], 0.0)
	_update_enemy_arrow()

func _on_cast_denied(spell_name: String, reason: String) -> void:
	for slot in skill_slots:
		if slot.spell_name == spell_name:
			slot.flash_denied()
	%CastHint.text = reason
	%CastHint.visible = true
	%CastHint.modulate = Color.WHITE
	if hint_tween:
		hint_tween.kill()
	hint_tween = create_tween()
	hint_tween.tween_interval(CAST_HINT_TIME)
	hint_tween.tween_property(%CastHint, "modulate:a", 0.0, 0.3)

# 對手不在畫面內時，在畫面邊緣指出方向
func _update_enemy_arrow() -> void:
	%EnemyArrow.visible = false
	if not is_instance_valid(remote_player):
		return
	var target := remote_player.get_global_transform_with_canvas().origin
	if get_viewport_rect().has_point(target):
		return
	var is_left := target.x < size.x / 2
	var arrow_y := clampf(target.y, size.y * 0.35, size.y * 0.75)
	%EnemyArrow.visible = true
	%EnemyArrow.scale.x = -1.0 if is_left else 1.0
	%EnemyArrow.position = Vector2(ARROW_MARGIN if is_left else size.x - ARROW_MARGIN, arrow_y) - %EnemyArrow.pivot_offset

func reveal_enemy_spell(spell_name: String) -> void:
	if spell_name in Global.revealed_spell_ids:
		return
	Global.revealed_spell_ids.append(spell_name)
	_update_enemy_spells()

# 被封住的法術也會露出來，才知道封到了哪一個
func _on_enemy_seals_changed() -> void:
	for spell_name in remote_player.sealed_spells:
		reveal_enemy_spell(spell_name)
	_update_enemy_spells()

# 對手放過的法術才會露出來
func _update_enemy_spells() -> void:
	_clear(%EnemySpells)
	for i in mini(SPELL_COUNT, SpellRegistry.get_spells_of(Global.enemy_element).size()):
		var icon := _add_icon(%EnemySpells, UNKNOWN_SPELL, 52)
		if i < Global.revealed_spell_ids.size():
			var spell_name: String = Global.revealed_spell_ids[i]
			icon.texture = SpellRegistry.get_spell_icon(spell_name)
			if spell_name in remote_player.sealed_spells:
				icon.self_modulate = SEALED_COLOR
				var lock := _add_icon(icon, LOCK, 32)
				lock.position = Vector2(20, 20)

func update_score() -> void:
	_show_wins(%PlayerPips, MatchManager.get_my_score(), ROUND_WON, true)
	_show_wins(%EnemyPips, MatchManager.get_enemy_score(), ROUND_LOST, false)
	%RoundLabel.text = "Round %d" % MatchManager.round_number

# 兩邊的標記都從中間往外填
func _show_wins(container: Control, wins: int, won_texture: Texture2D, from_right: bool) -> void:
	_clear(container)
	for i in MatchManager.WIN_SCORE:
		var index := MatchManager.WIN_SCORE - 1 - i if from_right else i
		_add_icon(container, won_texture if index < wins else ROUND_EMPTY, 36)

func _add_icon(container: Control, texture: Texture2D, icon_size: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.add_child(icon)
	return icon

func _clear(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
