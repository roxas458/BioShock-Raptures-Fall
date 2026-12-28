extends RefCounted
const D=preload("res://world/deco.gd")
const WARM="ffb65c"
const BRONZE="b3844e"

static func tile(l: Node,at: Vector3,size: Vector2) -> void:
	if l.sim: return
	var sheet:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=size
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://finch/terrazzo.gdshader")
	mat.set_shader_parameter("stone",preload("res://assets/surfaces/dirty_tiles_color.jpg"))
	mat.set_shader_parameter("cracks",preload("res://assets/surfaces/damaged_plaster_rough.jpg"))
	mat.set_shader_parameter("patina",preload("res://assets/surfaces/damaged_plaster_color.jpg"))
	mat.set_shader_parameter("grain",preload("res://assets/surfaces/dirty_tiles_normal.jpg"))
	plane.material=mat
	sheet.mesh=plane
	l.scenery.add_child(sheet)
	sheet.position=at+Vector3.UP*.009

# A continuous segmented arch with a brass lip and dark enamel spandrels.
static func arch(root: Node3D,p: Vector3,span: float,rise: float,yaw:=0.) -> void:
	var n:=D.pivot(root,p,yaw)
	for side in [-1,1]:
		var x: float=span*side*.5
		D.box(n,Vector3(x,rise*.5,0),Vector3(.58,rise,.64),"patina")
		for i in [-1,0,1]:
			D.rod(n,Vector3(x+.144*i,.12,.33),Vector3(x+.144*i,rise,.33),.035,"gilt")
		for y in [.24,1.14,rise-.21,rise]:
			D.box(n,Vector3(x,y,0),Vector3(.78,.117,.83),"brass")
	var last:=Vector3(span*.5,rise,0)
	for i in range(1,21):
		var a:=PI*i/20.
		var v:=Vector3(span*.5*cos(a),rise+1.23*sin(a),0)
		var m:=(last+v)*.5
		var ang:=Vector3(0,0,atan2(v.y-last.y,v.x-last.x))
		D.box(n,m,Vector3(v.distance_to(last)+.055,.46,.68),"patina",ang)
		for j in [-1,1]:
			var offset:=Vector3(0,.177*j,.36).rotated(Vector3.BACK,ang.z)
			D.box(n,m+offset,Vector3(v.distance_to(last)+.04,.054,.064),"gilt",ang)
		D.ball(n,v+Vector3.BACK*.35,Vector3.ONE*.069,"brass")
		last=v
	D.box(n,Vector3(0,rise+1.23,.42),Vector3(.48,.68,.14),"gilt")
	D.box(n,Vector3(0,rise+1.25,.515),Vector3(.117,.424,.06),"bulb")

static func leaves(n: Node3D,seed_value: int) -> void:
	# Hand-built, tapered leaves with a folded midrib. One mesh for the entire planter.
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.54
	surface.set_material(mat)
	for i in 68:
		var az:=i*2.39996
		var dir:=Vector3(sin(az),0,cos(az))
		var across:=Vector3(-dir.z,0,dir.x)
		var base:=Vector3(rng.randf_range(-1.35,1.35),.83,rng.randf_range(-.34,.34))
		var height:=rng.randf_range(.32,1.36)
		var spread:=rng.randf_range(.34,.92)
		var w:=rng.randf_range(.064,.207)
		var shade:=Color(["163c2d","43572b","5b783f","1b5546","78854a"][i%5]).srgb_to_linear()
		for j in 7:
			var u:=float(j)/6.
			var tip:=base+dir*spread*u+Vector3.UP*height*(u*2.3-1.66*u*u)
			for k in [-1,0,1]:
				surface.set_color(shade*(.38+u*.88+(.18 if not k else 0.)))
				surface.add_vertex(tip+(across*k+.21*absf(k)*Vector3.UP)*w*sin(PI*u))
			if j:
				var v:=i*21+j*3
				for idx in [v-3,v-2,v,v,v-2,v+1,v-2,v-1,v+1,v+1,v-1,v+2]: surface.add_index(idx)
	surface.generate_normals()
	var cluster:=MeshInstance3D.new()
	cluster.mesh=surface.commit()
	n.add_child(cluster)

static func box_garden(l: Node,p: Vector3,yaw:=0.,width:=3.4) -> void:
	var b:=D.collider(l.shell,p+Vector3.UP*.47,Vector3(width,.94,1.13))
	b.rotation.y=yaw
	if l.sim: return
	var n:=D.pivot(l.scenery,p,yaw)
	D.box(n,Vector3.UP*.46,Vector3(width,.88,1.07),"patina")
	for h in [.12,.76,.87]:
		D.box(n,Vector3.UP*h,Vector3(width+.1,.061,1.14),"brass")
	for j in 7: D.box(n,Vector3((j-3)*width*.138,.431,.545),Vector3(width*.074,.4,.042),"iron")
	leaves(n,abs(int(p.x*1121+p.z*53)))

static func ward(l: Node) -> void:
	var room: Node3D=l.scenery
	tile(l,Vector3(-35,0,-18.96),Vector2(36.,9.67))
	tile(l,Vector3(-33,0,-32.54),Vector2(40.,16.22))
	l.wet(-31.8,-18.1,5.9,3.8,.031)
	l.leak(Vector3(-33.7,0,-18.42))
	box_garden(l,Vector3(-33.83,0,-22.67))
	box_garden(l,Vector3(-37.61,0,-22.67),0.,2.26)
	var hit:=D.collider(l.shell,Vector3(-39.9,.46,-19.94),Vector3(2.33,.91,.94))
	hit.rotation.y=-.47
	if l.sim: return
	arch(room,Vector3(-28,0,-23.32),6.36,3.14)
	arch(room,Vector3(-46,0,-23.32),5.31,3.14)
	var n:=D.pivot(room,Vector3(-34,0,-23.46))
	D.box(n,Vector3(0,3.4,0),Vector3(5.15,6.8,.57),"patina")
	for s in [-1,1]:
		for i in 4:
			var x: float=s*(2.33-.124*i)
			D.rod(n,Vector3(x,1.03,.319),Vector3(x,6.46-.31*i,.319),.039,"brass")
		D.rod(n,Vector3(1.86*s,3.68,.37),Vector3(2.42*s,3.68,1.03),.054,"gilt")
		D.disc(n,Vector3(2.42*s,3.75,1.03),.23,.19,"brass")
		D.ball(n,Vector3(2.42*s,4.08,1.03),Vector3(.48,.59,.48),"bulb")
		D.lamp(n,Vector3(2.42*s,4.15,1.33),WARM,2.1,4.64)
	for band in [[2.24,.39,"gilt"],[2.15,.45,"sea"],[1.82,.5,"brass"],[1.77,.57,"patina"]]:
		D.disc(n,Vector3(0,3.84,band[1]),band[0],.07,band[2],Vector3(PI/2,0,0))
	for i in 36:
		var a:=TAU*i/36.
		D.rod(n,Vector3(sin(a)*1.85,3.84+cos(a)*1.85,.56),Vector3(sin(a)*2.12,3.84+cos(a)*2.12,.56),.021,"gilt")
	var badge:=D.pivot(n,Vector3(0,4.38,.67))
	badge.rotation.z=.15
	for s in 2:
		var tall:=s==0
		D.box(badge,Vector3(0,0,.03*s),Vector3(.63,2.06,.17) if tall else Vector3(2.06,.63,.17),"brass")
		D.box(badge,Vector3(0,0,.11+.033*s),Vector3(.45,1.88,.08) if tall else Vector3(1.88,.45,.08),"rose")
	D.disc(badge,Vector3(0,.04,.32),.041,2.24,"brass")
	D.ball(badge,Vector3(0,1.19,.32),Vector3.ONE*.175,"bulb")
	var previous:=Vector3(0,-.8,.22)
	for j in 29:
		var angle:=j*.59
		var next:=Vector3(sin(angle)*(.112+.011*j),-.84+j*.055,.32-.135*cos(angle))
		D.rod(badge,previous,next,.049,"ivory")
		previous=next
	D.ball(badge,previous,Vector3(.27,.12,.12),"ivory")
	var board:=D.pivot(n,Vector3(0,2.64,.81))
	board.rotation.z=.105
	D.box(board,Vector3.ZERO,Vector3(5.21,1.08,.22),"iron")
	for i in [-1,1]: D.box(board,Vector3(0,.5*i,.133),Vector3(5.28,.061,.08),"gilt")
	D.sign_text(board,Vector3(0,.191,.15),"S T .   H E L E N",.398,"bulb")
	D.sign_text(board,Vector3(0,-.237,.15),"O U T P A T I E N T S",.24,"ivory")
	for x in [-41,-34,-26,-19]:
		D.box(room,Vector3(x,6.68,-18.9),Vector3(.51,.62,9.98),"patina")
		for y in [6.32,6.43]: D.box(room,Vector3(x,y,-18.9),Vector3(.57,.042,10.),"brass")
		for i in 3:
			var start:=Vector3(x-3.59,6.86+.25*i,-16.6-.42*i)
			D.rod(room,start,start+Vector3.RIGHT*7.42,.133,"iron")
	D.box(room,Vector3(-35.25,7.63,-19.05),Vector3(36.51,.21,9.77),"patina")
	for v in [Vector3(-31.5,0,-15.31),Vector3(-37.54,0,-21.24),Vector3(-23.74,0,-21.86)]:
		for i in 11:
			var pos: Vector3=v+Vector3(.08*i,.026+i*.009,.43*sin(i*2.7))
			D.box(room,pos,Vector3(.47+sin(i)*.27,.042,.133),"ruin" if i%2 else "wood",Vector3(.026*i,sin(i*3.48),.013*i))
	# Torn runner, broken strips of lath and ward slips lead away from the crash.
	# Local RNG keeps supply IDs and the rest of the map unchanged.
	var debris:=RandomNumberGenerator.new()
	debris.seed=903
	for i in 42:
		var t:=debris.randf()
		var at:=Vector3(-39.39+4.18*t+debris.randf_range(-.66,.66),.029+i*.00048,-19.74+3.99*t+debris.randf_range(-.74,.74))
		if i<8:
			D.box(room,at+Vector3.UP*.036,Vector3(debris.randf_range(.68,1.64),.047,.096),"wood",Vector3(.06,-.79+debris.randf_range(-.47,.47),.023))
		elif i<18:
			var slip:=D.pivot(room,at,debris.randf_range(-PI,PI))
			D.box(slip,Vector3.ZERO,Vector3(.221,.005,.299),"ivory")
			for j in 6:
				D.box(slip,Vector3(0,.004,.031*j-.082),Vector3(.164,.003,.021 if not j else .004),"wine" if not j else "leather")
		else:
			D.box(room,at,Vector3(debris.randf_range(.043,.31),.047,debris.randf_range(.05,.17)),"ruin",Vector3(.17*t,6.1*t,.14))
	D.lamp(room,Vector3(-37.96,2.77,-17.68),"85c7ad",1.24,5.47)
	l.props.scatter(Vector3(-28,0,-17.24),19)
	l.poster(Vector3(-38.42,3.1,-23.64),0,1.8,7)
	D.lamp(room,Vector3(-36.5,2.62,-17.25),"538a82",1.3,9.)
	for j in 3:
		var y:=4.91+j*.13
		D.box(room,Vector3(-33.8,y,-23.26),Vector3(34.15,.095,.15),"gilt" if j==1 else "patina")
	D.lamp(room,Vector3(-42.,2.52,-21.95),"48978c",3.42,7.88)
	# A broken gurney under the old dispensary window. Bent front struts
	# leave an open lane between the wheels and the triage entrance.
	var gurney:=D.pivot(room,Vector3(-39.9,0,-19.94),-.47)
	D.contact(room,gurney.position,Vector2(3.1,1.91))
	for side in [-1,1]:
		for j in [-1,1]:
			var end:=Vector3(.93*j,.158,.36*side)
			D.rod(gurney,end,Vector3(-.84*j,.82,.36*side),.034,"steel")
			D.disc(gurney,end,.153,.104,"iron",Vector3(PI/2.,0,0))
			D.disc(gurney,end,.089,.129,"steel",Vector3(PI/2.,0,0))
		D.rod(gurney,Vector3(-1.11,.84,.42*side),Vector3(1.11,.84,.42*side),.049,"steel")
		D.rod(gurney,Vector3(-1.08,.88,.42*side),Vector3(-1.11,1.26,.42*side),.041,"steel")
	D.rod(gurney,Vector3(-1.11,1.26,-.42),Vector3(-1.11,1.26,.42),.041,"steel")
	D.box(gurney,Vector3.UP*.9,Vector3(2.12,.126,.84),"hide")
	D.box(gurney,Vector3(.25,.993,.074),Vector3(1.18,.081,.92),"cloth",Vector3(0,.23,0))
	D.box(gurney,Vector3(.178,.74,.518),Vector3(1.04,.55,.067),"cloth",Vector3(-.13,.14,0))
	D.ball(gurney,Vector3(-.74,1.05,0),Vector3(.58,.235,.73),"ivory")
