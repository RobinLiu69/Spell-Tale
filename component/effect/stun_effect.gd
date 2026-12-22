class_name StunEffect
extends Effect

func apply():
	behavior_name = "StunnedBehavior"
	refresh_behavior()

func remove():
	refresh_behavior()
