class_name RootEffect
extends Effect

func apply():
	behavior_name = "RootedBehavior"
	refresh_behavior()

func remove():
	refresh_behavior()
