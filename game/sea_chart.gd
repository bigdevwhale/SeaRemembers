extends Control
const Type:=preload("res://game/lettering.gd")

signal leave
signal resume_course
signal trial(world:int,station:int,wave:int)
const Campaign:=preload("res://game/campaign.gd")
const Water:=preload("res://game/water.gd")
const Key:=preload("res://game/deck_button.gd")
const Fauna:=preload("res://game/fauna.gd")
const Regional:=preload("res://art/fauna.png")
const Guardians:=preload("res://art/guardians.png")
const Battle:=preload("res://game/shoal_battle.gd")
const Backdrop:=preload("res://game/backdrop.gd")
const WATERS:=["Открытая вода","Ледяная линза","Горячее течение","Буй-наводчик","Жемчужный бутон","Водоворот"]
const WEAKNESS:=["Уязвим всегда","Бить рикошетом","Открыт после резонанса","Щит гаснет по циклу","Сначала свита"]
static var seas:Dictionary={}
var picture:=Backdrop.new()
const Common:=preload("res://art/shoal.png")
const PAGE_SIZE:=4
const CREAM:=Color("#fff2db")
const MINT:=Color("#9de0ce")
const GOLD:=Color("#ffc488")
var current:=0
var site:=0
var selected:=0
var completed:=false
var tabs:Array[Button]=[]
var previous:Button
var following:Button
var mode:Button
var prev_site:Button
var next_site:Button
var fauna_open:=false
var inspected_site:=0
var go:Button
var stars:Dictionary={}
var records:Dictionary={}
# Seas whose echo was brought up from a rescued capsule.
var echoes:Dictionary={}
var met:Dictionary={}
const book:=Type.TITLE

# Sprites are stored at the size they are drawn: 64px for the shoal, 128px for guardians.
# Sprites are stored at the size they are drawn: 64px for the shoal, 128px for guardians.
# Every sea has its own painting; only a few stay loaded.
static func art(world:int,boss:=false)->Texture2D:
	if boss:return Guardians
	if world==0:return Water.Painting
	if not seas.has(world):
		if seas.size()>=3:seas.clear()
		seas[world]=load("res://art/seas/sea-%02d.webp"%world)
	return seas[world]

# Every station after the first has its own painting of the same sea; only two stay loaded.
static var station_paintings:={}

static func station_art(world:int,station:int)->Texture2D:
	var path:="res://art/seas/sea-%02d-%d.webp"%[world,station]
	if station<=0 or not ResourceLoader.exists(path):return art(world)
	if not station_paintings.has(path):
		if station_paintings.size()>=2:station_paintings.clear()
		station_paintings[path]=load(path)
	return station_paintings[path]

static func region(world:int,boss:=false)->Rect2:
	if boss:return tile(Guardians,world,5,4)
	return Rect2(Vector2.ZERO,art(world).get_size())

static func tile(sheet:Texture2D,index:int,columns:int,rows:int)->Rect2:
	var cell:=Vector2(sheet.get_size())/Vector2(columns,rows)
	return Rect2(Vector2(index%columns,index/columns)*cell,cell)

static func specimen_art(kind:int)->Texture2D:
	return Regional if kind>=Fauna.FIRST else Common

static func specimen_rect(kind:int)->Rect2:
	return tile(Regional,kind-Fauna.FIRST,5,4) if kind>=Fauna.FIRST else tile(Common,kind,2,2)

func _ready()->void:
	size=Vector2(480,864)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	met=Fauna.known(current,Campaign.STATIONS)
	add_child(picture)
	add_key("‹  В порт",Rect2(18,14,120,48),leave.emit)
	previous=add_key("‹",Rect2(20,88,45,52),page_by.bind(-1))
	following=add_key("›",Rect2(415,88,45,52),page_by.bind(1))
	for i in PAGE_SIZE:
		tabs.append(add_key("",Rect2(71+i*86,88,81,52),select_slot.bind(i)))
	mode=add_key("",Rect2(275,14,183,48),toggle_fauna)
	prev_site=add_key("‹",Rect2(23,386,45,46),step_site.bind(-1))
	next_site=add_key("›",Rect2(412,386,45,46),step_site.bind(1))
	go=add_key("",Rect2(23,784,434,62),launch,true)
	select(current)

func add_key(caption:String,r:Rect2,callback:Callable,lit:=false)->Button:
	var key:=Key.new()
	key.skin(lit);key.text=caption;key.position=r.position;key.size=r.size
	key.pressed.connect(callback);add_child(key)
	return key

func page_by(direction:int)->void:
	select(clampi(selected+direction*PAGE_SIZE,0,Campaign.NAMES.size()-1))

func select_slot(slot:int)->void:
	select((selected/PAGE_SIZE)*PAGE_SIZE+slot)

func toggle_fauna()->void:
	fauna_open=not fauna_open
	refresh()

func step_site(direction:int)->void:
	inspected_site=clampi(inspected_site+direction,0,Campaign.last_station(selected))
	refresh()

func select(which:int)->void:
	selected=which
	inspected_site=site if selected==current else 0
	refresh()

func refresh()->void:
	var start: int=(selected/PAGE_SIZE)*PAGE_SIZE
	for i in tabs.size():
		tabs[i].text=Campaign.SHORT[start+i]
		tabs[i].tooltip_text=Campaign.NAMES[start+i]
		tabs[i].modulate=Color.WHITE if start+i==selected else Color("#a5b6b5")
	previous.disabled=start==0
	following.disabled=start+PAGE_SIZE>=Campaign.NAMES.size()
	mode.text="О море" if fauna_open else "Обитатели"
	prev_site.visible=fauna_open
	next_site.visible=fauna_open
	prev_site.disabled=inspected_site==0
	next_site.disabled=inspected_site==Campaign.last_station(selected)
	if fauna_open:
		go.text="Бой со стражем" if inspected_site==Campaign.last_station(selected) else "Испытать стаю"
	else:go.text="Продолжить погружение" if current==selected else "Пробный бой"
	queue_redraw()

func launch()->void:
	if fauna_open:
		trial.emit(selected,inspected_site,2 if inspected_site==Campaign.last_station(selected) else 0)
	elif selected==current:resume_course.emit()
	else:trial.emit(selected,0,0)

func _draw()->void:
	var font:=Type.BODY
	draw_rect(Rect2(-global_position,get_viewport_rect().size),Color("#10262c"))
	draw_string(font,Vector2(25,82),"МОРСКОЙ АТЛАС   /   МОРЕ %02d ИЗ %02d   /   ВИДОВ %d ИЗ %d"%[selected+1,Campaign.NAMES.size(),met.size(),Fauna.FIRST-1+Fauna.SPECIES.size()],HORIZONTAL_ALIGNMENT_LEFT,430,13,MINT)
	draw_rect(Rect2(75+(selected%PAGE_SIZE)*86,139,73,3),GOLD)
	var image_area:=Rect2(23,154,434,158 if fauna_open else 268)
	picture.position=image_area.position;picture.size=image_area.size
	picture.anchor=Vector2(.5,.3)
	picture.show_art(art(selected),region(selected))
	picture.queue_redraw()
	draw_rect(image_area.grow(2),Color("#0a1a1f"),false,2)
	if fauna_open:
		draw_fauna(font)
		return
	draw_string(book,Vector2(23,462),Campaign.NAMES[selected],HORIZONTAL_ALIGNMENT_LEFT,437,33,CREAM)
	var status:="Текущий курс"
	if selected<current or (selected==current and completed):status="Пройдено"
	elif selected>current:status="Предыдущее море · "+str(Campaign.SHORT[selected-1])
	if records.has(str(selected)):status+="   ·   Рекорд %d"%int(records[str(selected)])
	draw_string(font,Vector2(25,489),status,HORIZONTAL_ALIGNMENT_LEFT,430,16,GOLD)
	if echoes.has(str(selected)):
		# A rescued echo replaces the briefing: a voice from the night of the flood.
		draw_string(font,Vector2(25,489),"ЭХО МОРЯ",HORIZONTAL_ALIGNMENT_RIGHT,430,14,MINT)
		draw_multiline_string(font,Vector2(25,518),Campaign.ECHOES[selected],HORIZONTAL_ALIGNMENT_LEFT,428,17,3,GOLD)
	else:draw_multiline_string(font,Vector2(25,518),Campaign.BRIEF[selected],HORIZONTAL_ALIGNMENT_LEFT,428,17,3,CREAM)
	# Two plates name what makes this sea different: its water and its guardian's weakness.
	var names:Array=Campaign.STATIONS[selected]
	var earned_total:=0
	for i in names.size():earned_total+=int(stars.get("%d_%d"%[selected,i],0))
	var facts:=[["ВОДА",WATERS[Battle.TERRAIN[selected]]],["СЛАБОСТЬ СТРАЖА",WEAKNESS[Campaign.rule(selected)]]]
	for i in 2:
		var plate:=Rect2(23+i*221,590,213,54)
		draw_rect(plate,Color("#16323a"))
		draw_rect(plate,Color("#3d6068"),false,2)
		draw_rect(Rect2(plate.position,Vector2(4,plate.size.y)),GOLD if i==1 else MINT)
		draw_string(font,plate.position+Vector2(14,20),facts[i][0],HORIZONTAL_ALIGNMENT_LEFT,195,13,MINT)
		draw_string(Type.HUD,plate.position+Vector2(14,43),facts[i][1],HORIZONTAL_ALIGNMENT_LEFT,195,17,CREAM)
	for i in names.size():
		var p:=Vector2(39+i*402.0/(names.size()-1),682)
		if i<names.size()-1:draw_line(p,p+Vector2(402.0/(names.size()-1),0),Color("#6b8781"),2)
		var reached:bool=selected<current or (selected==current and i<=site)
		draw_rect(Rect2(p-Vector2(6,6),Vector2(12,12)),Color("#0a1a1f"))
		draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),GOLD if reached else Color("#738681"))
		var earned:int=stars.get("%d_%d"%[selected,i],0)
		for k in earned:
			var c:=p+Vector2((k-1)*9,-15)
			var pts:=PackedVector2Array()
			for j in 10:pts.append(c+Vector2.from_angle(-PI*.5+j*PI/5)*(4.0 if j%2==0 else 1.8))
			draw_colored_polygon(pts,GOLD)
	draw_texture_rect_region(art(selected,true),Rect2(24,704,64,64),region(selected,true))
	draw_string(font,Vector2(102,728),"СТРАЖ МОРЯ",HORIZONTAL_ALIGNMENT_LEFT,200,14,MINT)
	draw_string(book,Vector2(101,760),Campaign.BOSSES[selected],HORIZONTAL_ALIGNMENT_LEFT,250,27,CREAM)
	draw_string(font,Vector2(340,728),"ЗВЁЗДЫ",HORIZONTAL_ALIGNMENT_RIGHT,116,14,MINT)
	draw_string(book,Vector2(340,760),"%d / %d"%[earned_total,names.size()*3],HORIZONTAL_ALIGNMENT_RIGHT,116,27,GOLD if earned_total>0 else Color("#8fa3a0"))

func draw_fauna(font:Font)->void:
	draw_string(book,Vector2(24,353),Campaign.NAMES[selected],HORIZONTAL_ALIGNMENT_LEFT,435,30,CREAM)
	draw_string(font,Vector2(25,379),"СОСТАВ СТАИ   /   СТАНЦИЯ %02d"%(inspected_site+1),HORIZONTAL_ALIGNMENT_LEFT,430,13,MINT)
	draw_string(book,Vector2(74,417),Campaign.STATIONS[selected][inspected_site],HORIZONTAL_ALIGNMENT_CENTER,332,21,CREAM)
	var pool:=Fauna.roster(selected,inspected_site)
	for i in pool.size():
		var kind:int=pool[i]
		var y:=440+i*83
		var seen:bool=met.has(kind)
		# Species not met yet stay as silhouettes until the course reaches them.
		draw_texture_rect_region(specimen_art(kind),Rect2(27,y+4,64,64),specimen_rect(kind),Color.WHITE if seen else Color("#0a1618"))
		draw_string(book,Vector2(104,y+23),Fauna.title(kind) if seen else "Неизвестный вид",HORIZONTAL_ALIGNMENT_LEFT,345,21,CREAM if seen else Color("#8fa3a0"))
		draw_multiline_string(font,Vector2(104,y+47),Fauna.tip(kind) if seen else "Встретится дальше по курсу.",HORIZONTAL_ALIGNMENT_LEFT,344,15,2,MINT if seen else Color("#6f8783"))
