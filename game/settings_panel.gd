extends Control

# Shared settings sheet for the port and the battle pause.
signal changed(key:String,on:bool)
signal closed

const Settings:=preload("res://game/settings.gd")
const Cabin:=preload("res://game/cabin_finish.gd")
const Key:=preload("res://game/deck_button.gd")
const Type:=preload("res://game/lettering.gd")
const CREAM:=Color("#fff2db")
const MINT:=Color("#9de0ce")
const GOLD:=Color("#ffc779")
const MUTED:=Color("#a3b9c9")
const TOP:=200.0
const ROW:=80.0
var sound_bank
# A one-line summary of the play log, for anyone reporting how the game went.
var summary:=""

func _ready()->void:
	size=Vector2(480,864)
	mouse_filter=Control.MOUSE_FILTER_STOP
	for i in Settings.KEYS.size():
		var row:=Button.new()
		row.name="Toggle_"+Settings.KEYS[i]
		row.flat=true;row.focus_mode=Control.FOCUS_NONE
		row.tooltip_text=Settings.TITLES[i]
		for state in ["normal","hover","pressed","focus"]:row.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		row.position=Vector2(40,TOP+i*ROW);row.size=Vector2(400,ROW-8)
		row.pressed.connect(toggle.bind(Settings.KEYS[i]))
		add_child(row)
	var done:=Key.new()
	done.name="Done";done.skin(true);done.text="Готово"
	done.position=Vector2(40,TOP+Settings.KEYS.size()*ROW+18);done.size=Vector2(400,56)
	done.pressed.connect(close)
	add_child(done)
	summary=play_summary()

func toggle(key:String)->void:
	var on:=not Settings.get_flag(key)
	Settings.set_flag(key,on)
	changed.emit(key,on)
	if sound_bank:sound_bank.play_note("glass")
	queue_redraw()

static func play_summary()->String:
	var f:=FileAccess.open("user://playlog.csv",FileAccess.READ)
	if f==null:return ""
	var waves:=0
	var lost:=0
	var seconds:=0.0
	f.get_line()
	while not f.eof_reached():
		var cols:=f.get_line().split(",")
		if cols.size()<10:continue
		waves+=1
		if cols[8]=="lost":lost+=1
		seconds+=float(cols[9])
	if waves==0:return ""
	return "Волн сыграно %d  ·  поражений %d  ·  волна в среднем %d с"%[waves,lost,roundi(seconds/waves)]

func close()->void:
	closed.emit()

func _draw()->void:
	draw_rect(Rect2(-global_position,get_viewport_rect().size),Color("#061320e6"))
	var sheet:=Rect2(24,108,432,TOP-108+Settings.KEYS.size()*ROW+100)
	draw_style_box(Cabin.plate(),sheet)
	draw_string(Type.HUD,Vector2(44,142),"БАТИСКАФ НИКИ",HORIZONTAL_ALIGNMENT_LEFT,300,13,GOLD)
	draw_string(Type.TITLE,Vector2(42,180),"Настройки",HORIZONTAL_ALIGNMENT_LEFT,380,34,CREAM)
	for i in Settings.KEYS.size():
		var on:=Settings.get_flag(Settings.KEYS[i])
		var r:=Rect2(40,TOP+i*ROW,400,ROW-8)
		draw_rect(r,Color("#132a35"))
		draw_rect(r,Color("#385057"),false,1)
		draw_string(Type.HUD,r.position+Vector2(16,32),Settings.TITLES[i],HORIZONTAL_ALIGNMENT_LEFT,280,18,CREAM)
		draw_string(Type.BODY,r.position+Vector2(16,54),Settings.NOTES[i],HORIZONTAL_ALIGNMENT_LEFT,290,15,MUTED)
		# A brass switch: the knob slides right when the option is on.
		var track:=Rect2(r.end.x-78,r.position.y+22,58,28)
		draw_style_box(Cabin.plate(on),track)
		var knob:=Vector2(track.end.x-14 if on else track.position.x+14,track.get_center().y)
		draw_circle(knob,10,CREAM if on else MUTED,true)
		draw_arc(knob,10,0,TAU,24,Cabin.INK,1.5,false)
	if summary!="":
		draw_string(Type.BODY,Vector2(40,TOP+Settings.KEYS.size()*ROW+96),summary,HORIZONTAL_ALIGNMENT_CENTER,400,14,MUTED)
