extends SceneTree

const Harbor=preload("res://harbor.tscn")
const Battle=preload("res://game/shoal_battle.gd")
var failed:=false

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,reason:String)->void:
	if not ok:
		failed=true
		printerr("CHECK FAILED: ",reason)

# The pilot goes for most falling balls a little off-centre, as a player would, and sweeps when none are near.
func catching_course(game,sweep:float)->float:
	var soonest:=INF
	var goal:=sweep
	for shot in game.balls:
		if shot.v.y>0 and fmod(absf(shot.p.x)*7.3+shot.life*3.1,1.0)<.7:
			var eta:float=(game.DECK-shot.p.y)/shot.v.y
			if eta<soonest and eta<.9:soonest=eta;goal=game.landing_x(shot)+sin(game.time*2.3)*22
	return goal

func run()->void:
	if OS.get_environment("HARBOR_TEST_PROFILE")!="isolated":
		quit(2);return
	# A new player is shown the prologue before the first dive, once.
	for stale in ["user://shoal.cfg","user://shoal.cfg.bak","user://settings.cfg"]:
		if FileAccess.file_exists(stale):DirAccess.remove_absolute(stale)
	var first=Harbor.instantiate()
	root.add_child(first)
	await process_frame
	first.port.targets.get_node("Dive").pressed.emit()
	var opening=first.port.journal
	check(opening!=null and opening.chapter==0 and first.combat==null,"first dive opens the prologue")
	var pictures:={}
	for i in 12:
		if not is_instance_valid(first.port) or not is_instance_valid(first.port.journal):break
		pictures[first.port.journal.Story.plate(0,first.port.journal.page)]=true
		first.port.journal.controls.get_node("Next").pressed.emit()
	check(pictures.size()==4,"prologue is told over four pictures")
	check(first.combat!=null and first.combat.Settings.noted("prologue"),"prologue leads into the first dive")
	first.leave_battle()
	await process_frame
	first.port.targets.get_node("Dive").pressed.emit()
	check(first.combat!=null,"prologue is not repeated")
	first.leave_battle()
	root.remove_child(first);first.queue_free()
	await process_frame
	# A 0.6 checkpoint has no world or rig fields.
	var old_save:=ConfigFile.new()
	old_save.set_value("battle","site",1);old_save.set_value("battle","wave",2)
	old_save.set_value("battle","phase","prize");old_save.set_value("battle","score",1470)
	old_save.set_value("modules","2",2)
	old_save.save("user://shoal.cfg")
	var original:=FileAccess.get_file_as_bytes("user://shoal.cfg")
	var h=Harbor.instantiate()
	root.add_child(h)
	await process_frame
	h.port.targets.get_node("Chart").pressed.emit()
	h.port.chart.select(2);h.port.chart.go.pressed.emit()
	h.combat.won_wave();h.leave_battle()
	await process_frame
	check(FileAccess.get_file_as_bytes("user://shoal.cfg")==original,"trial leaves legacy checkpoint byte-identical")
	h.port.targets.get_node("Journal").pressed.emit()
	var journal=h.port.journal
	journal.controls.get_node("Entry0").pressed.emit()
	journal.controls.get_node("Next").pressed.emit()
	check(journal.chapter==0 and journal.page==1,"read prologue in port")
	h.pause_game()
	check(journal.chapter==-1,"back to entries")
	h.pause_game()
	check(h.port.journal==null,"close journal")
	h.port.targets.get_node("Atlas").pressed.emit()
	var guide=h.port.guide
	for i in 4:
		guide.get_node("Contact%d"%i).pressed.emit()
		check(guide.selected==i and guide.playing,"select specimen")
		guide.slider.value=.64
		guide._process(.4)
		check(not guide.playing and absf(guide.phase-.64)<.005,"scrub and hold demonstration")
		guide.playback.pressed.emit()
		guide._process(.4)
		check(guide.playing and guide.phase>.64,"resume demonstration")
		guide.practice_button.pressed.emit()
		guide.get_node("Answer%d"%(1-guide.solution)).pressed.emit()
		check(guide.practice and guide.answer!=guide.solution and guide.playback.visible,"practice explains missed counter")
		guide.playback.pressed.emit()
		guide.get_node("Answer%d"%guide.solution).pressed.emit()
		check(guide.answer==guide.solution,"practice accepts counter")
		guide.practice_button.pressed.emit()
		check(not guide.practice and guide.playing and guide.slider.visible,"return to maneuver")
	h.pause_game()
	check(h.port.guide==null and h.port.last_specimen==3,"back from atlas")
	var initial_sound:bool=h.audible
	h.port.targets.get_node("Settings").pressed.emit()
	var sheet=h.port.settings_sheet
	check(sheet!=null,"port opens settings")
	sheet.get_node("Toggle_sound").pressed.emit()
	check(h.audible!=initial_sound,"port sound switch")
	sheet.get_node("Toggle_sound").pressed.emit()
	sheet.get_node("Toggle_music").pressed.emit()
	check(not h.sound.music_enabled,"music switch")
	sheet.get_node("Toggle_music").pressed.emit()
	h.pause_game()
	check(h.port.settings_sheet==null,"back closes settings")
	h.port.targets.get_node("Dive").pressed.emit()
	var deck=h.combat
	check(deck.sim.world==0 and deck.sim.station==1 and deck.sim.wave==2 and deck.sim.phase=="prize" and deck.sim.score==1470 and deck.sim.levels[2]==2,"0.6 save keeps harbor progress")
	deck.replay()
	var game=deck.sim
	check(game.enemies.size()>=10,"first button starts a shoal")
	var touch:=InputEventScreenTouch.new()
	touch.index=0;touch.position=deck.global_position+Vector2(220,577);touch.pressed=true
	root.push_input(touch,true)
	var move:=InputEventScreenDrag.new()
	move.index=0;move.position=touch.position+Vector2(88,0);root.push_input(move,true)
	check(game.target_x>300,"touch steers the ship")
	touch.pressed=false;root.push_input(touch,true)
	deck.pause_battle()
	var age:float=game.time
	deck._physics_process(.5)
	check(game.time==age,"pause freezes attack clocks")
	deck.resume_battle()
	var frames:=0
	var waves:=0
	var choices:=0
	var encounters:=0
	var echoes:=0
	var hits_taken:=0
	var retries:=0
	var health:int=game.hull
	var levelups:=0
	while frames<60*1800 and game.phase!="ending" and retries<40:
		if game.phase=="lost":
			retries+=1;deck.retry();health=game.hull;continue
		if game.phase=="relic":
			var spot:=Vector2i(game.station,game.wave)
			deck.take_relic(deck.relic_offer[0])
			if spot!=Vector2i(game.station,game.wave) or game.phase in ["prize","ending"]:waves+=1
			continue
		if game.phase=="levelup":
			var before_levels:Array=game.levels.duplicate()
			var spot:=Vector2i(game.station,game.wave)
			var pick:int=deck.offer[levelups%deck.offer.size()]
			for control in deck.hud.get_children():
				if control.tooltip_text==deck.MODULES[pick]:control.pressed.emit();break
			check(game.levels!=before_levels,"level-up card installs an upgrade")
			# Cards come at the end of a wave, so the wave is counted once they are chosen.
			if spot!=Vector2i(game.station,game.wave) or game.phase in ["prize","ending"]:waves+=1
			levelups+=1
			continue
		if game.phase=="prize":
			if is_instance_valid(deck.reader):
				encounters+=1
				var current:int=deck.reader.chapter
				deck.reader.controls.get_node("Next").pressed.emit()
				if current==1:
					h.leave_battle()
					await process_frame
					h.enter_battle()
					deck=h.combat;game=deck.sim
					check(deck.reader.chapter==current and deck.reader.page==1,"resume mid-transmission")
				var turns:=0
				while is_instance_valid(deck.reader) and turns<12:
					deck.reader.controls.get_node("Next").pressed.emit();turns+=1
				check(deck.reader==null and game.phase=="prize" and turns==3,"story returns to pending reward")
			if choices==0:
				h.pause_game()
				await process_frame
				check(h.port.saved_phase=="prize","port shows the pending reward")
				h.port.targets.get_node("Dive").pressed.emit()
				deck=h.combat;game=deck.sim
				check(game.phase=="prize","reward restored on restart")
			var previous:Array=game.levels.duplicate()
			var slot:=choices%3
			var selected:int=deck.offer[slot]
			check(deck.offer.size()==3 and deck.offer[0]!=deck.offer[1] and deck.offer[1]!=deck.offer[2] and deck.offer[0]!=deck.offer[2],"workshop offers three different modules")
			for control in deck.hud.get_children():
				if control.tooltip_text==deck.MODULES[selected]:control.pressed.emit()
			check(deck.inspected_module==slot and game.levels==previous and game.phase=="prize","module preview is reversible")
			for control in deck.hud.get_children():
				if control.text=="Установить модуль":control.pressed.emit()
			check((game.levels[selected]==1 if game.FUSES.has(selected) else game.levels[selected]==previous[selected]+1) and game.phase=="lull","install leads into a calm before the next wave")
			if game.phase=="prize":break
			choices+=1
			continue
		var before:=Vector2i(game.station,game.wave)
		game.target_x=catching_course(game,240+sin(game.time*.83+retries*1.7)*186)
		if game.warning_left>0 or game.beam_left>0:
			for lane in game.beam_lanes():
				if absf(game.target_x-lane)<60:game.target_x=lane+(90 if lane<240 else -90)
		if game.spread and game.enemies.size()<4:deck.toggle_pattern(false)
		if game.charge>=100:
			if game.discharge():echoes+=1
		deck._physics_process(1.0/60)
		if game.hull<health:hits_taken+=1
		health=game.hull
		if before!=Vector2i(game.station,game.wave) or game.phase in ["prize","ending"]:waves+=1
		frames+=1
	check(game.phase=="ending","complete campaign, stopped at %d/%d (%s)"%[game.station,game.wave,game.phase])
	check(encounters==2 and is_instance_valid(deck.reader) and deck.reader.chapter==3,"story follows capsule, depot and finale")
	if is_instance_valid(deck.reader):deck.reader.back()
	check(waves==21 and choices==7,"all waves and upgrade choices")
	check(levelups>=5 and game.run_level>=levelups,"experience brings level-ups in battle")
	check(echoes>0 and game.score>0,"hits charge resonance")
	check(deck.stars.size()==7,"every harbor station earns stars")
	print("Combat: ",waves," waves, ",choices," upgrades, ",levelups," level-ups (",game.equipped().size()," ball types), ",echoes," discharges, ",hits_taken," hull hits, ",retries," retries, ",snappedf(frames/60.0,.1)," simulated seconds, stars ",deck.stars.values())
	for world in range(1,Battle.Campaign.NAMES.size()):
		deck.next_sea()
		var inherited:Array=game.levels.duplicate()
		check(game.world==world and game.phase=="arrival","course enters new sea")
		check(game.run_level==0 and game.xp==0,"every sea is a fresh run")
		h.leave_battle()
		await process_frame
		h.port.targets.get_node("Chart").pressed.emit()
		check(h.port.chart.current==world,"chart follows checkpoint")
		h.port.chart.toggle_fauna()
		h.port.chart.step_site(1)
		check(h.port.chart.inspected_site==1,"browse inhabitants on next station")
		check(h.port.chart.tabs[world%4].text==Battle.Campaign.SHORT[world],"page follows selected world")
		var station_pool:=Battle.Fauna.roster(world,1)
		check(station_pool.has(Battle.Fauna.FIRST+world) and station_pool.size()==4 and station_pool!=Battle.Fauna.roster(world,0),"regional encounters change by station")
		h.port.chart.toggle_fauna()
		h.port.chart.select(0)
		check(h.port.chart.go.text=="Пробный бой","chart offers separate trial")
		h.port.chart.go.pressed.emit()
		check(h.combat.trial_world==0,"trial entered from chart")
		h.combat.won_wave()
		check(h.combat.sim.phase=="trial_clear","trial has a separate ending")
		h.leave_battle()
		await process_frame
		h.enter_battle()
		deck=h.combat;game=deck.sim
		check(game.phase=="arrival" and game.levels==inherited,"arrival and modules survive restart")
		deck.equip_and_dive((world-1)%2)
		var new_waves:=0
		var met_boss:=false
		var elapsed:=0
		var sea_retries:=0
		var routes:=0
		var relics_taken:=0
		# Every wave of the sea is fought once at its own place; retries fight it again in the same place.
		var played:={}
		while game.phase!="ending" and sea_retries<40 and elapsed<60*1200:
			if game.phase=="lost":
				sea_retries+=1;deck.retry();continue
			if game.phase in ["prize","levelup","route","relic","event"]:
				# Choices between waves: the wave is counted once the ship moves on.
				match game.phase:
					"prize":deck.choose(deck.offer[played.size()%3])
					"levelup":deck.choose(deck.offer[0])
					"route":deck.pick_route(0);routes+=1
					"relic":deck.take_relic(deck.relic_offer[0]);relics_taken+=1
					"event":deck.resolve_event(deck.Campaign.EVENTS[deck.event_id].options.size()-1)
				continue
			if game.phase=="live":played[Vector2i(game.station,game.wave)]=true
			if game.station==Battle.Campaign.last_station(world) and game.wave==2 and game.time==0:
				for enemy in game.enemies:
					if enemy.kind==Battle.KEEPER:met_boss=true
			game.target_x=catching_course(game,240+sin(game.time*.83+sea_retries*1.7)*186)
			if game.warning_left>0 or game.beam_left>0:
				for lane in game.beam_lanes():
					if absf(game.target_x-lane)<60:game.target_x=lane+(90 if lane<240 else -90)
			if game.charge>=100:game.discharge()
			deck._physics_process(1.0/60)
			elapsed+=1
		new_waves=played.size()
		check(new_waves==Battle.Campaign.STATIONS[world].size()*3 and game.phase=="ending","complete sea "+str(world))
		check(met_boss,"met regional guardian in final wave")
		check(routes==Battle.Campaign.STATIONS[world].size()-1,"a course is chosen before every station after the first")
		check(is_instance_valid(deck.reader) and deck.reader.chapter==3+world,"story at sea ending")
		if is_instance_valid(deck.reader):deck.reader.back()
		print("Sea ",world,": ",new_waves," waves, ",sea_retries," retries, level ",game.run_level,", balls ",game.equipped(),", ",snappedf(elapsed/60.0,.1)," simulated seconds")
	h.leave_battle()
	await process_frame
	h.port.targets.get_node("Atlas").pressed.emit()
	h.port.guide.get_node("Regional").pressed.emit()
	var chart=h.port.chart
	check(chart.fauna_open and chart.selected==19,"atlas opens last sea")
	chart.select(19)
	chart.step_site(2)
	chart.go.pressed.emit()
	check(h.combat.trial_world==19 and h.combat.sim.station==2 and h.combat.sim.wave==2,"try last boss from regional atlas")
	h.leave_battle()
	await process_frame
	h.enter_battle()
	deck=h.combat;game=deck.sim
	check(game.phase=="ending" and game.world==19,"final checkpoint survives a boss trial")
	deck.replay()
	for i in 5:game.invincible=0;game.player_hit()
	check(game.phase=="lost","hull failure")
	deck.retry()
	check(game.hull==5 and game.phase=="live","retry wave")
	game.charge=100;game.hostile.append({"p":Vector2.ZERO,"v":Vector2.DOWN})
	check(game.discharge() and game.hostile.is_empty() and game.charge==0,"resonance clears hostile shots")
	game.station=6;game.wave=2;game.start_wave()
	game.boss_timer=.05;game.tick(.06)
	check(game.warning_left>0,"boss telegraphs a lane")
	game.invincible=0;game.warning_left=.01;game.tick(.02)
	check(game.hull==4,"boss lane can hit stationary ship")
	var idle:=Battle.new()
	idle.start_wave()
	for i in 2400:
		idle.tick(1.0/60)
		if idle.phase!="live":break
	check(idle.phase=="lost" or idle.hull<=2,"incoming fire threatens an idle player")
	var ice:=Battle.new()
	ice.world=1;ice.start_wave()
	ice.balls.append({"p":ice.prism_position(),"v":Vector2.UP*430,"life":3.0,"last":-1,"power":1,"bank":0,"relay":false})
	ice.move_balls(.005);ice.move_balls(.005)
	check(ice.balls.size()==2 and ice.balls[0].v.x*ice.balls[1].v.x<0,"prism splits each incoming ball just once")
	var hot:=Battle.new()
	hot.world=2;hot.station=3;hot.wave=2;hot.start_wave()
	hot.balls.append({"p":Vector2(hot.vent_position(),390),"v":Vector2.UP*430,"life":3.0,"last":-1,"power":1,"bank":0,"relay":false})
	hot.move_balls(.06)
	check(absf(hot.balls[0].v.x)>5,"rift current bends projectiles")
	hot.boss_lane=170;hot.beam_left=.2;hot.invincible=0;hot.x=hot.second_chimney();hot.enemy_motion(.01)
	check(hot.hull==4,"second chimney hits after the warning")
	ice.rig=0;ice.charge=100;ice.discharge()
	check(ice.charge==18,"capacitor keeps charge after discharge")
	var synergy:=Battle.new()
	synergy.levels[synergy.STORM_ICE]=1
	synergy.start_wave()
	var a:Dictionary=synergy.enemies[0]
	var b:Dictionary=synergy.enemies[1]
	b.p=a.p+Vector2(45,0)
	var old_hp:float=b.hp
	var ball:Dictionary={"p":a.p+Vector2(0,12),"v":Vector2.UP*430,"bank":0,"power":1,"last":-1,"kind":synergy.STORM_ICE,"split":false}
	synergy.impact(ball,a)
	check(a.slow>0 and b.hp<old_hp and b.slow>0,"storm-ice fusion freezes and chains even without a bank")
	# Ball types are per ball: a volley cycles through the installed types.
	var mixed:=Battle.new()
	mixed.levels[mixed.CRYO]=1;mixed.levels[mixed.VENOM]=1
	mixed.start_wave();mixed.balls.clear();mixed.volley()
	var kinds:={}
	for shot in mixed.balls:kinds[shot.kind]=true
	check(kinds.has(mixed.CRYO) and kinds.has(mixed.VENOM),"volley mixes installed ball types")
	# Venom burns over time.
	var toxin:=Battle.new()
	toxin.levels[toxin.VENOM]=2
	toxin.start_wave()
	var victim:Dictionary=toxin.enemies[0]
	victim.hp=50;victim.max=50
	toxin.impact({"p":victim.p+Vector2(0,10),"v":Vector2.UP*430,"bank":0,"power":1,"last":-1,"kind":toxin.VENOM,"split":false},victim)
	var after_hit:float=victim.hp
	toxin.enemy_motion(1.0)
	check(victim.venom>0 and victim.hp<after_hit-1,"venom keeps burning after the hit")
	# A bubble ball bursts into extra balls once.
	var foam:=Battle.new()
	foam.levels[foam.BUBBLE]=2
	foam.start_wave();foam.balls.clear()
	var host:Dictionary=foam.enemies[0]
	host.hp=99
	var bubble:={"p":host.p+Vector2(0,10),"v":Vector2.UP*430,"bank":0,"power":2,"last":-1,"kind":foam.BUBBLE,"split":false,"life":3.0,"relay":false,"gold":false,"pierce":0}
	foam.balls.append(bubble)
	foam.impact(bubble,host)
	foam.move_balls(.001)
	check(foam.balls.size()==4 and bubble.split,"bubble ball bursts into smaller balls")
	# Fusion: two maxed types merge and free a slot; the fusion card comes first.
	var forge:=Battle.new()
	forge.levels[forge.ARC]=3;forge.levels[forge.CRYO]=3;forge.levels[forge.HARPOON]=1
	check(forge.fusable(forge.STORM_ICE) and forge.slots_used()==3,"maxed pair can fuse")
	forge.install(forge.STORM_ICE)
	check(forge.levels[forge.ARC]==0 and forge.levels[forge.CRYO]==0 and forge.slots_used()==2 and forge.owned_trait(forge.ARC)==4,"fusion replaces its parts")
	# Experience: kills fill the bar and queue level-ups.
	# A caught ball is tempered: it hits harder, up to three catches.
	var smith:=Battle.new()
	smith.start_wave();smith.balls.clear()
	smith.balls.append({"p":Vector2(smith.x+30,smith.DECK-3),"v":Vector2(0,430),"life":2.0,"last":-1,"power":1.0,"bank":0,"relay":false,"gold":false,"pierce":0})
	for i in 5:
		smith.balls[0].p=Vector2(smith.x+30,smith.DECK-3);smith.balls[0].v=Vector2(0,430)
		smith.move_balls(.02)
	check(smith.balls[0].temper==smith.TEMPER_MAX and absf(smith.balls[0].power-(1.0+smith.TEMPER_MAX*smith.TEMPER_POWER))<.01,"catches temper a ball up to the limit")
	# A guardian fights in three phases: each third stuns it, calls a rank and speeds it up.
	var duel:=Battle.new()
	duel.world=5;duel.station=2;duel.wave=2;duel.start_wave()
	var guardian:Dictionary={}
	for e in duel.enemies:
		if e.kind==duel.KEEPER:guardian=e
	var company:=duel.enemies.size()
	duel.hostile.append({"p":Vector2(100,300),"v":Vector2.DOWN})
	duel.hurt(guardian,guardian.max*.4)
	check(duel.boss_phase==1 and duel.stagger>0 and duel.hostile.is_empty() and duel.enemies.size()==company+4,"guardian enters its second phase")
	duel.hurt(guardian,guardian.max*.3)
	check(duel.boss_phase==2 and duel.enemies.size()==company+9,"guardian enters its last phase")
	duel.stagger=0;duel.boss_timer=.01;duel.tick(.02);duel.warning_left=.01;duel.tick(.02)
	check(duel.fury_wait>0,"last phase follows every attack with an aimed burst")
	# The third wave of a station is led by a pack leader that drops three pearls.
	var pack:=Battle.new()
	pack.world=4;pack.station=0;pack.wave=2;pack.start_wave()
	var leader:Dictionary={}
	for e in pack.enemies:
		if e.get("elite",false):leader=e
	check(not leader.is_empty() and leader.max>20,"third wave has a pack leader")
	pack.wrecks=3;pack.hurt(leader,leader.hp+1)
	check(pack.pearls.size()>=3,"pack leader drops pearls")
	# The last of a shoal draws the balls in, so a wave does not drag.
	var hunt:=Battle.new()
	hunt.start_wave();hunt.ranks_left=0
	while hunt.enemies.size()>1:hunt.enemies.pop_back()
	hunt.enemies[0].p=Vector2(100,200);hunt.balls.clear()
	hunt.balls.append({"p":Vector2(380,500),"v":Vector2.UP*430,"life":3.0,"last":-1,"power":1.0,"bank":0,"relay":false,"gold":false,"pierce":0})
	for i in 30:hunt.move_balls(1.0/60)
	check(hunt.balls.is_empty() or hunt.balls[0].v.x<-60,"balls home in on the last of the shoal")
	# Level-up cards wait for the end of the wave, and a calm comes before the next shoal.
	var calm_h=Harbor.instantiate()
	root.add_child(calm_h)
	await process_frame
	calm_h.enter_battle()
	var cd=calm_h.combat
	cd.sim.world=0;cd.sim.station=1;cd.sim.wave=0;cd.sim.rig=0;cd.fresh_loadout();cd.begin_wave();cd.rebuild()
	cd.sim.earn_xp(cd.sim.xp_needed()+.5)
	cd._physics_process(1.0/60)
	check(cd.sim.phase=="live" and cd.sim.levelups==1,"level-up does not stop the fight")
	cd.sim.enemies.clear();cd.sim.ranks_left=0
	cd._physics_process(1.0/60)
	check(cd.sim.phase=="levelup","level-up cards come when the wave is won")
	cd.choose(cd.offer[0])
	check(cd.sim.phase=="lull" and cd.sim.wave==1 and cd.sim.enemies.is_empty(),"a calm follows the cards")
	for i in 60:cd._physics_process(1.0/60)
	check(cd.sim.phase=="lull","the calm lasts")
	for i in 120:cd._physics_process(1.0/60)
	check(cd.sim.phase=="live" and not cd.sim.enemies.is_empty(),"the next shoal arrives after the calm")
	calm_h.leave_battle()
	root.remove_child(calm_h);calm_h.queue_free()
	await process_frame
	await route_checks()
	var learner:=Battle.new()
	learner.start_wave()
	learner.earn_xp(learner.xp_needed()+.5)
	check(learner.levelups==1 and learner.run_level==1,"experience triggers a level-up")
	# A centred catch turns the ball gold and renews it.
	var catcher:=Battle.new()
	catcher.start_wave()
	catcher.balls.clear()
	catcher.balls.append({"p":Vector2(catcher.x+2,catcher.DECK-3),"v":Vector2(0,430),"life":.2,"last":-1,"power":1,"bank":1,"relay":false,"gold":false,"pierce":0})
	catcher.move_balls(.02)
	check(catcher.balls.size()==1 and catcher.balls[0].gold and catcher.balls[0].power>2 and catcher.balls[0].life>4,"perfect catch makes a golden renewed ball")
	catcher.balls[0].p=Vector2(catcher.x+30,catcher.DECK-3);catcher.balls[0].v=Vector2(0,430);catcher.balls[0].gold=false;catcher.balls[0].power=1
	catcher.move_balls(.02)
	check(not catcher.balls[0].gold and catcher.balls[0].v.y<0,"edge catch returns a plain ball")
	var falling:={"p":Vector2(100,300),"v":Vector2(200,200)}
	var lx:float=catcher.landing_x(falling)
	check(lx>=catcher.LEFT and lx<=catcher.RIGHT,"landing mark stays inside the walls")
	# Harpoon goes through a regular enemy without bouncing.
	var spear:=Battle.new()
	spear.levels[spear.HARPOON]=1
	spear.start_wave()
	var prey:Dictionary=spear.enemies[0]
	var shaft:Dictionary={"p":prey.p+Vector2(0,10),"v":Vector2.UP*430,"bank":0,"power":1,"last":-1,"pierce":1,"kind":spear.HARPOON,"split":false}
	spear.impact(shaft,prey)
	check(shaft.v.y<0 and shaft.pierce==0,"harpoon pierces and keeps its heading")
	# Shield absorbs the first blow of a wave.
	var guard:=Battle.new()
	guard.levels[guard.SHIELD]=1
	guard.start_wave();guard.invincible=0
	guard.player_hit()
	check(guard.hull==5 and guard.shield_charges==0,"shield absorbs one hit")
	# Guardian rules.
	var exposed:=Battle.new()
	exposed.world=2;exposed.station=3;exposed.wave=2;exposed.start_wave()
	var plain:={"bank":0,"power":1}
	var closed:float=exposed.boss_factor(plain)
	exposed.charge=100;exposed.discharge()
	check(exposed.boss_factor(plain)>closed*2,"resonance opens the exposed guardian")
	var escorted:=Battle.new()
	escorted.world=3;escorted.station=2;escorted.wave=2;escorted.start_wave()
	check(escorted.escorts_alive() and escorted.boss_factor(plain)<.2,"escort guards the guardian")
	for e in escorted.enemies:
		if e.get("escort",false):e.hp=0
	check(not escorted.escorts_alive() and escorted.boss_factor(plain)>1,"guardian opens after its escort falls")
	var cycle:=Battle.new()
	cycle.world=4;cycle.station=2;cycle.wave=2;cycle.start_wave()
	cycle.time=.5
	var shielded:=cycle.boss_factor(plain)
	cycle.time=3.0
	check(shielded<cycle.boss_factor(plain),"cycling guardian shield")
	# Overdrive speeds charge but a hit burns it.
	var hot_core:=Battle.new()
	hot_core.levels[hot_core.OVERDRIVE]=1
	hot_core.charge=0;hot_core.gain(10)
	check(absf(hot_core.charge-12)<.01,"overdrive speeds charging")
	hot_core.charge=50;hot_core.invincible=0;hot_core.player_hit()
	check(hot_core.charge==30,"overdrive pays with charge on a hit")
	quit(1 if failed else 0)


# Routes, goals, relics, meetings, echoes, the tide and the play log.
func route_checks()->void:
	var r=Harbor.instantiate()
	root.add_child(r)
	await process_frame
	r.enter_battle()
	var d=r.combat
	var g=d.sim
	g.world=4;g.station=0;g.wave=2;g.rig=0;d.fresh_loadout();g.hull=g.max_hull;d.begin_wave();d.rebuild()
	g.enemies.clear();g.ranks_left=0;g.capsule={};g.levelups=0
	d._physics_process(1.0/60)
	check(g.phase=="prize" and d.steps==["route","advance"],"a station's reward is followed by a course")
	d.choose(d.offer[0])
	check(g.phase=="route" and d.route_options.size()==3 and g.Course.CALM in d.route_options,"three courses are offered")
	var hull_before:int=g.hull
	g.hull=2
	d.pick_route(d.route_options.find(g.Course.CALM))
	check(g.station==1 and g.wave==2 and g.phase=="route" and g.hull==mini(g.max_hull,5),"quiet water skips a station and mends the hull")
	d.pick_route(d.route_options.find(g.Course.CALM))
	check(g.station==2 and g.wave==2 and g.phase=="lull","quiet water before the guardian goes straight to it")
	# Dangerous water: stronger shoal, a relic at the end of the station.
	g.station=0;g.wave=2;g.phase="route";d.steps=["advance"];d.route_options=[0,g.Course.DANGER,2]
	d.pick_route(1)
	check(g.node==g.Course.DANGER and g.station==1 and g.wave==0,"dangerous water is sailed next")
	for i in 200:d._physics_process(1.0/60)
	var strong:=false
	for e in g.enemies:
		if e.max>8:strong=true
	check(strong and g.hp_scale(g.Fauna.FIRST)>1.3,"dangerous water hardens the shoal")
	g.wave=2;g.enemies.clear();g.ranks_left=0;g.capsule={};g.levelups=0;g.phase="live"
	d._physics_process(1.0/60)
	check(g.phase=="relic" and d.relic_offer.size()==3,"dangerous water ends with a relic")
	d.take_relic(g.GLASS)
	check(g.has_relic(g.GLASS) and g.max_hull==g.MAX_HULL+d.Base.bonus(d.base_levels,d.Base.INFIRMARY)-2 and g.phase=="prize","a relic is taken and has its cost")
	# Meetings.
	d.event_id=1;g.phase="event";var pearls_before:int=d.bank;d.steps=["advance"]
	d.resolve_event(1)
	check(d.bank==pearls_before+12 and g.phase=="lull","a meeting pays out and the dive goes on")
	d.event_id=0;g.phase="event";d.bank=0;d.steps=["advance"]
	d.resolve_event(0)
	check(g.phase=="event","a choice that cannot be paid for is refused")
	d.resolve_event(2)
	# Goals.
	g.world=3;g.station=1;g.wave=1;d.begin_wave()
	check(g.goal==g.Goal.RESCUE and g.capsule_sinking(),"a rescue wave has a sinking capsule")
	for i in g.RESCUE_HITS:
		var ball:={"p":g.capsule.p+Vector2(0,30),"v":Vector2.UP*430,"life":3.0,"last":-1,"power":1.0,"bank":0,"relay":false,"gold":false,"pierce":0,"kind":-1,"split":false}
		g.push_capsule(ball)
	check(g.capsule.state=="saved" and g.echo_saved and g.goal_result=="won","enough strikes bring the capsule up")
	g.enemies.clear();g.ranks_left=0;d.hitstop=0
	d._physics_process(1.0/60)
	check(d.echoes.has("3"),"the rescued echo is kept for the chart")
	g.world=4;g.station=1;g.wave=1;d.begin_wave()
	check(g.goal==g.Goal.SURVIVAL and g.ranks_left==99,"a survival wave never runs out of ranks")
	g.survive_left=.01;d.hitstop=0
	d._physics_process(1.0/30)
	check(g.ranks_left==0 and g.goal_result=="won","the shoal breaks off when the time is up")
	g.world=3;g.station=1;g.wave=2;d.begin_wave()
	var quarry:={}
	for e in g.enemies:
		if e.get("quarry",false):quarry=e
	check(g.goal==g.Goal.HUNT and not quarry.is_empty(),"a hunt has a quarry")
	g.hurt(quarry,9999)
	check(g.relic_due and g.goal_result=="won","a caught quarry earns a relic")
	g.world=3;g.station=0;g.wave=1;d.begin_wave()
	check(g.goal==g.Goal.CONVOY and g.buoy.hp==3,"a convoy guards a buoy")
	g.hostile.append({"p":Vector2(g.buoy.x,g.BUOY_Y),"v":Vector2.ZERO})
	g.enemy_motion(1.0/60)
	check(g.buoy.hp==2,"shots hit the buoy")
	# The tide rises after the last sea.
	g.world=19;g.phase="ending";var tide:int=g.tide
	d.replay()
	check(g.tide==tide+1 and g.hp_scale(g.JELLY)>1.25,"a new dive after the last sea raises the tide")
	g.tide=0
	check(FileAccess.file_exists(d.LOG_PATH),"finished waves are logged")
	r.leave_battle()
	root.remove_child(r);r.queue_free()
	await process_frame
