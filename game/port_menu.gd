extends Control
const Type:=preload("res://game/lettering.gd")

signal dive
signal archive
signal setting_changed(key:String,on:bool)
signal trial(world:int,station:int,wave:int)

const Cover=preload("res://art/port-cover.png")
const Creatures=preload("res://art/shoal.png")
const Campaign:=preload("res://game/campaign.gd")
const Chart:=preload("res://game/sea_chart.gd")
const Water=preload("res://game/water.gd")
const Guide=preload("res://game/field_guide.gd")
const Combat=preload("res://game/combat_deck.gd")
const Cabin:=preload("res://game/cabin_finish.gd")
const Reader:=preload("res://game/story_reader.gd")
const Story:=preload("res://game/harbor_story.gd")
const Settings:=preload("res://game/settings.gd")
const SettingsSheet:=preload("res://game/settings_panel.gd")
const BaseSheet:=preload("res://game/base_panel.gd")
const IVORY:=Color("#fff0cf")
const AMBER:=Color("#ffbe6e")
const SEA:=Color("#7fe4cb")
const PALE:=Color("#b2cbcf")
const NIGHT:=Color("#0c1a29")
var sound_bank
var targets:=Control.new()
var guide:Guide
var chart:Chart
var world:=0
var last_specimen:=0
var elapsed:=0.0
var site:=0
var wave:=0
var saved_phase:="live"
var pending_signal:=false
var pressed_key:=""
var journal:Reader
var settings_sheet:Control
var base_sheet:Control
var bank:=0
var stars:Dictionary={}
var records:Dictionary={}
var echo:=0
var echoes:Dictionary={}

func _ready()->void:
	size=Vector2(480,864)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	targets.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(targets)
	var logbook:=ConfigFile.new()
	if Combat.read_checkpoint(logbook):
		world=clampi(int(logbook.get_value("battle","world",0)),0,Campaign.NAMES.size()-1)
		site=clampi(int(logbook.get_value("battle","site",0)),0,Campaign.last_station(world))
		wave=clampi(int(logbook.get_value("battle","wave",0)),0,2)
		saved_phase=logbook.get_value("battle","phase","live")
		pending_signal=Story.pending(site,wave,saved_phase,int(logbook.get_value("story","seen",0)),world)>=0
		stars=Combat.read_stars(logbook)
		records=Combat.read_records(logbook)
		echoes=Combat.read_echoes(logbook)
		bank=int(logbook.get_value("base","bank",0))
	echo=Combat.echo_chapters()
	navigation()

func set_atlas(open:bool)->void:
	pressed_key=""
	sound_bank.play_note("ping")
	if open:
		targets.hide()
		guide=Guide.new()
		guide.selected=last_specimen
		guide.current_world=world
		guide.sound_bank=sound_bank
		guide.leave.connect(set_atlas.bind(false))
		guide.dive.connect(dive.emit)
		guide.regions.connect(open_fauna)
		add_child(guide)
	else:
		last_specimen=guide.selected
		remove_child(guide);guide.queue_free();guide=null
		targets.show()
	queue_redraw()

func open_journal()->void:
	targets.hide()
	journal=Reader.new()
	journal.from_port=true
	journal.unlocked=Story.last_available(site,wave,saved_phase,world)
	journal.sound_bank=sound_bank
	journal.closed.connect(close_journal)
	add_child(journal)
	sound_bank.play_note("lock")
	queue_redraw()

# A new player sees the prologue before the first dive. Later it stays in the journal.
func start_dive()->void:
	if Settings.noted("prologue") or Combat.read_checkpoint(ConfigFile.new()):
		dive.emit();return
	targets.hide()
	journal=Reader.new()
	journal.chapter=0;journal.finale="К погружению"
	journal.sound_bank=sound_bank
	journal.closed.connect(func():
		Settings.note("prologue")
		close_journal()
		dive.emit())
	add_child(journal)
	sound_bank.play_note("lock")
	queue_redraw()

func close_journal()->void:
	remove_child(journal);journal.queue_free();journal=null
	targets.show()
	queue_redraw()

func open_fauna()->void:
	set_atlas(false)
	open_chart()
	chart.toggle_fauna()

func open_chart()->void:
	targets.hide()
	chart=Chart.new()
	chart.current=world;chart.site=site;chart.completed=saved_phase=="ending";chart.stars=stars;chart.records=records;chart.echoes=echoes
	chart.leave.connect(close_chart);chart.resume_course.connect(dive.emit)
	chart.trial.connect(trial.emit)
	add_child(chart)
	sound_bank.play_note("ping")
	queue_redraw()

func open_settings()->void:
	if is_instance_valid(settings_sheet):return
	settings_sheet=SettingsSheet.new()
	settings_sheet.sound_bank=sound_bank
	settings_sheet.changed.connect(func(key:String,on:bool):setting_changed.emit(key,on);queue_redraw())
	settings_sheet.closed.connect(close_settings)
	add_child(settings_sheet)
	sound_bank.play_note("ping")

func open_base()->void:
	if is_instance_valid(base_sheet):return
	base_sheet=BaseSheet.new()
	base_sheet.sound_bank=sound_bank
	base_sheet.closed.connect(close_base)
	add_child(base_sheet)
	sound_bank.play_note("ping")

func close_base()->void:
	if not is_instance_valid(base_sheet):return
	bank=base_sheet.bank
	remove_child(base_sheet);base_sheet.queue_free();base_sheet=null
	queue_redraw()

func close_settings()->void:
	if not is_instance_valid(settings_sheet):return
	remove_child(settings_sheet);settings_sheet.queue_free();settings_sheet=null
	queue_redraw()

func close_chart()->void:
	remove_child(chart);chart.queue_free();chart=null
	targets.show();queue_redraw()

func zone(key:String,area:Rect2,description:String,callback:Callable)->void:
	var hit:=Button.new()
	hit.name=key
	hit.flat=true;hit.focus_mode=Control.FOCUS_NONE
	hit.tooltip_text=description
	for state in ["normal","hover","focus","pressed"]:
		hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	hit.position=area.position;hit.size=area.size
	hit.button_down.connect(func():pressed_key=key)
	hit.button_up.connect(func():pressed_key="")
	hit.pressed.connect(callback)
	targets.add_child(hit)

func navigation()->void:
	for old in targets.get_children():
		targets.remove_child(old);old.queue_free()
	zone("Settings",Rect2(407,10,57,51),"Настройки",open_settings)
	zone("Chart",Rect2(25,510,430,122),"Карта морей",open_chart)
	zone("Dive",Rect2(26,637,428,77),"Продолжить погружение",start_dive)
	zone("Journal",Rect2(26,718,428,59),"Судовой журнал",open_journal)
	zone("Atlas",bottom_rect(0),"Атлас стаи",set_atlas.bind(true))
	zone("Base",bottom_rect(1),"Верфь",open_base)
	zone("Archive",bottom_rect(2),"Архив эха",archive.emit)
	queue_redraw()

func _process(dt:float)->void:
	if is_instance_valid(journal) or is_instance_valid(guide) or is_instance_valid(chart):return
	elapsed+=dt
	queue_redraw()

func lettering(s:String,p:Vector2,px:int,ink:Color,w:float,align:=HORIZONTAL_ALIGNMENT_LEFT,strong:=false)->void:
	draw_string(Type.HUD if strong else Type.BODY,p,s,align,w,px,ink)

func fade(y:float,end:float,top:Color,bottom:Color)->void:
	draw_polygon(PackedVector2Array([Vector2(-global_position.x,y),Vector2(size.x+global_position.x,y),Vector2(size.x+global_position.x,end),Vector2(-global_position.x,end)]),PackedColorArray([top,top,bottom,bottom]))

func show_creature(at:Vector2,which:int,extent:float)->void:
	var tile:=Vector2(Creatures.get_size())*.5
	draw_texture_rect_region(Creatures,Rect2(at-Vector2.ONE*extent*.5,Vector2.ONE*extent),Rect2(Vector2(which%2,which/2)*tile,tile))

func _draw()->void:
	if is_instance_valid(journal) or is_instance_valid(guide) or is_instance_valid(chart):return
	var view:=get_viewport_rect().size
	# Keep the entire cover within the game area on tall phones. Its painted
	# water continues into the space above and below the controls.
	draw_rect(Rect2(-global_position,view),NIGHT)
	if global_position.y>0:
		draw_texture_rect_region(Cover,Rect2(-4,-global_position.y,488,global_position.y+1),Rect2(0,0,Cover.get_width(),2))
	var drift:=Vector2(sin(elapsed*.23)*2,cos(elapsed*.17)*1.5)
	draw_texture_rect(Cover,Rect2(Vector2(-4,-4)+drift,Vector2(488,872)),false)
	fade(434,553,Color("#08192700"),Color("#081927a8"))
	fade(553,692,Color("#081927a8"),Color("#081927ed"))
	fade(692,864+global_position.y,Color("#081927ed"),Color("#0b1927"))
	fade(-global_position.y-1,74,Color("#071722de"),Color("#07172200"))
	for i in 16:
		var phase:=fposmod(elapsed*.065+i*.131,1)
		var p:=Vector2(49+fposmod(i*113,385)+sin(phase*6+i)*7,552-phase*222)
		draw_arc(p,1.3+(i%3)*1.15,0,TAU,13,Color(.75,1,.97,.4*sin(phase*PI)),1,false)
	var chapter_y:=18-minf(50,maxf(0,global_position.y))
	# A dark plate keeps the sea's name readable over the logo.
	var plate_w:=Type.HUD.get_string_size(Campaign.NAMES[world],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+28
	draw_rect(Rect2(18,chapter_y+1,plate_w,28),Color("#071722c8"))
	draw_rect(Rect2(24,chapter_y+6,3,18),AMBER)
	lettering(Campaign.NAMES[world],Vector2(36,chapter_y+22),16,IVORY,249,HORIZONTAL_ALIGNMENT_LEFT,true)
	draw_audio()
	# The glowing pin follows the saved combat checkpoint.
	var route_y:=579.0
	lettering("МОРЕ %02d / %02d"%[world+1,Campaign.NAMES.size()],Vector2(33,route_y-32),16,SEA,160,HORIZONTAL_ALIGNMENT_LEFT,true)
	lettering("Карта морей  ›",Vector2(257,route_y-32),17,IVORY,190,HORIZONTAL_ALIGNMENT_RIGHT,true)
	var gap:=384.0/Campaign.last_station(world)
	for i in Campaign.STATIONS[world].size():
		var p:=Vector2(47+gap*i,route_y+sin(i*1.1)*5)
		if i<Campaign.last_station(world):
			var q:=Vector2(p.x+gap,route_y+sin((i+1)*1.1)*5)
			draw_dashed_line(p,q,SEA if i<site else Color("#729396"),1.7,5,true)
		draw_circle(p,6,NIGHT,true)
		draw_arc(p,6,0,TAU,20,AMBER if i==site else PALE,1.6,false)
		if i<=site:draw_circle(p,3,AMBER if i==site else SEA,true)
		if i==site:draw_arc(p,10+sin(elapsed*3)*1.5,0,TAU,26,AMBER,1.5,false)
		var earned:int=stars.get("%d_%d"%[world,i],0)
		if earned>0:
			for k in 3:tiny_star(p+Vector2((k-1)*8,15),3.3,AMBER if k<earned else Color("#5d7376"))
	lettering(Campaign.STATIONS[world][site],Vector2(33,624),23,IVORY,317,HORIZONTAL_ALIGNMENT_LEFT,true)
	lettering("Волна %d/3"%(wave+1),Vector2(352,623),16,PALE,95,HORIZONTAL_ALIGNMENT_RIGHT)
	var caption:="Продолжить погружение"
	if pending_signal:caption="Принять сигнал"
	elif saved_phase=="prize":caption="Выбрать модуль"
	elif saved_phase=="route":caption="Выбрать курс"
	elif saved_phase=="relic":caption="Выбрать реликвию"
	elif saved_phase=="event":caption="Встреча в пути"
	elif saved_phase=="arrival":caption="Снарядить батискаф"
	elif saved_phase=="ending":caption="Итог погружения"
	launch_lever(Rect2(26,637,428,77),caption)
	var journal_rect:=Rect2(26,718,428,59)
	if pressed_key=="Journal":journal_rect.position.y+=2
	if pressed_key=="Journal":draw_rect(journal_rect,Color("#ffffff14"))
	var b:=journal_rect.position+Vector2(34,30)
	for direction in [-1,1]:
		draw_colored_polygon(PackedVector2Array([b+Vector2(direction,-7),b+Vector2(direction*7,-11),b+Vector2(direction*16,-11),b+Vector2(direction*16,8),b+Vector2(direction*7,8),b+Vector2(direction,12)]),Color("#ebca8b"))
	lettering("Судовой журнал",journal_rect.position+Vector2(63,37),20,IVORY,277,HORIZONTAL_ALIGNMENT_LEFT,true)
	var entries:=Story.last_available(site,wave,saved_phase,world)+1
	lettering("%d / %d"%[entries,Story.TITLES.size()],journal_rect.position+Vector2(346,35),16,SEA,56,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 3:
		var r:=bottom_rect(i)
		var id:String=["Atlas","Base","Archive"][i]
		if pressed_key==id:r.position.y+=2
		if pressed_key==id:draw_rect(r,Color("#ffffff14"))
		match i:
			0:show_creature(r.position+Vector2(24,34),0,32)
			1:draw_texture_rect_region(Water.Sub,Rect2(r.position+Vector2(0,18),Vector2(48,32)),Water.SUB_SMALL)
			2:draw_texture_rect_region(Water.Objects,Rect2(r.position+Vector2(10,22),Vector2(27,24)),Water.POD_ART)
		lettering(["Атлас","Верфь","Архив"][i],r.position+Vector2(52,32),19,IVORY,90,HORIZONTAL_ALIGNMENT_LEFT,true)
		var note:String=["Бестиарий","Жемчуг %d"%bank,"Сонар +%d%%"%(echo*3) if echo>0 else "Головоломки"][i]
		lettering(note,r.position+Vector2(52,52),15,SEA if i==1 or (i==2 and echo>0) else PALE,90)

func bottom_rect(i:int)->Rect2:
	return Rect2(26+i*145,782,138,69)

func tiny_star(center:Vector2,radius:float,color:Color)->void:
	var pts:=PackedVector2Array()
	for i in 10:pts.append(center+Vector2.from_angle(-PI*.5+i*PI/5)*(radius if i%2==0 else radius*.45))
	draw_colored_polygon(pts,color)

# A brass gear opens the settings sheet.
func draw_audio()->void:
	var p:=Vector2(435,34)
	draw_circle(p,22,Color("#102735e8"),true)
	draw_arc(p,22,0,TAU,40,Color("#a58b60"),1.5,false)
	for i in 8:
		var dir:=Vector2.from_angle(i*TAU/8+.2)
		draw_line(p+dir*7,p+dir*12,IVORY,4,false)
	draw_arc(p,8,0,TAU,24,IVORY,3,false)
	draw_circle(p,3,IVORY,true)

func launch_lever(r:Rect2,caption:String)->void:
	var down:=3 if pressed_key=="Dive" else 0
	r.position.y+=down
	draw_style_box(Cabin.plate(true),r)
	var p:=r.position+Vector2(44,r.size.y*.5)
	draw_arc(p,14,0,TAU,40,Cabin.INK,2.4,false)
	for i in 8:
		var ray:=Vector2.from_angle(i*TAU/8+.15)
		draw_line(p+ray*3,p+ray*18,Cabin.INK,1.8,false)
	draw_circle(p,3,Cabin.INK,true)
	lettering(caption,r.position+Vector2(83,r.size.y*.5+8),24,Cabin.INK,r.size.x-120,HORIZONTAL_ALIGNMENT_LEFT,true)
	var tip:=Vector2(r.end.x-28,r.get_center().y)
	draw_line(tip-Vector2(16,0),tip,Cabin.INK,2,false)
	draw_polyline(PackedVector2Array([tip-Vector2(6,6),tip,tip+Vector2(-6,6)]),Cabin.INK,2,false)
