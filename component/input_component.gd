extends Component

@export var entity: CharacterBody2D

const SPELL_ACTIONS := ["special_1", "special_2", "special_3"]

func update_component(delta):	
	if entity.disable_input or entity.input_locked:
		entity.movement_direction = 0
		entity.jump = false
	else:
		if Input.is_action_pressed("left") == Input.is_action_pressed("right"):
			entity.movement_direction = 0
		elif Input.is_action_pressed("left"):
			entity.movement_direction = -1
		elif Input.is_action_pressed("right"):
			entity.movement_direction = 1
		
		entity.jump = Input.is_action_pressed("jump")
	
	var held_spell := ""
	if entity.can_cast():
		var spells := [entity.spell_1, entity.spell_2, entity.spell_3]
		for i in SPELL_ACTIONS.size():
			if spells[i] != "" and Input.is_action_just_pressed(SPELL_ACTIONS[i]):
				_press_spell(spells[i], SPELL_ACTIONS[i])
				break
		for i in SPELL_ACTIONS.size():
			if Input.is_action_pressed(SPELL_ACTIONS[i]) and SpellRegistry.get_spell_info(spells[i]).get("can_hold", false):
				held_spell = spells[i]
	# host 要知道按鍵是不是還按著，才能決定法術要不要繼續
	if held_spell != entity.held_spell:
		entity.set_held_spell.rpc(held_spell)
	
	if Input.is_action_just_pressed("debug"):
		print(SpellManager.spell_dict)

# 可以選朝向的法術要按住，放開才放出去；其他的按下就放
func _press_spell(spell_name: String, action: String) -> void:
	var can_choose_facing: bool = SpellRegistry.get_spell_info(spell_name).get("choose_facing", false)
	if can_choose_facing and entity.spell_con_component.get_denied_reason(spell_name, entity.mouse_pos) == "":
		entity.aim_guide.start(spell_name, action, entity.mouse_pos)
	else:
		entity.request_cast(spell_name, entity.mouse_pos)
