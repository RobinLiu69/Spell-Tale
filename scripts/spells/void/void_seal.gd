class_name VoidSeal
extends Spell

# 隨機封住對手的一個法術，到這一回合結束都不能再用

@onready var sigil: Sprite2D = $Sigil
@onready var badge: Node2D = $Badge
@onready var icon: Sprite2D = $Badge/Icon
@onready var lock: Sprite2D = $Badge/Lock

const ICON_SIZE := 60.0

var target: Player = null

func _ready() -> void:
	visible = false

# 封住哪一個由 host 抽
func cast() -> bool:
	if multiplayer.is_server():
		var opponent := PlayerManager.get_opponent(caster_pid)
		if opponent == null or opponent.get_unsealed_spells().is_empty():
			request_remove()
			return false
		seal.rpc(opponent.get_multiplayer_authority(), opponent.get_unsealed_spells().pick_random())
	return true

@rpc("any_peer", "call_local")
func seal(pid: int, spell_name: String) -> void:
	target = PlayerManager.get_player(pid)
	target.seal_spell(spell_name)
	icon.texture = SpellRegistry.get_spell_icon(spell_name)
	icon.scale = Vector2.ONE * ICON_SIZE / maxf(icon.texture.get_width(), icon.texture.get_height())
	_animate()

# 法陣往身上收緊，頭上浮出被封住的法術，再扣上一個鎖
func _animate() -> void:
	visible = true
	_process(0.0)
	lock.scale = Vector2.ZERO
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(sigil, "scale", sigil.scale, 0.45).from(sigil.scale * 2.0)
	tween.parallel().tween_property(sigil, "rotation", TAU / 4, 0.45)
	tween.parallel().tween_property(sigil, "modulate:a", 1.0, 0.45).from(0.0)
	tween.parallel().tween_property(badge, "modulate:a", 1.0, 0.45).from(0.0)
	tween.tween_property(lock, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(sigil, "modulate:a", 0.0, 0.25)
	tween.tween_interval(0.9)
	tween.tween_property(badge, "modulate:a", 0.0, 0.25)
	tween.tween_callback(request_remove)

func _process(_delta: float) -> void:
	if is_instance_valid(target):
		global_position = target.global_position
