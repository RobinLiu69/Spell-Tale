class_name Spell
extends Node2D

const GROUND_LAYER := 1

var spell_name: String = "Unnamed Spell"
var spell_id: int = -1
var source: Player = null
var source_path: String = ""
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

# 以下兩個只能在 host 上呼叫
func deal_damage(hurtbox: HurtboxComponent) -> void:
	# 勝負已分，剩下的法術不再造成傷害
	if MatchManager.is_round_over:
		return
	var attack = Attack.new()
	attack.damage = damage
	hurtbox.damage.rpc(attack.serialize())

# 圖騰只會扣血，不受效果影響
func add_effect(hurtbox: HurtboxComponent, effect_name: String, duration: float, level := 1.0) -> void:
	if hurtbox.entity is Player:
		EffectManager.request_add_effect(hurtbox.get_multiplayer_authority(), effect_name, duration, level)

# 從指定位置往下找地面；點在地面以下時改從高處找，找不到回傳 Vector2.ZERO
func find_ground_below(from: Vector2) -> Vector2:
	var space := get_world_2d().direct_space_state
	for start in [from, Vector2(from.x, from.y - 1000)]:
		var query := PhysicsRayQueryParameters2D.create(start, start + Vector2.DOWN * 1000, GROUND_LAYER)
		var result := space.intersect_ray(query)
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
