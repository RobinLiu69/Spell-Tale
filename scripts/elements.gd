class_name Elements

# 有法術可用的元素排前面
const ALL: Array[String] = ["fire", "water", "earth", "dark", "grass", "electric", "light"]

const COLORS := {
	"fire": Color("f0702a"),
	"water": Color("5d86ff"),
	"earth": Color("a8957a"),
	"dark": Color("a653f5"),
	"grass": Color("6cc23a"),
	"electric": Color("f2cf2e"),
	"light": Color("ffe9a6"),
}

static func get_icon(element: String) -> Texture2D:
	return load("res://resources/icons/elements/%s.png" % element)
