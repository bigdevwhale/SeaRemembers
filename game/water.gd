extends Node2D

const Painting = preload("res://art/seas/sea-00.webp")
const Backdrop = preload("res://game/backdrop.gd")
var painting := Backdrop.new()
const Objects = preload("res://art/harbor_objects.png")
const Sub = preload("res://art/bathyscaphe.png")
const Guardians = preload("res://art/guardians.png")
# The bathyscaphe at battle size and at half size for diagrams.
const SUB_BIG := Rect2(0,0,96,64)
const SUB_SMALL := Rect2(96,0,48,32)
const POD_ART := Rect2(74,7,54,48)
const SHIP_ART := Rect2(64,80,64,48)
const Voyage = preload("res://game/voyage.gd")
const GOLD := Color("#f1bc72")
const SEA := Color("#91e6d4")
const INK := Color("#142e36")
const BRASS := Color("#b98851")
var harbor
const font:=preload("res://fonts/pixel_bold.tres")
var sea_time:=0.0
var ripple_at:=Vector2.ZERO
var ripple_time:=2.0
var ripple_color:=SEA

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	harbor=get_parent()
	# The painting is shown smoothly on its own layer under the pixel sprites.
	painting.show_behind_parent=true
	painting.show_art(Painting)
	add_child(painting)

func _process(dt: float) -> void:
	if harbor.mode not in ["pause","title"]:
		sea_time+=dt*(0.32 if harbor.dragging else 1.0)
		ripple_time+=dt*(0.32 if harbor.dragging else 1.0)
		queue_redraw()

func ripple(pos: Vector2, color: Color) -> void:
	ripple_at=pos
	ripple_color=color
	ripple_time=0

func line(a: Vector2,b: Vector2,col: Color,width:=2.0) -> void:
	draw_line(a,b,col,width,true)

func poly(points: Array,col: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),col)

func circle(p: Vector2,r: float,c: Color) -> void:
	draw_circle(p,r,c,true)

func halo(p: Vector2,r: float,c: Color) -> void:
	for i in range(5,0,-1):
		circle(p,r*i/5.0,Color(c,0.038))

func ring(p: Vector2,r: float,c: Color,w:=1.0) -> void:
	draw_arc(p,r,0,TAU,52,c,w,true)

func vignette(y1: float,y2: float,from: Color,to: Color) -> void:
	var p:=PackedVector2Array([Vector2(0,y1),Vector2(480,y1),Vector2(480,y2),Vector2(0,y2)])
	draw_polygon(p,PackedColorArray([from,from,to,to]))

func _draw() -> void:
	painting.visible=false
	if not is_instance_valid(harbor):return
	var stage: int=harbor.station
	if harbor.mode=="title":return
	if harbor.mode=="combat" and is_instance_valid(harbor.combat) and harbor.combat.sim.world>0:return
	var finale: bool=harbor.mode=="end"
	var zoom:=1.0+stage*0.04
	var cover:float=maxf(harbor.size.x/480.0,harbor.size.y/864.0)
	var sz:=Vector2(500,890)*zoom*cover
	var offset:=(Vector2(480,864)-sz)*0.5+Vector2(sin(sea_time*0.12)*2,cos(sea_time*0.13)*2)
	painting.visible=true
	painting.position=offset;painting.size=sz
	draw_rect(Rect2(-position,harbor.size),Color(0.02,0.12,0.16,0.26))
	if position.y>0:
		vignette(-position.y,0,Color("#051820de"),Color("#051820e8"))
		draw_rect(Rect2(0,864,480,position.y+1),Color("#061c27ef"))
	for i in 52:
		var y:=fposmod(i*113.15-sea_time*(3+i%4),870)
		var x:=fposmod(i*87.7+sin(y*0.017+i)*7,480)
		circle(Vector2(x,y),1.6 if i%7==0 else 0.85,Color(0.8,0.97,0.88,0.16+0.12*sin(i+sea_time)))
	for i in 9:
		var loc:=Vector2(fposmod(480+i*15-sea_time*5,550)-25,430+sin(i+sea_time*0.3)*6+i%3*8)
		poly([loc,loc+Vector2(6,-2),loc+Vector2(10,0),loc+Vector2(5,2)],Color("#72ada776"))
		line(loc+Vector2(8,0),loc+Vector2(13,-3),Color("#72ada766"),1)
	vignette(0,148,Color("#051820e8"),Color("#05182000"))
	if harbor.mode=="combat":return
	if finale:
		halo(Vector2(400,265),120,GOLD)
		poly([Vector2(404,260),Vector2(0,80),Vector2(0,260+sin(sea_time*0.5)*50)],Color("#ffcf833a"))
		vignette(315,730,Color("#03182000"),Color("#041c25f4"))
		draw_rect(Rect2(0,730,480,134),Color("#041c25f5"))
		return
	if harbor.goal.is_empty():return
	if stage==6:
		keeper()
	var goal: Dictionary=harbor.goal
	if goal.kind=="pod":
		var rock:=Voyage.START.lerp(goal.receiver,0.52)
		poly([rock+Vector2(-28,3),rock+Vector2(-15,-21),rock+Vector2(4,-27),rock+Vector2(25,-12),rock+Vector2(28,11),rock+Vector2(11,26),rock+Vector2(-18,21)],Color("#223e43"))
		poly([rock+Vector2(-24,0),rock+Vector2(-15,-21),rock+Vector2(4,-27),rock+Vector2(12,-14)],Color("#5c7975"))
	draw_receivers(goal)
	var points: Array=goal.knots.duplicate()
	if harbor.is_choice() and harbor.alternate:
		points[0]=Vector2(480-points[0].x,points[0].y)
	var surfaces:=Voyage.surfaces(points,goal.receiver,harbor.trim)
	for i in surfaces.size():
		var a:Vector2=surfaces[i][0]
		var b:Vector2=surfaces[i][1]
		var live_echo:bool=harbor.echo_on and (harbor.path.is_empty() or harbor.shot_age<3.0)
		mirror(a,b,live_echo or i>0,i==0)
		if i==1 and harbor.tunable():
			var middle:Vector2=(a+b)*0.5
			ring(middle,30,Color("#dce8df80"))
			draw_string(font,middle+Vector2(-19,46),"%+d°"%(harbor.trim*18),HORIZONTAL_ALIGNMENT_CENTER,38,12,GOLD)
	if harbor.is_choice():
		var alt: Array=points.duplicate()
		alt[0]=Vector2(480-alt[0].x,alt[0].y)
		var seg:Array=Voyage.surfaces(alt,goal.receiver)[0]
		mirror(seg[0],seg[1],false,true)
		for slot in [0,1]:
			var marker:=Vector2(119 if slot==0 else 361,353)
			draw_rect(Rect2(marker-Vector2(60,15),Vector2(120,22)),Color("#08242cdd"))
			draw_string(font,marker+Vector2(-60,1),"Почтовый катер" if slot==0 else "Буксир",HORIZONTAL_ALIGNMENT_CENTER,120,13,GOLD)
	if harbor.shield:
		draw_arc(Voyage.START,55,-PI*0.98,-0.02,44,Color("#89efca"),5,true)
	if harbor.mode=="play" and harbor.path.is_empty():
		var trace: Array=harbor.preview
		var relay:bool=harbor.route=="mail" and stage>=3
		for i in mini(3 if relay else 2,trace.size()):
			var seg:Dictionary=trace[i]
			if i==1 and trace[0].event!="mirror" and trace[0].event!="wall":break
			var to:Vector2=seg.to if i==0 or (relay and i==1) else seg.from.move_toward(seg.to,64)
			draw_dashed_line(seg.from,to,Color("#fae2adba") if harbor.dragging else Color("#c4eee67c"),1.8,6,true)
		if harbor.misses>=3:
			var spot:Vector2=points[0] if points.size() else goal.receiver
			ring(spot,28+sin(sea_time*3)*4,Color("#f9d487b0"),2)
	draw_sub()
	if not harbor.path.is_empty():
		var beam:Vector2=harbor.pulse
		halo(beam,24,GOLD)
		var segment:Dictionary=harbor.path[harbor.path_index]
		var trail:=beam.move_toward(segment.from,36)
		line(beam,trail,Color("#ee86434d"),9)
		line(beam,trail,Color("#ffcd84b0"),4)
		circle(beam,5,Color("#fff6d3"))
	if ripple_time<0.8:
		for j in 2:
			ring(ripple_at,8+ripple_time*(45+j*20),Color(ripple_color,(1-ripple_time/0.8)*0.8),2)
		for i in 8:
			var ray:=Vector2.from_angle(i*TAU/8+.17)
			line(ripple_at+ray*(7+ripple_time*46),ripple_at+ray*(12+ripple_time*52),Color(ripple_color,maxf(0,1-ripple_time*1.6)),2)
	if harbor.hazardous():
		var danger:float=1.0-harbor.warning/harbor.wave_period()
		draw_arc(Voyage.START,61,PI,PI+PI*clampf(danger,0,1),44,Color("#ffa07a") if danger>.65 else Color("#a5c9c4"),2,true)
		if danger>.68:
			var y:=lerpf(110,508,clampf((danger-.68)/.32,0,1))
			line(Vector2(15,y),Vector2(465,y),Color("#ff937aab"),2)
			vignette(y-24,y,Color("#ec875c00"),Color("#ec875c25"))
	vignette(522,614,Color("#05202a00"),Color("#071e28f8"))
	draw_rect(Rect2(0,614,480,250),Color("#071e28f8"))
	line(Vector2(27,615),Vector2(453,615),Color("#497079"),1)

func mirror(a:Vector2,b:Vector2,lit:bool,echo:bool) -> void:
	var p:=(a+b)*0.5
	var n:=(b-a).normalized().orthogonal()
	if echo and harbor.station in [0,1,2,4]:
		var rotation_angle:float=(b-a).angle()
		if absf(rotation_angle)>PI/2:rotation_angle=wrapf(rotation_angle+PI,-PI,PI)
		draw_set_transform(p,rotation_angle)
		var reveal:float=clampf((sea_time-harbor.recalled_at)*2.1,0,1)
		draw_texture_rect_region(Objects,Rect2(-44,-43,88,46),SHIP_ART,Color(0.55,0.94,0.87,0.25))
		if lit and reveal>0:
			var source:=SHIP_ART
			source.size.x*=reveal
			draw_texture_rect_region(Objects,Rect2(-44,-43,88*reveal,46),source,Color(1.0,0.95,0.79,0.93))
		draw_set_transform(Vector2.ZERO,0)
	if echo and not lit:
		halo(p,43,SEA)
		draw_dashed_line(a,b,Color("#c1f5e1"),3,7,true)
		draw_arc(p,24,sea_time*.35,sea_time*.35+4.4,32,Color("#9fe4cf85"),1.4,true)
		for s in [-1,1]:
			line(p+Vector2(s*5,0),p+Vector2(0,s*5),SEA,1.5)
		return
	halo(p,33,GOLD if echo else SEA)
	poly([a,b,b+5*n,a+6*n],Color("#254f55"))
	line(a,b,Color("#513f39"),8)
	line(a,b,GOLD if echo else Color("#c4dde2"),3)
	for t in [0.07,0.27,0.73,0.93]:
		circle(a.lerp(b,t),2.6,Color("#fce9bf"))
	line(a+n*5,b+n*5,Color("#ffdc9482") if echo else Color("#acefdf72"),1)

func draw_receivers(goal: Dictionary) -> void:
	var p:Vector2=goal.receiver
	var active:bool=harbor.mode=="caught"
	if active and goal.kind=="pod":p.y-=minf(32,harbor.success_time*27)
	halo(p,45,GOLD)
	if not harbor.gate_open:
		ring(p,22,Color("#ef9479"),3)
		line(p+Vector2(-16,15),p+Vector2(16,-15),Color("#ef9479"),3)
	draw_arc(p,25,sea_time*.35,sea_time*.35+5,36,Color("#ffe0a390"),1.4,true)
	match goal.kind:
		"pod":
			draw_set_transform(p,-0.13)
			draw_texture_rect_region(Objects,Rect2(-22,-26,44,52),POD_ART)
			draw_set_transform(Vector2.ZERO,0)
		"bell":
			poly([p+Vector2(-15,8),p+Vector2(-11,1),p+Vector2(-9,-12),p+Vector2(-3,-16),p+Vector2(5,-16),p+Vector2(10,-10),p+Vector2(12,2),p+Vector2(16,8)],BRASS)
			line(p+Vector2(-15,8),p+Vector2(15,8),GOLD,3);circle(p+Vector2(0,13),4,GOLD)
		"hook":
			draw_arc(p,11,0,PI*1.6,24,GOLD,5,true);line(p+Vector2(11,0),p+Vector2(11,-18),BRASS,4)
		"lens","radio":
			circle(p,16,BRASS);circle(p,12,INK);circle(p,7,GOLD)
			ring(p,10,SEA);line(p+Vector2(-19,0),p+Vector2(-13,0),GOLD,3)
		_:
			poly([p+Vector2(-13,9),p+Vector2(-6,-4),p+Vector2(-6,-14),p+Vector2(6,-14),p+Vector2(6,-4),p+Vector2(13,9)],BRASS)
			draw_rect(Rect2(p-Vector2(4,13),Vector2(8,8)),Color("#f9e6a3"));line(p+Vector2(-14,10),p+Vector2(14,10),GOLD,3)

func draw_sub() -> void:
	var p:=Voyage.START+Vector2(0,3+sin(sea_time*1.5)*1.5)
	draw_set_transform(p,0)
	var beam:=PackedVector2Array([Vector2(39,7),Vector2(147,-22),Vector2(147,19)])
	draw_polygon(beam,PackedColorArray([Color("#ffe09c68"),Color("#ffe09c00"),Color("#ffe09c00")]))
	draw_texture_rect_region(Sub,Rect2(-48,-38,96,64),SUB_BIG)
	draw_set_transform(Vector2.ZERO,0)

func keeper() -> void:
	var bob:=sin(sea_time*.8)*1.6
	draw_texture_rect_region(Guardians,Rect2(176,roundf(128+bob),128,128),Rect2(0,0,128,128))
	halo(Vector2(240,168+bob),23,GOLD if harbor.gate_open else Color.CORAL)

