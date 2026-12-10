extends RefCounted

const AMBER:=Color("#e7ad70")
const INK:=Color("#15272d")
const SLATE:=Color("#20353b")
static var finishes:Dictionary={}

static func plate(primary:=false, tint:=Color.WHITE)->StyleBoxFlat:
	var key:=[primary,tint]
	if finishes.has(key):return finishes[key]
	var box:=StyleBoxFlat.new()
	box.bg_color=(AMBER if primary else SLATE)*tint
	# Pixel finish: square corners, a chunky border and a hard drop shadow.
	box.set_corner_radius_all(0)
	box.anti_aliasing=false
	box.border_color=(Color("#5a3a22") if primary else Color("#0b161b"))*tint
	box.set_border_width_all(3)
	box.border_width_top=2
	box.shadow_color=Color("#050b0f")
	box.shadow_size=1
	box.shadow_offset=Vector2(0,3)
	for side in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:
		box.set_content_margin(side,4)
	finishes[key]=box
	return box
