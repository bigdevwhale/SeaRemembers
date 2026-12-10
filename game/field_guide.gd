extends Control

signal leave
signal dive
signal regions

const Battle:=preload("res://game/shoal_battle.gd")
const Water:=preload("res://game/water.gd")
const Creatures:=preload("res://art/shoal.png")
const Key:=preload("res://game/deck_button.gd")
const Type:=preload("res://game/lettering.gd")
const Portraits:=preload("res://art/radio.png")
const Cabin:=preload("res://game/cabin_finish.gd")
const Fauna:=preload("res://game/fauna.gd")
const Campaign:=preload("res://game/campaign.gd")
const CREAM:=Color("#fff2db")
const FOAM:=Color("#b8e3d8")
const SEA:=Color("#93d6c3")
const NAMES:=["Медуза-фонарь","Скат-перехватчик","Шипастая мина","Панцирный краб"]
const TABS:=["Медуза","Скат","Мина","Краб"]
const ROLES:=["Прицельный выстрел","Рывок по метке","Цепной взрыв","Лобовая броня"]
const FEATURES:=[["Купол","Щупальца"],["Крыло","Хвост"],["Оболочка","Шип"],["Клешня","Панцирь"]]
const LEFT_PINS:=[Vector2(207,208),Vector2(161,247),Vector2(209,237),Vector2(174,217)]
const RIGHT_PINS:=[Vector2(270,321),Vector2(257,184),Vector2(318,277),Vector2(264,268)]
const NOTES:=[
	"Вспыхнул купол — шар уже летит туда, где был мой батискаф.",
	"Пунктир выдаёт ската. Секунду он держит полосу, потом бросается вниз.",
	"Одну мину я разбила посреди стаи. Удар достал даже медузу за ней.",
	"Снизу шар едва царапает панцирь. От борта гавани он возвращается с силой."
]
const CAPTIONS:=[
	["Медуза берёт батискаф на прицел.","Сместитесь после выстрела."],
	["Скат отмечает полосу для рывка.","Уйдите с отмеченной полосы."],
	["Выберите мину рядом с другими целями.","Взрыв задевает соседей."],
	["Направьте шар в боковую стену.","Рикошет обходит лобовую броню."]
]
const PERIOD:=4.0
const QUESTIONS:=["Куда увести батискаф после выстрела?","Какой полосой пройти мимо ската?","Какую мину подорвать, чтобы задеть стаю?","Каким залпом пробить панцирь?"]
const RESULTS:=[
	["Верно. Шар прошёл по прежнему курсу.","Здесь пройдёт шар медузы."],
	["Верно. Скат пронёсся по соседней полосе.","Скат уже наметил эту полосу."],
	["Есть! Взрыв задел обеих медуз.","Эта мина слишком далеко от стаи."],
	["Есть! После рикошета броня пропускает удар.","Прямой залп теряет силу о панцирь."]
]
var sound_bank
var current_world:=0
var selected:=0
var phase:=0.0
var playing:=true
var age:=0.0
var slider:=HSlider.new()
var playback:Button
var practice_button:Button
var practice:=false
var solution:=0
var answer:=-1
const font:=Type.BODY

func _ready()->void:
	size=Vector2(480,864)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var port:=Key.new()
	port.name="Port";port.skin(false);port.text="‹  В порт"
	port.position=Vector2(18,14);port.size=Vector2(120,48)
	port.pressed.connect(leave.emit)
	add_child(port)
	plain_button("Regional","Морские стаи  ›",Rect2(270,14,183,48),regions.emit,SEA)
	for i in NAMES.size():
		var tab:=plain_button("Contact%d"%i,TABS[i],Rect2(22+i*109,389,109,66),select.bind(i))
		tab.tooltip_text=NAMES[i]
	practice_button=plain_button("Practice","Практика",Rect2(235,556,116,48),toggle_practice,SEA)
	playback=plain_button("Playback","Пауза",Rect2(350,556,99,48),toggle_playback,SEA)
	for i in 2:
		var choice:=plain_button("Answer%d"%i,"",Rect2(37+205*i,603,196,85),attempt.bind(i))
		choice.tooltip_text="Выбрать слева" if i==0 else "Выбрать справа"
		choice.hide()
	slider.name="Timeline"
	slider.position=Vector2(36,734)
	slider.size=Vector2(407,34)
	slider.max_value=1
	slider.step=.002
	slider.focus_mode=Control.FOCUS_NONE
	slider.tooltip_text="Прокрутить манёвр"
	slider.value_changed.connect(seek)
	add_child(slider)
	var go:=Key.new()
	go.name="Dive";go.skin(true);go.text="К погружению"
	go.position=Vector2(22,788);go.size=Vector2(436,58)
	go.pressed.connect(dive.emit)
	add_child(go)

func plain_button(id:String,caption:String,rect:Rect2,callback:Callable,ink:=CREAM)->Button:
	var button:=Button.new()
	button.name=id;button.text=caption
	button.focus_mode=Control.FOCUS_NONE
	button.position=rect.position;button.size=rect.size
	for state in ["normal","hover","pressed","focus"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		button.add_theme_color_override(state,ink)
	button.add_theme_font_override("font",Type.HUD)
	button.add_theme_font_size_override("font_size",15)
	button.pressed.connect(callback)
	add_child(button)
	return button

func select(index:int)->void:
	selected=index
	phase=0
	age=0
	slider.set_value_no_signal(0)
	if practice:start_exercise()
	else:set_playback(true)
	sound_bank.play_note("glass")

func toggle_practice()->void:
	practice=not practice
	slider.visible=not practice
	practice_button.text="К разбору" if practice else "Практика"
	for i in 2:get_node("Answer%d"%i).visible=practice
	if practice:start_exercise()
	else:
		playback.show()
		set_playback(true)

func start_exercise()->void:
	solution=1-solution
	answer=-1
	playing=false
	playback.hide()
	queue_redraw()

func attempt(index:int)->void:
	if not practice or answer>=0:return
	answer=index
	sound_bank.play_note("glass" if answer==solution else "lock")
	playback.text="Ещё раз"
	playback.show()
	queue_redraw()

func set_playback(active:bool)->void:
	playing=active
	playback.text="Пауза" if active else "Пуск"
	queue_redraw()

func toggle_playback()->void:
	if practice:start_exercise()
	else:set_playback(not playing)

func seek(value:float)->void:
	phase=value
	set_playback(false)

func _process(dt:float)->void:
	age+=dt
	if playing:
		phase=fposmod(phase+dt/PERIOD,1.0)
		slider.set_value_no_signal(phase)
	queue_redraw()

func specimen(index:int,center:Vector2,extent:float,alpha:=1.0)->void:
	var cell:=Vector2(Creatures.get_size())*.5
	var source:=Rect2(Vector2(index%2,floori(index/2.0))*cell,cell)
	# Whole multiples of the 64px art: triple size for the portrait, half size inside diagrams.
	extent=192.0 if extent>100 else 32.0
	draw_texture_rect_region(Creatures,Rect2((center-Vector2.ONE*extent*.5).round(),Vector2.ONE*extent),source,Color(1,1,1,alpha))

func label(caption:String,at:Vector2,px:int,ink:Color,width:float,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	draw_string(font,at,caption,align,width,px,ink)

func _draw()->void:
	var screen:=Rect2(-global_position,get_viewport_rect().size)
	draw_rect(screen,Color("#0b2028"))
	var water:=Rect2(screen.position,Vector2(screen.size.x,395-screen.position.y))
	var tex_size:=Vector2(Water.Painting.get_size())
	var crop:=water.size*minf(tex_size.x/water.size.x,tex_size.y/water.size.y)
	draw_texture_rect_region(Water.Painting,water,Rect2((tex_size-crop)*Vector2(.5,.38),crop),Color("#496369"))
	var corners:=PackedVector2Array([water.position,Vector2(water.end.x,water.position.y),water.end,Vector2(water.position.x,water.end.y)])
	draw_polygon(corners,PackedColorArray([Color("#0b2028dd"),Color("#0b2028dd"),Color("#0b20287a"),Color("#0b20287a")]))
	
	draw_string(Type.TITLE,Vector2(24,111),NAMES[selected],HORIZONTAL_ALIGNMENT_LEFT,438,43,CREAM)
	label(ROLES[selected],Vector2(26,142),20,Color("#fbc994"),325)
	label("%02d / 04"%(selected+1),Vector2(360,142),16,FOAM,91,HORIZONTAL_ALIGNMENT_RIGHT)
	var met:=Fauna.known(current_world,Campaign.STATIONS).size()
	label("Встречено видов: %d из %d"%[met,Fauna.FIRST-1+Fauna.SPECIES.size()],Vector2(26,372),14,SEA,300)
	var bob:=Vector2(0,2.2*sin(age*1.6))
	var center:=Vector2(239,271)
	specimen(selected,center+bob,222)
	callout(FEATURES[selected][0],LEFT_PINS[selected]+bob,Vector2(112,201),false)
	callout(FEATURES[selected][1],RIGHT_PINS[selected]+bob,Vector2(374,331),true)
	draw_style_box(Cabin.plate(),Rect2(24+selected*109,399,105,45))
	draw_rect(Rect2(22,457,436,95),Color("#1a3037"))
	draw_texture_rect_region(Portraits,Rect2(31,471,62,64),Rect2(Vector2.ZERO,Vector2(Portraits.get_size())*.5))
	draw_string(Type.HUD,Vector2(106,481),"Ника",HORIZONTAL_ALIGNMENT_LEFT,64,16,Color("#fbc994"))
	draw_multiline_string(font,Vector2(106,506),NOTES[selected],HORIZONTAL_ALIGNMENT_LEFT,337,16,-1,CREAM)
	draw_rect(Rect2(22,556,436,216),Color("#173337"))
	label("Проверка" if practice else "Разбор манёвра",Vector2(36,589),19,Color("#fff0d6"),194)
	if practice:
		draw_exercise()
		return
	draw_maneuver()
	label(CAPTIONS[selected][0 if phase<.45 else 1],Vector2(36,721),16,Color("#fff1d8"),410)

func draw_exercise()->void:
	for i in 2:
		var rect:=Rect2(37+205*i,603,196,85)
		var accent:=Color("#63847e")
		if answer>=0 and i==solution:accent=SEA
		elif answer==i:accent=Color("#ef917c")
		draw_rect(rect,Color("#223f42"))
		draw_rect(rect,accent,false,2 if answer>=0 and i in [solution,answer] else 1)
		var p:=rect.get_center()
		match selected:
			Battle.JELLY,Battle.RAY:
				if i!=solution:
					specimen(selected,p-Vector2(0,19),38)
					draw_dashed_line(p+Vector2(0,1),p+Vector2(0,33),Color("#eea87e"),2.5,4,true)
				else:
					draw_dashed_line(p-Vector2(40,0),p+Vector2(40,0),SEA,1.4,6,true)
				if answer==i:
					draw_texture_rect_region(Water.Sub,Rect2((p+Vector2(-24,2)).round(),Vector2(48,32)),Water.SUB_SMALL)
			Battle.MINE:
				specimen(selected,p,48)
				if i==solution:
					specimen(Battle.JELLY,p-Vector2(49,9),32)
					specimen(Battle.JELLY,p+Vector2(48,9),34)
				if answer==i:draw_arc(p,55,0,TAU,48,accent,1.6,false)
			Battle.CRAB:
				var start:=p+Vector2(18,30)
				var end:=p+Vector2(18,-12)
				var wall:=p+Vector2(-53,3)
				draw_line(wall-Vector2(0,27),wall+Vector2(0,27),Color("#cba176"),2)
				if i==solution:
					draw_dashed_line(start,wall,SEA,1.8,4,true)
					draw_dashed_line(wall,end,SEA,1.8,4,true)
				else:draw_dashed_line(start,end,SEA,1.8,4,true)
				specimen(selected,end,40)
				draw_circle(start,3.8,SEA,true)
	var message:String=QUESTIONS[selected] if answer<0 else RESULTS[selected][0 if answer==solution else 1]
	draw_multiline_string(font,Vector2(37,723),message,HORIZONTAL_ALIGNMENT_LEFT,405,17,-1,Color("#fff1d8"))

func callout(caption:String,pin:Vector2,elbow:Vector2,right:bool)->void:
	var end:=Vector2(450 if right else 46,elbow.y)
	draw_polyline(PackedVector2Array([pin,elbow,end]),Color("#b5cfc4bb"),1,false)
	draw_circle(pin,2.5,CREAM,true)
	draw_arc(pin,3,0,TAU,12,Color("#9a7557"),1,false)
	var left:=end.x if not right else elbow.x-8
	label(caption,Vector2(left,elbow.y-6),16,FOAM,450-left if right else 110,HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT)

func draw_maneuver()->void:
	var target:=Vector2(253,679)
	var enemy:=Vector2(180,622)
	var advance:=smoothstep(.42,.88,phase)
	match selected:
		Battle.JELLY,Battle.RAY:
			var ship:=target+Vector2(96*smoothstep(.35,.68,phase),0)
			draw_texture_rect_region(Water.Sub,Rect2((ship-Vector2(24,16)).round(),Vector2(48,32)),Water.SUB_SMALL)
			draw_dashed_line(enemy,target,Color("#d59a70"),1.8,5,true)
			if selected==Battle.RAY:
				specimen(selected,enemy.lerp(target,advance),44)
			else:
				specimen(selected,enemy,44)
				if phase>.4:draw_circle(enemy.lerp(target,advance),5,Color("#f4ac80"),true)
		Battle.MINE:
			var mine:=Vector2(239,648)
			var blast:=clampf((phase-.45)/.45,0,1)
			for i in 2:
				var neighbor:=mine+Vector2(-55 if i==0 else 53,8 if i==0 else -6)
				specimen(Battle.JELLY,neighbor,36,1.0-.65*smoothstep(.69,.85,phase))
			if phase<.45:
				specimen(selected,mine,41)
				draw_circle(Vector2(239,689).lerp(mine,phase/.45),4,SEA,true)
			else:draw_arc(mine,5+blast*66,0,TAU,64,Color(1,.70,.37,1-blast*.85),3,false)
		Battle.CRAB:
			var start:=Vector2(144,683)
			var wall:=Vector2(66,656)
			var crab:=Vector2(220,623)
			draw_line(Vector2(65,606),Vector2(65,690),Color("#cba176"),3)
			draw_dashed_line(start,wall,SEA,1.5,5,true)
			draw_dashed_line(wall,crab,SEA,1.5,5,true)
			draw_texture_rect_region(Water.Sub,Rect2((start-Vector2(24,16)).round(),Vector2(48,32)),Water.SUB_SMALL)
			specimen(selected,crab,44)
			var ball:=start.lerp(wall,clampf(phase/.37,0,1)) if phase<.37 else wall.lerp(crab,clampf((phase-.37)/.48,0,1))
			draw_circle(ball,5,SEA,true)
