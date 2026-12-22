class_name Effect
extends Node

@export var component: EffectComponent


var effect_id: int = -1
var effect_name := ""
var key := "" # 效果的來源，見 EffectManager.request_add_effect
var is_stopped := false
var duration := 1.0
var level := 1.0
var timer: Timer 
var is_removed := false
var is_remove_requested := false
var behavior_name := "" # 效果期間強制玩家進入的 behavior，空字串代表不影響

# 同時存在多個控制效果時，排前面的優先
const CONTROL_BEHAVIORS := ["StunnedBehavior", "ParalyzedBehavior", "RootedBehavior"]
const AIRBORNE_BEHAVIORS := ["FloatBehavior", "AirborneBehavior"]


func _init(_duration: float = 1.0, _level: float = 1.0):
	duration = _duration
	level = _level

func _ready():
	timer = Timer.new()
	timer.one_shot = true
	timer.wait_time = duration
	add_child(timer)
	timer.start()

# 同一個來源再次命中：換成新的 id 並重新計時，舊 id 的移除請求就不會誤刪它
func refresh(new_id: int, new_duration: float):
	effect_id = new_id
	name = "effect_%d" % new_id
	is_remove_requested = false
	timer.start(new_duration)

# 顯示在玩家頭上的名稱
func get_status_name() -> String:
	return EffectComponent.STATUS_NAMES[effect_name]

func update(delta: float):
	pass

func apply():
	pass

func remove():
	pass

# 依目前還有效的控制效果決定 behavior，都沒有就回到預設
func refresh_behavior():
	var behavior_comp = component.entity.get_node_or_null("BehaviorComponent")
	if not behavior_comp:
		return

	var active := []
	for effect in component.get_children():
		if effect is Effect and not effect.is_removed:
			active.append(effect.behavior_name)

	for control in CONTROL_BEHAVIORS:
		if control in active:
			behavior_comp.change_behavior(control)
			return

	var current := str(behavior_comp.current_behavior.name)
	if current in CONTROL_BEHAVIORS or current in AIRBORNE_BEHAVIORS:
		behavior_comp.change_behavior(behavior_comp.default_behavior.name)

func is_finished() -> bool:
	return timer.is_stopped() or is_stopped
