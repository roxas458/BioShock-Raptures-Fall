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
	# Revolved glass with flared lips, printed bands, bevelled heels and
	# corks. Three shared rest meshes, grouped by the batch at the end.
	var flasks:=[bottle("163b35"),bottle("57331a"),bottle("33222b")]
	for j in 3:
		var y:=1.61+j*.49
		D.box(inside,Vector3(0,y,.31),Vector3(3.57,.047,.397),"wood")
		D.box(inside,Vector3(0,y-.017,.52),Vector3(3.54,.013,.024),"brass")
		for i in 16:
			if (i+3*j)%7==0 or (i>9 and j==2): continue
			var n:=MeshInstance3D.new()
			inside.add_child(n)
			n.mesh=flasks[(i/4+j)%3]
			n.position=Vector3((i-7.5)*.212,y+.024,.348+.042*sin(i*3.+j))
			var width:=.91+.14*sin(i*.49+j)
			n.scale=Vector3(width,.91+.19*sin(8.7*i+2.6*j),width)
		for k in 3:
			var ix:=1.12*(k-1)
			D.box(inside,Vector3(ix,y,.531),Vector3(.53,.095,.032),"brass")
			D.box(inside,Vector3(ix,y,.55),Vector3(.507,.078,.01),"ink")
			D.sign_text(inside,Vector3(ix,y,.56),["GAUZE","SPIRITS","TONIC","CAMPHOR","IODINE","ETHER","QUININE","ALUM","RETURNS"][j*3+k],.046,"ivory")
	for i in 2:
		var pack:=D.pivot(inside,Vector3(-.84+i*.59,1.205,.606),.12-.25*i)
		D.box(pack,Vector3.ZERO,Vector3(.51,.227,.385),"hide")
		D.box(pack,Vector3.UP*.096,Vector3(.523,.055,.403),"iron")
		D.box(pack,Vector3(0,0,.196),Vector3(.189,.119,.012),"ivory")
		for size in [Vector3(.101,.033,.01),Vector3(.033,.101,.01)]:
			D.box(pack,Vector3(0,0,.204),size,"rose")
		for side in [-1,1]:
			D.box(pack,Vector3(.197*side,0,0),Vector3(.027,.237,.398),"gilt")
			D.box(pack,Vector3(.197*side,.043,.206),Vector3(.06,.076,.014),"brass")
			D.box(pack,Vector3(.197*side,.038,.216),Vector3(.035,.021,.012),"ink")
			D.rod(pack,Vector3(.095*side,.11,0),Vector3(.095*side,.18,0),.012,"steel")
		D.rod(pack,Vector3(-.1,.18,0),Vector3(.1,.18,0),.018,"leather")
	var bell:=D.pivot(inside,Vector3(.214,1.092,.81))
	D.disc(bell,Vector3.ZERO,.121,.023,"iron")
	D.ball(bell,Vector3.UP*.047,Vector3(.217,.168,.217),"brass")
	D.disc(bell,Vector3.UP*.136,.008,.057,"steel")
	D.disc(bell,Vector3.UP*.16,.043,.009,"gilt")
	D.box(inside,Vector3(1,1.32,.724),Vector3(1.11,.42,.072),"brass")
	D.box(inside,Vector3(1,1.32,.768),Vector3(1.056,.375,.026),"patina")
	D.sign_text(inside,Vector3(1,1.365,.786),"FIRST AID",.14,"neon")
	D.sign_text(inside,Vector3(1,1.206,.786),"ON DUTY",.061,"ivory")
	D.lamp(inside,Vector3(-.42,2.52,1.05),"ffd391",1.58,3.54)
	D.batch(inside)
	inside.visible=false

static func bottle(hex: String) -> ArrayMesh:
	# Profile entries give the height, radius and finish of the next strip.
	var rings:=[
		[0.,.061,0],[.008,.076,0],[.019,.08,0],[.033,.079,0],[.056,.079,1],
		[.061,.079,2],[.071,.079,1],[.123,.079,2],[.129,.079,1],[.138,.079,2],
		[.143,.079,1],[.171,.079,0],[.21,.079,0],[.226,.075,0],[.247,.057,0],
		[.264,.033,0],[.271,.029,0],[.305,.029,0],[.31,.036,0],[.322,.036,0],
		[.326,.024,3],[.349,.026,3],[.349,0.,3]]
	var colours:=[Color(hex),Color("e0c59d"),Color("802713"),Color("90603d")]
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.235
	mat.metallic=.16
	tool.set_material(mat)
	for j in rings.size()-1:
		var a: Array=rings[j]
		var b: Array=rings[j+1]
		var lift: float=a[1]-b[1]
		var rise: float=b[0]-a[0]
		for k in 17:
			var t:=k*TAU/16.
			var out:=Vector3(sin(t),0,cos(t))
			var norm: Vector3=(out*rise+Vector3.UP*lift).normalized()
			for ring: Array in [a,b]:
				tool.set_normal(norm)
				tool.set_color(colours[a[2]].srgb_to_linear())
				tool.add_vertex(out*ring[1]+Vector3.UP*ring[0])
			if k:
				var v:=j*34+(k-1)*2
				for ix in [v,v+1,v+2,v+2,v+1,v+3]: tool.add_index(ix)
	return tool.commit()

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
