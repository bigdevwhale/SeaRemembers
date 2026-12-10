extends RefCounted

const Voyage = preload("res://game/voyage.gd")
const RANGE := 1900.0
const PULSE_SPEED := 335.0
const ECHO_SECONDS := 3.0
const EPS := 0.02

static func ray_circle(origin: Vector2, direction: Vector2, center: Vector2, radius: float) -> float:
	var offset := center-origin
	var ahead := offset.dot(direction)
	var cross_distance := offset.length_squared()-ahead*ahead
	if cross_distance>radius*radius:
		return INF
	var distance := ahead-sqrt(maxf(0,radius*radius-cross_distance))
	return distance if distance>EPS else INF

# Each entry ends at the next actual collision. The renderer and the aim preview
# share this trace, including back-face hits and the armed state of the receiver.
static func trace(angle: float, goal: Dictionary, active: bool, alternate: bool, trim := 0) -> Array:
	var origin: Vector2 = Voyage.START
	var direction := Vector2(sin(angle),-cos(angle))
	var points: Array = goal.knots.duplicate()
	if alternate and not points.is_empty():
		points[0]=Vector2(480-points[0].x,points[0].y)
	var mirrors := Voyage.surfaces(points,goal.receiver,trim)
	var walls := [[Vector2(14,110),Vector2(14,564)],[Vector2(466,110),Vector2(466,564)],[Vector2(14,110),Vector2(466,110)],[Vector2(14,564),Vector2(466,564)]]
	var path: Array = []
	var travelled := 0.0
	var marked := 0
	for bounce in 12:
		var distance := RANGE-travelled
		if distance<1:
			break
		var event := "end"
		var index := -1
		var normal := Vector2.ZERO
		for i in mirrors.size()+walls.size():
			if i==0 and not mirrors.is_empty() and not active:
				continue
			var mirror := i<mirrors.size()
			var segment: Array = mirrors[i] if mirror else walls[i-mirrors.size()]
			var intersection = Geometry2D.segment_intersects_segment(origin,origin+direction*distance,segment[0],segment[1])
			if intersection==null:
				continue
			var length := origin.distance_to(intersection)
			if length<=EPS or length>=distance:
				continue
			if mirror and i==0 and travelled+length>PULSE_SPEED*ECHO_SECONDS:
				continue
			distance=length
			normal=(segment[1]-segment[0]).orthogonal().normalized()
			event="mirror" if mirror else ("end" if i==mirrors.size()+3 else "wall")
			index=i
		var to_target := ray_circle(origin,direction,goal.receiver,19)
		if to_target<distance:
			distance=to_target
			event="success" if marked==mirrors.size() else "locked"
		if goal.kind=="pod" and not points.is_empty():
			var rock: Vector2=Voyage.START.lerp(goal.receiver,0.52)
			var to_rock:=ray_circle(origin,direction,rock,26)
			if to_rock<distance:
				distance=to_rock
				event="rock"
		var end := origin+direction*distance
		path.append({"from":origin,"to":end,"length":distance,"event":event})
		travelled+=distance
		if event!="wall" and event!="mirror":
			break
		if event=="mirror" and index==marked:
			marked+=1
		direction=direction.bounce(normal).normalized()
		origin=end+direction*0.08
	return path

