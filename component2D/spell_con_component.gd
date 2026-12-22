extends Component2D

@export var entity: CharacterBody2D
@export var mana_component: ManaComponent
@export var spell_cast_network_component: SpellCastNetworkComponent
@export var cooldown_component: CooldownComponent

@onready var marker_2d: Marker2D = $Marker2D


func update_component(delta):
	self.look_at(entity.mouse_pos)

# 回傳不能施放的原因，空字串代表可以
func get_denied_reason(spell_name: String, target_pos: Vector2) -> String:
	var spell_info = SpellRegistry.get_spell_info(spell_name)
	if cooldown_component and cooldown_component.is_on_cooldown(spell_name):
		return "Not ready yet"
	if mana_component and not mana_component.has_enough_multi(spell_info.get("mana_cost", {})):
		return "Not enough mana"

	# 有些法術還有自己的施放條件
	match spell_info.get("requires", ""):
		"ground":
			if not entity.is_on_floor():
				return "Stand on the ground first"
		"target":
			if Ignite.find_target(entity, target_pos) == null:
				return "Point at a wizard within range"
		"tide":
			if RisingTide.get_active_layers() >= RisingTide.MAX_LAYERS:
				return "The tide can't rise any higher"
	return ""

# 成功時回傳空字串，否則回傳原因
func request_cast(spell_name: String, target_pos: Vector2, facing: float) -> String:
	var denied_reason := get_denied_reason(spell_name, target_pos)
	if denied_reason != "":
		return denied_reason

	var spell_info = SpellRegistry.get_spell_info(spell_name)
	var cooldown = spell_info.get("cooldown", 0.0)
	var global_cd = spell_info.get("global_cooldown", 0.0)

	# 施法者當下就扣魔，避免延遲期間用同一份魔力連續施法
	if mana_component:
		mana_component.use_mana_multi(spell_info.get("mana_cost", {}))

	if cooldown_component:
		if cooldown > 0:
			cooldown_component.set_cooldown(spell_name, cooldown)
		if global_cd > 0:
			cooldown_component.set_global_cooldown(global_cd)

	var my_id = multiplayer.get_unique_id()
	if multiplayer.is_server():
		spell_cast_network_component.server_cast(spell_name, target_pos, my_id, facing)
	else:
		spell_cast_network_component.rpc_id(1, "server_cast", spell_name, target_pos, my_id, facing)

	return ""
