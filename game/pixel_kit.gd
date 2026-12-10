extends RefCounted

# Small sprites built pixel by pixel, so balls, shots and pearls sit on the same grid as the creature art.
# Every ball type has its own silhouette: the shape tells the type, the colour only confirms it.
const INK:=Color("#0c1829")
const GOLD:=Color("#ffc779")
const SIZE:=20
const PLAIN:=-1
const HOSTILE:=-2
const PEARL:=-3
# Indices match the module list of the battle: spark, ice, harpoon, anchor, venom, bubble, then six fusions.
const SPARK:=1
const ICE:=2
const HARPOON:=3
const ANCHOR:=4
const VENOM:=8
const BUBBLE:=9
static var cache:Dictionary={}

static func inside(kind:int,x:float,y:float)->bool:
	var ax:=absf(x)
	var ay:=absf(y)
	var d:=sqrt(x*x+y*y)
	match kind:
		PLAIN:return d<=4.3
		SPARK:return ax+ay<=7.6 and (ax<=1.6 or ay<=1.6 or ax+ay<=4.4)
		ICE:return ax<=4.6 and ay+ax*.6<=6.8
		HARPOON:return ax*2.1+ay<=8.2
		ANCHOR:return d<=6.7
		VENOM:return (y>=-1.0 and x*x+(y-1.6)*(y-1.6)<=4.7*4.7) or (y<-1.0 and ax<=(y+8.0)*.62)
		BUBBLE:return d<=6.4
		HOSTILE:return ax+ay<=5.6
		PEARL:return ax*1.3+ay<=7.2
	return d<=6.2

# One sprite per type, plain or golden. A fusion shows both parent colours split along a diagonal.
static func ball(kind:int,gold:bool,body:Color,second:Color=Color.TRANSPARENT)->Texture2D:
	var key:="%d_%s"%[kind,gold]
	if cache.has(key):return cache[key]
	var image:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	var mid:=(SIZE-1)*.5
	var mask:=[]
	for y in SIZE:
		for x in SIZE:mask.append(inside(kind,x-mid,y-mid))
	var edge:=[]
	for y in SIZE:
		for x in SIZE:
			var near:=false
			if not mask[y*SIZE+x]:
				for o in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
					var nx:int=x+o.x
					var ny:int=y+o.y
					if nx>=0 and ny>=0 and nx<SIZE and ny<SIZE and mask[ny*SIZE+nx]:near=true
			edge.append(near)
	for y in SIZE:
		for x in SIZE:
			var i:=y*SIZE+x
			var fx:=x-mid
			var fy:=y-mid
			if mask[i]:
				var c:=body
				if second.a>0 and fx-fy>0:c=second
				if gold:c=c.lerp(GOLD,.78)
				var lean:=fx+fy
				if lean<-3.0:c=c.lerp(Color.WHITE,.5)
				elif lean>3.0:c=c.darkened(.3)
				if kind==BUBBLE and sqrt(fx*fx+fy*fy)<4.4 and not (fx<-1 and fy<-1 and fx+fy>-6):c=Color(c,.3)
				if kind==ANCHOR and absf(sqrt(fx*fx+fy*fy)-4.2)<.7:c=c.darkened(.45)
				if kind==VENOM and (int(x)+int(y)*2)%5==0 and fy>-1:c=c.darkened(.4)
				if kind==HOSTILE:c=Color("#ff765f") if lean>-1.5 else Color("#ffc0a8")
				if absf(fx)<=1 and absf(fy)<=1 and kind!=BUBBLE and kind!=PEARL:c=Color.WHITE
				image.set_pixel(x,y,c)
			elif edge[i]:
				image.set_pixel(x,y,Color("#4a1f39") if kind==HOSTILE else INK)
			elif gold:
				# A golden ball carries a second bright rim outside its outline.
				var rim:=false
				for o in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
					var nx:int=x+o.x
					var ny:int=y+o.y
					if nx>=0 and ny>=0 and nx<SIZE and ny<SIZE and edge[ny*SIZE+nx]:rim=true
				if rim:image.set_pixel(x,y,Color("#ffe9a6"))
	var texture:=ImageTexture.create_from_image(image)
	cache[key]=texture
	return texture

# Rounds a centre to whole pixels so a sprite never lands between them.
static func corner(center:Vector2,scale:=1)->Vector2:
	return (center-Vector2.ONE*SIZE*scale*.5).round()
