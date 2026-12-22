class_name Banner
extends Control

# 畫面上方的大字：倒數、回合結果
func show_text(title: String, subtitle := "") -> void:
	%Title.text = title
	%Subtitle.text = subtitle
	visible = true
	%Title.pivot_offset = %Title.size / 2
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(%Title, "scale", Vector2.ONE, 0.2).from(Vector2.ONE * 1.4)

func clear() -> void:
	visible = false
