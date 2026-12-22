class_name TrainingDummy
extends Player

signal recovered

const TEXTURE := preload("res://resources/images/players/dummy.png")

func _ready() -> void:
	super()
	player_sprite.texture = TEXTURE
	$Lantren.visible = false
	spell_con.visible = false

func get_portrait() -> Texture2D:
	var portrait := AtlasTexture.new()
	portrait.atlas = TEXTURE
	portrait.region = Rect2(36, 2, 56, 56)
	return portrait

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
