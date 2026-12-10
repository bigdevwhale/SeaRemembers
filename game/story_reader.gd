extends Control

signal closed
signal page_changed(page:int)

const Story:=preload("res://game/harbor_story.gd")
const Type:=preload("res://game/lettering.gd")
const Key:=preload("res://game/deck_button.gd")
const Pictures:=preload("res://art/dives.webp")
const DeepStories:=preload("res://art/deep-stories.webp")
const Tram:=preload("res://art/tram-interior.webp")
const Ticket:=preload("res://art/passage-ticket.webp")
const INK:=Color("#342a24")
const VERMILION:=Color("#813f2e")
const DIALOGUE:=Rect2(77,591,347,145)
const CREAM:=Color("#fff0cf")
const GOLD:=Color("#ffd48e")
const MINT:=Color("#a3e2d4")
var sound_bank
var from_port:=false
# Caption of the last page's button when the scene leads somewhere else than the journal or the results.
var finale:=""
var unlocked:=0
var chapter:=-1
var page:=0
var age:=0.0
var cue_index:=0
var turn_direction:=0
const CUES:=[["glass","glass","bell"],["lock","lock","ping"],["bell","glass"],["wave","bell"],["glass","lock","bell"],["wave","glass","glass"]]
const CUE_TIMES:=[.18,.49,.98]
var controls:=Control.new()
var scroll:=0.0
var press_y:=0.0
var dragged:=false
var scenes:={}
const LIST_TOP:=199.0
const HEADER:=192.0
const book:=Type.BOOK
const body:=Type.PROSE

func _ready()->void:
	size=Vector2(480,864)
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	controls.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(controls)
	build_controls()

func _process(dt:float)->void:
	age+=dt
	if chapter>=0:
		var cues:Array=CUES[chapter%CUES.size()]
		if page==0 and cue_index<cues.size() and age>=CUE_TIMES[cue_index]:
			sound_bank.play_note(cues[cue_index])
			cue_index+=1
		queue_redraw()

func button(id:String,caption:String,rect:Rect2,callback:Callable,lit:=false)->void:
	var key:=Key.new()
	key.name=id
	key.skin(lit)
	key.text=caption
	key.position=rect.position
	key.size=rect.size
	key.pressed.connect(callback)
	controls.add_child(key)

func story_button(id:String,caption:String,rect:Rect2,callback:Callable,forward:=false)->void:
	var key:=Button.new()
	key.name=id
	key.text=caption
	key.position=rect.position
	key.size=rect.size
	key.add_theme_font_override("font",Type.HUD if forward else body)
	key.add_theme_font_size_override("font_size",17)
	for state in ["normal","hover","pressed","focus"]:
		var plate:=StyleBoxFlat.new()
		plate.bg_color=Color("#234449") if state in ["hover","pressed"] else Color("#112a30ee")
		plate.border_color=GOLD if state=="focus" else Color("#a5885c")
		plate.border_width_bottom=2
		plate.corner_radius_top_left=13 if forward else 3
		plate.corner_radius_bottom_right=13 if forward else 3
		plate.content_margin_left=8
		plate.content_margin_right=8
		key.add_theme_stylebox_override(state,plate)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		key.add_theme_color_override(state,CREAM)
	key.pressed.connect(callback)
	controls.add_child(key)

func build_controls()->void:
	for key in controls.get_children():
		controls.remove_child(key)
		key.queue_free()
	if chapter<0:
		button("Close","‹  В порт",Rect2(18,14,120,48),back)
		for i in range(unlocked+1):
			var hit:=Button.new()
			hit.name="Entry%d"%i
			hit.flat=true
			hit.focus_mode=Control.FOCUS_NONE
			for state in ["normal","hover","pressed","focus"]:
				hit.add_theme_stylebox_override(state,StyleBoxEmpty.new())
			hit.tooltip_text=Story.TITLES[i]
			var bounds:=entry_rect(i)
			hit.position=bounds.position
			hit.size=bounds.size
			hit.pressed.connect(open_entry.bind(i))
			hit.mouse_filter=Control.MOUSE_FILTER_PASS
			controls.add_child(hit)
		place_entries()
	else:
		button("Exit","‹  В журнал" if from_port else "Пропустить  ›",Rect2(318,14,144,48),back)
		if page>0:story_button("Previous","‹   Назад",Rect2(25,774,113,55),turn.bind(-1))
		var title:="Дальше"
		if page==Story.BEATS[chapter].size()-1:
			title="В журнал" if from_port else ("Итог погружения" if chapter>=3 else "К трофею")
			if finale!="":title=finale
		story_button("Next",title+"    ›",Rect2(238,774,216,55),turn.bind(1),true)
	queue_redraw()

func max_scroll()->float:
	var rows:=ceili(Story.TITLES.size()/2.0)
	return maxf(0,LIST_TOP+rows*213.0+24-get_viewport_rect().size.y+global_position.y)

func place_entries()->void:
	for i in range(unlocked+1):
		var hit:=controls.get_node_or_null("Entry%d"%i)
		if hit==null:continue
		var r:=entry_rect(i)
		hit.position=r.position
		# Entries under the header are not tappable, so the back button stays reachable.
		hit.visible=r.position.y>=HEADER-40

func scroll_by(dy:float)->void:
	var before:=scroll
	scroll=clampf(scroll+dy,0,max_scroll())
	if scroll!=before:
		place_entries();queue_redraw()

func _input(e:InputEvent)->void:
	if chapter>=0 or not is_visible_in_tree():return
	if e is InputEventScreenTouch and e.pressed:
		press_y=e.position.y;dragged=false
	elif e is InputEventScreenDrag:
		if absf(e.position.y-press_y)>12:dragged=true
		scroll_by(-e.relative.y)
	elif e is InputEventMouseButton and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN and e.pressed:scroll_by(60)
		elif e.button_index==MOUSE_BUTTON_WHEEL_UP and e.pressed:scroll_by(-60)
		elif e.button_index==MOUSE_BUTTON_LEFT and e.pressed:press_y=e.position.y;dragged=false
	elif e is InputEventMouseMotion and e.device!=InputEvent.DEVICE_ID_EMULATION and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
		if absf(e.position.y-press_y)>12:dragged=true
		scroll_by(-e.relative.y)

func open_entry(index:int)->void:
	if dragged:
		dragged=false;return
	chapter=index
	page=0
	turn_direction=0
	age=0
	cue_index=0
	build_controls()

func turn(direction:int)->void:
	if page+direction>=Story.BEATS[chapter].size():
		back()
		return
	page=clampi(page+direction,0,Story.BEATS[chapter].size()-1)
	turn_direction=direction
	age=0
	cue_index=0
	sound_bank.play_note("glass")
	page_changed.emit(page)
	build_controls()

func back()->void:
	if from_port and chapter>=0:
		chapter=-1
		build_controls()
	else:closed.emit()

func scene_art(index:int)->Texture2D:
	if not scenes.has(index):
		var path:="res://art/journal/journal-%02d.webp"%index
		scenes[index]=load(path) if ResourceLoader.exists(path) else null
	return scenes[index]

func painting(index:int,rect:Rect2,zoom:float,tint:=Color.WHITE)->void:
	if index>=6 or scene_art(index)!=null:
		var art:=scene_art(index)
		var source:=Rect2(Vector2.ZERO,Vector2(art.get_size())) if art!=null else Rect2()
		if art==null:
			# Until a scene has its own picture, its sea stands in for it.
			var chart=load("res://game/sea_chart.gd")
			if index<6:return
			art=chart.art(index-3);source=chart.region(index-3)
		var crop:=rect.size*minf(source.size.x/rect.size.x,source.size.y/rect.size.y)/zoom
		draw_texture_rect_region(art,rect,Rect2(source.position+(source.size-crop)*Vector2(.5,.42),crop),tint)
		return
	if index==2:
		var whole:=Vector2(Tram.get_size())
		var crop:=rect.size*minf(whole.x/rect.size.x,whole.y/rect.size.y)/zoom
		draw_texture_rect_region(Tram,rect,Rect2((whole-crop)*Vector2(.5,.46),crop),tint)
		return
	var atlas:=Pictures if index<4 else DeepStories
	var cell:=Vector2(atlas.get_size())/Vector2(2,2 if index<4 else 1)
	var src_size:=rect.size*minf(cell.x/rect.size.x,cell.y/rect.size.y)/zoom
	var local_center:=cell*.5
	if zoom>1.0:local_center.y-=minf((cell.y-src_size.y)*.45,12)
	var pos:=Vector2(index%2,floori(index/2.0) if index<4 else 0)*cell+local_center-src_size*.5
	draw_texture_rect_region(atlas,rect,Rect2(pos,src_size),tint)

func entry_rect(index:int)->Rect2:
	return Rect2(22+222*(index%2),LIST_TOP+213*floori(index/2.0)-scroll,214,200)

static func dialogue_size(line:String)->int:
	for px in range(24,18,-1):
		if body.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,DIALOGUE.size.x,px).y<=DIALOGUE.size.y:
			return px
	return 18

func shade(rect:Rect2,top:Color,bottom:Color)->void:
	draw_polygon(PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]),PackedColorArray([top,top,bottom,bottom]))

func draw_ticket()->void:
	var beat:Array=Story.BEATS[chapter][page]
	var travel:=pow(1.0-clampf(age/.20,0,1),3)*turn_direction
	draw_set_transform(Vector2(24*travel,0))
	var paper:=Rect2(15,525,450,233)
	draw_texture_rect(Ticket,Rect2(paper.position+Vector2(1,5),paper.size),false,Color("#060f14a0"))
	draw_texture_rect(Ticket,paper,false)
	draw_string(Type.HUD,Vector2(77,576),str(beat[0]).to_upper(),HORIZONTAL_ALIGNMENT_LEFT,225,16,VERMILION)
	# Page marks end at the ticket's right edge and close up when a scene is long.
	var count:int=Story.BEATS[chapter].size()
	var gap:=15.0 if count<=4 else 11.0
	for i in count:
		var p:=Vector2(417-(count-1-i)*gap,570)
		draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),VERMILION,false,1)
		if i<=page:draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),VERMILION)
	var px:=dialogue_size(beat[1])
	var baseline:=DIALOGUE.position+Vector2(0,body.get_ascent(px))
	draw_multiline_string(body,baseline,beat[1],HORIZONTAL_ALIGNMENT_LEFT,DIALOGUE.size.x,px,-1,INK)
	draw_set_transform(Vector2.ZERO)

func _draw()->void:
	var screen:=Rect2(-global_position,get_viewport_rect().size)
	draw_rect(screen,Color("#08191c"))
	if chapter<0:
		for i in Story.TITLES.size():
			var r:=entry_rect(i)
			if r.end.y<HEADER-10 or r.position.y>screen.end.y:continue
			var available:=i<=unlocked
			draw_rect(r,Color("#1a3136") if available else Color("#14272c"))
			var thumb:=Rect2(r.position,Vector2(r.size.x,97))
			painting(i,thumb,1.02 if available else 1.85,Color.WHITE if available else Color("#515d61"))
			if not available:
				var lock:=thumb.end-Vector2(20,18)
				draw_circle(lock,13,Color("#102229"))
				draw_arc(lock,5,PI,TAU,15,MINT,1.5,false)
				draw_rect(Rect2(lock-Vector2(6,0),Vector2(12,7)),MINT)
			draw_string(Type.HUD,r.position+Vector2(12,119),"ЗАПИСЬ  %02d"%(i+1),HORIZONTAL_ALIGNMENT_LEFT,191,12,GOLD)
			draw_string(book,r.position+Vector2(12,148),Story.TITLES[i] if available else "Закрытая запись",HORIZONTAL_ALIGNMENT_LEFT,191,19,CREAM)
			draw_multiline_string(body,r.position+Vector2(12,171),Story.LOCATIONS[i] if available else Story.HINTS[i],HORIZONTAL_ALIGNMENT_LEFT,191,17,-1,MINT)
		# The header covers entries scrolled under it.
		draw_rect(Rect2(screen.position,Vector2(screen.size.x,HEADER-screen.position.y)),Color("#08191c"))
		shade(Rect2(screen.position.x,HEADER,screen.size.x,14),Color("#08191c"),Color("#08191c00"))
		draw_string(book,Vector2(32,147),"Судовой журнал",HORIZONTAL_ALIGNMENT_LEFT,417,39,CREAM)
		draw_string(body,Vector2(35,181),"Записи Ники  ·  Открыто %d из %d"%[unlocked+1,Story.TITLES.size()],HORIZONTAL_ALIGNMENT_LEFT,402,18,MINT)
		var limit:=max_scroll()
		if limit>0:
			var track:=Rect2(468,LIST_TOP,3,screen.end.y-LIST_TOP-16)
			draw_rect(track,Color("#1d3a40"))
			var span:=track.size.y*track.size.y/(track.size.y+limit)
			draw_rect(Rect2(track.position.x,track.position.y+(track.size.y-span)*scroll/limit,3,span),MINT)
		return
	var image_rect:=Rect2(screen.position,Vector2(screen.size.x,660-screen.position.y))
	var zoom:=1.0+.018*(1-exp(-age*.25))+(page%3)*.008
	var plate:=Story.plate(chapter,page)
	if plate!="":
		if not scenes.has(plate):scenes[plate]=load("res://art/journal/%s.webp"%plate)
		var art:Texture2D=scenes[plate]
		var whole:=Vector2(art.get_size())
		var crop:=image_rect.size*minf(whole.x/image_rect.size.x,whole.y/image_rect.size.y)/zoom
		draw_texture_rect_region(art,image_rect,Rect2((whole-crop)*Vector2(.5,.42),crop))
	else:painting(chapter,image_rect,zoom)
	shade(Rect2(screen.position.x,354,screen.size.x,306),Color("#08191c00"),Color("#08191c"))
	draw_string_outline(Type.HUD,Vector2(25,465),Story.place(chapter,page).to_upper(),HORIZONTAL_ALIGNMENT_LEFT,430,14,3,Color("#192b2d"))
	draw_string(Type.HUD,Vector2(25,465),Story.place(chapter,page).to_upper(),HORIZONTAL_ALIGNMENT_LEFT,430,14,GOLD)
	draw_string_outline(book,Vector2(23,507),Story.TITLES[chapter],HORIZONTAL_ALIGNMENT_LEFT,436,39,4,Color("#19272b"))
	draw_string(book,Vector2(23,507),Story.TITLES[chapter],HORIZONTAL_ALIGNMENT_LEFT,436,39,CREAM)
	draw_ticket()
