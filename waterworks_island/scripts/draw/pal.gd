class_name Pal
extends RefCounted
## The style guide in code: every colour and font the game uses.

const INK := Color("2a1f2d")
const PAPER := Color("fbf0d9")
const PAPER_LOW := Color("ecd3a5")
const BRASS := Color("e9b04a")
const BRASS_DARK := Color("99611f")
const STONE := Color("dcc9a8")
const STONE_MID := Color("b2977a")
const STONE_DARK := Color("725a57")
const WATER := Color("39b8d6")
const WATER_LIGHT := Color("b9f1f7")
const WATER_DARK := Color("12617f")
const SEA := Color("0f5a6c")
const HOT := Color("f0793a")
const COLD := Color("3f9fe0")
const TERRACOTTA := Color("cf6440")
const PLUM := Color("55304e")
const DRY := Color("cf9f5b")
const DRY_HIGH := Color("b98a5c")
const SAND := Color("f0d49c")
const LUSH := Color("7cb646")
const LUSH_HIGH := Color("4f9a50")
const LEAF := Color("3f8a4a")
const LEAF_DRY := Color("a8894a")
const EARTH := Color("a4683f")
const EARTH_DARK := Color("5e3a35")

const TITLE: Font = preload("res://fonts/marcellus.woff2")
const BODY: Font = preload("res://fonts/alegreya-sans.woff2")


## Hot and cold mixed: blue, teal, straw, gold, orange, so that nearby ratios look different.
static func mix(share: float) -> Color:
	var stops: Array[Color] = [COLD, Color("55cbbd"), Color("efdf8c"), Color("f6ad4c"), HOT]
	var at: Array[float] = [0.0, 0.33, 0.5, 0.67, 1.0]
	for i in 4:
		if share <= at[i + 1]:
			return stops[i].lerp(stops[i + 1], (share - at[i]) / (at[i + 1] - at[i]))
	return HOT


static func centered(ci: CanvasItem, font: Font, text: String, at: Vector2, size: int, c: Color) -> void:
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(font, at + Vector2(-w * 0.5, size * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
