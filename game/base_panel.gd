extends Control

# The port as a base: pearls from every dive build permanent upgrades.
signal closed

const Base:=preload("res://game/base.gd")
const Combat:=preload("res://game/combat_deck.gd")
const Cabin:=preload("res://game/cabin_finish.gd")
const Key:=preload("res://game/deck_button.gd")
const Type:=preload("res://game/lettering.gd")
const Kit:=preload("res://game/pixel_kit.gd")
const CREAM:=Color("#fff2db")
const MINT:=Color("#9de0ce")
const GOLD:=Color("#ffc779")
const MUTED:=Color("#a3b9c9")
const Backdrop:=preload("res://game/backdrop.gd")
const Scene:=preload("res://art/yard-scene.webp")
const Buildings:=preload("res://art/yard-buildings.png")
const INK:=Color("#0c1829")
const TOP:=356.0
const ROW:=86.0
const VIEW:=Rect2(28,136,424,206)
# Where each building stands in the harbour painting, as shares of its width.
const LOTS:=[[.0,.195],[.195,.37],[.37,.572],[.572,.752],[.752,1.0]]
var sound_bank
var bank:=0
var levels:=[0,0,0,0,0]
var scene:=Backdrop.new()
var fresh:=-1
var fresh_age:=9.0

func _ready()->void:
	size=Vector2(480,864)
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	read()
	scene.show_behind_parent=true
	scene.position=VIEW.position;scene.size=VIEW.size
	scene.show_art(Scene)
	add_child(scene)
	for i in Base.BUILDINGS.size():
		var row:=Button.new()
		row.name="Build_%d"%i
		row.flat=true;row.focus_mode=Control.FOCUS_NONE
		row.tooltip_text=Base.BUILDINGS[i]
		for state in ["normal","hover","pressed","focus"]:row.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		row.position=Vector2(28,TOP+i*ROW);row.size=Vector2(424,ROW-6)
		row.pressed.connect(build.bind(i))
		add_child(row)
	var done:=Key.new()
	done.name="Done";done.skin(true);done.text="Готово"
	done.position=Vector2(28,TOP+Base.BUILDINGS.size()*ROW+2);done.size=Vector2(424,52)
	done.pressed.connect(closed.emit)
	add_child(done)

func _process(dt:float)->void:
	if fresh_age<1.2:
		fresh_age+=dt;queue_redraw()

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
	fresh=i;fresh_age=0
	queue_redraw()

# The sheet is drawn around the harbour painting, which shows through from behind.
func _draw()->void:
	var view:=Rect2(-global_position,get_viewport_rect().size)
	var veil:=Color("#061320f2")
	draw_rect(Rect2(view.position,Vector2(view.size.x,VIEW.position.y-view.position.y)),veil)
	draw_rect(Rect2(view.position.x,VIEW.end.y,view.size.x,view.end.y-VIEW.end.y),veil)
	draw_rect(Rect2(view.position.x,VIEW.position.y,VIEW.position.x-view.position.x,VIEW.size.y),veil)
	draw_rect(Rect2(VIEW.end.x,VIEW.position.y,view.end.x-VIEW.end.x,VIEW.size.y),veil)
	draw_string(Type.HUD,Vector2(30,84),"БАЗА В ГАВАНИ",HORIZONTAL_ALIGNMENT_LEFT,300,15,GOLD)
	draw_string(Type.TITLE,Vector2(28,122),"Верфь",HORIZONTAL_ALIGNMENT_LEFT,260,36,CREAM)
	pearl(Vector2(352,108))
	draw_string(Type.HUD,Vector2(368,117),"%d"%bank,HORIZONTAL_ALIGNMENT_LEFT,90,26,MINT)
	# Lots that are not built yet stay in the dark; a new building flashes when it rises.
	for i in LOTS.size():
		var lot:=Rect2(VIEW.position.x+VIEW.size.x*LOTS[i][0],VIEW.position.y,VIEW.size.x*(LOTS[i][1]-LOTS[i][0]),VIEW.size.y*.72)
		if levels[i]==0:draw_rect(lot,Color("#04101cc4"))
		elif i==fresh and fresh_age<1.2:draw_rect(lot,Color(1,.92,.7,.45*(1.0-fresh_age/1.2)))
	draw_rect(VIEW,INK,false,4)
	draw_rect(VIEW,Color("#a87546"),false,2)
	for i in Base.BUILDINGS.size():
		var r:=Rect2(28,TOP+i*ROW,424,ROW-6)
		var lv:int=levels[i]
		var price:=Base.cost(levels,i)
		draw_rect(r,Color("#132a35"))
		draw_rect(r,Color("#385057") if lv==0 else Color("#6f8f7c"),false,2)
		draw_texture_rect_region(Buildings,Rect2(r.position+Vector2(6,4),Vector2(72,72)),Rect2(i*72,0,72,72),Color.WHITE if lv>0 else Color("#1b3340"))
		draw_string(Type.HUD,r.position+Vector2(90,27),Base.BUILDINGS[i],HORIZONTAL_ALIGNMENT_LEFT,200,21,CREAM)
		for k in Base.max_level(i):
			draw_rect(Rect2(r.position.x+90+k*18,r.position.y+35,13,7),GOLD if k<lv else Color("#38505a"))
		var note:String=Base.NOTES[i][mini(lv,Base.max_level(i)-1)]
		if lv>=Base.max_level(i):note="Построено полностью."
		draw_multiline_string(Type.BODY,r.position+Vector2(90,62),note,HORIZONTAL_ALIGNMENT_LEFT,226,15,2,MUTED)
		var tag:=Rect2(r.end.x-98,r.position.y+20,86,40)
		if price<0:
			draw_string(Type.HUD,tag.position+Vector2(0,27),"ГОТОВО",HORIZONTAL_ALIGNMENT_CENTER,86,16,MINT)
		else:
			draw_style_box(Cabin.plate(price<=bank),tag)
			pearl(tag.position+Vector2(20,20))
			draw_string(Type.HUD,tag.position+Vector2(34,28),"%d"%price,HORIZONTAL_ALIGNMENT_LEFT,50,19,Cabin.INK if price<=bank else MUTED)

func pearl(p:Vector2)->void:
	var gem:Texture2D=Kit.ball(Kit.PEARL,false,MINT)
	draw_texture(gem,Kit.corner(p))
