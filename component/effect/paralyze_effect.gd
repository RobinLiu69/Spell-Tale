class_name ParalyzeEffect
extends Effect

func apply():
	behavior_name = "ParalyzedBehavior"
	refresh_behavior()

func remove():
	refresh_behavior()
