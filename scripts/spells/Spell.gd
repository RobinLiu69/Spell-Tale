class_name Spell
extends Node2D

const GROUND_LAYER := 1
const OBSTACLE_LAYERS := 3 # 地形，加上岩柱、巨岩這些法術留下的障礙物

var spell_name: String = "Unnamed Spell"
var spell_id: int = -1
var source: Player = null
var source_path: String = ""
var element := ""
var target_pos := Vector2.ZERO # 施放時滑鼠的位置
var facing := 1.0 # 朝左 -1，朝右 1
var is_projectile := false # 飛行中的彈幕，會被水幕擋下（水屬性除外）
var damage: float = 0
var mana_cost: float = 0
var caster_pid: int = 0
var is_remove_requested := false

func _ready():
	if spell_id == -1:
		push_error("Incorrect spell_id")

	if is_multiplayer_authority():
		SpellManager.register_spell(spell_id, self)


func cast() -> bool:
	return true

func hit(hurtbox: HurtboxComponent):
	pass

func hit_body(body: Node2D):
	pass

# 以下幾個只能在 host 上呼叫
func deal_damage(hurtbox: HurtboxComponent) -> void:
	# 勝負已分，或這個法術正要被清掉，就不再造成傷害
	if MatchManager.is_round_over or is_remove_requested:
		return
	_send_damage(hurtbox, damage, element)

	# 猴子的暴走衝擊
	var is_enemy := hurtbox.get_multiplayer_authority() != caster_pid
	if element == "fire" and is_enemy and is_instance_valid(source) and source.passive_component.is_rampaging():
		_send_damage(hurtbox, PassiveComponent.RAMPAGE_DAMAGE, "")
		add_effect(hurtbox, "slow", PassiveComponent.RAMPAGE_SLOW_TIME, PassiveComponent.RAMPAGE_SLOW, "rampage_slow")

func _send_damage(hurtbox: HurtboxComponent, amount: float, damage_element: String) -> void:
	var attack = Attack.new()
	attack.damage = amount
	attack.element = damage_element
	hurtbox.damage.rpc(attack.serialize())

# 圖騰只會扣血，不受效果影響。key 的用途見 EffectManager.request_add_effect
func add_effect(hurtbox: HurtboxComponent, effect_name: String, duration: float, level := 1.0, key := "") -> void:
	if hurtbox.entity is Player:
		add_player_effect(hurtbox.entity, effect_name, duration, level, key)

func add_player_effect(player: Player, effect_name: String, duration: float, level := 1.0, key := "") -> void:
	if is_remove_requested:
		return
	EffectManager.request_add_effect(player.get_multiplayer_authority(), effect_name, duration, level, key)

# 目前在範圍內的對手和對手的圖騰；hits_caster 代表也會影響施法者自己（但不會影響自己的圖騰）
func get_targets(area: Area2D, hits_caster := false) -> Array[HurtboxComponent]:
	var targets: Array[HurtboxComponent] = []
	if is_remove_requested:
		return targets
	for other in area.get_overlapping_areas():
		var hurtbox := other.get_parent() as HurtboxComponent
		if hurtbox == null:
			continue
		var is_enemy := hurtbox.get_multiplayer_authority() != caster_pid
		if is_enemy or (hits_caster and hurtbox.entity is Player):
			targets.append(hurtbox)
	return targets

# 同一種法術在場上只留最新的一個，由 host 呼叫
func remove_previous() -> void:
	for spell in SpellManager.spell_dict.values():
		if is_instance_valid(spell) and spell != self and spell.get_script() == get_script() and spell.caster_pid == caster_pid:
			spell.request_remove()

func find_ground_below(from: Vector2) -> Vector2:
	return find_ground(get_world_2d(), from)

# 從指定位置往下找地面；點在地面以下時改從高處找，找不到回傳 Vector2.ZERO
static func find_ground(world: World2D, from: Vector2, layers := GROUND_LAYER) -> Vector2:
	for start in [from, Vector2(from.x, from.y - 1000)]:
		var query := PhysicsRayQueryParameters2D.create(start, start + Vector2.DOWN * 1000, layers)
		var result := world.direct_space_state.intersect_ray(query)
		if result:
			return result.position
	return Vector2.ZERO

func request_remove():
	# 只送一次，否則 client 會收到已刪除節點的 RPC
	if multiplayer.is_server() and not is_remove_requested:
		is_remove_requested = true
		rpc("_request_remove", spell_id)

@rpc("any_peer", "call_local")
func _request_remove(_spell_id: int):
	SpellManager.request_remove(_spell_id)
