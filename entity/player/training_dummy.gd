class_name TrainingDummy
extends Player

signal recovered

const FOLDER := "res://resources/images/players/dummy/"
const FEET := [64, 128]
const PORTRAIT := [36, 10, 56, 56]

func _ready() -> void:
	super()
	set_frames(CharacterRegistry.make_frames(FOLDER, FEET, false))
	$Lantren.visible = false
	spell_con.visible = false

func get_portrait() -> Texture2D:
	return CharacterRegistry.make_portrait(load(FOLDER + "idle_1.png"), PORTRAIT)

# 木樁沒有人操作，由本機代為處理重力和受到的效果
func _physics_process(delta: float) -> void:
	behavior_component.update_component(delta)
	effect_component.update_component(delta)
	move_and_slide()

func is_controlled_here() -> bool:
	return true

func die() -> void:
	super()
	AchievementManager.unlock("last_straw")

func recover() -> void:
	super()
	recovered.emit()
