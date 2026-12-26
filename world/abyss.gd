class_name Abyss
extends Node3D
## The exterior is a fixed set. Coordinates are shared across the three window
## fronts. Only the fish, air, kelp and the tram move. All distances in metres.
const WATER := preload("res://world/depth.gdshader")
enum Finish { BASALT, WINDOWS, BRASS, NEON, GLASS, OCEAN, BEACON, FISH, KELP, AIR }
const GOLD := 0
const ICE := 1
const ROSE := 2
const AMBER := 3
const BOTTOM := -77.
# Centre x/z, height of main cornice above the gallery, width, accent, crown
const WEST := [
	[-19,27,9,8,0,1], [-33,2,13,9,2,2], [-27,40,4,9,1,0],
	[-47,33,9,8,1,3], [-59,10,19,10,0,2], [-43,-10,8,12,3,1],
	[-66,0,18,11,2,0], [-71,35,17,11,0,3], [-55,51,3,16,3,2],
	[-53,-31,30,13,0,2], [-83,-17,41,11,1,1], [-87,24,31,8,2,0],
	[-96,9,27,11,0,3], [-84,55,34,14,1,2], [-75,-48,42,18,3,3],
	[-14,52,22,12,2,1], [1,69,32,12,1,3], [24,51,9,17,0,2]]
const NORTH := [
	[-21,-24,8,8,1,2], [17,-23,10,9,0,1], [-11,-42,19,11,2,1],
	[8,-48,1,11,1,3], [28,-39,26,13,0,2], [-36,-41,15,12,3,0],
	[-7,-73,38,16,0,2], [14,-68,24,9,1,1], [-31,-68,21,17,1,2],
	[48,-57,12,14,0,2], [2,-101,42,12,1,3], [-52,-91,28,17,2,0],
	[32,-92,35,18,2,2], [-20,-96,32,10,3,3], [67,-79,33,16,1,2]]
const EAST := [
	[26,18,10,10,1,2],[37,1,3,9,2,1],[43,26,14,9,0,3],
	[33,-18,18,10,1,0],[56,7,27,13,3,2],[72,-13,15,12,1,3],
	[66,-35,31,16,2,1],[81,27,31,17,0,2],[96,3,39,12,2,0],
	[64,51,22,13,1,0],[94,-45,29,18,3,2],[43,66,34,15,0,2]]
const DISTANT := [
	[-74,18,6,6,1,0],[-58,24,-3,6,2,1],[-105,20,19,9,0,1],[-103,38,34,10,1,3],
	[-90,43,20,6,3,1],[-65,53,24,7,2,2],[-61,63,38,9,1,1],[-42,77,32,14,3,0],
	[-9,91,22,10,1,1],[-30,84,47,7,2,3],[30,84,25,11,0,0],[104,17,26,8,2,2],
	[75,13,10,9,1,1],[82,40,36,8,0,3],[97,44,21,6,1,0],[103,-11,28,8,1,2],
	[49,-82,28,9,0,3],[13,-93,15,9,2,1],[3,-58,11,5,0,1],[-20,-54,9,7,1,0],
	[-7,-31,-12,6,1,2],[-48,-56,31,7,2,2],[-68,-24,24,10,1,0],[-96,-35,28,10,1,1]]
const LINKS := [
	[0,-1.7,1], [1,5,5], [2,-14,0],[3,4,4],[4,-9,6],[4,2,1],[5,1,18],
	[18,-3,19],[18,4,20],[20,-1,21],[21,-16,19],[22,7,19],[23,6,20],
	[24,13,25],[26,-4,24],[25,-11,22],[22,2,36],[33,-3,34],[34,1,36],
	[35,6,33],[37,8,35],[34,-15,37],[38,-3,39],[39,13,36],[2,-22,14]]
var meridian := true
var parts := {}
var material := ShaderMaterial.new()
var clock := 0.
var towers := WEST + NORTH + EAST + DISTANT
var schools: Array[Node3D] = []
var car: Node3D
var air: MultiMesh
var origins: Array[Vector3] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	if DisplayServer.get_name()=="headless": return
	rng.seed = 1959
	material.shader = WATER
	box(Vector3.ZERO,Vector3.ONE*240.,Finish.OCEAN)
	for t: Array in towers: landmark(t)
	if meridian: gallery_exterior()
	for link: Array in LINKS:
		arcade(at(link[0],link[1]),at(link[2],link[1]))
	for span: Array in [[0,1,9],[18,19,9],[34,33,4],[20,22,16],[3,4,9],[1,18,11]]:
		catenary(at(span[0],span[2]),at(span[1],span[2]))
	for pos in [Vector3(-10,-6,20),Vector3(-11,-9,12),Vector3(-19,-8,6),
			Vector3(21,-7,4),Vector3(-9,-7,-16),Vector3(10,-6,-17)]:
		garden(pos)
	flush(self)
	shoals()
	bathysphere()
	microbubbles()

func at(id: int,height: float) -> Vector3:
	return Vector3(towers[id][0],height,towers[id][1])

func piece(kind: String,p: Vector3,d: Vector3,skin: int,accent:=0,
		basis:=Basis.IDENTITY,seed:=0.,cold:=0.) -> void:
	if not parts.has(kind): parts[kind] = []
	parts[kind].append([Transform3D(basis.scaled_local(d),p),Color(skin,accent,seed,cold)])

func box(p: Vector3,d: Vector3,skin:=0,accent:=0,basis:=Basis.IDENTITY) -> void:
	piece("box",p,d,skin,accent,basis)

func rod(a: Vector3,b: Vector3,r: float,skin:=0,accent:=0) -> void:
	piece("round",(a+b)*.5,Vector3(2*r,a.distance_to(b),2*r),skin,accent,Basis(Quaternion(Vector3.UP,(b-a).normalized())))

func landmark(t: Array) -> void:
	var axis := Vector3(t[0],0,t[1])
	var y := float(t[2])
	var w := float(t[3])
	var col: int = t[4]
	var style: int = t[5]
	var seed := axis.x*3.+axis.z
	var near := axis.length()<62.
	var height := y-BOTTOM
	piece("box",axis+Vector3.UP*(y-height*.5),Vector3(w,height,w),Finish.WINDOWS,col,Basis.IDENTITY,seed,float(style==3))
	var steps := 1+style
	var top := axis+Vector3.UP*y
	for j in steps:
		var breadth := w*(1.-.77*float(j)/steps)
		var h := 1.4+w*.14
		box(top,Vector3(breadth+.44,.47,breadth+.44),Finish.BRASS)
		box(top+Vector3.UP*.29,Vector3(breadth+.32,.125,breadth+.32),Finish.NEON,col if j==0 else GOLD)
		piece("box",top+Vector3.UP*(.33+h*.5),Vector3(breadth*.88,h,breadth*.88),Finish.WINDOWS,GOLD,Basis.IDENTITY,seed+j)
		top.y += h+.33
	if style in [0,3]:
		piece("orb",top,Vector3(w*.58,w*.61,w*.58),Finish.GLASS,GOLD)
		for j in 8:
			var rot := Basis(Vector3.UP,PI*j/8)
			piece("orb",top,Vector3(.14,w*.64,w*.61),Finish.BRASS,0,rot)
		top.y += w*.28
	else:
		for i in 4:
			var width := w*(.31-i*.061)
			box(top,Vector3(width,.99,width),Finish.BRASS if i%2==0 else Finish.GLASS)
			top.y += .93
	rod(top,top+Vector3.UP*4,.081,Finish.BRASS)
	piece("orb",top+Vector3.UP*4,Vector3(.21,.56,.21),Finish.BEACON,ROSE,Basis.IDENTITY,seed)
	if not near: return
	for k in 4:
		var rot := Basis(Vector3.UP,k*PI*.5)
		var front := axis+rot*Vector3(0,0,w*.5)
		for s in [-1,1]:
			var corner := front+rot*Vector3(s*(w*.5-.4),0,0)
			box(corner+Vector3.UP*(y-height*.5),Vector3(.86,height+2,.65),Finish.BASALT,0,rot)
			box(corner+rot*Vector3(0,y-height*.5,.34),Vector3(.17,height+1,.12),Finish.BRASS,0,rot)
			box(corner+rot*Vector3(0,y-3,.42),Vector3(.087,7.88,.085),Finish.NEON,GOLD,rot)
			piece("spire",corner+Vector3.UP*(y+1.86),Vector3(.94,2,.86),Finish.BRASS)
		var rib := 1.5 if style==2 else 1.03
		box(front+Vector3.UP*(y-height*.5),Vector3(rib,height+3,.81),Finish.BASALT,0,rot)
		for j in [-1,0,1]:
			var length := w*(1.11 if j==0 else .87)
			box(front+rot*Vector3(j*rib*.29,y+1-length*.5,.43),Vector3(.103,length,.09),Finish.NEON,col,rot)
		for j in 4:
			var f := front+rot*Vector3(0,y-w*1.23-j*.41,.45)
			rod(f+rot*Vector3(-rib*.64,.31,0),f,.061,Finish.BRASS)
			rod(f+rot*Vector3(rib*.64,.31,0),f,.061,Finish.BRASS)
	for j in 3:
		box(axis+Vector3.UP*(y-12-j*15),Vector3(w+.46,.41,w+.46),Finish.BRASS)
		box(axis+Vector3.UP*(y-12.31-j*15),Vector3(w+.41,.1,w+.41),Finish.NEON,GOLD)

func arcade(a: Vector3,b: Vector3) -> void:
	var length := a.distance_to(b)
	var dir := (b-a)/length
	var right := dir.cross(Vector3.UP)
	rod(a,b,1.36,Finish.GLASS)
	rod(a+Vector3.UP*.35,b+Vector3.UP*.35,.87,Finish.NEON)
	var steps := ceili(length/1.94)
	for j in range(1,steps):
		var mid := a.lerp(b,float(j)/steps)
		if j%4==0:
			rod(mid-dir*.19,mid+dir*.19,1.52,Finish.BASALT)
			rod(mid-dir*.051,mid+dir*.051,1.54,Finish.NEON)
		else:
			rod(mid-dir*.104,mid+dir*.104,1.46,Finish.BASALT)
			rod(mid-dir*.047,mid+dir*.047,1.48,Finish.BRASS)
	for s in [-1,1]:
		for offset in [Vector2(1.32,-.4),Vector2(.97,-.97),Vector2(.44,1.32)]:
			var v: Vector3 = right*offset.x*s+Vector3.UP*offset.y
			rod(a+v,b+v,.096,Finish.BRASS)
		var lamp: Vector3 = right*s*1.29+Vector3.DOWN*.64
		rod(a+lamp,b+lamp,.066,Finish.NEON)
		var point := a if s==1 else b
		var prev := point+Vector3.DOWN*10.
		for i in 11:
			var u := float(i+1)/11
			var to: Vector3 = point+dir*s*length*.46*(1.-cos(u*PI*.5))+Vector3.UP*(8.4*sin(u*PI*.5)-10.)
			rod(prev,to,.27)
			rod(prev+right*.24,to+right*.24,.05,Finish.BRASS)
			rod(prev-right*.24,to-right*.24,.05,Finish.BRASS)
			prev = to
	rod(a+Vector3.DOWN*1.31,b+Vector3.DOWN*1.31,.42)

func catenary(a: Vector3,b: Vector3) -> void:
	for y in [0.,-.43]:
		var last: Vector3 = a+Vector3.UP*y
		for i in 20:
			var u := (i+1)/20.
			var p: Vector3 = a.lerp(b,u)+Vector3.UP*(y-14.*u*(1.-u))
			rod(last,p,.049)
			last = p

func garden(p: Vector3) -> void:
	piece("orb",p+Vector3.DOWN*4,Vector3(5,9,4),Finish.BASALT)
	for i in 30:
		var len_m := rng.randf_range(3.,10.)
		var base := p+Vector3(rng.randf_range(-1.,1.),len_m*.42,rng.randf_range(-1.,1.))
		piece("frond",base,Vector3(.23,len_m,.15),Finish.KELP,0,Basis(Vector3.UP,i),i*1.7)

func shoals() -> void:
	for group in 7:
		var school := Node3D.new()
		add_child(school)
		schools.append(school)
		for j in (23 if group<4 else 10):
			var p := Vector3(rng.randf_range(-4,4),rng.randf_range(-1,1),rng.randf_range(-1.6,1.6))
			var span := rng.randf_range(.15,.43) if group<4 else rng.randf_range(.56,1.12)
			var rot := Basis(Vector3.FORWARD,rng.randf_range(-.14,.14))
			piece("fish",p,Vector3.ONE*span,Finish.FISH,0,rot,j)
		flush(school)

func bathysphere() -> void:
	car = Node3D.new()
	add_child(car)
	piece("orb",Vector3.ZERO,Vector3(3.55,3.55,3.55),Finish.BRASS)
	for y in [-.94,-.66,.66,.94]:
		rod(Vector3.UP*(y-.084),Vector3.UP*(y+.084),1.81-y*y*.23,Finish.BASALT)
	for i in 9:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/9)
		var pipe := ray.rotated(Vector3.UP,PI/9)*1.72
		rod(pipe+Vector3.DOWN*.86,pipe+Vector3.UP*.86,.081)
		for y in [-.57,.57]:
			piece("drop",ray*1.7+Vector3.UP*y,Vector3.ONE*.138,Finish.BRASS)
		rod(ray*1.63,ray*1.8,.46,Finish.BASALT)
		rod(ray*1.77,ray*1.83,.371,Finish.NEON,GOLD)
		var across := ray.cross(Vector3.UP)*.38
		rod(ray*1.86+across,ray*1.86-across,.027)
		rod(ray*1.86+Vector3.UP*.38,ray*1.86+Vector3.DOWN*.38,.027)
	rod(Vector3.UP*1.42,Vector3.UP*1.9,.87)
	rod(Vector3.UP*1.91,Vector3.UP*2.15,.28,Finish.BEACON,ROSE)
	rod(Vector3.DOWN*1.49,Vector3.DOWN*1.96,.79)
	for i in [-1,1]:
		rod(Vector3(-.9,-1.7,i*.63),Vector3(.9,-1.7,i*.63),.143,Finish.BRASS)
	flush(car)

func microbubbles() -> void:
	for a in [Vector3(-13,0,18),Vector3(-17,0,9),Vector3(-22,0,24),Vector3(-5,0,-18),Vector3(8,0,-24),Vector3(24,0,7)]:
		for i in 28:
			var p: Vector3 = a+Vector3(rng.randfn(0,.29),rng.randf_range(-8,8),rng.randfn(0,.29))
			origins.append(p)
			piece("drop",p,Vector3.ONE*rng.randf_range(.027,.11),Finish.AIR)
	flush(self)

func _process(dt: float) -> void:
	if not car: return
	clock += dt
	car.position = Vector3(-23+sin(clock*.115)*1.3,3.2+1.9*sin(clock*.17),19-10*sin(clock*.088))
	for i in schools.size():
		var origin: Vector3 = [Vector3(-13,4.8,19),Vector3(-24,1.3,12),Vector3(0,4,-21),Vector3(21,3,7),
			Vector3(-16,-1,7),Vector3(1,-2,-29),Vector3(-36,10,19)][i]
		var phase := i*2.6+clock*(.21-i*.011)
		var rot := Basis(Vector3.UP,0 if i in [2,5] else PI*.5)
		var velocity := rot*Vector3(9.*cos(phase),.5*cos(phase*1.35),-2.2*sin(phase))
		schools[i].position = origin+rot*Vector3(9.*sin(phase),.82*sin(phase*1.35),2.2*cos(phase))
		schools[i].rotation.y = atan2(-velocity.z,velocity.x)
	for i in origins.size():
		var p := origins[i]
		var m := air.get_instance_transform(i)
		m.origin = Vector3(p.x+.21*sin(i*.88+clock),wrapf(p.y+clock*(.65+.08*(i%7)),-8,8),p.z+.28*cos(i+clock))
		air.set_instance_transform(i,m)

func minnow() -> ArrayMesh:
	# Biconvex body, tail, dorsal and ventral fins, pointing along +X.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-.09,.09]:
		var contour := [Vector3(.46,0,0),Vector3(.1,.152,0),Vector3(-.37,.032,0),
			Vector3(-.37,-.032,0),Vector3(.12,-.14,0)]
		for j in contour.size():
			st.add_vertex(contour[j])
			st.add_vertex(contour[(j+1)%5])
			st.add_vertex(Vector3(.11,0,z))
		for p in [Vector3(-.32,0,0),Vector3(-.58,.16,0),Vector3(-.58,-.16,0),
			Vector3(.13,.12,0),Vector3(-.19,.25,0),Vector3(-.14,.03,0),
			Vector3(.09,-.09,0),Vector3(-.22,-.18,.08),Vector3(-.13,-.04,0)]:
			st.add_vertex(p)
	st.generate_normals()
	return st.commit()

func geometry(kind: String) -> Mesh:
	if kind=="box": return BoxMesh.new()
	if kind=="fish": return minnow()
	if kind in ["round","spire"]:
		var c := CylinderMesh.new()
		c.height = 1.
		c.radial_segments = 12 if kind=="round" else 6
		c.rings = 0
		if kind=="spire": c.top_radius = .001
		return c
	var s := SphereMesh.new()
	s.radial_segments = 16 if kind=="orb" else 6
	s.rings = 11 if kind!="drop" else 3
	return s

func flush(root: Node3D) -> void:
	for shape: String in parts:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = geometry(shape)
		mm.instance_count = parts[shape].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,parts[shape][i][0])
			mm.set_instance_custom_data(i,parts[shape][i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 1.
		root.add_child(node)
		if shape=="drop": air = mm
	parts.clear()

func gallery_exterior() -> void:
	# Compressed upper and lower storeys behind the lit gallery.
	for x in [-10.,10.]:
		for z in [-11.2,10.48]:
			var width := 9.84 if z>0 else 10.96
			var centre := Vector3(x if z>0 else x*1.65,-4,z)
			if z>0:
				box(centre+Vector3.UP*6,Vector3(width,6,.37))
				for j in 9:
					var f := centre+Vector3((j-4)*1.1,6,.22)
					box(f,Vector3(.32,8,.35),Finish.BRASS)
					box(f+Vector3(0,.3,.19),Vector3(.06,3.8,.08),Finish.NEON)
			else:
				box(centre+Vector3(0,6,.27),Vector3(width,6,1.53))
		var skirt := Vector3(x,-18.54,7.)
		box(skirt,Vector3(10,36,6.97))
		for y in [-.54,-1.03,5.08]:
			box(Vector3(x,y,7.),Vector3(10.24,.23,7.44),Finish.BRASS)
		for j in [-1,0,1]:
			box(Vector3(15.*signf(x),-18.66,7+j*2.85),Vector3(.64,35,.49),Finish.BRASS)
	for e in [-1,1]:
		var f := Vector3(22.18*e,1.95,-4)
		box(f,Vector3(.5,6.1,12))
		box(f+Vector3(-5.45*e,-20,0),Vector3(11.37,36.,12))
		for j in 8:
			box(f+Vector3(.28*e,-.2,1.62*j-5.67),Vector3(.4,6.3,.46),Finish.BRASS)
			box(f+Vector3(.52*e,0,1.62*j-5.67),Vector3(.1,4.3,.1),Finish.NEON)
		var rear := Vector3(e*16.5,2.,2.46)
		box(rear,Vector3(11.2,6.,.41))
		for j in 8:
			box(rear+Vector3(1.47*j-5.,0,.23),Vector3(.47,6.2,.37),Finish.BRASS)
			box(rear+Vector3(1.47*j-5.,0,.44),Vector3(.12,3,.12),Finish.NEON)
