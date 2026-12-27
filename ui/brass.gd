class_name Brass
extends Control

const IVORY := Color("fff0cb")
const GOLD := Color("eab564")
const LIT := Color("ffd66b")
const BRONZE := Color("906237")
const INK := Color("0d1719")
const MILK := Color("fcf4da")
const FONT := preload("res://assets/fonts/Jost.ttf")
const FACE := preload("res://assets/fonts/PoiretOne.ttf")
const POSTER := preload("res://assets/art/meridian.png")
var tall := FontVariation.new()

func _init() -> void:
	tall.base_font = FACE
	tall.variation_embolden = .52
	tall.variation_transform = Transform2D(0.0,Vector2(.8,1),0,Vector2.ZERO)
	tall.spacing_glyph = 2
	size = Vector2(1600,900)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func lettering(s: String, x: float,y: float, px: int=24,col: Color=IVORY, align: float=.5, deco:=false, raw:=false) -> void:
	if not raw: s = tr(s)
	var f: Font = tall if deco else FONT
	var pos := Vector2(roundf(x-f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*align),roundf(y))
	draw_string_outline(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color(0,0,0,.68*col.a))
	draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func diamond(pos: Vector2, r: float, c: Color=GOLD) -> void:
	draw_colored_polygon(PackedVector2Array([pos+Vector2.UP*r,pos+Vector2.RIGHT*r*.73,pos+Vector2.DOWN*r,pos+Vector2.LEFT*r*.73]),c)

func flourish(x: float, y: float, w: float, c: Color=GOLD) -> void:
	var mid := Vector2(x,y)
	diamond(mid,7,c)
	for side: int in [-1,1]:
		var dir := Vector2(side,0)
		draw_line(mid+dir*11,mid+dir*w,c,1.5,true)
		draw_line(mid+dir*20+Vector2.DOWN*4,mid+dir*w*.77+Vector2.DOWN*4,c.darkened(.3),1,true)
		diamond(mid+dir*w,3,c)

func plaque(rect: Rect2, bg:=Color("0e1719ee")) -> void:
	draw_rect(rect.grow(6),Color("080907ad"))
	draw_rect(rect.grow(4),BRONZE,false,3)
	draw_rect(rect,bg)
	draw_rect(rect,GOLD,false,1.7)
	draw_rect(rect.grow(-6),BRONZE,false,1.5)
	for x in [rect.position.x,rect.end.x]:
		for y in [rect.position.y,rect.end.y]:
			diamond(Vector2(x,y),6)

func choice(s: String, y: float, active: bool, px:=33, x:=800.0) -> void:
	s = tr(s)
	var half := tall.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5+22
	if active:
		for side: int in [-1,1]:
			var p := Vector2(x+side*half,y-px*.36)
			diamond(p,7,LIT)
			draw_line(p+Vector2(side*8,0),p+Vector2(side*47,0),GOLD,1.7,true)
			draw_line(p+Vector2(side*14,4),p+Vector2(side*35,4),BRONZE,1.2,true)
	lettering(s,x,y,px,LIT if active else IVORY,.5,true)

# Slim capitals are separate from the wide lettering used on posters.
var capitals: FontVariation

func marquee(s: String, x: float,y: float, px: int, color: Color=IVORY) -> void:
	if not capitals:
		capitals = FontVariation.new()
		capitals.base_font = FACE
		capitals.variation_transform = Transform2D(0., Vector2(.59,1),0,Vector2.ZERO)
		capitals.variation_embolden = 1.36
		capitals.spacing_glyph = -2
	s = tr(s).to_upper()
	var pos := Vector2(roundf(x-.5*capitals.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x),y)
	draw_string_outline(capitals,pos+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color("040505bd"))
	draw_string_outline(capitals,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,2,Color("110b06e5"))
	draw_string(capitals,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)
