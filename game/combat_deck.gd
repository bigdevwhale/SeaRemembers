extends Control
const Type:=preload("res://game/lettering.gd")

signal return_to_port
const Battle=preload("res://game/shoal_battle.gd")
const Campaign:=preload("res://game/campaign.gd")
const Chart:=preload("res://game/sea_chart.gd")
const Water=preload("res://game/water.gd")
const DeckButton=preload("res://game/deck_button.gd")
const Cabin=preload("res://game/cabin_finish.gd")
const Story=preload("res://game/harbor_story.gd")
const Reader=preload("res://game/story_reader.gd")
const Creatures=preload("res://art/shoal.png")
const Armory=preload("res://art/armory.png")
const Modules=preload("res://art/modules.png")
const Settings=preload("res://game/settings.gd")
const Kit=preload("res://game/pixel_kit.gd")
const Backdrop=preload("res://game/backdrop.gd")
var backdrop:=Backdrop.new()
const SettingsSheet=preload("res://game/settings_panel.gd")
signal setting_changed(key:String,on:bool)
const SAVE:="user://shoal.cfg"
const RADIO_TIME:=3.6
# The instrument panel under the water. It used to start at 675; it is now 37px lower.
const PANEL_TOP:=712.0
const PANEL_BOTTOM:=852.0
const INK:=Color("#0c1829")
const GOLD:=Color("#ffc779")
const MINT:=Color("#80efd6")
const WHITE:=Color("#fff2db")
const MUTED:=Color("#a3b9c9")
const BLUE:=Color("#529fb6")
const BRASS:=Color("#a87546")
const MODULES:=["Мультизалп","Искровой шар","Ледяной шар","Шар-гарпун","Якорный шар","Отражающий щит","Форсаж реактора","Магнитная ловушка","Жгучий шар","Шар-пузырь",
	"Грозовой иней","Таран","Чумная пена","Живая леска","Кипящий лёд","Глубинная бомба",
	"Латка корпуса","Полный заряд","Трофей"]
const SHORT:=["ЗАЛП","ИСКРА","ЛЁД","ГАРПУН","ЯКОРЬ","ЩИТ","ФОРСАЖ","МАГНИТ","ЖГУЧКА","ПУЗЫРЬ","ИНЕЙ","ТАРАН","ПЕНА","ЛЕСКА","КИПЯТОК","БОМБА","ЛАТКА","ЗАРЯД","ТРОФЕЙ"]
const BENEFITS:=["Ещё один шар в каждом залпе.","После рикошета бьёт током соседа.","Попадание замедляет врага.","Пробивает рядовых врагов насквозь.","Тяжёлый шар бьёт сильнее, но летит медленнее.","На каждой стоянке щит гасит один удар.","Резонанс заряжается на 20% быстрее.","Шире днище для приёма и точного удара.","Яд жжёт врага три секунды, дозы копятся.","При первом ударе лопается на мелкие шары.",
	"Каждое попадание бьёт током и замораживает соседа.","Пробивает всю стаю насквозь с силой якоря.","Лопается на ядовитые шарики.","Пробивает врагов и бьёт током каждого.","Яд вдвое сильнее на замедленных врагах.","Взрывается при ударе и разлетается тяжёлыми осколками.",
	"Чинит одно деление корпуса прямо сейчас.","Резонанс сразу заряжен до 100%.","Плюс 500 очков к счёту моря."]
const DRAWBACKS:=["","","","","","","Удар по корпусу сжигает 20% заряда.","","","","","","","","","","","",""]
# Pairs that work together. The note appears when the partner is already installed.
const SYNERGIES:=[[1,2,"Связка с криорезонатором: лёд усиливает разряд."],[2,1,"Связка с катушкой: лёд усиливает разряд."],[3,1,"Связка с катушкой: пробой запускает дугу."],[1,3,"Связка с гарпуном: пробой запускает дугу."],[7,6,"Связка с форсажем: точный приём заряжает сильнее."],[6,7,"Связка с магнитом: точный приём заряжает сильнее."]]
const CAPS:=[4,3,3,3,3,2,3,3,3,3,1,1,1,1,1,1,99,99,99]
const NIKA_TILE:=Vector2(0,0)
const PHASE_HINTS:=["","Страж оглушён и зовёт стаю. Бейте, пока он не очнулся.","Последняя треть. После каждой атаки ждите прицельный залп."]
const REPORTS:=["Колокол отозвался. Позывной ведёт к затонувшей капсуле.","Капсула свободна. Изнутри доносятся три удара.","Почтовый буй поймал частоту пропавшего экипажа.","В окнах трамвая зажёгся свет. Фарватер впереди.","Последний катер прошёл через караван огней.","Три зеркала поймали сигнал. До маяка один переход.","Смотритель опустил заслонки. В окнах гавани загорается свет."]
var sim:=Battle.new()
var hud:=Control.new()
const regular:=Type.BODY
const bold:=Type.HUD
var pointer:=-99
var finger_x:=0.0
var anchor_x:=0.0
var checkpoint_score:=0
var checkpoint_charge:=35.0
var sound_bank
var inspected_module:=0
var menu_clock:=0.0
var reader:Reader
var seen_scenes:=0
# A short calm between waves, and whether level-up cards are being shown at the end of a wave.
const LULL:=2.6
var lull_left:=0.0
var cards_after_wave:=false
# Level-up cards earned in a lost wave are chosen before it is tried again.
var cards_before_retry:=false
var story_page:=0
# What happens after a won wave, in order: levelup, relic, prize, route, advance.
var steps:Array=[]
var route_options:Array=[]
var relic_offer:Array=[]
var event_id:=-1
var event_note:=""
# Seas whose echo has been brought up, and the run's play log for tuning.
var echoes:Dictionary={}
var wave_clock:=0.0
const Relics:=preload("res://art/relics.png")
const LOG_PATH:="user://playlog.csv"
var trial_world:=-1
const MODULE_COLORS:=[GOLD,Color("#fff07a"),Color("#9ad6ff"),Color("#7fe0ff"),Color("#ff9e6b"),Color("#c9f1ff"),Color("#e08cff"),Color("#ffd27a"),Color("#9dff6a"),Color("#ff9ff0"),
	Color("#b8f4ff"),Color("#ff7a52"),Color("#c4ff5e"),Color("#fff5b0"),Color("#7affd9"),Color("#ffb347"),
	MINT,GOLD,Color("#ffd27a")]
var offer:Array=[1,2,3]
const Base:=preload("res://game/base.gd")
var bank:=0
var archive_echo:=0.0
var base_levels:=[0,0,0,0,0]
var records:Dictionary={}
var sea_start_score:=0
var stars:Dictionary={}
var wave_hull:=5
var attempts:=0
var checkpoint_hits:=0
var checkpoint_perfect:=0
var checkpoint_catches:=0
var radio:Array=[]
var radio_age:=0.0
var shake:=0.0
var hitstop:=0.0
var hitstop_cool:=0.0
var settings_sheet:Control
const RADIO_ART:=preload("res://art/radio.png")
const ENGINE_ROOM:=preload("res://art/engine-room.webp")

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	size=Vector2(480,864)
	backdrop.show_behind_parent=true
	add_child(backdrop)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	sim.sound.connect(func(cue:String):sound_bank.play_note(cue))
	sim.fx.connect(feedback)
	archive_echo=3.0*echo_chapters()
	sim.echo_bonus=archive_echo
	if trial_world>=0:
		sim.world=trial_world
		var rating:=1+trial_world/2
		sim.levels=[mini(4,rating),mini(3,rating),mini(3,rating),0,0,0,0,0,0,0,0,0,0,0,0,0]
		begin_wave()
	else:load_run()
	rebuild()

static func read_checkpoint(c:ConfigFile)->bool:
	return c.load(SAVE)==OK or c.load(SAVE+".bak")==OK

func load_run()->void:
	var c:=ConfigFile.new()
	if not read_checkpoint(c):
		begin_wave();return
	seen_scenes=int(c.get_value("story","seen",0))
	story_page=maxi(0,int(c.get_value("story","page",0)))
	sim.world=clampi(int(c.get_value("battle","world",0)),0,Campaign.NAMES.size()-1)
	sim.rig=clampi(int(c.get_value("battle","rig",-1)),-1,3)
	sim.station=clampi(int(c.get_value("battle","site",0)),0,Campaign.last_station(sim.world))
	sim.wave=clampi(int(c.get_value("battle","wave",0)),0,2)
	sim.hull=clampi(int(c.get_value("battle","hull",5)),1,sim.MAX_HULL+2)
	sim.score=maxi(0,int(c.get_value("battle","score",0)))
	sim.spread=c.get_value("battle","spread",true)
	sim.charge=clampf(float(c.get_value("battle","charge",35)),0,100)
	for i in sim.MODULE_COUNT:sim.levels[i]=clampi(int(c.get_value("modules",str(i),0)),0,CAPS[i])
	sim.xp=float(c.get_value("run","xp",0.0));sim.run_level=int(c.get_value("run","level",0));sim.levelups=int(c.get_value("run","pending",0))
	bank=maxi(0,int(c.get_value("base","bank",0)))
	for i in Base.BUILDINGS.size():base_levels[i]=clampi(int(c.get_value("base",str(i),0)),0,Base.max_level(i))
	apply_base()
	var saved_offer=c.get_value("battle","offer",[0,1,2])
	if saved_offer is Array and saved_offer.size() in [2,3]:offer=saved_offer.map(func(v):return clampi(int(v),0,sim.MODULE_COUNT-1))
	sim.station_hits=int(c.get_value("battle","station_hits",0))
	sim.station_perfect=int(c.get_value("battle","station_perfect",0))
	sim.station_catches=int(c.get_value("battle","station_catches",0))
	stars=read_stars(c)
	records=read_records(c)
	echoes=read_echoes(c)
	sea_start_score=int(c.get_value("battle","sea_start",0))
	sim.node=clampi(int(c.get_value("route","node",0)),0,3)
	sim.tide=maxi(0,int(c.get_value("route","tide",0)))
	sim.relics=Array(c.get_value("route","relics",[])).filter(func(v):return int(v)>=0 and int(v)<sim.RELIC_COUNT).map(func(v):return int(v))
	steps=Array(c.get_value("route","steps",[]))
	route_options=Array(c.get_value("route","options",[]))
	relic_offer=Array(c.get_value("route","relic_offer",[]))
	event_id=int(c.get_value("route","event",-1))
	apply_base()
	var saved:String=c.get_value("battle","phase","live")
	if saved=="levelup" and sim.levelups>0:
		# The wave was won; its level-up cards are still waiting.
		cards_after_wave=true
		sim.phase="levelup";roll_offer()
		if steps.is_empty():
			if sim.wave==2 or (sim.station==0 and sim.wave==0):steps.append("prize")
			if routes_open():steps.append("route")
			steps.append("advance")
	elif saved=="prize":
		sim.phase=saved
		# Older saves have no steps: the route follows a station's reward.
		if steps.is_empty():steps=default_steps_after_prize()
	elif saved=="route" and not route_options.is_empty():sim.phase=saved
	elif saved=="relic" and not relic_offer.is_empty():sim.phase=saved
	elif saved=="event" and event_id>=0:sim.phase=saved
	elif saved in ["ending","arrival"]:
		sim.phase=saved
	else:begin_wave()

func save_run()->void:
	if trial_world>=0:return
	var c:=ConfigFile.new()
	c.set_value("battle","world",sim.world)
	c.set_value("battle","rig",sim.rig)
	for pair in [["site",sim.station],["wave",sim.wave],["hull",sim.hull],["score",sim.score],["charge",sim.charge],["spread",sim.spread],["phase",sim.phase]]:
		c.set_value("battle",pair[0],pair[1])
	for i in sim.MODULE_COUNT:c.set_value("modules",str(i),sim.levels[i])
	c.set_value("run","xp",sim.xp);c.set_value("run","level",sim.run_level);c.set_value("run","pending",sim.levelups)
	c.set_value("base","bank",bank)
	for i in Base.BUILDINGS.size():c.set_value("base",str(i),base_levels[i])
	c.set_value("battle","offer",offer)
	c.set_value("battle","station_hits",sim.station_hits)
	c.set_value("battle","station_perfect",sim.station_perfect)
	c.set_value("battle","station_catches",sim.station_catches)
	for key in stars:c.set_value("stars",key,stars[key])
	for key in records:c.set_value("records",key,records[key])
	c.set_value("battle","sea_start",sea_start_score)
	c.set_value("story","seen",seen_scenes)
	c.set_value("story","page",story_page)
	c.set_value("route","node",sim.node);c.set_value("route","tide",sim.tide);c.set_value("route","relics",sim.relics)
	c.set_value("route","steps",steps);c.set_value("route","options",route_options)
	c.set_value("route","relic_offer",relic_offer);c.set_value("route","event",event_id)
	for key in echoes:c.set_value("echoes",key,true)
	if c.save(SAVE+".tmp")!=OK:return
	if FileAccess.file_exists(SAVE):
		if FileAccess.file_exists(SAVE+".bak"):DirAccess.remove_absolute(SAVE+".bak")
		if DirAccess.rename_absolute(SAVE,SAVE+".bak")!=OK:return
	DirAccess.rename_absolute(SAVE+".tmp",SAVE)

# Best score earned within each sea, keyed by the sea index.
static func read_records(c:ConfigFile)->Dictionary:
	var found:={}
	if c.has_section("records"):
		for key in c.get_section_keys("records"):found[key]=maxi(0,int(c.get_value("records",key,0)))
	return found

static func read_echoes(c:ConfigFile)->Dictionary:
	var found:={}
	if c.has_section("echoes"):
		for key in c.get_section_keys("echoes"):found[key]=true
	return found

static func read_stars(c:ConfigFile)->Dictionary:
	var found:={}
	if c.has_section("stars"):
		for key in c.get_section_keys("stars"):found[key]=clampi(int(c.get_value("stars",key,0)),0,3)
	return found

# Solved archive chapters tune the sonar: each adds charge at the start of a wave.
static func echo_chapters()->int:
	var c:=ConfigFile.new()
	if c.load("user://harbor.cfg")!=OK and c.load("user://harbor.cfg.bak")!=OK:return 0
	if c.get_value("voyage","finished",false):return 7
	return clampi(int(c.get_value("voyage","station",0)),0,7)

func boss_wave()->bool:
	return sim.station==Campaign.last_station(sim.world) and sim.wave==2

func station_stars()->int:
	return 1+(1 if sim.station_hits==0 else 0)+(1 if sim.precise() else 0)

func begin_wave()->void:
	checkpoint_hits=sim.station_hits if sim.wave>0 else 0
	checkpoint_perfect=sim.station_perfect if sim.wave>0 else 0
	checkpoint_catches=sim.station_catches if sim.wave>0 else 0
	sim.start_wave()
	wave_clock=0
	wave_hull=sim.hull
	checkpoint_score=sim.score;checkpoint_charge=sim.charge
	pointer=-99
	queue_radio()
	start_music()
	save_run()

func start_music()->void:
	if sound_bank:sound_bank.play_music(sim.world,boss_wave())

func say(speaker:String,text:String,face:Variant=NIKA_TILE)->void:
	radio.append({"speaker":speaker,"text":text,"face":face})

func hint(text:String)->void:
	if text!="" and Settings.get_flag("hints"):say("НИКА",text)

func queue_radio()->void:
	radio.clear();radio_age=0
	if boss_wave():
		say(Campaign.BOSSES[sim.world].to_upper(),Campaign.BOSS_LINES[sim.world],"boss")
		var tip:String=Campaign.RULE_TIPS[Campaign.rule(sim.world)]
		hint(tip if tip!="" else sim.Fauna.BOSS_TIPS[sim.pattern()])
		if tip!="":hint(sim.Fauna.BOSS_TIPS[sim.pattern()])
		return
	if sim.world==0:
		match [sim.station,sim.wave]:
			[0,0]:hint("Ведите пальцем по воде и ловите шары днищем. Пойманный шар бьёт сильнее.")
			[0,1]:hint("Поймайте шар серединой днища — он станет золотым.")
			[0,2]:hint("При 100% коснитесь реактора: разряд гасит вражеские снаряды.")
			[1,0]:hint("Буй направляет шар в ближайшую цель.")
		if sim.has_elite():hint("В стае вожак с короной. С него падает три жемчужины.")
		if sim.wave==0 and Campaign.chatter(0,sim.station)!="":say("НИКА",Campaign.chatter(0,sim.station))
		return
	if sim.has_elite():
		hint("В стае вожак с короной. С него падает три жемчужины.")
	elif sim.station==0 and sim.wave==0:
		hint(sim.TERRAIN_TIPS[sim.terrain()])
	elif sim.wave==1:
		hint(Campaign.NIKA_LINES[(sim.world*3+sim.station)%Campaign.NIKA_LINES.size()])
	# The story goes on over the radio at the start of every station.
	if sim.wave==0:say("НИКА",Campaign.chatter(sim.world,sim.station))
	if sim.goal!=sim.Goal.NORMAL:say("НИКА",GOAL_TIPS[sim.goal])

# Cards: a fusion comes first when two ball types are maxed; new ball types need a free slot.
func roll_offer()->void:
	if sim.station==0 and sim.wave==0 and sim.world==0 and sim.run_level==0 and sim.slots_used()==0:
		offer=[sim.ARC,sim.CRYO,sim.HARPOON];return
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([sim.world,sim.station,sim.wave,sim.levels,sim.run_level])
	var fusions:=[]
	for f in sim.FUSES:
		if sim.fusable(f):fusions.append(f)
	var pool:=[]
	var free:=sim.slots_used()<sim.BALL_SLOTS
	for i in sim.BALL_TYPES:
		if sim.levels[i]>0 and sim.levels[i]<CAPS[i]:pool.append(i)
		elif sim.levels[i]==0 and free and not consumed(i):pool.append(i)
	for i in sim.PASSIVES:
		if sim.levels[i]<CAPS[i]:pool.append(i)
	# A battered hull can be patched instead of taking an upgrade.
	if sim.hull<=2 and sim.hull<sim.max_hull:pool.append(sim.PATCH)
	for i in range(pool.size()-1,0,-1):
		var j:=rng.randi_range(0,i)
		var swap=pool[i];pool[i]=pool[j];pool[j]=swap
	# One card always continues a ball type already on board, so a fusion can be built on purpose.
	var growing:=-1
	for i in sim.BALL_TYPES:
		if sim.levels[i]>0 and sim.levels[i]<CAPS[i] and (growing<0 or sim.levels[i]>sim.levels[growing]):growing=i
	if growing>=0 and fusions.is_empty():
		pool.erase(growing);pool.push_front(growing)
	offer=(fusions+pool).slice(0,3)
	# When the loadout is complete, supplies fill the remaining cards.
	for extra in ([sim.SURGE,sim.TROPHY,sim.PATCH] if sim.hull>=sim.max_hull else [sim.PATCH,sim.SURGE,sim.TROPHY]):
		if offer.size()<3 and not extra in offer:offer.append(extra)

# A ball type that went into a fusion does not come back in this sea.
func consumed(kind:int)->bool:
	for f in sim.FUSES:
		if sim.levels[f]>0 and kind in sim.FUSES[f]:return true
	return false

func feedback(kind:String)->void:
	match kind:
		"kill":
			if hitstop_cool<=0:hitstop=.035;hitstop_cool=.18
			shake=maxf(shake,1.5)
		"boss":hitstop=.22;shake=9;Settings.vibrate(120)
		"phase":
			hitstop=.16;shake=7;Settings.vibrate(70)
			radio.clear();radio_age=0
			hint(PHASE_HINTS[sim.boss_phase])
			say(Campaign.BOSSES[sim.world].to_upper(),Campaign.BOSS_VOICES[sim.world][sim.boss_phase-1],"boss")
		"hurt":shake=8;Settings.vibrate(90)
		"shield":shake=4;Settings.vibrate(30)
		"perfect":shake=maxf(shake,2);Settings.vibrate(15)
		"discharge":shake=6;Settings.vibrate(60)

func following_wave()->void:
	attempts=0
	# The hull is patched only at a station, not between waves.
	if sim.wave==2:sim.hull=mini(sim.max_hull,sim.hull+2)
	if sim.wave==2:sim.station+=1;sim.wave=0
	else:sim.wave+=1
	sim.phase="lull";lull_left=LULL;pointer=-99
	save_run();rebuild()

# Routes run between the stations of every sea after the harbor.
func routes_open()->bool:
	return trial_world<0 and sim.world>0 and sim.wave==2 and sim.station<Campaign.last_station(sim.world)

func default_steps_after_prize()->Array:
	return ["route","advance"] if routes_open() else ["advance"]

func next_step()->void:
	pointer=-99
	while not steps.is_empty():
		var step:String=steps.pop_front()
		match step:
			"levelup":
				if sim.levelups>0:
					cards_after_wave=true
					sim.phase="levelup";roll_offer();sound_bank.play_note("bell");save_run();rebuild();return
			"relic":
				roll_relics()
				if not relic_offer.is_empty():
					sim.phase="relic";sound_bank.play_note("bell");save_run();rebuild();return
			"prize":
				sim.phase="prize";roll_offer();inspected_module=0;save_run();rebuild();return
			"route":
				roll_route()
				sim.phase="route";sound_bank.play_note("ping");save_run();rebuild();return
			"advance":
				following_wave();return
	following_wave()

func roll_route()->void:
	var middle:int=sim.Course.DANGER if (sim.world+sim.station)%2==0 else sim.Course.EVENT
	route_options=[sim.Course.NORMAL,middle,sim.Course.CALM]

# The chosen course decides how the next station is sailed.
func pick_route(index:int)->void:
	if sim.phase!="route" or index<0 or index>=route_options.size():return
	sim.node=int(route_options[index])
	sound_bank.play_note("glass")
	var next:=sim.station+1
	match sim.node:
		sim.Course.CALM:
			# Quiet water: the station is passed without a fight while the crew mends the hull.
			sim.hull=mini(sim.max_hull,sim.hull+3);sim.charge=100
			sim.station=next;sim.node=sim.Course.NORMAL
			if next==Campaign.last_station(sim.world):
				sim.wave=1;steps=["advance"]
			else:
				sim.wave=2;steps=["route","advance"]
			event_note="Тихая заводь. Экипаж залатал корпус, резонанс заряжен."
			say("НИКА",event_note)
			next_step()
		sim.Course.EVENT:
			event_id=(sim.world*3+sim.station)%Campaign.EVENTS.size()
			sim.phase="event";save_run();rebuild()
		_:next_step()

func resolve_event(choice:int)->void:
	if sim.phase!="event" or event_id<0:return
	var options:Array=Campaign.EVENTS[event_id].options
	if choice<0 or choice>=options.size() or not event_allowed(choice):return
	var effect:String=options[choice][1]
	match effect:
		"pearls_for_hull":bank-=10;sim.max_hull+=1;sim.hull=mini(sim.max_hull,sim.hull+2)
		"hull_for_relic":sim.hull=maxi(1,sim.hull-1);steps.push_front("relic")
		"pearls":bank+=12
		"upgrade":
			var owned:=sim.equipped().filter(func(k):return k in sim.BALL_TYPES and sim.levels[k]<CAPS[k])
			if owned.is_empty():sim.charge=100
			else:sim.levels[owned[0]]+=1
		"echo":
			echoes[str(sim.world)]=true
		"charge":sim.charge=100
		"danger_relic":sim.node=sim.Course.DANGER
	sim.node=sim.Course.DANGER if effect=="danger_relic" else sim.Course.NORMAL
	event_note=options[choice][2]
	if event_note!="":say("НИКА",event_note)
	event_id=-1
	sound_bank.play_note("bell")
	next_step()

func event_allowed(choice:int)->bool:
	var effect:String=Campaign.EVENTS[event_id].options[choice][1]
	if effect=="pearls_for_hull":return bank>=10
	if effect=="hull_for_relic":return sim.hull>1 and sim.relics.size()<sim.RELIC_MAX
	return true

func roll_relics()->void:
	relic_offer=[]
	if sim.relics.size()>=sim.RELIC_MAX:return
	var pool:=[]
	for r in sim.RELIC_COUNT:
		if not r in sim.relics:pool.append(r)
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([sim.world,sim.station,sim.wave,sim.relics,sim.tide])
	for i in range(pool.size()-1,0,-1):
		var j:=rng.randi_range(0,i)
		var swap=pool[i];pool[i]=pool[j];pool[j]=swap
	relic_offer=pool.slice(0,3)

func take_relic(r:int)->void:
	if sim.phase!="relic" or not r in relic_offer:return
	sim.relics.append(r)
	relic_offer=[]
	apply_base()
	sound_bank.play_note("bell")
	next_step()

func won_wave()->void:
	pointer=-99
	bank+=sim.collected
	log_wave("won")
	if trial_world>=0:
		sim.phase="trial_clear";rebuild();return
	if sim.echo_saved:
		echoes[str(sim.world)]=true;sim.echo_saved=false
	if sim.wave==2:
		var key:="%d_%d"%[sim.world,sim.station]
		stars[key]=maxi(int(stars.get(key,0)),station_stars())
	var last:=sim.station==Campaign.last_station(sim.world) and sim.wave==2
	if last:
		sim.levelups=0
		route_after_wave();return
	# Level-ups earned in the wave are chosen now, in the calm, not in the middle of a fight.
	steps=[]
	if sim.levelups>0:steps.append("levelup")
	# A caught quarry, or the end of dangerous water, earns a relic.
	var danger_done:=sim.node==sim.Course.DANGER and (sim.wave==2 or (sim.wave==1 and sim.station==Campaign.last_station(sim.world)))
	if sim.relic_due or danger_done:steps.append("relic")
	if danger_done:bank+=5
	if sim.wave==2 or (sim.station==0 and sim.wave==0):steps.append("prize")
	if routes_open():steps.append("route")
	steps.append("advance")
	if sim.wave==2 or danger_done:sim.node=sim.Course.NORMAL
	next_step()

func route_after_wave()->void:
	if sim.station==Campaign.last_station(sim.world) and sim.wave==2:
		var key:=str(sim.world)
		records[key]=maxi(int(records.get(key,0)),sim.score-sea_start_score)
		sim.phase="ending";save_run();rebuild()
	else:next_step()

# Installs one level of a module by its index in MODULES (or performs a fusion).
func choose(module:int)->void:
	if not sim.phase in ["prize","levelup"]:return
	sim.install(module)
	sound_bank.play_note("bell" if sim.FUSES.has(module) else "glass")
	if sim.phase=="levelup":
		sim.levelups-=1
		if sim.levelups>0:
			roll_offer();rebuild()
		elif cards_after_wave:
			cards_after_wave=false
			next_step()
		elif cards_before_retry:
			cards_before_retry=false
			begin_wave();rebuild()
		else:
			sim.phase="live";pointer=-99;rebuild()
		return
	next_step()

# The base loadout every sea starts from, set by the port buildings.
func apply_base()->void:
	sim.max_hull=maxi(2,sim.MAX_HULL+Base.bonus(base_levels,Base.INFIRMARY)-(2 if sim.has_relic(sim.GLASS) else 0))
	sim.xp_rate=1.0+.2*Base.bonus(base_levels,Base.GARDEN)
	sim.echo_bonus=archive_echo+15.0*Base.bonus(base_levels,Base.SONAR)
	sim.hull=mini(sim.hull,sim.max_hull)

func fresh_loadout()->void:
	sim.levels=[];sim.levels.resize(sim.MODULE_COUNT);sim.levels.fill(0)
	sim.xp=0;sim.run_level=0;sim.levelups=0
	sim.relics=[];sim.node=sim.Course.NORMAL;steps=[]
	var forge:=Base.bonus(base_levels,Base.FORGE)
	if forge>=1:sim.levels[sim.ARC]=1
	if forge>=2:sim.levels[sim.MULTI]=1
	apply_base()

func inspect_module(slot:int)->void:
	if sim.phase!="prize":return
	inspected_module=slot
	menu_clock=0
	sound_bank.play_note("glass")
	queue_redraw()

func install_module()->void:
	choose(offer[inspected_module])

func _process(dt:float)->void:
	menu_clock+=dt
	queue_redraw()

func retry()->void:
	# A retry patches the hull only partly and restores the station record.
	# From the second attempt on, the crew adds one more plate and a full resonance charge.
	sim.hull=retry_hull();sim.score=checkpoint_score;sim.charge=100.0 if attempts>=1 else checkpoint_charge
	attempts+=1
	sim.station_hits=checkpoint_hits;sim.station_perfect=checkpoint_perfect;sim.station_catches=checkpoint_catches
	if sim.levelups>0 and trial_world<0:
		cards_before_retry=true
		sim.phase="levelup";roll_offer();sound_bank.play_note("bell");rebuild()
		return
	begin_wave();rebuild()

func retry_hull()->int:
	return mini(sim.max_hull,maxi(3,wave_hull)+(1 if attempts>=1 else 0))

func replay()->void:
	attempts=0
	# A finished campaign raises the tide for the next dive.
	if sim.world>=Campaign.NAMES.size()-1 and sim.phase=="ending":sim.tide+=1
	sim.world=0;sim.rig=-1
	seen_scenes=0;story_page=0
	sim.station=0;sim.wave=0;fresh_loadout();sim.score=0;sim.hull=sim.max_hull;sim.charge=35;sea_start_score=0
	begin_wave();rebuild()

func next_sea()->void:
	if sim.phase!="ending" or sim.world>=Campaign.NAMES.size()-1:return
	sim.world+=1;sim.station=0;sim.wave=0;fresh_loadout();sim.hull=sim.max_hull;sea_start_score=sim.score
	sim.phase="arrival";pointer=-99
	save_run();rebuild()

func equip_and_dive(rig:int)->void:
	if sim.phase!="arrival":return
	sim.rig=rig
	begin_wave();rebuild()

func pause_battle()->void:
	if sim.phase=="live":
		sim.phase="pause";pointer=-99;rebuild()

func open_settings()->void:
	if is_instance_valid(settings_sheet):return
	settings_sheet=SettingsSheet.new()
	settings_sheet.sound_bank=sound_bank
	settings_sheet.changed.connect(func(key:String,on:bool):setting_changed.emit(key,on);queue_redraw())
	settings_sheet.closed.connect(close_settings)
	add_child(settings_sheet)

func close_settings()->void:
	if not is_instance_valid(settings_sheet):return
	remove_child(settings_sheet);settings_sheet.queue_free();settings_sheet=null

func resume_battle()->void:
	if sim.phase=="pause":sim.phase="live";rebuild()

func toggle_pattern(fan:bool)->void:
	if sim.phase!="live":return
	sim.spread=fan;sim.shot_clock=minf(sim.shot_clock,.15)
	sound_bank.play_note("glass")

func _physics_process(dt:float)->void:
	shake=maxf(0,shake-dt*30)
	if sim.phase=="lull":
		calm(dt);return
	if sim.phase!="live":return
	hitstop_cool=maxf(0,hitstop_cool-dt)
	if hitstop>0:
		# A short freeze on heavy hits makes each kill land.
		hitstop-=dt;queue_redraw();return
	radio_age+=dt
	if not radio.is_empty() and radio_age>RADIO_TIME:
		radio.pop_front();radio_age=0
	if Input.is_key_pressed(KEY_LEFT):sim.target_x-=dt*290
	if Input.is_key_pressed(KEY_RIGHT):sim.target_x+=dt*290
	sim.target_x=clampf(sim.target_x,39,441)
	sim.tick(dt)
	wave_clock+=dt
	if sim.phase=="clear":
		# Experience left over at the end of a wave is spent at the next level-up.
		won_wave()
	elif sim.phase=="lost":log_wave("lost");pointer=-99;rebuild()
	elif sim.levelups>0 and trial_world<0 and boss_wave() and sim.stagger>0:
		# A guardian stunned between its phases is the one pause in its fight: cards earned so far come now.
		sim.phase="levelup";pointer=-99;roll_offer();sound_bank.play_note("bell");rebuild()
	queue_redraw()

# Between waves the sea is empty for a moment: the ship can still be steered, and the next shoal follows.
func calm(dt:float)->void:
	lull_left-=dt
	radio_age+=dt
	if not radio.is_empty() and radio_age>RADIO_TIME:
		radio.pop_front();radio_age=0
	if Input.is_key_pressed(KEY_LEFT):sim.target_x-=dt*290
	if Input.is_key_pressed(KEY_RIGHT):sim.target_x+=dt*290
	sim.target_x=clampf(sim.target_x,39,441)
	sim.x=move_toward(sim.x,sim.target_x,dt*520)
	for i in range(sim.sparks.size()-1,-1,-1):
		sim.sparks[i].life-=dt;sim.sparks[i].p+=sim.sparks[i].v*dt
		if sim.sparks[i].life<=0:sim.sparks.remove_at(i)
	for i in range(sim.popups.size()-1,-1,-1):
		sim.popups[i].p.y-=dt*37;sim.popups[i].life-=dt
		if sim.popups[i].life<=0:sim.popups.remove_at(i)
	if lull_left<=0:
		begin_wave();rebuild()
	queue_redraw()

func steer(pos:Vector2,id:int,down:bool)->void:
	if down:
		if pointer!=-99 or pos.y<92 or pos.y>PANEL_TOP:return
		pointer=id;finger_x=pos.x;anchor_x=sim.target_x
	elif pointer==id:pointer=-99

func slide(pos:Vector2,id:int)->void:
	if pointer==id:sim.target_x=clampf(anchor_x+(pos.x-finger_x)*1.32,39,441)

func _input(e:InputEvent)->void:
	if not sim.phase in ["live","lull"]:return
	if e is InputEventKey and sim.phase=="lull":return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE:sim.discharge()
			KEY_1:toggle_pattern(true)
			KEY_2:toggle_pattern(false)
	if e is InputEventScreenTouch:
		steer(e.position-global_position,e.index,e.pressed and not e.canceled)
	elif e is InputEventScreenDrag:slide(e.position-global_position,e.index)
	elif e is InputEventMouseButton and e.device!=InputEvent.DEVICE_ID_EMULATION and e.button_index==MOUSE_BUTTON_LEFT:
		steer(e.position-global_position,-1,e.pressed)
	elif e is InputEventMouseMotion and e.device!=InputEvent.DEVICE_ID_EMULATION:
		slide(e.position-global_position,-1)

func touch_zone(rect:Rect2,desc:String,action:Callable)->void:
	var b:=Button.new()
	b.flat=true;b.focus_mode=Control.FOCUS_NONE;b.tooltip_text=desc
	for state in ["normal","pressed","hover","focus"]:b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.position=rect.position;b.size=rect.size;b.pressed.connect(action);hud.add_child(b)

func action_button(caption:String,y:int,action:Callable,lit:=true)->void:
	var b:=DeckButton.new();b.skin(lit);b.text=caption;b.position=Vector2(53,y);b.size=Vector2(374,52)
	b.pressed.connect(action);hud.add_child(b)

func rebuild()->void:
	if is_instance_valid(reader):
		remove_child(reader);reader.queue_free();reader=null
	for n in hud.get_children():hud.remove_child(n);n.queue_free()
	var scene_id:=Story.pending(sim.station,sim.wave,sim.phase,seen_scenes,sim.world)
	if scene_id>=0:
		set_process(false)
		reader=Reader.new()
		reader.sound_bank=sound_bank;reader.chapter=scene_id;reader.page=mini(story_page,Story.BEATS[scene_id].size()-1)
		reader.page_changed.connect(func(value:int):story_page=value;save_run())
		reader.closed.connect(finish_scene.bind(scene_id))
		add_child(reader)
		queue_redraw()
		return
	set_process(sim.phase in ["prize","pause","lost","ending","trial_clear","levelup"])
	menu_clock=0
	match sim.phase:
		"trial_clear":
			action_button("Вернуться в порт",570,return_to_port.emit)
			action_button("Повторить пробный бой",637,retry,false)
		"arrival":
			var rigs:=[["Конденсатор  ·  возврат 18% заряда",0],["Трал  ·  притяжение жемчуга",1]]
			var yard:=Base.bonus(base_levels,Base.SHIPYARD)
			if yard>=1:rigs.append(["Близнецы  ·  два ствола",2])
			if yard>=2:rigs.append(["Колокол  ·  широкий точный приём",3])
			var y0:=728-58*rigs.size()
			for i in rigs.size():action_button(rigs[i][0],y0+i*58,equip_and_dive.bind(rigs[i][1]),i==0)
			action_button("В порт",y0+rigs.size()*58,return_to_port.emit,false)
		"live":
			touch_zone(Rect2(412,12,52,55),"Пауза",pause_battle)
			touch_zone(mirror(emitter_rect(0).grow(2)),"Залп веером",toggle_pattern.bind(true))
			touch_zone(mirror(emitter_rect(1).grow(2)),"Плотный залп",toggle_pattern.bind(false))
			touch_zone(mirror(Rect2(306,PANEL_TOP+20,151,PANEL_BOTTOM-PANEL_TOP-20)),"Резонанс",sim.discharge)
		"levelup":
			for i in offer.size():touch_zone(levelup_card(i),MODULES[offer[i]],choose.bind(offer[i]))
		"route":
			for i in route_options.size():touch_zone(levelup_card(i),NODE_NAMES[route_options[i]],pick_route.bind(i))
		"relic":
			for i in relic_offer.size():touch_zone(levelup_card(i),RELIC_NAMES[relic_offer[i]],take_relic.bind(relic_offer[i]))
		"event":
			var options:Array=Campaign.EVENTS[event_id].options
			for i in options.size():
				if event_allowed(i):touch_zone(event_card(i),options[i][0],resolve_event.bind(i))
		"prize":
			touch_zone(Rect2(337,99,106,46),"В порт",return_to_port.emit)
			for i in 3:touch_zone(Rect2(38+i*137,454,129,91),MODULES[offer[i]],inspect_module.bind(i))
			action_button("Установить модуль",688,install_module)
		"pause":
			action_button("Вернуться в бой",570,resume_battle)
			action_button("Настройки",637,open_settings,false)
			action_button("В порт",704,func():return_to_port.emit(),false)
		"lost":
			action_button("Повторить волну",570,retry)
			action_button("В порт",637,func():return_to_port.emit(),false)
		"ending":
			if sim.world<Campaign.NAMES.size()-1:
				action_button("Курс на "+Campaign.NAMES[sim.world+1],570,next_sea)
			else:action_button("Новый прилив  ·  враги крепче",570,replay)
			action_button("В порт",637,func():return_to_port.emit(),false)
	queue_redraw()

func finish_scene(scene_id:int)->void:
	seen_scenes|=1<<scene_id
	story_page=0
	save_run()
	rebuild()

func text_at(s:String,pos:Vector2,px:int,color:Color=WHITE,align:=HORIZONTAL_ALIGNMENT_LEFT,w:=-1,heavy:=false)->void:
	draw_string(bold if heavy else regular,pos,s,align,w,px,color)

func panel(r:Rect2,body:Color,edge:Color,cut:=8.0)->void:
	var a:=r.position
	var b:=r.end
	var pts:=PackedVector2Array([a+Vector2(cut,0),Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),b-Vector2(0,cut),b-Vector2(cut,0),Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut),a+Vector2(0,cut)])
	draw_colored_polygon(pts,body)
	pts.append(pts[0]);draw_polyline(pts,INK,5,false);draw_polyline(pts,edge,2,false)

func ring(p:Vector2,r:float,c:Color,width:=1.0)->void:
	draw_arc(p,r,0,TAU,52,c,maxf(2,width),false)

func glow(p:Vector2,r:float,c:Color)->void:
	# A flat two-step halo keeps hard pixel edges.
	draw_circle(p,r,Color(c,.07),true);draw_circle(p,r*.62,Color(c,.09),true)

func _draw()->void:
	if is_instance_valid(reader):return
	# Screen shake moves the sea and the shoal; the instrument panels stay put.
	var jolt:=Vector2(sin(menu_clock*91.0+sim.time*77.0),cos(sim.time*63.0+menu_clock*57.0))*shake
	draw_set_transform(jolt)
	# The sea painting sits behind the playfield on its own smooth layer.
	# Every station has its own painting, so the sea changes as the dive goes on.
	var scenery:=Chart.station_art(sim.world,sim.station)
	backdrop.visible=sim.world>0 or scenery!=Chart.art(0)
	if backdrop.visible:
		backdrop.position=-global_position-Vector2(12,12)+jolt
		backdrop.size=get_viewport_rect().size+Vector2(24,24)
		backdrop.show_art(scenery)
	if sim.phase=="arrival":
		draw_set_transform(Vector2.ZERO)
		draw_arrival()
		return
	# Bright sea paintings are dimmed under the playfield so the shoal reads first.
	draw_rect(Rect2(0,88,480,PANEL_TOP-82),Color("#061d30c0") if sim.world>0 else Color("#061d3098"))
	if sim.terrain()==sim.Terrain.PRISM:
		var p:=sim.prism_position()
		var shard:=PackedVector2Array([p+Vector2(0,-29),p+Vector2(22,0),p+Vector2(0,29),p+Vector2(-22,0),p+Vector2(0,-29)])
		draw_colored_polygon(shard.slice(0,4),Color("#6bcef4aa"))
		draw_polyline(shard,Color("#d5fcff"),2,false)
		draw_line(p-Vector2(0,26),p+Vector2(0,26),Color.WHITE,1,false)
		if sim.relay_glow>0:ring(p,30+(1-sim.relay_glow)*18,Color(MINT,sim.relay_glow),2)
	elif sim.terrain()==sim.Terrain.CURRENT:
		var vx:=sim.vent_position()
		draw_rect(Rect2(vx-36,180,72,370),Color("#ed813223"))
		for i in 12:
			var y:=550-fposmod(sim.time*72+i*31,370)
			var p:=Vector2(vx+sin(i*2.7+y*.018)*27,y)
			draw_line(p,p+Vector2(sim.flow()*11,-7),Color("#feb66d9e"),2,false)
	if sim.terrain()==sim.Terrain.GRAVITY:
		var vortex:=sim.prism_position()
		for i in 4:
			var start:=sim.time*1.6+i*1.4
			draw_arc(vortex,12+i*13,start,start+3.8,27,Color("#a3afff88"),2,false)
	elif sim.terrain()==sim.Terrain.NURSERY:
		var center:=sim.prism_position()
		var tint:=Color("#f5a8bd") if sim.bloom_wait<=0 else Color("#7d8999")
		for i in 5:
			var petal:=center+Vector2.from_angle(i*TAU/5.0+sim.time*.22)*11
			draw_circle(petal,8,Color(tint,.72),true)
		draw_circle(center,7,GOLD,true)
	draw_escort_tethers()
	for e in sim.enemies:draw_enemy(e)
	if sim.relay_present:
		glow(sim.relay,34+sim.relay_glow*14,MINT)
		draw_texture_rect_region(Water.Objects,Rect2((sim.relay-Vector2(27,24)).round(),Vector2(54,48)),Water.POD_ART)
		var spin:=sim.time*.9
		for i in 3:draw_arc(sim.relay,25,spin+i*TAU/3,spin+i*TAU/3+.9,13,MINT,1.8,false)
	if sim.warning_left>0 or sim.beam_left>0:
		if sim.pattern() in [1,3]:
			for e in sim.enemies:
				if e.kind!=sim.KEEPER:continue
				var aim:Vector2=e.p.direction_to(Vector2(sim.boss_lane,sim.DECK))
				for i in sim.fan_count():draw_dashed_line(e.p,e.p+aim.rotated(sim.fan_angle(i))*480,Color("#b9e8ff80"),1.4,8,true)
		else:
			for lane in sim.beam_lanes():draw_beam(lane)
	draw_goal_objects()
	draw_landing_marks()
	for p in sim.balls:draw_ball(p)
	var blink:=fmod(sim.time,.24)<.12
	for s in sim.hostile:
		var spot:Vector2=Vector2(s.p).round()
		draw_rect(Rect2(spot-Vector2(9,9),Vector2(18,18)),Color("#ff765f38" if blink else "#ff765f1c"))
		draw_texture(Kit.ball(Kit.HOSTILE,false,Color("#ff765f")),Kit.corner(spot))
	for gem in sim.pearls:
		draw_texture(Kit.ball(Kit.PEARL,false,MINT),Kit.corner(gem.p+Vector2(0,sin(sim.time*5+gem.phase)*2)))
	for arc in sim.arcs:
		if arc.blast:ring(arc.a,11+(1-arc.life/.28)*80,Color(GOLD,arc.life/.28),2)
		else:
			var mid:Vector2=arc.a.lerp(arc.b,.48)+Vector2(5,-9)
			draw_polyline(PackedVector2Array([arc.a,mid,mid+Vector2(-6,13),arc.b]),INK,5,false)
			draw_polyline(PackedVector2Array([arc.a,mid,mid+Vector2(-6,13),arc.b]),MINT,2,false)
	for s in sim.sparks:
		var grain:=3.0 if s.life>.18 else 2.0
		draw_rect(Rect2((Vector2(s.p)-Vector2(grain,grain)*.5).round(),Vector2(grain,grain)),Color(s.color,minf(1,s.life*4)))
	for p in sim.popups:
		var origin:Vector2=(p.p+Vector2(-60,-11)).round()
		var big:bool=p.text.begins_with("ФАЗА")
		draw_string_outline(bold,origin,p.text,HORIZONTAL_ALIGNMENT_CENTER,120,26 if big else 16,4,INK)
		text_at(p.text,origin,26 if big else 16,Color(p.color,clampf(p.life*3,0,1)),HORIZONTAL_ALIGNMENT_CENTER,120,true)
	draw_ship()
	if sim.sonar>0:ring(Vector2(sim.x,sim.DECK),maxf(2,(1-sim.sonar)*640),Color(MINT,sim.sonar),4)
	if sim.flash>0:draw_rect(Rect2(0,95,480,PANEL_TOP-90),Color(.98,.22,.21,sim.flash*.33))
	if sim.goal==sim.Goal.DARK and sim.phase in ["live","lull"]:draw_darkness()
	draw_set_transform(Vector2.ZERO)
	draw_top()
	draw_goal_chip()
	draw_deck()
	if sim.phase=="live" and sim.time<1.3:
		var alpha:=clampf((1.3-sim.time)*1.5,0,1)
		draw_rect(Rect2(0,566,480,46),Color(INK,.55*alpha))
		text_at("ВОЛНА  %02d"%(sim.wave+1),Vector2(0,600),28,Color(WHITE,alpha),HORIZONTAL_ALIGNMENT_CENTER,480,true)
	if sim.phase=="lull":draw_lull()
	if sim.phase in ["prize","pause","lost","ending","trial_clear"]:draw_overlay()
	if sim.phase=="levelup":draw_levelup()
	if sim.phase=="route":draw_route()
	if sim.phase=="relic":draw_relics()
	if sim.phase=="event":draw_event()

# The calm between waves names what comes next and fills a bar until the shoal arrives.
func draw_lull()->void:
	var t:=clampf(1.0-lull_left/LULL,0,1)
	var alpha:=clampf(minf(t*6,lull_left*4),0,1)
	draw_rect(Rect2(0,236,480,116),Color(INK,.62*alpha))
	var head:String=("СТАНЦИЯ  "+Campaign.STATIONS[sim.world][sim.station].to_upper()) if sim.wave==0 else "ВОЛНА ПРОЙДЕНА"
	text_at(head,Vector2(0,278),24,Color(GOLD,alpha),HORIZONTAL_ALIGNMENT_CENTER,480,true)
	var next:="Впереди страж" if sim.station==Campaign.last_station(sim.world) and sim.wave==2 else "Следующая стая  ·  волна %d из 3"%(sim.wave+1)
	var coming:=upcoming_goal()
	if coming!=sim.Goal.NORMAL:next=GOAL_NAMES[coming]+"  ·  волна %d из 3"%(sim.wave+1)
	if sim.node==sim.Course.DANGER:next="Опасные воды  ·  "+next
	text_at(next,Vector2(0,310),19,Color(WHITE,alpha),HORIZONTAL_ALIGNMENT_CENTER,480)
	draw_rect(Rect2(140,328,200,4),Color(MINT,.22*alpha))
	draw_rect(Rect2(140,328,200*t,4),Color(MINT,alpha))

func ball_sprite(kind:int,gold:bool)->Texture2D:
	if kind<0:return Kit.ball(Kit.PLAIN,gold,MINT)
	if sim.FUSES.has(kind):
		var parts:Array=sim.FUSES[kind]
		return Kit.ball(kind,gold,MODULE_COLORS[parts[0]],MODULE_COLORS[parts[1]])
	return Kit.ball(kind,gold,MODULE_COLORS[kind])

# A ball is a pixel sprite with a stepped wake. Each catch adds one step to the wake.
func draw_ball(p:Dictionary)->void:
	var kind:int=p.get("kind",-1)
	var gold:bool=p.get("gold",false)
	var col:Color=GOLD if gold else (MODULE_COLORS[kind] if kind>=0 else MINT)
	var back:Vector2=-Vector2(p.v).normalized()
	var steps:int=2+int(p.get("temper",0))
	for i in range(steps,0,-1):
		var side:=maxf(2,6-i)
		var at:Vector2=Vector2(p.p)+back*(4.0+i*5.0)
		draw_rect(Rect2((at-Vector2(side,side)*.5).round(),Vector2(side,side)),Color(col,.62-.1*i))
	draw_texture(ball_sprite(kind,gold),Kit.corner(p.p))

# Small ticks on the waterline show where each falling ball will land.
func draw_landing_marks()->void:
	for b in sim.balls:
		if b.v.y<=0 or b.p.y<sim.DECK-260:continue
		var lx:=sim.landing_x(b)
		if lx==INF:continue
		var near:=clampf(1.0-(sim.DECK-b.p.y)/260.0,0,1)
		var col:=GOLD if b.get("gold",false) else MINT
		draw_line(Vector2(lx-7,sim.DECK+30),Vector2(lx+7,sim.DECK+30),Color(col,.25+.6*near),2,false)
		draw_line(Vector2(lx,sim.DECK+24),Vector2(lx,sim.DECK+30),Color(col,.25+.6*near),2,false)

func draw_escort_tethers()->void:
	for e in sim.enemies:
		if not e.get("escort",false) or e.hp<=0:continue
		for boss in sim.enemies:
			if boss.kind==sim.KEEPER and boss.hp>0:
				draw_dashed_line(e.p,boss.p,Color("#ffd78baa"),1.6,6,true)

func draw_enemy(e:Dictionary)->void:
	var at:Vector2=(e.p+Vector2(0,sin(sim.time*2.7+e.seed)*2)).round()
	var boss:bool=e.kind==sim.KEEPER
	var elite:bool=e.get("elite",false)
	if e.windup and e.dive<1:
		draw_dashed_line(at,Vector2(e.lock_x,sim.DECK),Color("#f7b76fa0"),1.8,8,true)
	var dim:=Vector2(128,128) if boss else Vector2(64,64)
	var tex:Texture2D=Chart.art(sim.world,true) if boss else Chart.specimen_art(e.kind)
	var cell:=Chart.region(sim.world,true) if boss else Chart.specimen_rect(e.kind)
	if sim.shielded(e):ring(at,e.r+6,Color("#fce39bc7"),2.5)
	if e.get("escort",false):glow(at,34,GOLD)
	var tint:=Color("#b9e9ff") if e.slow>0 else Color.WHITE
	if boss:
		# The guardian's weakness is drawn on its body.
		match sim.rule():
			Campaign.Rule.CYCLE:
				if sim.boss_shielded():ring(at,70,Color("#fce39b"),5);tint=tint.darkened(.25)
			Campaign.Rule.EXPOSED:
				if sim.exposed>0:glow(at,82,Color("#ff8c6b"));ring(at,66,Color("#ffb08f"),3)
				else:tint=tint.darkened(.2)
			Campaign.Rule.ESCORT:
				if sim.escorts_alive():ring(at,68,Color("#ffd78b99"),2);tint=tint.darkened(.3)
	if boss and sim.stagger>0:tint=Color("#fff2b0") if fmod(sim.time,.2)<.1 else Color("#9fb4c4")
	draw_texture_rect_region(tex,Rect2(at-dim*.5,dim),cell,tint)
	if elite:
		# A pack leader wears a small crown.
		var top:=at+Vector2(-7,-dim.y*.5-6)
		draw_rect(Rect2(top+Vector2(-1,-1),Vector2(16,9)),INK)
		draw_rect(Rect2(top+Vector2(0,3),Vector2(14,4)),GOLD)
		for i in 3:draw_rect(Rect2(top+Vector2(i*6,0),Vector2(2,3)),GOLD)
		draw_rect(Rect2(top+Vector2(6,4),Vector2(2,2)),Color("#ff765f"))
	if e.lit>0:ring(at,e.r+3,Color(WHITE,e.lit*8),2.5)
	if e.slow>0:draw_arc(at,e.r+5,0,PI*1.6,22,Color("#91defa"),1.5,false)
	var bar:=42.0 if elite else 26.0
	var bar_y:=at.y+dim.y*.5-1
	if not boss and e.hp<e.max:
		draw_rect(Rect2(at.x-bar/2-1,bar_y-1,bar+2,6),INK)
		draw_rect(Rect2(at.x-bar/2,bar_y,ceilf(bar*float(e.hp)/e.max),4),GOLD if elite else sim.ink(e.kind))
	if boss:
		bar_y=at.y+dim.y*.5-8
		draw_boss_bar(e)
		var caption:String=Campaign.BOSSES[sim.world].to_upper()
		if sim.stagger>0:caption+="  ·  ОГЛУШЁН"
		elif sim.rule()==Campaign.Rule.EXPOSED and sim.exposed>0:caption+="  ·  ОТКРЫТ"
		elif sim.rule()==Campaign.Rule.CYCLE and sim.boss_shielded():caption+="  ·  ЩИТ"
		elif sim.rule()==Campaign.Rule.ESCORT and sim.escorts_alive():caption+="  ·  СВИТА"
		draw_string_outline(bold,Vector2(at.x-110,bar_y+18),caption,HORIZONTAL_ALIGNMENT_CENTER,220,14,4,INK)
		text_at(caption,Vector2(at.x-110,bar_y+18),14,GOLD,HORIZONTAL_ALIGNMENT_CENTER,220,true)

# The guardian's hull runs across the top of the water, cut into its three phases.
func draw_boss_bar(e:Dictionary)->void:
	var r:=Rect2(24,94,432,8)
	draw_rect(r.grow(2),INK)
	draw_rect(r,Color("#2a3646"))
	var tone:Color=[Color("#ffd78b"),Color("#ffac58"),Color("#ff765f")][sim.boss_phase]
	draw_rect(Rect2(r.position,Vector2(ceilf(r.size.x*clampf(float(e.hp)/e.max,0,1)),r.size.y)),tone)
	draw_rect(Rect2(r.position,Vector2(ceilf(r.size.x*clampf(float(e.hp)/e.max,0,1)),2)),tone.lightened(.4))
	for cut in [.34,.67]:draw_rect(Rect2(r.position.x+floorf(r.size.x*cut)-1,r.position.y-2,2,r.size.y+4),INK)

func draw_beam(x_pos:float)->void:
	var c:=Color("#ff97664a") if sim.warning_left>0 else Color("#ffb67bd9")
	var bottom:=sim.DECK+27
	draw_rect(Rect2(x_pos-34,110,68,bottom-110),c)
	for offset in [-34,34]:draw_line(Vector2(x_pos+offset,110),Vector2(x_pos+offset,bottom),Color.CORAL,2)

func draw_arrival()->void:
	draw_rect(Rect2(19,296,442,509),Color("#10262cf5"))
	text_at("БОРТОВОЙ ЖУРНАЛ   /   МОРЕ %02d"%(sim.world+1),Vector2(38,335),15,MINT)
	text_at(Campaign.NAMES[sim.world],Vector2(38,379),30,WHITE,HORIZONTAL_ALIGNMENT_LEFT,405,true)
	draw_multiline_string(regular,Vector2(38,416),Campaign.BRIEF[sim.world],HORIZONTAL_ALIGNMENT_LEFT,395,18,-1,WHITE)
	draw_multiline_string(regular,Vector2(38,523),Campaign.GUIDE[sim.world],HORIZONTAL_ALIGNMENT_LEFT,395,17,-1,GOLD)
	text_at("Оснастка на переход",Vector2(52,591),16,MUTED)

func draw_ship()->void:
	var p:=Vector2(sim.x,sim.DECK)
	var reach:=sim.catch_width()
	var aura:=Color(MINT,.5 if sim.invincible>0 else .19)
	draw_arc(p+Vector2(0,2),reach+4,PI+.2,TAU-.2,32,aura,2,false)
	if sim.shield_charges>0:
		draw_arc(p+Vector2(0,-4),reach+12,PI+.35,TAU-.35,32,Color("#c9f1ff"),3,false)
	var tint:=Color.WHITE
	if sim.invincible>0 and sim.flash>0:tint=Color("#ffa478")
	var ship:=Rect2((p+Vector2(-48,-40+sim.recoil*3)).round(),Vector2(96,64))
	draw_texture_rect_region(Water.Sub,ship,Water.SUB_BIG,tint)
	# The golden notch marks the sweet spot for a perfect catch.
	var sweet:=sim.perfect_width()
	draw_line(p+Vector2(-sweet,-38),p+Vector2(sweet,-38),Color(GOLD,.85),3,false)
	for i in 4:
		var d:=fposmod(sim.time*.9+i*.27,1)
		ring(p+Vector2(-37-d*24,9+sin(d*6+i)*5),1+d*2,Color(MINT,.5-d*.4))

func radio_alpha()->float:
	if radio.is_empty():return 0.0
	return clampf(minf(radio_age/.25,(RADIO_TIME-radio_age)/.35),0,1)

func draw_top()->void:
	panel(Rect2(12,9,456,79),Color("#111d30f9"),BRASS)
	var talk:=radio_alpha()
	var quiet:=1.0-talk
	if quiet>0:
		var course: String=Campaign.SHORT[sim.world].to_upper()
		if trial_world>=0:course+="   ·   ПРОБА"
		elif sim.tide>0:course+="   ·   ПРИЛИВ %d"%sim.tide
		text_at("%s   /   %02d"%[course,sim.station+1],Vector2(26,33),15,Color(GOLD,quiet),HORIZONTAL_ALIGNMENT_LEFT,300,true)
		text_at(Campaign.STATIONS[sim.world][sim.station],Vector2(26,63),23,Color(WHITE,quiet),HORIZONTAL_ALIGNMENT_LEFT,305,true)
		text_at("ВОЛНА",Vector2(333,33),15,Color(MUTED,quiet),HORIZONTAL_ALIGNMENT_LEFT,74,true)
		text_at("%d / 3"%(sim.wave+1),Vector2(332,60),20,Color(MINT,quiet),HORIZONTAL_ALIGNMENT_LEFT,-1,true)
	if talk>0:
		# Radio lines replace the station title instead of covering the shoal.
		var line:Dictionary=radio[0]
		var face:=Rect2(21,17,58,58)
		draw_rect(face.grow(2),Color(GOLD,talk))
		if line.face is String:
			var whole:=Chart.region(sim.world,true)
			draw_rect(face,Color(INK,talk))
			draw_texture_rect_region(Chart.art(sim.world,true),face,Rect2(whole.position+Vector2(35,18),face.size),Color(1,1,1,talk))
		else:
			var cell:=Vector2(RADIO_ART.get_size())*.5
			draw_texture_rect_region(RADIO_ART,face,Rect2(Vector2(line.face)*cell,cell),Color(1,1,1,talk))
		text_at(line.speaker,Vector2(90,31),14,Color(GOLD,talk),HORIZONTAL_ALIGNMENT_LEFT,300,true)
		draw_multiline_string(regular,Vector2(90,50),line.text,HORIZONTAL_ALIGNMENT_LEFT,312,16,2,Color(WHITE,talk))
	panel(Rect2(414,20,41,53),Color("#233b4d"),BLUE,5)
	for x0 in [427,436]:draw_rect(Rect2(x0,37,4,16),WHITE)
	var progress:=clampf(float(sim.wrecks)/maxi(1,sim.total),0,1)
	draw_rect(Rect2(24,78,378,3),Color("#354456"))
	draw_rect(Rect2(24,78,378*progress,3),MINT)

func lefty()->bool:
	return Settings.get_flag("lefty")

# Mirrors a panel rectangle for the left-handed layout.
func mirror(r:Rect2)->Rect2:
	return Rect2(480-r.position.x-r.size.x,r.position.y,r.size.x,r.size.y) if lefty() else r

func emitter_rect(i:int)->Rect2:
	return Rect2(25+i*129,PANEL_TOP+34,121,76)

func draw_deck()->void:
	var top:=PANEL_TOP
	panel(Rect2(12,top,456,PANEL_BOTTOM-top),Color("#101e30f7"),BRASS,11)
	var row:=top+24
	text_at("КОРПУС",Vector2(27,row+1),15,MUTED,HORIZONTAL_ALIGNMENT_LEFT,66,true)
	for i in sim.max_hull:
		draw_rect(Rect2(95+i*13,row-11,10,12),MINT if i<sim.hull else Color("#354455"))
	var tx:="СЕРИЯ ×%d"%sim.combo if sim.combo>=2 else "СЧЁТ  %05d"%sim.score
	text_at(tx,Vector2(196,row+1),15,GOLD if sim.combo>=2 else WHITE,HORIZONTAL_ALIGNMENT_LEFT,-1,true)
	var fill:=1.0-clampf(sim.shot_clock/sim.fire_interval(),0,1)
	for n in 9:
		draw_rect(Rect2(300+n*7,row-10,5,10),GOLD if n<fill*9 else Color("#374757"))
	for i in 2:
		var r:=mirror(emitter_rect(i))
		var selected:bool=sim.spread==(i==0)
		var ink:=GOLD if selected else BLUE
		panel(r,Color("#3a3536") if selected else Color("#192e40"),ink,7)
		var at:=r.position+Vector2(60,28)
		if selected:glow(at,29,GOLD)
		item_art(at+Vector2(0,sim.recoil*2 if selected else 0),i,Vector2(62,48))
		text_at("ВЕЕР" if i==0 else "ФОКУС",Vector2(r.position.x,r.end.y-8),15,WHITE,HORIZONTAL_ALIGNMENT_CENTER,121,true)
	var at:=Vector2(480-379 if lefty() else 379,top+70)
	glow(at,56,MINT if sim.charge<100 else GOLD)
	draw_circle(at,44,Color("#142d40"),true)
	ring(at,43,Color("#456079"),5)
	draw_arc(at,43,-PI*.5,-PI*.5+TAU*maxf(.001,sim.charge/100),64,GOLD if sim.charge>=100 else MINT,5,false)
	for i in 14:
		var dir:=Vector2.from_angle(i*TAU/14)
		draw_line(at+dir*48,at+dir*52,BRASS,1.6,false)
	item_art(at-Vector2(0,4),2,Vector2(70,70))
	var percentage:="%d%%"%int(sim.charge)
	draw_string_outline(bold,at+Vector2(-46,25),percentage,HORIZONTAL_ALIGNMENT_CENTER,92,17,5,INK)
	text_at(percentage,at+Vector2(-46,25),17,WHITE,HORIZONTAL_ALIGNMENT_CENTER,92,true)
	var caption:="РЕЗОНАНС"
	if sim.charge>=100:caption="УДАРНАЯ ВОЛНА" if sim.spread else "РАЗРЯД В РЯД"
	text_at(caption,Vector2(at.x-79,PANEL_BOTTOM-3),14,GOLD if sim.charge>=100 else MUTED,HORIZONTAL_ALIGNMENT_CENTER,158,true)
	# Experience bar across the panel edge, and the installed ball types as small balls.
	var bar:=Rect2(12,top-4,456,4)
	draw_rect(bar,Color("#0b1622"))
	draw_rect(Rect2(bar.position,Vector2(bar.size.x*clampf(sim.xp/sim.xp_needed(),0,1),4)),Color("#9dff6a"))
	text_at("УР %d"%(sim.run_level+1),Vector2(20,top-8),14,Color("#9dff6a"),HORIZONTAL_ALIGNMENT_LEFT,60,true)
	var x:=(480-270.0) if lefty() else 32.0
	for k in sim.equipped():
		ball_icon(Vector2(x,PANEL_BOTTOM-13),k,5);x+=18
	x+=6
	for i in sim.PASSIVES:
		for j in mini(sim.levels[i],4):
			draw_rect(Rect2(x,PANEL_BOTTOM-15,5,5),MODULE_COLORS[i]);x+=7
		if sim.levels[i]>0:x+=5

func star(center:Vector2,radius:float,color:Color,filled:=true)->void:
	var pts:=PackedVector2Array()
	for i in 10:
		var r:=radius if i%2==0 else radius*.45
		pts.append(center+Vector2.from_angle(-PI*.5+i*PI/5)*r)
	if filled:draw_colored_polygon(pts,color)
	pts.append(pts[0]);draw_polyline(pts,color,1.4,false)

func draw_stars(left:Vector2,count:int,radius:=11.0)->void:
	for i in 3:star(left+Vector2(i*radius*2.4,0),radius,GOLD if i<count else Color("#4c5f6c"),i<count)

func draw_overlay()->void:
	draw_rect(Rect2(-global_position,get_viewport_rect().size),Color("#061320df"))
	if sim.phase=="prize":
		draw_workbench()
		return
	var tint:=MINT if sim.phase=="pause" else (Color("#ff946f") if sim.phase=="lost" else GOLD)
	draw_style_box(Cabin.plate(),Rect2(24,178,432,598 if sim.phase=="pause" else 531))
	panel(Rect2(35,189,410,151),Color("#0c1e30"),Color("#3a6571"),10)
	draw_texture_rect_region(ENGINE_ROOM,Rect2(39,194,402,141),Rect2(0,30,1200,421),Color("#a8bec1"))
	var cell:=Vector2(RADIO_ART.get_size())*.5
	var tile:=Vector2.ZERO if sim.phase=="pause" else (Vector2(0,1) if sim.phase=="lost" else Vector2(1,1))
	if sim.phase=="ending" and sim.world>0:
		draw_texture_rect_region(Chart.art(sim.world,true),Rect2(45,200,128,128),Chart.region(sim.world,true))
	else:draw_texture_rect_region(RADIO_ART,Rect2(44,198,130,132),Rect2(tile*cell,cell))
	var center:=Vector2(312,265)
	draw_circle(center,58,Color("#081d29ed"),true)
	for r in [29,50]:ring(center,r,Color("#3e5b68"),2)
	var sweep:=Vector2.from_angle(menu_clock*.65)
	draw_line(center,center+sweep*51,Color(tint,.75),2,false)
	for i in Campaign.STATIONS[sim.world].size():
		var phase_angle:float=PI+i*PI/Campaign.last_station(sim.world)
		draw_circle(center+Vector2.from_angle(phase_angle)*50,3,tint if i<=sim.station else BRASS,true)
	text_at("%d м"%Campaign.DEPTHS[sim.world][sim.station],Vector2(250,289),17,WHITE,HORIZONTAL_ALIGNMENT_CENTER,124,true)
	var caption: String={"pause":"Пауза","lost":"Корпус повреждён","ending":Campaign.VICTORIES[sim.world],"trial_clear":"Пробный бой пройден"}[sim.phase]
	text_at(Campaign.STATIONS[sim.world][sim.station].to_upper(),Vector2(47,375),14,tint)
	if sim.phase=="ending":draw_stars(Vector2(372,370),int(stars.get("%d_%d"%[sim.world,sim.station],1)),9)
	text_at(caption,Vector2(46,419),31,WHITE,HORIZONTAL_ALIGNMENT_LEFT,388,true)
	var info:="Волна %d из 3    •    Счёт %d"%[sim.wave+1,sim.score]
	if sim.phase=="trial_clear":info="Счёт за пробу: %d. Основное погружение ждёт в порту."%sim.score
	if sim.phase=="lost":info="Уходите с отмеченной полосы. Повтор начнётся с этой волны, корпус залатан до %d%s."%[retry_hull()," и резонанс заряжен" if attempts>=1 else ""]
	if sim.phase=="ending":
		info=REPORTS[6]+" Брат Ники отвечает по радио." if sim.world==0 else Campaign.LOGS[sim.world][sim.station]
		info+="\nЗа море: %d    •    Рекорд: %d"%[sim.score-sea_start_score,int(records.get(str(sim.world),0))]
	draw_multiline_string(regular,Vector2(48,457),info,HORIZONTAL_ALIGNMENT_LEFT,380,17,-1,MUTED)
	if sim.phase=="ending":return
	text_at("КОРПУС",Vector2(50,529),13,MUTED)
	for i in sim.max_hull:draw_rect(Rect2(123+i*28,517,22,12),tint if i<sim.hull else Color("#375064"))

func draw_workbench()->void:
	var module:int=offer[inspected_module]
	var color:Color=MODULE_COLORS[module]
	draw_style_box(Cabin.plate(),Rect2(20,93,440,662))
	text_at("ТРОФЕЙ   /   ВОЛНА %d"%(sim.wave+1),Vector2(40,130),14,GOLD)
	draw_style_box(Cabin.plate(),Rect2(341,102,96,39))
	text_at("В порт",Vector2(341,128),16,WHITE,HORIZONTAL_ALIGNMENT_CENTER,96,true)
	text_at("Мастерская",Vector2(38,180),32,WHITE,HORIZONTAL_ALIGNMENT_LEFT,270,true)
	if sim.wave==2:
		var earned:int=stars.get("%d_%d"%[sim.world,sim.station],0)
		draw_stars(Vector2(318,166),earned,10)
	var report:String="Сонар поднял контейнер. Выберите модуль для батискафа." if sim.station==0 and sim.wave==0 else REPORTS[sim.station]
	if sim.world>0:report=Campaign.LOGS[sim.world][sim.station]
	draw_multiline_string(regular,Vector2(40,210),report,HORIZONTAL_ALIGNMENT_LEFT,398,16,-1,MUTED)
	panel(Rect2(36,256,408,181),Color("#0b1c2a"),Color("#3b6472"),8)
	draw_texture_rect_region(ENGINE_ROOM,Rect2(40,261,400,171),Rect2(0,36,1200,513),Color("#91a3a9"))
	panel(Rect2(222,292,204,115),Color("#0a202bdb"),Color("#789390"),12)
	var origin:=Vector2(133,345+sin(menu_clock*2)*3)
	draw_circle(origin,65,Color("#0a202bc9"),true)
	glow(origin,74,color)
	ring(origin,65,Color(color,.27),2)
	module_art(origin,module,Vector2(118,118))
	draw_sample(module,Vector2(241,350),color)
	for i in 3:
		var x0:=38+i*137
		var m:int=offer[i]
		var accent:Color=MODULE_COLORS[m] if inspected_module==i else BLUE.darkened(.4)
		draw_style_box(Cabin.plate(false,Color.WHITE if inspected_module==i else Color("#b9c9c8")),Rect2(x0,454,129,91))
		if inspected_module==i:draw_line(Vector2(x0+38,539),Vector2(x0+91,539),accent,2,false)
		module_art(Vector2(x0+64,487),m,Vector2(54,54))
		text_at(SHORT[m],Vector2(x0,531),14,WHITE,HORIZONTAL_ALIGNMENT_CENTER,129,true)
		if sim.levels[m]>0 and m<sim.PATCH:text_at("УР.%d"%(sim.levels[m]+1),Vector2(x0+82,472),11,MODULE_COLORS[m],HORIZONTAL_ALIGNMENT_RIGHT,40,true)
	text_at(MODULES[module],Vector2(41,590),24,WHITE,HORIZONTAL_ALIGNMENT_LEFT,320,true)
	if module<sim.PATCH:text_at("УР. %d"%int(sim.levels[module]+1),Vector2(352,587),14,color,HORIZONTAL_ALIGNMENT_RIGHT,84,true)
	var y:=619.0
	var benefit:String=BENEFITS[module]
	if sim.FUSES.has(module):benefit=SHORT[sim.FUSES[module][0]]+" + "+SHORT[sim.FUSES[module][1]]+": "+benefit
	draw_multiline_string(regular,Vector2(42,y),benefit,HORIZONTAL_ALIGNMENT_LEFT,396,17,2,MUTED)
	y+=24*mini(2,regular.get_multiline_string_size(benefit,HORIZONTAL_ALIGNMENT_LEFT,396,17).y/regular.get_height(17))
	if DRAWBACKS[module]!="":
		text_at("Цена: "+DRAWBACKS[module],Vector2(42,y),16,Color("#ff9e8a"),HORIZONTAL_ALIGNMENT_LEFT,396)
		y+=23
	for pair in SYNERGIES:
		if pair[0]==module and sim.levels[pair[1]]>0 and y<670:
			text_at(pair[2],Vector2(42,y),16,GOLD,HORIZONTAL_ALIGNMENT_LEFT,396)
			y+=23

# A short looping demonstration of what the inspected module does.
func draw_sample(module:int,origin:Vector2,color:Color)->void:
	var t:=fmod(menu_clock*.78,1.0)
	var dest:=origin+Vector2(126,0)
	var tile:=Vector2(Creatures.get_size())*.5
	match module:
		0:
			for i in 3:
				var dir:=Vector2.from_angle((i-1)*.25)
				var point:=origin+dir*(15+t*143)
				draw_line(point-dir*17,point,Color(color,.55),3,false)
				draw_circle(point,5,color,true)
		1:
			draw_texture_rect_region(Creatures,Rect2((dest-Vector2(16,16)).round(),Vector2(32,32)),Rect2(Vector2.ZERO,tile))
			var corner:=origin+Vector2(42,-30)
			var p:=origin.lerp(corner,t*2) if t<.5 else corner.lerp(dest,(t-.5)*2)
			draw_dashed_line(origin,corner,Color(color,.35),1,4,true)
			draw_dashed_line(corner,dest,Color(color,.35),1,4,true)
			draw_circle(p,4,color,true)
			if t>.75:
				draw_polyline(PackedVector2Array([p,p+Vector2(5,-11),dest,dest+Vector2(16,12),dest+Vector2(12,21),dest+Vector2(34,30)]),color,2.5,false)
		2:
			draw_texture_rect_region(Creatures,Rect2((dest-Vector2(16,16)).round(),Vector2(32,32)),Rect2(Vector2.ZERO,tile))
			draw_circle(origin.lerp(dest,minf(1,t*1.6)),4,color,true)
			if t>.58:
				ring(dest,20+(t-.58)*28,color,2)
				for i in 6:
					var ray:=Vector2.from_angle(i*TAU/6)
					draw_line(dest+ray*9,dest+ray*24,color,2,false)
		3:
			# The harpoon passes through two creatures in a row.
			for i in 2:
				var at:=origin+Vector2(62+i*56,0)
				draw_texture_rect_region(Creatures,Rect2((at-Vector2(16,16)).round(),Vector2(32,32)),Rect2(Vector2(i,0)*tile,tile),Color(1,1,1,1.0-.6*smoothstep(.3+i*.3,.45+i*.3,t)))
			var p:=origin.lerp(origin+Vector2(170,0),t)
			draw_line(p-Vector2(20,0),p,color,3,false)
			draw_colored_polygon(PackedVector2Array([p+Vector2(8,0),p+Vector2(-2,-5),p+Vector2(-2,5)]),color)
		4:
			draw_texture_rect_region(Creatures,Rect2((dest-Vector2(16,16)).round(),Vector2(32,32)),Rect2(Vector2(1,1)*tile,tile))
			var p:=origin.lerp(dest,minf(1,t*1.25))
			glow(p,18,color);draw_circle(p,9,color,true)
			if t>.8:ring(dest,14+(t-.8)*120,Color(color,1.0-(t-.8)*5),3)
		5:
			var sub:=origin+Vector2(60,22)
			draw_texture_rect_region(Water.Sub,Rect2((sub-Vector2(24,16)).round(),Vector2(48,32)),Water.SUB_SMALL)
			draw_arc(sub+Vector2(0,-4),36,PI+.3,TAU-.3,24,color,3,false)
			var shot:=(origin+Vector2(60,-70)).lerp(sub+Vector2(0,-40),minf(1,t*1.4))
			if t<.72:draw_circle(shot,5,Color("#ff765f"),true)
			else:ring(sub+Vector2(0,-40),6+(t-.72)*60,Color(color,1.0-(t-.72)*3.5),2)
		6:
			var gauge:=origin+Vector2(80,0)
			ring(gauge,34,Color("#456079"),5)
			draw_arc(gauge,34,-PI*.5,-PI*.5+TAU*t,40,color,5,false)
			text_at("+20%",gauge+Vector2(-30,6),15,WHITE,HORIZONTAL_ALIGNMENT_CENTER,60,true)
		7:
			var sub:=origin+Vector2(80,30)
			draw_texture_rect_region(Water.Sub,Rect2((sub-Vector2(24,16)).round(),Vector2(48,32)),Water.SUB_SMALL)
			for i in 3:
				var start:=origin+Vector2(20+i*58,-60)
				var p:=start.lerp(sub+Vector2(0,-10),fmod(t+i*.2,1.0))
				draw_colored_polygon(PackedVector2Array([p+Vector2(0,-6),p+Vector2(5,0),p+Vector2(0,6),p+Vector2(-5,0)]),color)
		_:
			# New ball types and fusions: the ball flies in and shows its effect on contact.
			draw_texture_rect_region(Creatures,Rect2((dest-Vector2(16,16)).round(),Vector2(32,32)),Rect2(Vector2(1,0)*tile,tile))
			var p:=origin.lerp(dest,minf(1,t*1.5))
			if t<.66:ball_icon(p,module,7)
			else:
				var k:=(t-.66)*3
				var parts:Array=sim.FUSES.get(module,[module])
				if sim.BUBBLE in parts:
					for i in 3:
						var dir:=Vector2.from_angle(-PI*.5+(i-1)*.7)
						draw_circle(dest+dir*(20+k*50),4,color,true)
				if sim.VENOM in parts:
					for i in 5:draw_circle(dest+Vector2.from_angle(i*1.3+k*2)*(10+k*14),5-k*2,Color("#9dff6a",1-k),true)
				if sim.CRYO in parts:ring(dest,20+k*10,Color("#9ad6ff",1-k),3)
				if sim.ARC in parts:draw_polyline(PackedVector2Array([dest,dest+Vector2(14,-10),dest+Vector2(22,6),dest+Vector2(40,-4)]),Color("#fff07a",1-k),2.5,false)
				if sim.HEAVY in parts:ring(dest,14+k*40,Color(color,1-k),4)
				if sim.HARPOON in parts:draw_line(dest-Vector2(30,0),dest+Vector2(30+k*60,0),color,3,false)

func levelup_card(i:int)->Rect2:
	return Rect2(36,262+i*134,408,120)

func card_tag(m:int)->String:
	if sim.FUSES.has(m):return "СЛИЯНИЕ"
	if m in sim.SUPPLIES:return "ПРИПАСЫ"
	if sim.levels[m]==0:return "НОВЫЙ ШАР" if m in sim.BALL_TYPES else "НОВОЕ УСТРОЙСТВО"
	return "УР. %d"%(sim.levels[m]+1)

func draw_levelup()->void:
	draw_rect(Rect2(-global_position,get_viewport_rect().size),Color("#04101cd8"))
	text_at("УРОВЕНЬ %d"%(sim.run_level-sim.levelups+2),Vector2(0,196),38,GOLD,HORIZONTAL_ALIGNMENT_CENTER,480,true)
	text_at("Выберите улучшение  ·  слотов шаров %d / %d"%[sim.slots_used(),sim.BALL_SLOTS],Vector2(0,232),15,MUTED,HORIZONTAL_ALIGNMENT_CENTER,480)
	for i in offer.size():
		var m:int=offer[i]
		var r:=levelup_card(i)
		var color:Color=MODULE_COLORS[m]
		var fusion:=sim.FUSES.has(m)
		panel(r,Color("#2a2433") if fusion else Color("#13283a"),color if fusion else BRASS,8)
		var at:=r.position+Vector2(58,60+sin(menu_clock*2+i)*2)
		glow(at,42,color)
		module_art(at,m,Vector2(76,76))
		text_at(card_tag(m),r.position+Vector2(112,30),12,color,HORIZONTAL_ALIGNMENT_LEFT,280,true)
		text_at(MODULES[m],r.position+Vector2(112,58),21,WHITE,HORIZONTAL_ALIGNMENT_LEFT,284,true)
		var info:String=BENEFITS[m]
		if fusion:info=SHORT[sim.FUSES[m][0]]+" + "+SHORT[sim.FUSES[m][1]]+": "+info
		draw_multiline_string(regular,r.position+Vector2(112,82),info,HORIZONTAL_ALIGNMENT_LEFT,284,15,-1,MUTED)

func item_art(at:Vector2,slot:int,dim:Vector2)->void:
	var half:=Vector2(Armory.get_size())*.5
	draw_texture_rect_region(Armory,Rect2(at-dim*.5,dim),Rect2(Vector2(slot%2,slot/2)*half,half))

# Supplies are drawn from the instrument panel's own parts: hull plates, the reactor and a star.
func supply_art(at:Vector2,module:int,dim:Vector2)->void:
	var unit:=maxf(2,floorf(dim.x/12.0))
	match module:
		sim.PATCH:
			for i in 3:
				var plate:=Rect2((at+Vector2((i-1)*unit*3.6-unit*1.5,-unit*2)).round(),Vector2(unit*3,unit*4))
				draw_rect(plate.grow(2),INK);draw_rect(plate,MINT if i<2 else GOLD)
			draw_rect(Rect2((at+Vector2(unit*3.1,-unit*.5)).round(),Vector2(unit*2,unit)),INK)
			draw_rect(Rect2((at+Vector2(unit*3.6,-unit)).round(),Vector2(unit,unit*2)),INK)
		sim.SURGE:item_art(at,2,dim)
		_:
			star(at,dim.x*.42,INK);star(at,dim.x*.34,GOLD)

# Multi-volley and cryo keep their original armory art; the rest come from the module sheet.
const MODULE_CELLS:=[-1,0,-3,1,2,3,4,5]
func module_art(at:Vector2,module:int,dim:Vector2)->void:
	if module in sim.SUPPLIES:
		supply_art(at,module,dim);return
	if module>=MODULE_CELLS.size():
		ball_icon(at,module,dim.x*.36);return
	var cell:int=MODULE_CELLS[module]
	if module==0:item_art(at,0,dim);return
	if module==2:item_art(at,3,dim);return
	var span:=Vector2(Modules.get_size())/Vector2(3,2)
	draw_texture_rect_region(Modules,Rect2(at-dim*.5,dim),Rect2(Vector2(cell%3,cell/3)*span,span))

# New ball types and fusions: a glowing ball with the colours of its parts.
func ball_icon(at:Vector2,module:int,radius:float)->void:
	var times:=maxi(1,roundi(radius/5.0))
	var side:=Vector2.ONE*Kit.SIZE*times
	draw_texture_rect(ball_sprite(module,false),Rect2(Kit.corner(at,times),side),false)


# ---- Goals, routes, relics and events -------------------------------------------------------

const GOAL_NAMES:=["","Спасение","Выстоять","Охота","Конвой","Тёмная вода"]
const GOAL_TIPS:=["",
	"В воде тонет капсула с эхом. Толкайте её шарами вверх, пока не всплывёт.",
	"Стая идёт без конца. Продержитесь тридцать секунд.",
	"Вожак уходит. Догоните его, пока он не скрылся, и он оставит реликвию.",
	"Стая бьёт по бую. Сберегите его до конца волны — он починит корпус.",
	"Здесь темно. Видно только то, что освещает сонар. Очки вдвое."]
const NODE_NAMES:=["Стая","Опасные воды","Тихая заводь","Встреча"]
const NODE_INFO:=["Обычная стоянка: три волны и мастерская.",
	"Враги крепче и их больше. В конце — реликвия и 5 жемчуга.",
	"Стоянка без боя: корпус +3, резонанс 100%. Без мастерской и звёзд.",
	"Кто-то ждёт в воде. Выбор с последствиями, потом обычная стоянка."]
const NODE_COLORS:=[MINT,Color("#ff8a6b"),Color("#9ad6ff"),GOLD]
const RELIC_NAMES:=["Трезубец","Стеклянный шлем","Немой колокол","Камертон","Жемчужная кольчуга","Цепная молния","Глубинный пульс","Метка охотника"]
const RELIC_INFO:=["Точный приём делит шар на три.",
	"Все шары бьют на 1,5 сильнее.",
	"Сонар стреляет реже, зато закалка от приёма вдвое сильнее.",
	"Каждый упущенный шар заряжает резонанс на 4%.",
	"Жемчуг падает чаще, корпус чинится каждые 3 жемчужины.",
	"Добитый враг бьёт молнией ближайшего.",
	"Резонанс выпускает веер из восьми шаров.",
	"По вожакам и стражам +35% урона."]
const RELIC_COST:=["","Корпус меньше на 2 деления.","","","","","","По обычной стае −10% урона."]

func upcoming_goal()->int:
	var keep_w:=sim.wave
	var g:int=sim.goal_for()
	sim.wave=keep_w
	return g

func event_card(i:int)->Rect2:
	return Rect2(36,420+i*112,408,98)

func node_glyph(at:Vector2,n:int,color:Color)->void:
	glow(at,40,color)
	match n:
		0:
			for i in 3:draw_texture(Kit.ball(Kit.PLAIN,false,MINT),Kit.corner(at+Vector2((i-1)*18,(i%2)*10-5)))
		1:
			draw_colored_polygon(PackedVector2Array([at+Vector2(0,-26),at+Vector2(24,18),at+Vector2(-24,18)]),Color(color,.85))
			draw_rect(Rect2(at+Vector2(-3,-10),Vector2(6,16)),INK);draw_rect(Rect2(at+Vector2(-3,10),Vector2(6,5)),INK)
		2:
			for i in 3:draw_arc(at+Vector2(0,8),10+i*9,PI*1.15,PI*1.85,12,Color(color,1-.25*i),3,false)
			draw_rect(Rect2(at+Vector2(-14,10),Vector2(28,4)),color)
		3:
			draw_circle(at,16,Color(color,.9),true);draw_circle(at,9,INK,true)
			draw_rect(Rect2(at+Vector2(-2,-24),Vector2(4,10)),color)

func draw_choice_card(r:Rect2,accent:Color,tag:String,title:String,info:String,cost:String,i:int)->void:
	panel(r,Color("#13283a"),accent,8)
	text_at(tag,r.position+Vector2(112,30),12,accent,HORIZONTAL_ALIGNMENT_LEFT,280,true)
	text_at(title,r.position+Vector2(112,58),21,WHITE,HORIZONTAL_ALIGNMENT_LEFT,284,true)
	draw_multiline_string(regular,r.position+Vector2(112,82),info,HORIZONTAL_ALIGNMENT_LEFT,284,15,2,MUTED)
	if cost!="":text_at(cost,r.position+Vector2(112,r.size.y-10),13,Color("#ff8a6b"),HORIZONTAL_ALIGNMENT_LEFT,284,true)

func draw_route()->void:
	draw_rect(Rect2(-global_position,get_viewport_rect().size),Color("#04101cd8"))
	text_at("КУРС",Vector2(0,196),38,GOLD,HORIZONTAL_ALIGNMENT_CENTER,480,true)
	var next:=mini(sim.station+1,Campaign.last_station(sim.world))
	text_at("Как идти к стоянке «%s»"%Campaign.STATIONS[sim.world][next],Vector2(0,232),15,MUTED,HORIZONTAL_ALIGNMENT_CENTER,480)
	for i in route_options.size():
		var n:int=route_options[i]
		var r:=levelup_card(i)
		var info:String=NODE_INFO[n]
		if n==sim.Course.CALM and next==Campaign.last_station(sim.world):info="Без двух волн: корпус +3, резонанс 100%, сразу к стражу."
		if n==sim.Course.DANGER and next==Campaign.last_station(sim.world):info="Две трудные волны перед стражем. За них — реликвия и 5 жемчуга."
		draw_choice_card(r,NODE_COLORS[n],"ПУТЬ",NODE_NAMES[n],info,"",i)
		node_glyph(r.position+Vector2(58,60+sin(menu_clock*2+i)*2),n,NODE_COLORS[n])

func relic_icon(at:Vector2,r:int,dim:float)->void:
	var cell:=Vector2(Relics.get_size())/Vector2(4,2)
	draw_texture_rect_region(Relics,Rect2(at-Vector2(dim,dim)*.5,Vector2(dim,dim)),Rect2(Vector2(r%4,r/4)*cell,cell))

func draw_relics()->void:
	draw_rect(Rect2(-global_position,get_viewport_rect().size),Color("#04101cd8"))
	text_at("РЕЛИКВИЯ",Vector2(0,196),38,GOLD,HORIZONTAL_ALIGNMENT_CENTER,480,true)
	text_at("Меняет бой до конца моря  ·  реликвий %d / %d"%[sim.relics.size(),sim.RELIC_MAX],Vector2(0,232),15,MUTED,HORIZONTAL_ALIGNMENT_CENTER,480)
	for i in relic_offer.size():
		var r:int=relic_offer[i]
		var card:=levelup_card(i)
		draw_choice_card(card,GOLD,"РЕДКАЯ НАХОДКА",RELIC_NAMES[r],RELIC_INFO[r],RELIC_COST[r],i)
		var at:=card.position+Vector2(58,60+sin(menu_clock*2+i)*2)
		glow(at,42,GOLD)
		relic_icon(at,r,80)

func draw_event()->void:
	draw_rect(Rect2(-global_position,get_viewport_rect().size),Color("#04101ce6"))
	var e:Dictionary=Campaign.EVENTS[event_id]
	text_at("ВСТРЕЧА",Vector2(0,170),15,GOLD,HORIZONTAL_ALIGNMENT_CENTER,480,true)
	text_at(e.title,Vector2(0,212),32,WHITE,HORIZONTAL_ALIGNMENT_CENTER,480,true)
	draw_multiline_string(regular,Vector2(44,256),e.text,HORIZONTAL_ALIGNMENT_LEFT,392,18,-1,MUTED)
	for i in e.options.size():
		var r:=event_card(i)
		var ok:=event_allowed(i)
		panel(r,Color("#13283a") if ok else Color("#0d1a26"),GOLD if ok else Color("#3a4656"),8)
		text_at(e.options[i][0],r.position+Vector2(22,38),20,WHITE if ok else MUTED,HORIZONTAL_ALIGNMENT_LEFT,364,true)
		var why:String=e.options[i][3]
		if not ok:why="Не хватает: "+("10 жемчуга" if e.options[i][1]=="pearls_for_hull" else "корпуса или места для реликвии")
		draw_multiline_string(regular,r.position+Vector2(22,64),why,HORIZONTAL_ALIGNMENT_LEFT,364,15,2,MUTED)

func draw_goal_objects()->void:
	if not sim.capsule.is_empty() and sim.capsule.state=="sinking":
		var c:Vector2=Vector2(sim.capsule.p).round()
		glow(c,36,Color("#ffe7a3"))
		draw_texture_rect_region(Water.Objects,Rect2(c-Vector2(27,24),Vector2(54,48)),Water.POD_ART)
		for i in sim.RESCUE_HITS:
			draw_rect(Rect2(c+Vector2(-27+i*8,30),Vector2(6,4)),GOLD if i<sim.capsule.hits else Color("#33475a"))
	if sim.buoy.get("hp",0)>0:
		var b:=Vector2(sim.buoy.x,sim.BUOY_Y).round()
		glow(b,28,MINT)
		draw_rect(Rect2(b-Vector2(12,10),Vector2(24,20)),Color("#c8743e"))
		draw_rect(Rect2(b-Vector2(12,2),Vector2(24,5)),WHITE)
		draw_rect(Rect2(b-Vector2(3,22),Vector2(6,12)),BRASS)
		draw_rect(Rect2(b-Vector2(4,28),Vector2(8,6)),GOLD if fmod(sim.time,1.0)<.5 else Color("#7a5a2a"))
		for i in 3:draw_rect(Rect2(b+Vector2(-13+i*10,14),Vector2(7,4)),MINT if i<sim.buoy.hp else Color("#33475a"))
	for e in sim.enemies:
		if e.get("quarry",false) and e.hp>0:
			var p:Vector2=Vector2(e.p).round()
			var spin:=sim.time*2.0
			for i in 4:draw_arc(p,float(e.r)+14,spin+i*PI*.5,spin+i*PI*.5+.6,6,Color("#ff8a6b"),2,false)

func draw_darkness()->void:
	# Dark water: only the sonar's light shows the sea.
	var lights:=[Vector2(sim.x,sim.DECK)]
	for b in sim.balls:
		if lights.size()>=20:break
		lights.append(Vector2(b.p))
	var cell:=16.0
	for gy in range(int(sim.TOP)-12,int(sim.DECK)+24,int(cell)):
		for gx in range(0,480,int(cell)):
			var center:=Vector2(gx+cell*.5,gy+cell*.5)
			var lit:=0.0
			for l in lights:
				var d:float=center.distance_to(l)
				lit=maxf(lit,1.0-d/(150.0 if l==lights[0] else 92.0))
			var shade:=clampf(.86-lit*1.2,0,.86)
			if shade>0:draw_rect(Rect2(gx,gy,cell,cell),Color(0.01,0.04,0.08,shade))

func draw_goal_chip()->void:
	if sim.phase!="live":return
	# Relics ride along the top right, under the guardian's bar.
	for i in sim.relics.size():relic_icon(Vector2(448-i*28,124),sim.relics[i],24)
	if sim.goal==sim.Goal.NORMAL:return
	var label:String=GOAL_NAMES[sim.goal].to_upper()
	var tone:=GOLD
	match sim.goal:
		sim.Goal.RESCUE:label+="  %d / %d"%[sim.capsule.get("hits",0),sim.RESCUE_HITS]
		sim.Goal.SURVIVAL:label+="  0:%02d"%ceili(maxf(0,sim.survive_left))
		sim.Goal.HUNT:label+="  0:%02d"%ceili(maxf(0,sim.hunt_left))
		sim.Goal.CONVOY:label+="  %d / 3"%sim.buoy.get("hp",0)
	if sim.goal_result=="won":label=GOAL_NAMES[sim.goal].to_upper()+"  ✓";tone=MINT
	elif sim.goal_result=="lost":label=GOAL_NAMES[sim.goal].to_upper()+"  ✗";tone=Color("#ff8a6b")
	var r:=Rect2(150,92,180,24)
	draw_rect(r,Color(INK,.82))
	draw_rect(Rect2(r.position,Vector2(r.size.x,2)),tone)
	text_at(label,r.position+Vector2(0,18),14,tone,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,true)

# One line per finished wave, kept on the device for tuning: when, where, how long and how it went.
func log_wave(result:String)->void:
	if trial_world>=0:return
	var fresh:=not FileAccess.file_exists(LOG_PATH)
	var f:=FileAccess.open(LOG_PATH,FileAccess.READ_WRITE if not fresh else FileAccess.WRITE)
	if f==null:return
	if fresh:f.store_line("time,world,station,wave,goal,goal_result,node,tide,result,seconds,hull,catches,perfect,level,relics")
	f.seek_end()
	f.store_line("%s,%d,%d,%d,%s,%s,%d,%d,%s,%.1f,%d,%d,%d,%d,%s"%[Time.get_datetime_string_from_system(),sim.world,sim.station,sim.wave,GOAL_NAMES[sim.goal] if sim.goal>0 else "Стая",sim.goal_result,sim.node,sim.tide,result,wave_clock,sim.hull,sim.station_catches,sim.station_perfect,sim.run_level,"|".join(sim.relics.map(func(r):return str(r)))])
	f.close()
