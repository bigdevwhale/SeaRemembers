extends SceneTree

const Voyage=preload("res://game/voyage.gd")
const Physics=preload("res://game/acoustics.gd")
const Harbor=preload("res://harbor.tscn")
var failed:=false

func _initialize()->void:
	call_deferred("run")

func check(condition:bool,reason:String)->void:
	if not condition:
		failed=true
		printerr("CHECK FAILED: ",reason)

func gesture(game,aim:Vector2)->void:
	var angle:float=(aim-Voyage.START).angle()+PI/2
	var start:=InputEventScreenTouch.new()
	start.index=0;start.pressed=true;start.position=Vector2(240,773)
	root.push_input(start,true)
	var move:=InputEventScreenDrag.new()
	move.index=0;move.position=start.position+Vector2((angle-game.original_angle)/.007,0)
	root.push_input(move,true)
	var release:=InputEventScreenTouch.new()
	release.index=0;release.pressed=false;release.position=move.position
	root.push_input(release,true)

func run()->void:
	# Use an isolated user data directory when running this walkthrough.
	if OS.get_environment("HARBOR_TEST_PROFILE")!="isolated":
		printerr("Run with a temporary APPDATA and HARBOR_TEST_PROFILE=isolated.")
		quit(2);return
	var game=Harbor.instantiate()
	root.add_child(game)
	await process_frame
	for branch in ["mail","tug"]:
		game.start_new()
		var count:=0
		while count<20:
			game.begin_play()
			if game.station==6:
				check(not game.gate_open,"keeper shutter")
				game.guard()
				game.update_wave(game.warning+0.1)
				check(game.gate_open,"keeper opens after shielding")
			var goal:Dictionary=game.goal
			var aim:Vector2=goal.receiver
			if not goal.knots.is_empty():
				aim=goal.knots[0]
				if game.is_choice() and branch=="tug":aim.x=480-aim.x
				game.touch_start(aim,1)
				check(game.echo_on,"touch to activate "+goal.title)
			if game.tunable():
				check(game.trim!=0,"initial mirror angle")
				var off:=Physics.trace((aim-Voyage.START).angle()+PI/2,goal,true,false,game.trim)
				check(off.back().event!="success","misaligned receiver "+goal.title)
				game.tune();game.tune()
			gesture(game,aim)
			check(not game.path.is_empty(),"touch launches "+goal.title)
			for i in 550:
				if game.mode!="play" or game.path.is_empty():break
				game._physics_process(1.0/60)
			if game.mode!="caught":
				check(false,"unreachable "+goal.title+" on "+branch+" ("+str(game.note)+")")
				quit(1);return
			game.advance()
			count+=1
			if game.mode=="end":break
		check(game.mode=="end" and game.finished and count==19,"complete "+branch+" actual "+str(count))
		check(game.route==branch,"saved branch")
		var restored=Harbor.instantiate()
		root.add_child(restored)
		check(restored.finished and restored.route==branch and restored.hits==count,"restore ending")
		restored.free()
	game.start_new();game.station=4;game.step=0;game.configure();game.begin_play()
	game.guard();game.update_wave(game.wave_period()+.1)
	check(game.hp==3 and not game.shield,"shield intercepts wave")
	for i in 3:game.update_wave(game.wave_period()+.1)
	check(game.mode=="wreck","loss")
	game.retry();check(game.mode=="play" and game.hp==3,"recover")
	game.pause_game();var t:float=game.warning;game._physics_process(1);check(game.mode=="pause" and game.warning==t,"pause")
	game.pause_game();game.save_checkpoint()
	var checkpoint=Harbor.instantiate();root.add_child(checkpoint)
	check(checkpoint.station==4 and not checkpoint.finished,"mid-episode checkpoint")
	checkpoint.free()
	game.queue_free()
	await process_frame
	await process_frame
	print("Harbor walkthrough: both branches, 38 receivers, mirror tuning, touch input, shield, loss, pause and checkpoint. Passed: ",not failed)
	quit(1 if failed else 0)

