extends Control

# The port as a base: pearls from every dive build permanent upgrades.
signal closed

const Base:=preload("res://game/base.gd")
const Combat:=preload("res://game/combat_deck.gd")
const Cabin:=preload("res://game/cabin_finish.gd")
const Key:=preload("res://game/deck_button.gd")
const Type:=preload("res://game/lettering.gd")
const CREAM:=Color("#fff2db")
const MINT:=Color("#9de0ce")
const GOLD:=Color("#ffc779")
const MUTED:=Color("#a3b9c9")
const TOP:=196.0
const ROW:=96.0
var sound_bank
var bank:=0
var levels:=[0,0,0,0,0]

func _ready()->void:
	size=Vector2(480,864)
	mouse_filter=Control.MOUSE_FILTER_STOP
	read()
	for i in Base.BUILDINGS.size():
		var row:=Button.new()
		row.name="Build_%d"%i
		row.flat=true;row.focus_mode=Control.FOCUS_NONE
		row.tooltip_text=Base.BUILDINGS[i]
		for state in ["normal","hover","pressed","focus"]:row.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		row.position=Vector2(40,TOP+i*ROW);row.size=Vector2(400,ROW-8)
		row.pressed.connect(build.bind(i))
		add_child(row)
	var done:=Key.new()
	done.name="Done";done.skin(true);done.text="Готово"
	done.position=Vector2(40,TOP+Base.BUILDINGS.size()*ROW+12);done.size=Vector2(400,56)
	done.pressed.connect(closed.emit)
	add_child(done)

func read()->void:
	var c:=ConfigFile.new()
	if not Combat.read_checkpoint(c):return
	bank=maxi(0,int(c.get_value("base","bank",0)))
	for i in levels.size():levels[i]=clampi(int(c.get_value("base",str(i),0)),0,Base.max_level(i))

# Buying writes straight into the battle save, which owns the pearl bank.
func build(i:int)->void:
	var price:=Base.cost(levels,i)
	if price<0 or price>bank:
		if sound_bank:sound_bank.play_note("lock")
		return
	var c:=ConfigFile.new()
	Combat.read_checkpoint(c)
	bank-=price;levels[i]+=1
	c.set_value("base","bank",bank)
	for k in levels.size():c.set_value("base",str(k),levels[k])
	c.save(Combat.SAVE)
	if sound_bank:sound_bank.play_note("bell")
	queue_redraw()

func _draw()->void:
	draw_rect(Rect2(-global_position,get_viewport_rect().size),Color("#061320e6"))
	var sheet:=Rect2(24,100,432,TOP-100+Base.BUILDINGS.size()*ROW+90)
	draw_style_box(Cabin.plate(),sheet)
	draw_string(Type.HUD,Vector2(44,134),"БАЗА В ГАВАНИ",HORIZONTAL_ALIGNMENT_LEFT,300,13,GOLD)
	draw_string(Type.TITLE,Vector2(42,172),"Верфь",HORIZONTAL_ALIGNMENT_LEFT,260,34,CREAM)
	pearl(Vector2(330,160))
	draw_string(Type.HUD,Vector2(344,168),"%d"%bank,HORIZONTAL_ALIGNMENT_LEFT,100,22,MINT)
	for i in Base.BUILDINGS.size():
		var r:=Rect2(40,TOP+i*ROW,400,ROW-8)
		var lv:int=levels[i]
		var price:=Base.cost(levels,i)
		draw_rect(r,Color("#132a35"))
		draw_rect(r,Color("#385057"),false,1)
		draw_string(Type.HUD,r.position+Vector2(16,30),Base.BUILDINGS[i],HORIZONTAL_ALIGNMENT_LEFT,200,19,CREAM)
		for k in Base.max_level(i):
			draw_rect(Rect2(r.position.x+16+k*16,r.position.y+40,11,6),GOLD if k<lv else Color("#38505a"))
		var note:String=Base.NOTES[i][mini(lv,Base.max_level(i)-1)]
		if lv>=Base.max_level(i):note="Построено полностью."
		draw_multiline_string(Type.BODY,r.position+Vector2(16,66),note,HORIZONTAL_ALIGNMENT_LEFT,270,15,-1,MUTED)
		var tag:=Rect2(r.end.x-104,r.position.y+24,88,40)
		if price<0:
			draw_string(Type.HUD,tag.position+Vector2(0,26),"ГОТОВО",HORIZONTAL_ALIGNMENT_CENTER,88,14,MINT)
		else:
			draw_style_box(Cabin.plate(price<=bank),tag)
			pearl(tag.position+Vector2(20,20))
			draw_string(Type.HUD,tag.position+Vector2(32,27),"%d"%price,HORIZONTAL_ALIGNMENT_LEFT,54,17,Cabin.INK if price<=bank else MUTED)

func pearl(p:Vector2)->void:
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-8),p+Vector2(6,0),p+Vector2(0,8),p+Vector2(-6,0)]),MINT)
	draw_line(p+Vector2(-2,-2),p+Vector2(0,-5),Color.WHITE,2,true)
