extends Control
const Type:=preload("res://game/lettering.gd")

signal leave
signal resume_course
signal trial(world:int,station:int,wave:int)
const Campaign:=preload("res://game/campaign.gd")
const Water:=preload("res://game/water.gd")
const Key:=preload("res://game/deck_button.gd")
const Seas:=preload("res://art/deep-seas.webp")
const Keepers:=preload("res://art/deep-keepers.webp")
const Fauna:=preload("res://game/fauna.gd")
const Regional:=preload("res://art/regional-fauna.webp")
const Waters:=preload("res://art/regional-waters.webp")
const Guardians:=preload("res://art/regional-guardians.webp")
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
var met:Dictionary={}
const book:=Type.TITLE

static func art(world:int,boss:=false)->Texture2D:
	if world==0:return Water.Objects if boss else Water.Painting
	if world>=3:return Guardians if boss else Waters
	return Keepers if boss else Seas

static func region(world:int,boss:=false)->Rect2:
	var total:=Vector2(art(world,boss).get_size())
	if world==0:return Water.KEEPER_ART if boss else Rect2(Vector2.ZERO,total)
	if world>=3:return tile(art(world,boss),world,5,4)
	if boss:
		# The transparent gutter between the two silhouettes sits left of the midpoint.
		return Rect2(0,0,550,total.y) if world==Campaign.SHELF else Rect2(550,0,total.x-550,total.y)
	var half:=Vector2(total.x*.5,total.y)
	return Rect2(Vector2((world-1)*half.x,0),half)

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
	var image_area:=Rect2(23,154,434,158 if fauna_open else 278)
	var source:=region(selected)
	var crop:=image_area.size*minf(source.size.x/image_area.size.x,source.size.y/image_area.size.y)
	source=Rect2(source.get_center()-crop*.5,crop)
	draw_texture_rect_region(art(selected),image_area,source)
	if fauna_open:
		draw_fauna(font)
		return
	draw_string(book,Vector2(23,483),Campaign.NAMES[selected],HORIZONTAL_ALIGNMENT_LEFT,437,33,CREAM)
	var status:="Текущий курс"
	if selected<current or (selected==current and completed):status="Пройдено"
	elif selected>current:status="Предыдущее море · "+str(Campaign.SHORT[selected-1])
	if records.has(str(selected)):status+="   ·   Рекорд %d"%int(records[str(selected)])
	draw_string(font,Vector2(25,512),status,HORIZONTAL_ALIGNMENT_LEFT,430,16,GOLD)
	draw_multiline_string(font,Vector2(25,547),Campaign.BRIEF[selected],HORIZONTAL_ALIGNMENT_LEFT,428,17,-1,CREAM)
	var names:Array=Campaign.STATIONS[selected]
	for i in names.size():
		var p:=Vector2(39+i*402.0/(names.size()-1),656)
		if i<names.size()-1:draw_line(p,p+Vector2(402.0/(names.size()-1),0),Color("#6b8781"),1.5)
		draw_circle(p,5,GOLD if selected<current or (selected==current and i<=site) else Color("#738681"),true)
		var earned:int=stars.get("%d_%d"%[selected,i],0)
		for k in earned:
			var c:=p+Vector2((k-1)*9,-14)
			var pts:=PackedVector2Array()
			for j in 10:pts.append(c+Vector2.from_angle(-PI*.5+j*PI/5)*(3.6 if j%2==0 else 1.6))
			draw_colored_polygon(pts,GOLD)
	draw_texture_rect_region(art(selected,true),Rect2(22,675,91,88),region(selected,true))
	draw_string(font,Vector2(126,702),"СТРАЖ МОРЯ",HORIZONTAL_ALIGNMENT_LEFT,319,13,MINT)
	draw_string(book,Vector2(125,742),Campaign.BOSSES[selected],HORIZONTAL_ALIGNMENT_LEFT,320,29,CREAM)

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
		draw_texture_rect_region(specimen_art(kind),Rect2(24,y+1,70,70),specimen_rect(kind),Color.WHITE if seen else Color("#0a1618"))
		draw_string(book,Vector2(104,y+23),Fauna.title(kind) if seen else "Неизвестный вид",HORIZONTAL_ALIGNMENT_LEFT,345,21,CREAM if seen else Color("#8fa3a0"))
		draw_multiline_string(font,Vector2(104,y+47),Fauna.tip(kind) if seen else "Встретится дальше по курсу.",HORIZONTAL_ALIGNMENT_LEFT,344,15,2,MINT if seen else Color("#6f8783"))
