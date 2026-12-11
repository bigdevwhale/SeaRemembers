extends RefCounted

signal sound(cue:String)
# Feedback cues for the view: kill, boss, hurt, shield, perfect, discharge.
signal fx(kind:String)
const Campaign:=preload("res://game/campaign.gd")

const Fauna:=preload("res://game/fauna.gd")

enum Terrain { OPEN, PRISM, CURRENT, RELAY, NURSERY, GRAVITY }
const TERRAIN:=[Terrain.OPEN,Terrain.PRISM,Terrain.CURRENT,Terrain.NURSERY,Terrain.RELAY,Terrain.GRAVITY,Terrain.NURSERY,Terrain.CURRENT,Terrain.PRISM,Terrain.RELAY,Terrain.GRAVITY,Terrain.RELAY,Terrain.NURSERY,Terrain.CURRENT,Terrain.GRAVITY,Terrain.NURSERY,Terrain.RELAY,Terrain.PRISM,Terrain.CURRENT,Terrain.GRAVITY]
const TERRAIN_TIPS:=["","Линза расщепляет шар надвое.","Течение загибает траекторию шара.","Буй ведёт шар к ближайшей цели.","Попадите в бутон, чтобы добыть жемчуг.","Водоворот притягивает пролетающие шары."]
var bloom_wait:=0.0

func terrain()->int:
	return TERRAIN[world]

const LEFT:=19.0
const RIGHT:=461.0
const TOP:=103.0
const DECK:=668.0
const MAX_HULL:=5
const MODULE_COUNT:=19
const MULTI:=0
const ARC:=1
const CRYO:=2
const HARPOON:=3
const HEAVY:=4
const SHIELD:=5
const OVERDRIVE:=6
const MAGNET:=7
# Ball types: each ball in a volley carries one of them.
const VENOM:=8
const BUBBLE:=9
# Fusions: two ball types at level 3 merge into one ball and free a slot.
const STORM_ICE:=10
const RAM:=11
const PLAGUE:=12
const LINE:=13
const SCALD:=14
const DEPTH:=15
# Supplies are spent at once: they are offered when the hull is low or nothing is left to upgrade.
const PATCH:=16
const SURGE:=17
const TROPHY:=18
const SUPPLIES:=[PATCH,SURGE,TROPHY]
const BALL_TYPES:=[ARC,CRYO,HARPOON,HEAVY,VENOM,BUBBLE]
const PASSIVES:=[MULTI,SHIELD,OVERDRIVE,MAGNET]
const FUSES:={STORM_ICE:[ARC,CRYO],RAM:[HARPOON,HEAVY],PLAGUE:[VENOM,BUBBLE],LINE:[ARC,HARPOON],SCALD:[CRYO,VENOM],DEPTH:[HEAVY,BUBBLE]}
const BALL_SLOTS:=4
const BALL_MAX:=3
const MAX_BALLS:=48
# Balance knobs. Shots lead a moving ship by part of its travel, so sweeping is not a free dodge.
const LEAD:=0.55
# Third star: at least this share of the station's catches must be centred (random sweeping gives about 16%).
const PERFECT_SHARE:=0.35
const PERFECT_MIN:=6
# The sonar fires slowly on its own: balls kept in play by catching do most of the work.
const FAN_INTERVAL:=1.0
const FOCUS_INTERVAL:=.78
# Every catch tempers a ball, up to this many times.
const TEMPER_MAX:=3
const TEMPER_POWER:=.6
# Guardians fight in three phases, at two thirds and one third of their hull.
const BOSS_HULL:=560
const BOSS_RULE_HULL:=[1.15,1.3,1.0,.7,1.0]
const PHASE_NAMES:=["","ФАЗА II","ФАЗА III"]
const ELITE_HULL:=5.0
const JELLY:=0
const RAY:=1
const MINE:=2
const CRAB:=3
const KEEPER:=4
# A wave can carry a goal of its own besides clearing the shoal. Goals never lose the wave: they win or lose a reward.
enum Goal { NORMAL, RESCUE, SURVIVAL, HUNT, CONVOY, DARK }
const GOAL_ORDER:=[Goal.NORMAL,Goal.RESCUE,Goal.SURVIVAL,Goal.NORMAL,Goal.CONVOY,Goal.DARK]
const SURVIVE_TIME:=30.0
const HUNT_TIME:=22.0
const RESCUE_HITS:=7
const CAPSULE_R:=24.0
const BUOY_Y:=DECK-104
# How the next station is sailed, chosen on the route between stations.
enum Course { NORMAL, DANGER, CALM, EVENT }
const DANGER_HULL:=1.35
# Relics change how the ship fights for the rest of the sea. At most three are carried.
const TRIDENT:=0
const GLASS:=1
const SILENCE:=2
const REVERB:=3
const PEARLMAIL:=4
const CHAIN:=5
const PULSE:=6
const HUNTER:=7
const RELIC_COUNT:=8
const RELIC_MAX:=3
const COLORS:=[Color("#dc97fb"),Color("#7fe9d2"),Color("#ffac58"),Color("#ff8976"),Color("#ffd78b")]

var pool:Array=[]
var world:=0
var rig:=-1
var station:=0
var wave:=0
var phase:="live"
var levels:=[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
# Experience within one sea. Every level-up offers a card in the middle of a fight.
var xp:=0.0
var run_level:=0
var levelups:=0
var xp_rate:=1.0
var max_hull:=MAX_HULL
var hull:=MAX_HULL
var score:=0
var spread:=true
var charge:=35.0
var x:=240.0
var target_x:=240.0
var time:=0.0
var shot_clock:=0.0
var hostile_clock:=0.0
var invincible:=0.0
var flash:=0.0
var recoil:=0.0
var sonar:=0.0
var combo:=0
var combo_clock:=0.0
var wrecks:=0
var total:=0
var ranks_left:=0
var next_rank:=0.0
var serial:=0
var pearls:Array[Dictionary]=[]
var collected:=0
var bounces:=0
var enemies:Array[Dictionary]=[]
var balls:Array[Dictionary]=[]
var hostile:Array[Dictionary]=[]
var sparks:Array[Dictionary]=[]
var arcs:Array[Dictionary]=[]
var popups:Array[Dictionary]=[]
var relay:=Vector2.ZERO
var relay_glow:=0.0
var relay_present:=false
var boss_lane:=-1.0
var boss_timer:=0.0
var warning_left:=0.0
var beam_left:=0.0
var fire_number:=0
var hit_sound_wait:=0.0
var pending_balls:Array[Dictionary]=[]
var vx:=0.0
var shield_charges:=0
var exposed:=0.0
var escort_wait:=0.0
var echo_bonus:=0.0
# Station record for the star rating: damage taken and perfect catches.
var station_hits:=0
var station_perfect:=0
var station_catches:=0
var perfect_catches:=0
var boss_phase:=0
var boss_clock:=0.0
var stagger:=0.0
var fury_wait:=0.0
var goal:=Goal.NORMAL
var node:=Course.NORMAL
# Each finished campaign raises the tide: the next dive is harder.
var tide:=0
var relics:Array=[]
var capsule:Dictionary={}
var buoy:Dictionary={}
var survive_left:=0.0
var hunt_left:=0.0
# "", "won" or "lost": how the wave's goal ended.
var goal_result:=""
var relic_due:=false
var echo_saved:=false
var chaining:=false

func precise()->bool:
	return station_perfect>=PERFECT_MIN and station_perfect>=station_catches*PERFECT_SHARE

func gain(amount:float)->void:
	charge=minf(100,charge+amount*(1.0+.2*levels[OVERDRIVE]))

func fire_interval()->float:
	return (FAN_INTERVAL if spread else FOCUS_INTERVAL)*(1.8 if has_relic(SILENCE) else 1.0)

func has_relic(r:int)->bool:
	return r in relics

func temper_power()->float:
	return TEMPER_POWER*(2.0 if has_relic(SILENCE) else 1.0)

# Enemies grow with dangerous waters and with every tide.
func hp_scale(kind:int)->float:
	var scale:=1.0+.3*tide
	if node==Course.DANGER and kind!=KEEPER:scale*=DANGER_HULL
	return scale

func goal_for()->int:
	if station==Campaign.last_station(world) and wave==2:return Goal.NORMAL
	if world==0 and station<2:return Goal.NORMAL
	if has_elite() and (world+station)%2==0:return Goal.HUNT
	return GOAL_ORDER[(world*7+station*3+wave)%GOAL_ORDER.size()]

func capsule_sinking()->bool:
	return not capsule.is_empty() and capsule.state=="sinking"

# Seconds before the next rank of a shoal arrives.
const RANK_WAIT:=7.0

func xp_needed()->float:
	# Level-up cards are all shown between waves, never in the middle of a fight.
	return 6.0+3.2*run_level

func earn_xp(amount:float)->void:
	xp+=amount*xp_rate
	while xp>=xp_needed():
		xp-=xp_needed();run_level+=1;levelups+=1

# Ball types and fusions the ship carries, in slot order.
func equipped()->Array:
	var kinds:=[]
	for k in BALL_TYPES+FUSES.keys():
		if levels[k]>0:kinds.append(k)
	return kinds

func slots_used()->int:
	return equipped().size()

# How strongly a ball carries a trait: its own type level, or 4 inside a fusion.
func trait_level(ball:Dictionary,t:int)->int:
	var k:int=ball.get("kind",-1)
	if k==t:return int(ball.get("lv",levels[t]))
	if FUSES.has(k) and t in FUSES[k]:return 4
	return 0

# The strongest level of a trait among everything installed.
func owned_trait(t:int)->int:
	var best:int=levels[t]
	for f in FUSES:
		if levels[f]>0 and t in FUSES[f]:best=4
	return best

func fusable(f:int)->bool:
	var pair:Array=FUSES[f]
	return levels[f]==0 and levels[pair[0]]>=BALL_MAX and levels[pair[1]]>=BALL_MAX

func install(m:int)->void:
	while levels.size()<MODULE_COUNT:levels.append(0)
	if m in SUPPLIES:
		levels[m]+=1
		match m:
			PATCH:hull=mini(max_hull,hull+1)
			SURGE:charge=100
			TROPHY:score+=500
		return
	if FUSES.has(m):
		for part in FUSES[m]:levels[part]=0
		levels[m]=1
	else:levels[m]+=1

func catch_width()->float:
	return 38.0+6.0*levels[MAGNET]+(10.0 if rig==3 else 0.0)

func perfect_width()->float:
	return 6.0+2.0*levels[MAGNET]+(6.0 if rig==3 else 0.0)

func rule()->int:
	return Campaign.rule(world)

func boss_shielded()->bool:
	return rule()==Campaign.Rule.CYCLE and fmod(time,5.0)<2.0

func escorts_alive()->bool:
	for e in enemies:
		if e.hp>0 and e.get("escort",false):return true
	return false

func boss_alive()->bool:
	for e in enemies:
		if e.hp>0 and e.kind==KEEPER:return true
	return false

func spawn_escorts()->void:
	for i in 2:
		spawn_enemy(Fauna.FIRST+world%Fauna.SPECIES.size(),Vector2(240,210))
		enemies[-1].escort=true
		enemies[-1].angle=i*PI
	escort_wait=12.0

# Where a falling ball will cross the deck, folding the side walls in.
func landing_x(b:Dictionary)->float:
	var v:Vector2=b.v
	if v.y<=0:return INF
	var raw:float=b.p.x+v.x*(DECK-b.p.y)/v.y
	var width:=RIGHT-LEFT
	var folded:=fposmod(raw-LEFT,width*2)
	return LEFT+(folded if folded<=width else width*2-folded)

func spawn_enemy(kind:int, origin:Vector2)->void:
	var regional:=kind>=Fauna.FIRST
	var health:float=Fauna.SPECIES[kind-Fauna.FIRST][2] if regional else [5,3,3,8,BOSS_HULL][kind]
	# The loadout starts over in every sea, so later seas grow gently.
	health+=2+station+wave if kind!=KEEPER else station*14
	health+=world*(2.0 if kind==KEEPER else .9)
	# Each weakness costs a different share of the fight, so the hull is weighed against it.
	if kind==KEEPER:health*=BOSS_RULE_HULL[rule()]
	health*=hp_scale(kind)
	var radius:float=Fauna.SPECIES[kind-Fauna.FIRST][4] if regional else [17,17,15,20,43][kind]
	serial+=1
	enemies.append({"kind":kind,"p":origin,"home":origin,"hp":health,"max":health,"r":radius,"seed":serial*1.79,"age":0.0,"slow":0.0,"lit":0.0,"dive":0.0,"lock_x":origin.x,"windup":false,"pulse":3.4+fmod(serial*.71,2.4),"venom":0.0,"venom_left":0.0,"move":-1 if kind==KEEPER else Fauna.behavior(kind)})

func start_wave()->void:
	phase="live"
	pool=Fauna.roster(world,station)
	enemies.clear();balls.clear();hostile.clear();sparks.clear();arcs.clear();pearls.clear();popups.clear()
	x=240;target_x=x;time=0;combo=0;combo_clock=0;shot_clock=.12
	hostile_clock=.8;invincible=.8;sonar=0;flash=0;recoil=0;bounces=0
	wrecks=0;boss_lane=-1;boss_timer=3.0;warning_left=0;beam_left=0;fire_number=0
	while levels.size()<MODULE_COUNT:levels.append(0)
	exposed=0;escort_wait=0;boss_phase=0;boss_clock=0;stagger=0;fury_wait=0
	# The shield is charged once per station, not every wave.
	if wave==0:station_hits=0;station_perfect=0;station_catches=0;shield_charges=levels[SHIELD]
	charge=minf(100,charge+echo_bonus)
	var columns:=5 if station<2 else 6
	var rows:=2 if wave==0 and station==0 else 3
	var boss_wave:=station==Campaign.last_station(world) and wave==2
	bloom_wait=0
	relay_present=(world==Campaign.HARBOR and station>0 and not boss_wave) or terrain()==Terrain.RELAY
	relay=Vector2(152 if wave%2==0 else 328,398)
	relay_glow=0
	ranks_left=0 if boss_wave else 2+mini(2,station/2+wave)+(1 if node==Course.DANGER else 0)
	next_rank=RANK_WAIT;serial=0;collected=0
	for row in (2 if boss_wave else rows):
		for col in columns:
			var kind: int=Fauna.contact(pool,row+station,col,wave)
			var centered:=col-(columns-1)*.5
			var py:=151+row*59+absf(centered)*(8 if wave%2==0 else -7)
			var px:=62+col*356.0/(columns-1)
			var form:=formation()
			if form>0 and not boss_wave:
				var slot:=formation_slot(form,row,col,rows,columns)
				px=slot.x;py=slot.y
			else:
				match station%4:
					1:py+=sin(col*1.35+wave)*17
					2:px+=(-12 if row%2==0 else 12);py+=absf(centered)*10
					3:py+=col*8;px+=sin(row*2+wave)*11
				if boss_wave:py+=132
				if world==Campaign.SHELF:py+=absf(centered)*17.0
				if world==Campaign.RIFT:py+=(col%2)*30.0
				if world>Campaign.RIFT:
					py+=sin((col+station)*(.6+world%4*.23)+row+wave)*(12+world%5*4)
					px+=cos(row+wave+world)*(7+world%3*3)
			spawn_enemy(kind,Vector2(px,py))
	if boss_wave:
		spawn_enemy(KEEPER,Vector2(240,186))
		if rule()==Campaign.Rule.ESCORT:spawn_escorts()
	elif has_elite():
		# The third wave of a station is led by a pack leader.
		var leader:Dictionary=enemies[columns/2]
		leader.elite=true;leader.hp*=ELITE_HULL;leader.max=leader.hp;leader.r*=1.15
	goal=goal_for();goal_result="";capsule={};buoy={};survive_left=0;hunt_left=0;relic_due=false
	match goal:
		Goal.RESCUE:capsule={"p":Vector2(240,TOP+64),"hits":0,"state":"sinking","home":240.0}
		Goal.SURVIVAL:survive_left=SURVIVE_TIME;ranks_left=99
		Goal.CONVOY:buoy={"x":240.0,"hp":3}
		Goal.HUNT:
			for e in enemies:
				if e.get("elite",false):e.quarry=true;hunt_left=HUNT_TIME
	total=enemies.size()+(ranks_left if ranks_left<99 else 4)*columns

func has_elite()->bool:
	return wave==2 and station!=Campaign.last_station(world) and (world>0 or station>=2)

# Which shape the opening shoal takes. The harbor teaches on a plain grid first.
func formation()->int:
	if world==0 and station<2:return 0
	return (world*2+station+wave)%5

func formation_slot(form:int,row:int,col:int,rows:int,columns:int)->Vector2:
	var centered:=col-(columns-1)*.5
	var px:=62+col*356.0/(columns-1)
	var py:=148.0+row*56
	match form:
		1:
			# Wedge: the middle of the shoal hangs lowest.
			py=138+row*52+((columns-1)*.5-absf(centered))*24
		2:
			# Two flanks with an open lane between them.
			px=(42+col*48.0) if centered<0 else (438-(columns-1-col)*48.0)
		3:
			# A ring around open water.
			var a:=TAU*(row*columns+col)/float(rows*columns)+wave*.4
			px=240+cos(a)*178;py=232+sin(a)*90
		4:
			# A staircase that leans left or right.
			py=140+row*54+(col if wave%2==0 else columns-1-col)*19
	return Vector2(px,py)

# A guardian that loses a third of its hull is stunned, calls a rank of the shoal and attacks faster.
func enter_phase(boss:Dictionary)->void:
	hostile.clear();warning_left=0;beam_left=0;fury_wait=0
	stagger=1.6;boss_timer=2.2
	popup(boss.p+Vector2(0,-66),PHASE_NAMES[boss_phase],Color("#ffd78b"))
	burst(boss.p,Color("#ffd78b"),16)
	sound.emit("wave");fx.emit("phase")
	var count:=3+boss_phase
	for i in count:
		spawn_enemy(Fauna.contact(pool,boss_phase,i,wave),Vector2(70+i*340.0/(count-1),TOP+26+(i%2)*22))
	total+=count

func reinforce(dt:float)->void:
	if ranks_left==0:return
	next_rank-=dt
	var columns:=5 if station<2 else 6
	# A new rank waits for its time and for room: it does not pile onto a full shoal.
	if not enemies.is_empty() and (next_rank>0 or enemies.size()>columns+2):return
	if goal==Goal.SURVIVAL and survive_left<=0:return
	for col in columns:
		var kind: int=Fauna.contact(pool,ranks_left,col,wave)
		spawn_enemy(kind,Vector2(52+col*374.0/(columns-1),TOP+22+absf(col-(columns-1)*.5)*9))
	if ranks_left<99:ranks_left-=1
	next_rank=RANK_WAIT*(.6 if goal==Goal.SURVIVAL else 1.0)

func burst(p:Vector2,c:Color,count:int)->void:
	for i in count:
		if sparks.size()>=160:break
		var a:=i*TAU/count+time*2.7
		sparks.append({"p":p,"v":Vector2.from_angle(a)*(33+(i%4)*19),"life":.32+(i%3)*.06,"color":c})

func popup(p:Vector2,caption:String,color:Color)->void:
	if popups.size()<18:
		popups.append({"p":p,"text":caption,"color":color,"life":.72})

func ink(kind:int)->Color:
	return Fauna.color(kind) if kind>=Fauna.FIRST else COLORS[kind]

func shielded(e:Dictionary)->bool:
	return e.move==Fauna.Move.PHASE and fmod(e.age+e.seed,4.4)<1.9

func hurt(e:Dictionary, damage:float)->void:
	if e.hp<=0:return
	e.hp-=damage;e.lit=.10
	if e.kind==KEEPER and e.hp>0:
		var stage:=2 if e.hp<e.max*.34 else (1 if e.hp<e.max*.67 else 0)
		if stage>boss_phase:
			boss_phase=stage;enter_phase(e)
	combo=combo+1 if combo_clock>0 else 1
	combo_clock=1.35
	if hit_sound_wait<=0:
		sound.emit("hit");hit_sound_wait=.095
	if e.hp>0:return
	wrecks+=1;score+=(20+mini(30,combo)*2)*(2 if goal==Goal.DARK else 1)
	fx.emit("boss" if e.kind==KEEPER else "kill")
	popup(e.p,"+%d"%(20+mini(30,combo)*2),ink(e.kind))
	if wrecks%(2 if has_relic(PEARLMAIL) else 3)==0:pearls.append({"p":e.p,"phase":time})
	if e.get("quarry",false):
		goal_result="won";relic_due=true
		popup(e.p+Vector2(0,-48),"ДОБЫЧА",Color("#ffd78b"))
	if has_relic(CHAIN) and not chaining:
		var near:Dictionary={}
		var reach:=150.0
		for other in enemies:
			if other!=e and other.hp>0 and e.p.distance_to(other.p)<reach:near=other;reach=e.p.distance_to(other.p)
		if not near.is_empty():
			chaining=true
			arcs.append({"a":e.p,"b":near.p,"life":.2,"blast":false})
			hurt(near,2.5)
			chaining=false
	earn_xp(8.0 if e.kind==KEEPER else (4.0 if e.get("elite",false) else 1.0))
	if e.get("elite",false):
		popup(e.p+Vector2(0,-24),"ВОЖАК",Color("#ffd78b"))
		for i in 3:pearls.append({"p":e.p+Vector2((i-1)*26,-6),"phase":time+i})
	gain(.8)
	burst(e.p,ink(e.kind),12)
	if e.move==Fauna.Move.BURST:
		sound.emit("pop")
		arcs.append({"a":e.p,"b":e.p,"life":.28,"blast":true})
		for neighbor in enemies:
			if neighbor.hp>0 and e.p.distance_to(neighbor.p)<92:
				hurt(neighbor,3+minf(2,owned_trait(ARC)*.5))

func player_hit()->void:
	if invincible>0:return
	if shield_charges>0:
		shield_charges-=1;invincible=1.0
		popup(Vector2(x,DECK-44),"ЩИТ",Color("#bfefff"))
		burst(Vector2(x,DECK),Color("#bfefff"),14)
		sound.emit("glass");fx.emit("shield")
		return
	hull-=1;invincible=1.25;flash=.4;combo=0;combo_clock=0;station_hits+=1
	if levels[OVERDRIVE]>0:charge=maxf(0,charge-20)
	sound.emit("wave");fx.emit("hurt");burst(Vector2(x,DECK),Color.CORAL,14)
	if hull<=0:phase="lost"

func volley()->void:
	var nearest:Dictionary={}
	var best:=INF
	for e in enemies:
		if e.hp<=0:continue
		var value:float=absf(e.p.x-x)*1.5+(DECK-e.p.y)*.65
		if value<best:nearest=e;best=value
	if nearest.is_empty() and capsule_sinking():nearest=capsule
	if nearest.is_empty() or balls.size()>=MAX_BALLS:return
	var muzzle:=Vector2(x,DECK-15)
	var tracking:float=.22 if spread else .16
	var heading:float=clampf((nearest.p-muzzle).angle(),-PI*.5-tracking,-PI*.5+tracking)
	var count:int=(3 if spread else 2)+mini(6,levels[MULTI])
	var gap:=.18 if spread else .034
	var kinds:=equipped()
	for i in count:
		var direction:=Vector2.from_angle(heading+(i-(count-1)*.5)*gap)
		var origin:=muzzle+Vector2((-26 if i%2==0 else 26) if rig==2 else 0,0)
		var ball:={"p":origin,"v":direction*430,"life":4.3,"last":-1,"power":(1 if spread else 2)+maxi(0,levels[MULTI]-6)*.60,"bank":0,"relay":false,"gold":false,"pierce":0,"kind":-1,"split":false}
		if has_relic(GLASS):ball.power+=1.5
		if not kinds.is_empty():ball.kind=kinds[(fire_number+i)%kinds.size()]
		var heavy:=trait_level(ball,HEAVY)
		if heavy>0:
			ball.power+=1.0*heavy;ball.v=direction*(430-14*heavy)
		var harpoon:=trait_level(ball,HARPOON)
		ball.pierce=99 if harpoon>=4 and trait_level(ball,HEAVY)>=4 else harpoon
		balls.append(ball)
	recoil=1;fire_number+=1;sound.emit("shot")

func impact(ball:Dictionary,e:Dictionary)->void:
	var normal:Vector2=(ball.p-e.p).normalized()
	if normal.is_zero_approx():normal=-Vector2(ball.v).normalized()
	var armored:bool=e.move==Fauna.Move.ARMOR and normal.y>.3 and ball.bank==0
	var power:float=ball.power+(1 if ball.bank>0 else 0)
	if e.kind==KEEPER:power*=boss_factor(ball)
	if has_relic(HUNTER):power*=1.35 if (e.kind==KEEPER or e.get("elite",false)) else .9
	if armored:power*=.55
	if shielded(e) and ball.bank==0:power*=.30
	var chilled:bool=e.slow>0
	gain(.25)
	hurt(e,power)
	var cryo:=trait_level(ball,CRYO)
	if cryo>0:e.slow=.75+.5*cryo
	var venom:=trait_level(ball,VENOM)
	if venom>0:
		# Venom stacks up to three doses and burns for three seconds.
		var dose:=.8*venom*(2.0 if trait_level(ball,CRYO)>=4 and e.slow>0 else 1.0)
		e.venom=minf(e.venom+dose,dose*3);e.venom_left=3.0
	var bubble:=trait_level(ball,BUBBLE)
	if bubble>0 and not ball.split:
		ball.split=true
		split_ball(ball,e,bubble)
	var piercing:bool=ball.get("pierce",0)>0 and e.kind!=KEEPER and not e.get("escort",false)
	var arc:=trait_level(ball,ARC)
	if arc>0 and (ball.bank>0 or chilled or piercing or arc>=4):
		var near:Dictionary={}
		var dist:float=82.0+18.0*arc
		for other in enemies:
			if other==e or other.hp<=0:continue
			var d:float=e.p.distance_to(other.p)
			if d<dist:near=other;dist=d
		if not near.is_empty():
			arcs.append({"a":e.p,"b":near.p,"life":.17,"blast":false})
			hurt(near,arc*1.5+(2 if chilled else 0))
			if arc>=4 and trait_level(ball,CRYO)>=4:near.slow=maxf(near.slow,1.5)
	if piercing:
		# A harpoon passes through and keeps its heading.
		ball.pierce-=1;ball.last=e.seed
		return
	if Vector2(ball.v).dot(normal)<0:ball.v=Vector2(ball.v).bounce(normal)
	ball.p=e.p+normal*(float(e.r)+4)
	ball.last=e.seed;ball.bank+=1;bounces+=1

# A bubble ball bursts into smaller balls; a depth charge also blasts its neighbours.
func split_ball(ball:Dictionary,e:Dictionary,bubble:int)->void:
	var shards:=1+mini(bubble,3)
	var child_kind:=-1
	if trait_level(ball,VENOM)>=4:child_kind=VENOM
	if trait_level(ball,HEAVY)>=4:
		child_kind=HEAVY
		for other in enemies:
			if other!=e and other.hp>0 and e.p.distance_to(other.p)<74:hurt(other,ball.power*.6)
		arcs.append({"a":e.p,"b":e.p,"life":.22,"blast":true})
	for i in shards:
		if balls.size()>=MAX_BALLS:break
		var dir:=Vector2.from_angle(-PI*.5+(i-(shards-1)*.5)*.7)
		pending_balls.append({"p":e.p+dir*(float(e.r)+6),"v":dir*400,"life":1.8,"last":e.seed,"power":maxf(1,ball.power*.55),"bank":1,"relay":true,"gold":false,"pierce":0,"kind":child_kind,"lv":3,"split":true})

func boss_factor(ball:Dictionary)->float:
	match rule():
		Campaign.Rule.RICOCHET:return 1.6 if ball.bank>0 else .45
		Campaign.Rule.EXPOSED:return 1.8 if exposed>0 else .6
		Campaign.Rule.CYCLE:return .2 if boss_shielded() else 1.15
		Campaign.Rule.ESCORT:return .15 if escorts_alive() else 1.3
	return 1.0

func prism_position()->Vector2:
	return Vector2(240+sin(time*.55+station)*119,390)

func vent_position()->float:
	return 240+sin(time*.38+station*.7)*130

func flow()->float:
	return cos(time*.62+wave)

func pattern()->int:
	return Fauna.PATTERNS[world]

func fan_count()->int:
	return 9 if pattern()==3 else 7

func fan_angle(index:int)->float:
	return (index-(fan_count()-1)*.5)*(.21 if pattern()==3 else .17)

func beam_lanes()->Array:
	match pattern():
		2:return [boss_lane,second_chimney()]
		4:return [boss_lane, fposmod(boss_lane-LEFT+146,RIGHT-LEFT)+LEFT, fposmod(boss_lane-LEFT+294,RIGHT-LEFT)+LEFT]
	return [boss_lane]

func second_chimney()->float:
	return boss_lane+125 if boss_lane<240 else boss_lane-125

func move_balls(dt:float)->void:
	var split_shots:Array[Dictionary]=[]
	# When the shoal is down to its last few, the sonar leads balls onto them so a wave never drags.
	var hunting:=ranks_left==0 and enemies.size()<=3 and not enemies.is_empty() and not boss_alive()
	for b in balls:
		b.life-=dt
		var before:Vector2=b.p
		if hunting and (b.v.y<0 or b.p.y<DECK-170):
			var prey:Dictionary={}
			var reach:=INF
			for e in enemies:
				var d:float=e.p.distance_squared_to(b.p)
				if e.hp>0 and d<reach:prey=e;reach=d
			if not prey.is_empty():
				var turn:float=Vector2(b.v).angle_to(Vector2(prey.p)-Vector2(b.p))
				b.v=Vector2(b.v).rotated(clampf(turn,-3.0*dt,3.0*dt))
		if terrain()==Terrain.CURRENT and b.p.y>180 and b.p.y<550 and absf(b.p.x-vent_position())<36:
			b.v=Vector2(b.v).rotated(flow()*dt*1.65*signf(-b.v.y))
		if terrain()==Terrain.GRAVITY:
			var pull:=prism_position()-Vector2(b.p)
			if pull.length_squared()<96*96:
				b.v=(Vector2(b.v)+pull.normalized()*290*dt).normalized()*430
		b.p+=b.v*dt
		if terrain()==Terrain.NURSERY and bloom_wait<=0 and b.p.distance_squared_to(prism_position())<25*25:
			pearls.append({"p":prism_position(),"phase":time})
			bloom_wait=2.8
			burst(prism_position(),Color("#e7a5bb"),7)
		if terrain()==Terrain.PRISM and not b.relay and b.p.distance_squared_to(prism_position())<32*32:
			b.relay=true;b.bank+=1
			var twin:=b.duplicate()
			b.v=Vector2(b.v).rotated(-.24)
			twin.v=Vector2(twin.v).rotated(.24)
			split_shots.append(twin)
			relay_glow=1
		if b.p.x<LEFT or b.p.x>RIGHT:
			b.p.x=clampf(b.p.x,LEFT,RIGHT);b.v.x*=-1;b.bank+=1;bounces+=1
		if b.p.y<TOP:
			b.p.y=TOP;b.v.y=absf(b.v.y);b.bank+=1;bounces+=1
		if relay_present and not b.relay and b.p.distance_squared_to(relay)<25*25:
			var closest:Dictionary={}
			var best:=INF
			for e in enemies:
				var d:float=e.p.distance_squared_to(relay)
				if e.hp>0 and d<best:closest=e;best=d
			if not closest.is_empty():
				b.v=relay.direction_to(closest.p)*465;b.bank+=1;b.power+=1;b.relay=true
				relay_glow=1;gain(2)
				burst(relay,Color.AQUAMARINE,4)
		var on_target:=false
		for e in enemies:
			if e.hp>0 and b.p.distance_squared_to(e.p)<pow(float(e.r)+3,2):
				on_target=true
				if b.last!=e.seed:impact(b,e)
				break
		if not on_target and capsule_sinking() and b.p.distance_squared_to(capsule.p)<pow(CAPSULE_R+3,2):
			on_target=true
			if b.last!=-7:push_capsule(b)
		if not on_target:b.last=-1
		if b.v.y>0 and before.y<DECK and b.p.y>=DECK and absf(b.p.x-x)<catch_width():
			var offset:float=b.p.x-x
			b.v=Vector2(offset/35.0,-1).normalized()*430;b.p.y=DECK-2;b.bank+=1
			# A caught ball is renewed, so catching keeps the volley alive.
			b.life=maxf(b.life,4.3)
			station_catches+=1
			gain(1.5)
			if int(b.get("temper",0))<TEMPER_MAX:
				b.temper=int(b.get("temper",0))+1;b.power+=temper_power()
			if absf(offset)<perfect_width():
				if not b.gold:
					b.gold=true;b.power+=1.5
					if has_relic(TRIDENT):
						# A trident splits a freshly gilded ball into three.
						for side in [-1,1]:
							if balls.size()+pending_balls.size()>=MAX_BALLS:break
							var twin:Dictionary=b.duplicate()
							twin.v=Vector2(b.v).rotated(side*.32);twin.power=b.power*.6;twin.gold=false
							pending_balls.append(twin)
				b.life=maxf(b.life,5.5)
				perfect_catches+=1;station_perfect+=1
				gain(3)
				popup(b.p+Vector2(0,-30),"ТОЧНО",Color("#ffd78b"))
				burst(b.p,Color("#ffd78b"),8)
				sound.emit("glass");fx.emit("perfect")
			else:burst(b.p,Color.AQUAMARINE,4)
	balls.append_array(split_shots)
	balls.append_array(pending_balls);pending_balls.clear()
	for i in range(balls.size()-1,-1,-1):
		if balls[i].life<=0 or balls[i].p.y>DECK+31:
			# A reverberating hull turns every missed ball into charge.
			if has_relic(REVERB) and balls[i].p.y>DECK+31:gain(4)
			balls.remove_at(i)

# A ball that strikes the sinking capsule lifts it; enough strikes bring its echo to the surface.
func push_capsule(b:Dictionary)->void:
	var normal:Vector2=(b.p-capsule.p).normalized()
	if normal.is_zero_approx():normal=Vector2.DOWN
	if Vector2(b.v).dot(normal)<0:b.v=Vector2(b.v).bounce(normal)
	b.p=capsule.p+normal*(CAPSULE_R+5);b.last=-7;b.bank+=1
	capsule.hits+=1
	capsule.p.y=maxf(TOP+40,capsule.p.y-34)
	burst(capsule.p,Color("#ffe7a3"),6);sound.emit("glass")
	if capsule.hits>=RESCUE_HITS:
		capsule.state="saved";goal_result="won";echo_saved=true
		popup(capsule.p+Vector2(0,-30),"ЭХО СПАСЕНО",Color("#ffe7a3"))
		for i in 4:pearls.append({"p":capsule.p+Vector2((i-1.5)*22,0),"phase":time+i})
		fx.emit("perfect")

func discharge()->bool:
	if phase!="live" or charge<100:return false
	sonar=1;sound.emit("wave");hostile.clear();fx.emit("discharge")
	if rule()==Campaign.Rule.EXPOSED:exposed=4.0
	if spread:
		for e in enemies:
			if e.hp>0:hurt(e,3+mini(4,owned_trait(CRYO)))
	else:
		# A focused discharge follows the nearest contact through its whole lane.
		var line_x:=x
		var closest:=INF
		for e in enemies:
			var distance:=absf(e.p.x-x)
			if e.hp>0 and distance<closest:closest=distance;line_x=e.p.x
		arcs.append({"a":Vector2(x,DECK),"b":Vector2(line_x,TOP),"blast":false,"life":.48})
		for e in enemies:
			if e.hp>0 and absf(e.p.x-line_x)<47:hurt(e,10+mini(4,owned_trait(ARC))*2)
	if has_relic(PULSE):
		# A deep pulse also throws a fan of balls from the hull.
		for i in 8:
			if balls.size()>=MAX_BALLS:break
			var dir:=Vector2.from_angle(-PI*.5+(i-3.5)*.16)
			balls.append({"p":Vector2(x,DECK-15),"v":dir*430,"life":4.3,"last":-1,"power":2.0,"bank":0,"relay":false,"gold":false,"pierce":0,"kind":-1,"split":false})
	charge=18 if rig==0 else 0
	return true

func enemy_fire()->int:
	var shooters:Array[Dictionary]=[]
	for e in enemies:
		if e.hp>0 and (e.move in [Fauna.Move.MARKSMAN,Fauna.Move.FAN] or (e.kind==KEEPER and world==Campaign.HARBOR)):shooters.append(e)
	if shooters.is_empty():return 0
	var shooter:Dictionary=shooters[(floori(time*1.7)+wave)%shooters.size()]
	var shot_speed:float=157+station*5+world*1.5
	var flight:float=shooter.p.distance_to(Vector2(x,DECK))/shot_speed
	var aim:=Vector2(clampf(x+vx*flight*LEAD,LEFT,RIGHT),DECK)
	# In a convoy every other volley goes for the buoy.
	if goal==Goal.CONVOY and buoy.get("hp",0)>0 and floori(time*1.7)%2==0:aim=Vector2(buoy.x,BUOY_Y)
	var dir:Vector2=(aim-shooter.p).normalized()
	var count:=3 if shooter.kind==KEEPER or shooter.move==Fauna.Move.FAN else 1
	for i in count:
		hostile.append({"p":shooter.p,"v":dir.rotated((i-(count-1)*.5)*.24)*shot_speed})
	return shooters.size()

func enemy_motion(dt:float)->void:
	for e in enemies:
		if e.hp<=0:continue
		var kind:int=e.kind
		e.age+=dt
		e.slow=maxf(0,e.slow-dt);e.lit=maxf(0,e.lit-dt)
		if e.venom_left>0:
			e.venom_left-=dt
			e.hp-=e.venom*dt
			if e.hp<=0:
				e.hp=.001;hurt(e,1)
				continue
		else:e.venom=0
		if kind==KEEPER:
			boss_clock+=dt*(1.0+.22*boss_phase)*(0.0 if stagger>0 else 1.0)
			e.p.x=240+sin(boss_clock*.61)*145
			e.p.y=186+sin(boss_clock*.83)*16
			if stagger>0:continue
			boss_timer-=dt
			if boss_timer<=0:
				boss_lane=x
				warning_left=1.05
				boss_timer=[4.6,3.7,3.0][boss_phase]
			if fury_wait>0:
				fury_wait-=dt
				if fury_wait<=0:
					# In the last phase an aimed burst follows every main attack.
					var aim:Vector2=e.p.direction_to(Vector2(clampf(x+vx*.5,LEFT,RIGHT),DECK))
					for i in 3:hostile.append({"p":e.p,"v":aim.rotated((i-1)*.2)*190})
					sound.emit("pop")
			continue
		if e.get("escort",false):
			var keeper:Dictionary={}
			for other in enemies:
				if other.kind==KEEPER and other.hp>0:keeper=other
			if keeper.is_empty():
				e.hp=0;continue
			e.angle+=dt*1.15
			e.p=keeper.p+Vector2(cos(e.angle)*96,sin(e.angle)*50+22)
			e.p.x=clampf(e.p.x,LEFT+22,RIGHT-22)
			continue
		if e.get("quarry",false):
			# The hunted leader keeps to the top of the water and runs from side to side.
			e.p.x=240+sin(e.age*1.05+e.seed)*178
			e.p.y=e.home.y+sin(e.age*1.7)*14
			continue
		var speed:float=Fauna.SPECIES[kind-Fauna.FIRST][3] if kind>=Fauna.FIRST else [7.0,10.5,6.8,7.8][kind]
		speed+=station*.6+wave*.8+world*.1
		var motion:=dt*(.4 if e.slow>0 else 1.0)
		e.p.y+=speed*motion
		if e.move==Fauna.Move.DIVER and e.age>5.5+fmod(e.seed,8.0):
			if not e.windup:
				e.windup=true;e.lock_x=x
			e.dive+=motion
			if e.dive>1.0:
				e.p.y+=64*motion;e.p.x=move_toward(e.p.x,e.lock_x,82*motion)
		else:
			var weaving:bool=e.move==Fauna.Move.WEAVER
			var amplitude:=66 if weaving else (32 if e.move==Fauna.Move.DIVER else 12)
			e.p.x=clampf(e.home.x+sin(time*(1.5 if weaving else .85)+e.seed)*amplitude,LEFT+14,RIGHT-14)
		if e.move==Fauna.Move.MENDER:
			e.pulse-=motion
			if e.pulse<=0:
				e.pulse=4.8
				for ally in enemies:
					if ally!=e and ally.hp>0 and ally.hp<ally.max and e.p.distance_to(ally.p)<113:
						ally.hp=minf(ally.max,ally.hp+2+world*.18)
						arcs.append({"a":e.p,"b":ally.p,"life":.17,"blast":false})
						break
		if e.p.y>DECK-12:
			if e.move!=Fauna.Move.DIVER or absf(e.p.x-x)<42:player_hit()
			e.hp=0
	if warning_left>0:
		warning_left-=dt
		if warning_left<=0:
			sound.emit("pop")
			if pattern() in [1,3]:
				for e in enemies:
					if e.kind!=KEEPER or e.hp<=0:continue
					var aim:Vector2=e.p.direction_to(Vector2(boss_lane,DECK))
					for i in fan_count():hostile.append({"p":e.p,"v":aim.rotated(fan_angle(i))*200})
			else:beam_left=.42
			if boss_phase>=2:fury_wait=1.0
	if beam_left>0:
		beam_left-=dt
		for lane in beam_lanes():
			if absf(x-lane)<34:player_hit()
	for h in hostile:
		h.p+=h.v*dt
		if h.p.distance_squared_to(Vector2(x,DECK))<20*20:
			player_hit();h.p.y=700
		elif buoy.get("hp",0)>0 and h.p.distance_squared_to(Vector2(buoy.x,BUOY_Y))<22*22:
			buoy.hp-=1;h.p.y=700
			burst(Vector2(buoy.x,BUOY_Y),Color.CORAL,8);sound.emit("pop")
			if buoy.hp<=0:
				goal_result="lost"
				popup(Vector2(buoy.x,BUOY_Y-30),"БУЙ ПОТЕРЯН",Color.CORAL)
	for i in range(hostile.size()-1,-1,-1):
		var p:Vector2=hostile[i].p
		if p.y>DECK+28 or p.x<0 or p.x>480:hostile.remove_at(i)

func gather(dt:float)->void:
	for i in range(pearls.size()-1,-1,-1):
		var gem:=pearls[i]
		if gem.p.distance_to(Vector2(x,DECK))<(125 if rig==1 else 57)+25*levels[MAGNET]:
			gem.p=gem.p.move_toward(Vector2(x,DECK),290*dt)
		else:gem.p+=Vector2(sin(time*3+gem.phase)*9,142)*dt
		if gem.p.distance_to(Vector2(x,DECK))<20:
			collected+=1;gain(5);score+=30
			if collected%(3 if has_relic(PEARLMAIL) else 5)==0:hull=mini(max_hull,hull+1)
			burst(gem.p,Color.AQUAMARINE,5);sound.emit("glass")
			pearls.remove_at(i)
		elif gem.p.y>DECK+35:pearls.remove_at(i)

const MINT_POP:=Color("#80efd6")

func update_goal(dt:float)->void:
	match goal:
		Goal.RESCUE:
			if capsule_sinking():
				capsule.p.y+=(11.0+world*.25+station*.6)*dt
				capsule.p.x=capsule.home+sin(time*.7)*60
				if capsule.p.y>DECK-58:
					capsule.state="lost";goal_result="lost"
					popup(capsule.p+Vector2(0,-30),"КАПСУЛА УТОНУЛА",Color.CORAL)
		Goal.SURVIVAL:
			if survive_left>0:
				survive_left-=dt
				if survive_left<=0:
					# The shoal breaks off when the time is up.
					goal_result="won";ranks_left=0;earn_xp(6)
					for e in enemies:
						if e.hp>0:burst(e.p,ink(e.kind),6);e.hp=0
					popup(Vector2(240,300),"ВЫСТОЯЛИ",MINT_POP)
		Goal.CONVOY:
			if buoy.get("hp",0)>0:buoy.x=240+sin(time*.42)*118
		Goal.HUNT:
			if hunt_left>0:
				hunt_left-=dt
				if hunt_left<=0:
					for e in enemies:
						if e.get("quarry",false) and e.hp>0:
							e.hp=0;goal_result="lost"
							popup(e.p,"ВОЖАК УШЁЛ",Color.CORAL)

func tick(dt:float)->void:
	if phase!="live":return
	time+=dt
	bloom_wait=maxf(0,bloom_wait-dt)
	var was:=x
	x=move_toward(x,clampf(target_x,39,441),390*dt)
	vx=lerpf(vx,(x-was)/maxf(dt,.001),.25)
	invincible=maxf(0,invincible-dt);flash=maxf(0,flash-dt)
	recoil=maxf(0,recoil-dt*5);sonar=maxf(0,sonar-dt*1.1)
	relay_glow=maxf(0,relay_glow-dt*2)
	exposed=maxf(0,exposed-dt);stagger=maxf(0,stagger-dt)
	if rule()==Campaign.Rule.ESCORT and boss_alive() and not escorts_alive():
		escort_wait-=dt
		if escort_wait<=0:spawn_escorts()
	if relay_present:relay.x=(152 if wave%2==0 else 328)+sin(time*.55)*46
	update_goal(dt)
	combo_clock=maxf(0,combo_clock-dt);hit_sound_wait=maxf(0,hit_sound_wait-dt)
	if combo_clock==0:combo=0
	shot_clock-=dt
	if shot_clock<=0:
		volley();shot_clock=fire_interval()
	hostile_clock-=dt
	if hostile_clock<=0:
		# A thin shoal fires less often: the last marksman is not a machine gun.
		var shooters:=enemy_fire()
		hostile_clock=maxf(.6,2.0-station*.1-wave*.12-world*.03)*(1.0+.5/maxi(1,shooters))
	enemy_motion(dt);move_balls(dt);gather(dt)
	for i in range(enemies.size()-1,-1,-1):
		if enemies[i].hp<=0:enemies.remove_at(i)
	for i in range(sparks.size()-1,-1,-1):
		var s:=sparks[i]
		s.life-=dt;s.p+=s.v*dt
		if s.life<=0:sparks.remove_at(i)
	for i in range(arcs.size()-1,-1,-1):
		arcs[i].life-=dt
		if arcs[i].life<=0:arcs.remove_at(i)
	for i in range(popups.size()-1,-1,-1):
		popups[i].p.y-=dt*37;popups[i].life-=dt
		if popups[i].life<=0:popups.remove_at(i)
	if phase=="live":reinforce(dt)
	if enemies.is_empty() and ranks_left==0 and phase=="live" and not capsule_sinking():
		if goal_result=="":goal_result="won"
		if goal==Goal.CONVOY and goal_result=="won":
			hull=mini(max_hull,hull+1);charge=100
			popup(Vector2(buoy.x,BUOY_Y-30),"БУЙ ДОСТАВЛЕН",MINT_POP)
		phase="clear"
		sound.emit("clear")
		# Pearls still in the water drift to the ship when the wave ends.
		for gem in pearls:
			collected+=1;score+=30
			if collected%5==0:hull=mini(max_hull,hull+1)
		pearls.clear();balls.clear();hostile.clear()
