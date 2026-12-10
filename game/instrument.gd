extends Control

const Cabin:=preload("res://game/cabin_finish.gd")

const GOLD := Color("#e8b363")
const COPPER := Color("#ad7446")
const IRON := Color("#101b2c")
const LAMP := Color("#7cf1d2")
const EDGE := Color("#456174")
var face := "radio"
var clock := 0.0
var charge := 0.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_process(face in ["radio","dial"])

func _process(delta:float) -> void:
	clock+=delta
	queue_redraw()

func plate(rect:Rect2, bevel:float, color:Color) -> void:
	var a:=rect.position
	var b:=rect.end
	draw_colored_polygon(PackedVector2Array([a+Vector2(bevel,0),Vector2(b.x-bevel,a.y),Vector2(b.x,a.y+bevel),b-Vector2(0,bevel),b-Vector2(bevel,0),Vector2(a.x+bevel,b.y),Vector2(a.x,b.y-bevel),a+Vector2(0,bevel)]),color)

func rivet(p:Vector2) -> void:
	draw_circle(p+Vector2(0,1.3),2.6,Color("#060f19"))
	draw_circle(p,1.8,COPPER)
	draw_line(p-Vector2(1,0),p+Vector2(1,0),GOLD,1)

func _draw() -> void:
	var rect:=Rect2(Vector2.ZERO,size)
	if face in ["radio","console","header"]:
		draw_style_box(Cabin.plate(),rect)
	else:
		plate(rect,8,EDGE)
		plate(rect.grow(-2),6,IRON)
		for x in [9,size.x-9]:
			for y in [10,size.y-10]:rivet(Vector2(x,y))
	if face=="radio":
		var points:=PackedVector2Array()
		for i in 39:
			var envelope:=pow(sin(PI*i/38.0),2)
			points.append(Vector2(size.x-111+i*2.15,31+sin(i*1.52+clock*3)*cos(i*.47-clock)*envelope*9))
		draw_polyline(points,Color("#73e9cc"),1.7,false)
	elif face=="dial":
		var mid:=size.x/2
		for i in range(-16,17):
			var x:=mid+i*10
			var height:=7 if i%4==0 else 3
			draw_line(Vector2(x,size.y-10),Vector2(x,size.y-10-height),EDGE,1)
		var cursor:=mid+charge*155
		draw_colored_polygon(PackedVector2Array([Vector2(cursor-4,size.y-11),Vector2(cursor+4,size.y-11),Vector2(cursor,size.y-16)]),GOLD)
