class_name KeyCap
extends PanelContainer

# 顯示某個動作目前綁定的按鍵
@export var action := ""

func _ready() -> void:
	refresh()

func refresh() -> void:
	if action != "":
		$Label.text = Global.keybindings.get(action, "-")
