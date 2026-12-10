extends Control

# A painted backdrop. Large paintings are shown smoothly and cover their frame, so the fine pixels of the
# picture stay even at any screen size, while sprites above them keep hard edges.
var texture:Texture2D
var source:=Rect2()
var tint:=Color.WHITE
var anchor:=Vector2(.5,.5)

func _init()->void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func show_art(art:Texture2D,region:=Rect2(),shade:=Color.WHITE)->void:
	if region.size==Vector2.ZERO and art!=null:region=Rect2(Vector2.ZERO,art.get_size())
	if art==texture and region==source and shade==tint:return
	texture=art;source=region;tint=shade
	queue_redraw()

func _draw()->void:
	if texture==null or size.x<=0 or size.y<=0:return
	var crop:=size*minf(source.size.x/size.x,source.size.y/size.y)
	draw_texture_rect_region(texture,Rect2(Vector2.ZERO,size),Rect2(source.position+(source.size-crop)*anchor,crop),tint)
