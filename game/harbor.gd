extends Control
const Type:=preload("res://game/lettering.gd")

const Voyage=preload("res://game/voyage.gd")
const Acoustics=preload("res://game/acoustics.gd")
const Water=preload("res://game/water.gd")
const Sounds=preload("res://game/sound.gd")
const Instrument=preload("res://game/instrument.gd")
const DeckButton=preload("res://game/deck_button.gd")
const CombatDeck=preload("res://game/combat_deck.gd")
const PortMenu=preload("res://game/port_menu.gd")
const Settings=preload("res://game/settings.gd")
const RadioArt=preload("res://art/radio.png")
const SAVE="user://harbor.cfg"
const GOLD=Color("#efc28b")
const MINT=Color("#a3e4cf")
const PAPER=Color("#f5eee0")
const DIM=Color("#abc3c4")

var water
var sound
var ui:Control
var combat:CombatDeck
var port:PortMenu
var mode:="title"
var return_to:="play"
var station:=0
var step:=0
var route:=""
var hp:=3
var started:=false
var finished:=false
var audible:=true
var goal:Dictionary={}
var angle:=0.0
var echo_on:=false
var shield:=false
var gate_open:=true
var alternate:=false
var trim:=0
var warning:=12.0
var dragging:=false
var pointer:=-99
var drag_x:=0.0
var original_angle:=0.0
var misses:=0
var shots:=0
var hits:=0
var path:Array=[]
var preview:Array=[]
var path_index:=0
var covered:=0.0
var pulse:=Voyage.START
var shot_age:=0.0
var recalled_at:=-10.0
var success_time:=0.0
var hint:Label
var status:Label
var meter:Label
var dial:Instrument
var echo_button:Button
var shield_button:Button
var note:=""
var note_time:=0.0
var beats:Array=[]

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	sound=Sounds.new()
	add_child(sound)
	load_checkpoint()
	audible=Settings.get_flag("sound")
	sound.enabled=audible
	sound.music_enabled=Settings.get_flag("music")
	water=Water.new()
	add_child(water)
	ui=Control.new()
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	resized.connect(place_stage)
	place_stage()
	refresh()

func place_stage()->void:
	ui.size=Vector2(480,864)
	ui.position=((size-ui.size)*.5).floor()
	water.position=ui.position
	if is_instance_valid(combat):combat.position=ui.position

func enter_battle(trial_world:=-1,trial_station:=0,trial_wave:=0)->void:
	mode="combat"
	cancel_drag()
	refresh()
	combat=CombatDeck.new()
	combat.trial_world=trial_world
	combat.sim.station=trial_station
	combat.sim.wave=trial_wave
	combat.position=ui.position
	combat.sound_bank=sound
	combat.return_to_port.connect(leave_battle)
	combat.setting_changed.connect(apply_setting)
	add_child(combat)

func leave_battle()->void:
	sound.stop_music()
	combat.queue_free()
	combat=null
	mode="title"
	refresh()

func open_archive()->void:
	if finished:mode="end";refresh()
	elif started:briefing()
	else:start_new()

func load_checkpoint() -> void:
	var cfg:=ConfigFile.new()
	if cfg.load(SAVE)!=OK and cfg.load(SAVE+".bak")!=OK:return
	started=cfg.get_value("voyage","started",false)
	finished=cfg.get_value("voyage","finished",false)
	station=clampi(int(cfg.get_value("voyage","station",0)),0,6)
	route=str(cfg.get_value("voyage","route",""))
	beats=Voyage.all_beats(route)
	step=clampi(int(cfg.get_value("voyage","step",0)),0,beats[station].size()-1)
	hp=clampi(int(cfg.get_value("voyage","hp",3)),1,3)
	shots=maxi(0,int(cfg.get_value("voyage","shots",0)))
	hits=maxi(0,int(cfg.get_value("voyage","hits",0)))
	audible=cfg.get_value("settings","audio",true)

func save_checkpoint() -> void:
	var cfg:=ConfigFile.new()
	for k in ["started","finished","station","route","step","hp","shots","hits"]:
		cfg.set_value("voyage",k,get(k))
	cfg.set_value("settings","audio",audible)
	if cfg.save(SAVE+".tmp")!=OK:return
	if FileAccess.file_exists(SAVE):
		if DirAccess.rename_absolute(SAVE,SAVE+".bak")!=OK:
			if FileAccess.file_exists(SAVE+".bak"):DirAccess.remove_absolute(SAVE+".bak")
			if DirAccess.rename_absolute(SAVE,SAVE+".bak")!=OK:return
	DirAccess.rename_absolute(SAVE+".tmp",SAVE)

func is_choice()->bool:return station==2 and step==0
func tunable()->bool:return (station==3 and step==2) or (station==5 and step==2) or (station==6 and step>=1)
func hazardous()->bool:return station==4 or station==6
func wave_period()->float:return (12.0 if station==4 else 9.0)+(2.0 if route=="tug" else 0.0)

func start_new() -> void:
	station=0;step=0;route="";hp=3;shots=0;hits=0;finished=false;started=true
	briefing()
	save_checkpoint()

func briefing() -> void:
	configure()
	mode="brief"
	refresh()

func configure() -> void:
	beats=Voyage.all_beats(route)
	goal=beats[station][step]
	path.clear()
	cancel_drag()
	angle=0
	echo_on=false;shield=false;alternate=false;misses=0;note="";note_time=0
	trim=1 if tunable() else 0
	gate_open=station!=6
	warning=wave_period() if gate_open else 4.0
	update_preview()

func begin_play() -> void:
	mode="play";refresh()

func update_preview() -> void:
	preview=Acoustics.trace(angle,goal,echo_on,is_choice() and alternate,trim)

func cancel_drag() -> void:
	dragging=false;pointer=-99

func flash(msg:String, seconds:=3.2) -> void:
	note=msg;note_time=seconds
	update_hud()

func switch_echo(alt:=false) -> void:
	if mode!="play" or not path.is_empty() or goal.knots.is_empty():return
	alternate=alt and is_choice()
	echo_on=true;shield=false
	recalled_at=water.sea_time
	var p:Vector2=goal.knots[0]
	if alternate:p.x=480-p.x
	water.ripple(p,MINT)
	sound.play_note("glass")
	update_preview()
	flash(("Буксир" if alternate else "Почтовый катер")+" вспоминает путь." if is_choice() else "Эхо проявилось. Ведите прицел к медной кромке.")
	update_hud()

func guard() -> void:
	if not hazardous() or mode!="play" or not path.is_empty():return
	shield=true;echo_on=false
	update_preview()
	flash("Переборка поднята до удара. Отражатель погас.")
	sound.play_note("lock")

func tune() -> void:
	if not tunable() or not path.is_empty():return
	trim=0 if trim<0 else (-1 if trim>0 else 1)
	update_preview()
	sound.play_note("glass")
	flash("Поворот зеркала: %+d°. Проверьте угол следующего отскока."%(trim*18))

func launch() -> void:
	if mode!="play" or not path.is_empty():return
	cancel_drag()
	path=Acoustics.trace(angle,goal,echo_on,is_choice() and alternate,trim)
	path_index=0;covered=0;shot_age=0;pulse=Voyage.START;shots+=1
	note_time=0;sound.play_note("ping");update_hud()

func miss(reason:String) -> void:
	path.clear();misses+=1;echo_on=false
	sound.play_note("lock");update_preview()
	if misses>=3:reason+=" Точка входа отмечена кольцом."
	flash(reason,5.5)

func success() -> void:
	path.clear();hits+=1;cancel_drag()
	if is_choice():route="tug" if alternate else "mail"
	mode="caught";success_time=0
	sound.play_note("bell" if goal.kind=="bell" else "clear")
	water.ripple(goal.receiver,GOLD)
	refresh()

func advance() -> void:
	if mode!="caught":return
	if step+1<beats[station].size():
		step+=1
		configure()
		begin_play()
	elif station<6:
		station+=1;step=0;hp=3
		briefing()
	else:
		finished=true;mode="end";refresh()
	save_checkpoint()

func update_wave(dt:float) -> void:
	warning-=dt
	if warning<=0:
		warning=wave_period()
		water.ripple(Voyage.START,GOLD)
		sound.play_note("wave")
		if shield:
			shield=false;gate_open=true;flash("Переборка выдержала. Путь для залпа свободен.")
		else:
			hp-=1
			if hp<=0:
				cancel_drag();path.clear();mode="wreck";refresh();return
			flash("Удар по корпусу. Поднимите щит перед следующим фронтом.")
	update_hud()

func _physics_process(dt:float) -> void:
	if mode=="caught":
		success_time+=dt
		return
	if mode!="play":return
	if note_time>0:
		note_time-=dt
		if note_time<=0:update_hud()
	if hazardous():
		update_wave(dt*(0.32 if dragging else 1.0))
		if mode!="play":return
	if path.is_empty():return
	shot_age+=dt
	var travel:=dt*Acoustics.PULSE_SPEED
	while travel>0 and not path.is_empty():
		var seg:Dictionary=path[path_index]
		var remaining:float=seg.length-covered
		if travel<remaining:
			covered+=travel
			pulse=seg.from.lerp(seg.to,covered/seg.length)
			return
		travel-=remaining
		pulse=seg.to
		water.ripple(pulse,MINT)
		match seg.event:
			"success":
				if not gate_open:
					miss("Смотритель закрыл линзу. Отразите красную волну щитом.");return
				success();return
			"locked":miss("Приёмник ждёт сигнал, прошедший через все отмеченные отражатели.");return
			"rock":miss("Скала поглотила звук. Обойдите её через эхо.");return
			"mirror":
				sound.play_note("glass")
			"wall":sound.play_note("ping")
		path_index+=1;covered=0
		if path_index>=path.size():
			miss("Импульс рассеялся. Немного измените угол.");return

func touch_start(pos:Vector2,id:int) -> void:
	if mode!="play" or pointer!=-99 or not path.is_empty():return
	if pos.y>=110 and pos.y<=564:
		if not goal.knots.is_empty():
			var first:Vector2=goal.knots[0]
			if pos.distance_to(first)<39:switch_echo(false);return
			if is_choice() and pos.distance_to(Vector2(480-first.x,first.y))<39:switch_echo(true);return
			if tunable() and pos.distance_to(goal.knots[1])<39:tune();return
	elif pos.y<729 or pos.y>822:return
	pointer=id;dragging=true;original_angle=angle;drag_x=pos.x
	if pos.y<470:
		angle=clampf((pos-Voyage.START).angle()+PI/2,-1.30,1.30)
		original_angle=angle
	update_preview();update_hud()

func touch_move(pos:Vector2,id:int) -> void:
	if pointer!=id or not dragging:return
	angle=clampf(original_angle+(pos.x-drag_x)*0.007,-1.30,1.30)
	update_preview();update_hud()

func touch_end(pos:Vector2,id:int) -> void:
	if pointer!=id or not dragging:return
	touch_move(pos,id)
	launch()

# Once aiming starts, keep its release even if the thumb crosses a HUD button.
func _input(event:InputEvent) -> void:
	if not dragging:return
	if event is InputEventScreenTouch and event.index==pointer and not event.pressed:
		if event.canceled:cancel_drag()
		else:touch_end(event.position-ui.position,event.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and pointer==-1 and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		touch_end(event.position-ui.position,-1)
		get_viewport().set_input_as_handled()

func _unhandled_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:pause_game();return
		if mode!="play" or not path.is_empty():return
		match event.keycode:
			KEY_LEFT,KEY_RIGHT:
				angle=clampf(angle+(-0.02 if event.keycode==KEY_LEFT else 0.02),-1.3,1.3);update_preview();update_hud()
			KEY_SPACE:launch()
			KEY_E:switch_echo(not alternate if is_choice() and echo_on else false)
			KEY_R:tune()
			KEY_S:guard()
	if event is InputEventScreenTouch:
		if event.canceled:cancel_drag()
		elif event.pressed:touch_start(event.position-ui.position,event.index)
		else:touch_end(event.position-ui.position,event.index)
	elif event is InputEventScreenDrag:touch_move(event.position-ui.position,event.index)
	elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:touch_start(event.position-ui.position,-1)
		else:touch_end(event.position-ui.position,-1)
	elif event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:touch_move(event.position-ui.position,-1)

func _notification(what:int) -> void:
	if ui==null:return
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:pause_game()
	elif what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if mode=="combat" and is_instance_valid(combat):combat.pause_battle()
		elif mode in ["play","caught","brief"]:
			return_to=mode;cancel_drag();mode="pause";refresh()

func pause_game() -> void:
	if mode=="title" and is_instance_valid(port) and is_instance_valid(port.settings_sheet):
		port.close_settings()
		return
	if mode=="title" and is_instance_valid(port) and is_instance_valid(port.base_sheet):
		port.close_base()
		return
	if mode=="combat" and is_instance_valid(combat) and is_instance_valid(combat.settings_sheet):
		combat.close_settings()
		return
	if mode=="title" and is_instance_valid(port) and is_instance_valid(port.chart):
		port.close_chart()
		return
	if mode=="title" and is_instance_valid(port) and is_instance_valid(port.journal):
		port.journal.back()
		return
	if mode=="title" and is_instance_valid(port) and is_instance_valid(port.guide):
		port.set_atlas(false)
		return
	if mode=="combat" and is_instance_valid(combat):
		if is_instance_valid(combat.reader):combat.reader.back()
		elif combat.sim.phase=="pause":combat.resume_battle()
		elif combat.sim.phase in ["prize","ending","lost","arrival","trial_clear","route","relic","event","levelup"]:leave_battle()
		else:combat.pause_battle()
		return
	if mode=="pause":mode=return_to
	elif mode in ["play","caught","brief"]:return_to=mode;mode="pause";cancel_drag()
	else:return
	refresh()

func retry() -> void:
	hp=3;configure();begin_play();save_checkpoint()

func toggle_audio() -> void:
	Settings.set_flag("sound",not audible)
	apply_setting("sound",not audible)
	if mode!="title":refresh()

func apply_setting(key:String,on:bool) -> void:
	match key:
		"sound":
			audible=on;sound.enabled=on
			if on:sound.play_note("glass")
			save_checkpoint()
		"music":
			sound.set_music(on)
			if on:
				if mode=="combat" and is_instance_valid(combat):combat.start_music()
				else:sound.play_music(port.world if is_instance_valid(port) else 0)

func box(rect:Rect2,bg:Color,edge:Color=Color.TRANSPARENT,radius:=0) -> Panel:
	var n:=Panel.new()
	var sb:=style(bg,edge,radius)
	n.add_theme_stylebox_override("panel",sb);n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	n.position=rect.position;n.size=rect.size;ui.add_child(n)
	return n

func style(bg:Color,edge:Color,radius:int) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg;s.border_color=edge;s.set_border_width_all(1 if edge.a>0 else 0);s.set_corner_radius_all(radius)
	return s

func label(txt:String,x:float,y:float,w:float,h:float,sz:int,col:Color=PAPER,book:=false) -> Label:
	var n:=Label.new()
	n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	n.add_theme_font_size_override("font_size",sz);n.add_theme_color_override("font_color",col)
	n.add_theme_font_override("font",Type.TITLE if book else Type.BODY)
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	n.text=txt
	n.set_meta("bounds",Rect2(x,y,w,h))
	return n

func button(txt:String,x:int,y:int,w:int,h:int,action:Callable,primary:=false) -> Button:
	var n:=DeckButton.new()
	n.skin(primary);n.text=txt;n.pressed.connect(action);ui.add_child(n)
	n.position=Vector2(x,y);n.size=Vector2(w,h)
	return n

func frame(rect:Rect2,face:String)->Instrument:
	var panel:=Instrument.new()
	panel.face=face
	panel.position=rect.position
	panel.size=rect.size
	ui.add_child(panel)
	return panel

func headline(txt:String,x:int,y:int,w:int,h:int,sz:int,col:=PAPER)->Label:
	var title:=label(txt,x,y,w,h,sz,col)
	title.add_theme_font_override("font",Type.TITLE)
	title.add_theme_color_override("font_outline_color",Color("#101d2c"))
	title.add_theme_constant_override("outline_size",4)
	title.add_theme_color_override("font_shadow_color",Color("#050f18dd"))
	title.add_theme_constant_override("shadow_offset_y",3)
	return title

func radio_card()->void:
	var back:=frame(Rect2(15,480,450,368),"radio")
	var card:=PanelContainer.new()
	card.name="Transmission"
	var pad:=StyleBoxEmpty.new()
	pad.set_content_margin_all(20)
	card.add_theme_stylebox_override("panel",pad)
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	card.offset_left=15;card.offset_right=-15
	card.offset_top=-14;card.offset_bottom=-14
	card.grow_vertical=Control.GROW_DIRECTION_BEGIN
	var sync_frame:=func():
		back.position=card.position
		back.size=card.size
	card.item_rect_changed.connect(sync_frame)
	var stack:=VBoxContainer.new()
	stack.mouse_filter=Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation",13)
	card.add_child(stack)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	stack.add_child(row)
	var port:=PanelContainer.new()
	var border:=style(Color("#0c1a28"),GOLD,3)
	border.set_border_width_all(2);border.set_content_margin_all(4)
	port.add_theme_stylebox_override("panel",border)
	row.add_child(port)
	var portrait:=TextureRect.new()
	var atlas:=AtlasTexture.new()
	atlas.atlas=RadioArt
	var cell:=Vector2(RadioArt.get_size())/2.0
	var tile:Vector2=[Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,1)][station]
	atlas.region=Rect2(tile*cell,cell)
	portrait.texture=atlas
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.custom_minimum_size=Vector2(78,78)
	port.add_child(portrait)
	var identity:=VBoxContainer.new()
	identity.alignment=BoxContainer.ALIGNMENT_CENTER
	row.add_child(identity)
	var channel:=Label.new()
	channel.text="РАДИОСВЯЗЬ   •   %02d"%(station+1)
	channel.add_theme_font_size_override("font_size",13)
	channel.add_theme_color_override("font_color",MINT)
	identity.add_child(channel)
	var speaker:=Label.new()
	speaker.text=Voyage.VOICES[station][0]
	speaker.add_theme_font_override("font",Type.HUD)
	speaker.add_theme_font_size_override("font_size",21)
	speaker.add_theme_color_override("font_color",GOLD)
	identity.add_child(speaker)
	var speech:=Label.new()
	speech.name="Message"
	speech.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	speech.add_theme_font_size_override("font_size",20)
	speech.add_theme_constant_override("line_spacing",4)
	speech.add_theme_color_override("font_color",PAPER)
	speech.text=Voyage.VOICES[station][1]
	if station==3:speech.text=Voyage.ROUTE_TEXT.get(route,"")+" "+speech.text
	stack.add_child(speech)
	var go:=DeckButton.new()
	go.skin(true);go.text="К погружению";go.custom_minimum_size.y=57
	go.pressed.connect(begin_play);stack.add_child(go)
	sync_frame.call()

func header() -> void:
	frame(Rect2(12,13,456,89),"header")
	label("АРХИВ ЭХА   /   %02d"%(station+1),27,21,200,21,13,GOLD)
	headline(Voyage.NAMES[station],26,43,370,44,27)
	button("Ⅱ",408,24,49,46,pause_game)
	label("%d м"%Voyage.DEPTHS[station],308,20,78,23,14,MINT).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT

func refresh() -> void:
	port=null
	for child in ui.get_children():
		ui.remove_child(child);child.queue_free()
	hint=null;meter=null;status=null;dial=null;echo_button=null;shield_button=null
	match mode:
		"title":
			port=PortMenu.new()
			port.sound_bank=sound
			port.dive.connect(enter_battle)
			port.trial.connect(enter_battle)
			port.archive.connect(open_archive)
			port.setting_changed.connect(apply_setting)
			ui.add_child(port)
			sound.play_music(port.world)
		"end":
			label("МАЯК ЗАЖЖЁН",29,37,390,36,15,GOLD)
			label("Окна\nотвечают",25,392,430,158,56,PAPER,true)
			var answer:="В почтовом эфире голос брата называет тебя по имени." if route=="mail" else "Буксир выводит капсулу в свет. Из динамика доносится голос брата."
			label(answer+" «Ника, выключи красную лампу в рубке. Ты пугаешь мою дочь».",28,568,424,128,20,PAPER,true)
			label("Импульсов: %d    •    Приёмников: %d"%[shots,hits],28,704,430,35,15,MINT)
			button("Пройти другой путь",26,762,428,58,start_new,true)
		"brief":
			sound.play_music(0)
			header()
			radio_card()
		"play","caught":
			header()
			meter=label("",215,573,236,29,14,MINT);meter.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
			frame(Rect2(13,607,454,252),"console")
			label("ПРИЁМНИК  %02d / %02d"%[step+1,beats[station].size()],25,578,280,29,13,GOLD)
			if mode=="caught":
				headline("Сигнал принят",28,628,423,43,30,GOLD)
				var msg:="В воде рождается ответный звон. Следующий ориентир теперь виден."
				if goal.kind=="pod":msg="Из капсулы доносятся три удара. В иллюминаторе появляется маленькая ладонь."
				if is_choice():msg=Voyage.ROUTE_TEXT[route]
				if station==6 and step==2:msg="Линза вспыхивает. По всей гавани одно за другим загораются окна."
				label(msg,28,673,424,95,18,DIM)
				button("Увидеть гавань" if station==6 and step==2 else "Дальше по сигналу",25,775,430,59,advance,true)
			else:
				headline(goal.title,27,617,428,46,24)
				hint=label("",28,656,424,77,16,DIM)
				dial=frame(Rect2(24,735,432,65),"dial")
				status=label("",33,737,414,45,17,PAPER);status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
				if not goal.knots.is_empty():
					echo_button=button("",24,810,210,47,func():switch_echo(not alternate if is_choice() and echo_on else false))
				if hazardous():shield_button=button("Поднять щит",244,810,212,47,guard)
				elif tunable():button("Поворот зеркала",244,810,212,47,tune)
			update_hud()
		"pause","wreck":
			box(Rect2(0,0,480,864),Color("#041821af"))
			frame(Rect2(23,270,434,346),"console")
			label("БАТИСКАФ НИКИ",48,295,385,29,13,GOLD)
			label("Пауза" if mode=="pause" else "Корпус повреждён",48,340,390,67,32,PAPER,true)
			label("Сигнал удерживается." if mode=="pause" else "Маяк принял вас за угрозу. Повторите этот участок и поднимите переборку перед волной.",48,405,380,89,18,DIM)
			button("Продолжить" if mode=="pause" else "Снова к приёмнику",47,497,385,53,pause_game if mode=="pause" else retry,true)
			if mode=="pause":
				button("Звук вкл." if audible else "Звук выкл.",47,557,175,44,toggle_audio)
				button("В порт",236,557,196,44,func():mode="title";refresh())

func update_hud() -> void:
	if not is_instance_valid(meter):return
	var text:="Корпус  %d / 3"%hp
	if hazardous() and mode=="play":text="Волна  %d с    •    %d / 3"%[ceili(warning),hp]
	if meter.text!=text:meter.text=text
	if mode!="play" or not is_instance_valid(status):return
	if is_instance_valid(dial):dial.charge=angle/1.3
	hint.text=note if note_time>0 else ("Зеркало сбито. Коснитесь обода, чтобы изменить угол." if tunable() and trim!=0 else str(goal.cue))
	if not gate_open and note_time<=0:
		hint.text="Линза закрыта. Поднимите щит перед красной волной, чтобы Смотритель открыл заслонку."
	if not path.is_empty():status.text="Импульс в воде"
	elif dragging:status.text="Отпустите для залпа     %+.0f°"%rad_to_deg(angle)
	else:status.text="‹     Ведите прицел и отпустите     ›"
	if is_instance_valid(echo_button):
		echo_button.text=("Сменить след" if is_choice() else "Эхо проявлено") if echo_on else ("Вызвать эхо" if not is_choice() else "Выбрать след")
		echo_button.disabled=not path.is_empty()
	if is_instance_valid(shield_button):shield_button.disabled=shield or not path.is_empty()
