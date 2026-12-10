extends SceneTree

const Harbor=preload("res://harbor.tscn")
const Story=preload("res://game/harbor_story.gd")
const Reader=preload("res://game/story_reader.gd")
var problems:=0

func _initialize()->void:
	call_deferred("run")

func expect(ok:bool,detail:String)->void:
	if not ok:
		problems+=1
		printerr(detail)

func settle()->void:
	for i in 4:await process_frame

func check_labels(game)->void:
	for n in game.ui.get_children():
		if n is Label and n.has_meta("bounds"):
			var bounds:Rect2=n.get_meta("bounds")
			expect(bounds.grow(1).encloses(n.get_rect()),"Label overflow: "+n.text+" "+str(n.size)+" / "+str(bounds.size))

func run()->void:
	var game=Harbor.instantiate()
	root.add_child(game)
	await settle()
	var font:=preload("res://game/lettering.gd").BODY
	var headings:=preload("res://game/lettering.gd").BOOK
	var prose:=preload("res://game/lettering.gd").PROSE
	for title in Story.TITLES:
		expect(headings.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x<=191,"Journal title clipped: "+title)
	var guide:=preload("res://game/field_guide.gd")
	for note in guide.NOTES:
		var note_height:=font.get_multiline_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,337,16).y
		expect(506-font.get_ascent(16)+note_height<=550,"Field note clipped: "+note)
	for chapter in Story.BEATS:
		for beat in chapter:
			var px:=Reader.dialogue_size(beat[1])
			var text_size:=prose.get_multiline_string_size(beat[1],HORIZONTAL_ALIGNMENT_LEFT,Reader.DIALOGUE.size.x,px)
			expect(text_size.y<=Reader.DIALOGUE.size.y,"Story dialogue overflows ticket: "+beat[1])
	for route in ["mail","tug"]:
		game.route=route
		for i in 7:
			game.station=i
			game.step=0
			game.briefing()
			await settle()
			var card:PanelContainer=game.ui.get_node("Transmission")
			var message:Label=card.find_child("Message",true,false)
			var action:Button=card.find_children("*","Button",true,false)[0]
			var inside:=card.get_global_rect().grow(-15)
			expect(inside.encloses(message.get_global_rect()),"Radio overflow at "+str(i))
			expect(message.get_global_rect().end.y+8<=action.global_position.y,"Radio overlaps button")
			expect(game.ui.get_global_rect().encloses(card.get_global_rect()),"Card outside visible stage")
			var visual_lines:=message.get_line_count()
			expect(visual_lines>1 and visual_lines==message.get_visible_line_count(),"Clipped message")
			check_labels(game)
			for j in game.beats[i].size():
				game.step=j;game.configure();game.begin_play()
				await settle()
				check_labels(game)
				game.misses=3
				game.miss("Приёмник ждёт сигнал, прошедший через все отмеченные отражатели.")
				await settle()
				check_labels(game)
				game.mode="caught";game.refresh()
				await settle()
				check_labels(game)
	for mode in ["title","pause","wreck","end"]:
		game.mode=mode;game.refresh()
		await settle()
		check_labels(game)
	print("Layout regressions: ",problems)
	quit(1 if problems else 0)
