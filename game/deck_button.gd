extends Button

const Cabin:=preload("res://game/cabin_finish.gd")
const Type:=preload("res://game/lettering.gd")

func skin(accent:bool)->void:
	add_theme_stylebox_override("normal",Cabin.plate(accent))
	add_theme_stylebox_override("hover",Cabin.plate(accent,Color(1.13,1.10,1.04)))
	var pushed:=Cabin.plate(accent,Color("#cfbfaa"))
	add_theme_stylebox_override("pressed",pushed)
	add_theme_stylebox_override("hover_pressed",pushed)
	add_theme_stylebox_override("disabled",Cabin.plate(false,Color("#81908c")))
	for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		add_theme_color_override(key,Cabin.INK if accent else Color("#eee9db"))
	add_theme_font_override("font",Type.HUD)
	add_theme_font_size_override("font_size",17 if accent else 15)
	focus_mode=Control.FOCUS_NONE
