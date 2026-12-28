extends Node3D
## The cabinet is fixed cover in both headless and rendered matches.
## Only the slats and the status sign move. No navigation rebake on delivery.
const D=preload("res://world/deco.gd")
const BASE:=Vector3(-40.81,0,-23.53)
const PICKUP:=BASE+Vector3(-.57,1.42,.78)
var grille: Node3D
var notice: Node3D
var inside: Node3D
var since:=-1.

func build(l: Node) -> void:
	D.collider(l.shell,BASE+Vector3(0,.52,.33),Vector3(3.83,1.04,1.12))
	# Append after the other districts so pre-existing loot indices stay stable.
	l.feature(PICKUP,"pharmacy","Перевязочная Святой Елены",0)
	if l.sim: return
	position=BASE
	var shop:=D.pivot(self)
	D.box(shop,Vector3(0,1.97,-.06),Vector3(3.84,3.94,.27),"iron")
	for x in [-1,1]:
		D.rod(shop,Vector3(1.81*x,.1,.59),Vector3(1.81*x,3.48,.59),.078,"brass")
		D.box(shop,Vector3(1.81*x,2.,.21),Vector3(.113,3.77,.68),"patina")
	D.box(shop,Vector3(0,.51,.38),Vector3(3.74,1.02,.91),"wood")
	D.box(shop,Vector3(0,1.03,.47),Vector3(3.91,.094,1.05),"onyx")
	for h in [.06,.21,.9,1.03]:
		D.box(shop,Vector3(0,h,.84 if h<1. else 1.),Vector3(3.81,.035,.036),"gilt")
	D.box(shop,Vector3(0,3.66,.35),Vector3(3.61,.62,.65),"ink")
	D.sign_text(shop,Vector3(0,3.69,.7),"P H A R M A C Y",.273,"neon")
	D.batch(shop)
	grille=D.pivot(self,Vector3(0,3.39,.58))
	for j in 17:
		D.box(grille,Vector3(0,-.077-j*.138,0),Vector3(3.53,.129,.054),"patina",Vector3(.32,0,0))
	D.box(grille,Vector3(0,-2.31,.026),Vector3(3.54,.069,.083),"brass")
	D.batch(grille)
	notice=D.pivot(self,Vector3(0,1.78,.687))
	notice.rotation.z=-.17
	D.box(notice,Vector3.ZERO,Vector3(1.43,.57,.047),"wood")
	D.sign_text(notice,Vector3(0,.0,.04),"CLOSED",.193,"ivory")
	inside=D.pivot(self)
	for j in 3:
		var y:=1.61+j*.49
		D.box(inside,Vector3(0,y,.31),Vector3(3.57,.047,.397),"wood")
		for i in 15:
			if (i+3*j)%7==0 or (i>9 and j==2): continue
			var x: float=(i-7)*.22
			var h:=.22+.07*sin(8.7*i+2.6*j)
			D.disc(inside,Vector3(x,y+.026+h*.5,.34),.081,h,["sea","wine","jade","leather"][(i+j*2)%4])
			D.disc(inside,Vector3(x,y+.065+h,.34),.041,.079,"brass")
			D.disc(inside,Vector3(x,y+.027+h*.5,.34),.083,.097,"ivory")
	for i in 3:
		var pack:=D.pivot(inside,Vector3(-.62+i*.41,1.223,.657),.08-.14*i)
		D.box(pack,Vector3.ZERO,Vector3(.34,.27,.39),"white")
		for size in [Vector3(.16,.047,.01),Vector3(.047,.16,.01)]:
			D.box(pack,Vector3(0,0,.2),size,"rose")
	D.box(inside,Vector3(1,1.34,.724),Vector3(1.1,.42,.072),"ink")
	D.sign_text(inside,Vector3(1,1.36,.77),"FIRST AID",.154,"neon")
	D.lamp(inside,Vector3(-.26,2.4,1.03),"ffbd72",2.69,3.69)
	D.batch(inside)
	inside.visible=false

func refresh(w: Survival,eye: Camera3D) -> void:
	if not eye: return
	var near:=eye.global_position.distance_squared_to(BASE)<2500.
	if near!=visible: visible=near
	if w.packages!=3:
		if since>=0.:
			since=-1.
			inside.visible=false
			notice.visible=true
			grille.scale.y=1.
		return
	if since<0.:
		since=w.time
		inside.visible=true
		notice.visible=false
	if near and grille.scale.y>.12:
		grille.scale.y=lerpf(1.,.11,smoothstep(.04,1.18,w.time-since))
