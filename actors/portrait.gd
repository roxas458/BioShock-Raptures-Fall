extends RefCounted
## Customise the rest mesh before skinning. The same resident always uses the
## same shape, including on a late join. Only the face surface needs sculpting.
static var skins := {}
static var details := {}
# Width of jaw, height of chin, bridge projection, fullness of cheek, beard.
const SHAPES := [Vector4(-.096,.004,-.003,.003), Vector4(.103,-.012,.006,-.003),
	Vector4(.044,.002,.001,.005), Vector4(-.074,-.005,-.002,-.004),
	Vector4(.162,.002,.011,.003), Vector4(-.014,-.011,.008,-.005),
	Vector4(-.14,-.007,.003,-.006), Vector4(.115,-.009,-.001,.002)]
const COLOURS := ["3a231b","261d19","65432c","161314","6b5b4b","392518","221a16","473226"]

static func character(source: ArrayMesh, id: int, shape: int, beard: bool, makeup: bool) -> ArrayMesh:
	if skins.has(id): return skins[id]
	var mesh := ArrayMesh.new()
	for i in source.get_surface_count():
		var a := source.surface_get_arrays(i)
		var surface := source.surface_get_name(i)
		if surface=="face": sculpt(a,SHAPES[shape],beard or id in [1,3],makeup,id)
		if id==28: hem(a,surface)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.surface_set_name(i,surface)
	skins[id] = mesh
	return mesh

static func sculpt(a: Array,c: Vector4,beard: bool,makeup: bool,id: int) -> void:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in v.size():
		var p := v[i]
		if p.y<1.53 or absf(p.x)>.113: continue
		var x := absf(p.x)
		var h := p.y-1.63
		var jaw := smoothstep(-.09,-.044,h)*(1.-smoothstep(-.015,.057,h))
		var cheek := exp(-pow((x-.055)*42.,2)-pow((h-.033)*44.,2))
		var front := smoothstep(.052,.105,-p.z)
		var bridge := exp(-pow(x*64.,2)-pow((h-.038)*37.,2))*front
		var lip := exp(-pow(h*116.,2)-pow(x*39.,4))*front
		var temple := exp(-pow((h-.066)*50.,2)-pow((x-.039)*40.,2))*front
		var socket:=exp(-pow((h-.052)*69.,2)-pow((x-.04)*41.,2))*front
		var brow:=exp(-pow((h-.086)*98.,2)-pow((x-.043)*37.,2))*front
		var fold:=exp(-pow((x-.021+.48*(h-.039))*225.,2))*cheek
		p.z+=.002*socket-.004*brow-.0014*lip+.0013*fold
		p.x *= 1.+jaw*c.x
		p.z -= c.w*cheek+c.z*bridge
		p.y += c.y*jaw*(1.-smoothstep(-.026,.007,h))*front
		v[i] = p
		var col := colors[i]
		if beard and h<.024:
			var whisker := (1.-smoothstep(-.016,.005,h-.50*x))*front*(1.-lip)
			col = col.lerp(Color(.23,.24,.25),.57*whisker)
		if makeup: col = col.lerp(Color(.71,.086,.093),lip*.91)
		if id<19:
			# Bruised eye sockets, weathering and a healed diagonal cut.
			col=col.darkened(.29*socket+.21*fold+.13*temple)
			col=col.lerp(Color(.75,.29,.21),.14*cheek)
			if id in [0,3,7,10,14,18] and p.x<0.:
				var cut:=exp(-pow((x-.039-.44*(h-.067))*312.,2)-pow((h-.067)*22.,2))*front
				col=col.lerp(Color(.62,.19,.12),.76*cut)
		else: col=col.lightened(temple*.29)
		colors[i] = col
		normals[i] = Vector3.ZERO
	for i in range(0,indices.size(),3):
		var x := indices[i]
		var y := indices[i+1]
		var z := indices[i+2]
		if v[x].y<1.52: continue
		var n := (v[z]-v[x]).cross(v[y]-v[x])
		normals[x] += n
		normals[y] += n
		normals[z] += n
	for i in v.size():
		if v[i].y>1.53: normals[i] = normals[i].normalized()
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_NORMAL] = normals

# One continuous swept wave over both temples and a part, with fine ridges
# catching the rim light. Brows, lashes and wire frames share this draw.
static func crest(parent: Node3D,shape: int,long_hair: bool,specs: bool,grey: bool) -> void:
	var key := shape+8*int(long_hair)+16*int(specs)+32*int(grey)
	var node := MeshInstance3D.new()
	parent.add_child(node)
	if details.has(key):
		node.mesh = details[key]
		return
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_smooth_group(0)
	var base := Color("928575" if grey else COLOURS[shape]).srgb_to_linear()
	var side := 1. if shape%2 else -1.
	for j in 35:
		var t := j/34.
		for i in 145:
			var a := (i/144.-.5)*TAU
			var edge := smoothstep(.35,1.76,absf(a))
			var part := exp(-pow((a-.42*side)*9.,2))
			var curve := a-.39*side*sin(t*PI)
			var curl := cos(3.*a+side*2.*t)*.011
			var fringe := .129+.011*part+curl
			var root := lerpf(fringe,-.028 if long_hair else .041,edge)
			var phi := lerpf(asin((root-.079)/.133),PI*.5,t)
			var streak := sin(46.*curve+4.*cos(6.*t)+3.*a)
			var wave := (.008*cos(6.*curve+3.*t)+.001*streak-.012*part)*(1.-t)
			var radius := cos(phi)*(1.+(.136 if long_hair else .019)*edge)+wave
			var p := Vector3((.108+wave)*sin(a)*radius,.079+(.139+wave)*sin(phi),-.013-.139*cos(a)*radius)
			if long_hair:
				var inward := smoothstep(.81,1.52,absf(a))*(1.-smoothstep(.0,.21,t))
				p.z += smoothstep(1.7,3.1,absf(a))*.054*(1.-t)
				p.x *= 1.-.44*inward
				p.z -= .04*inward
			p.x += .018*side*pow(t,2.)
			builder.set_color(base*(.86+.15*streak+.18*sin(12.*a+4.*t)-part*.4))
			builder.add_vertex(p)
			if i and j: quad(builder,j*145+i,145)
	var offset := 35*145
	for sign_x in [-1.,1.]:
		var color := Color("41281c").srgb_to_linear()
		for k in 2:
			var path := PackedVector3Array()
			for i in 19:
				var t := i/18.
				var p := Vector3(.012+.048*t,.083+.006*sin(PI*t)-.002*t,-.127+.022*t*t)
				if k==1: p = Vector3(.020+.033*t,.066+.0056*sin(PI*t)+.002*t,-.1195+.006*t*t-.0017*sin(PI*t))
				p.x *= sign_x
				path.append(p)
			offset = tube(builder,offset,path,.0031 if k==0 else .0012,color,true)
		if specs:
			var rim := PackedVector3Array()
			for i in 41:
				var a := TAU*i/40.
				rim.append(Vector3(sign_x*(.037+.032*cos(a)),.067+.023*sin(a),-.139+.008*cos(a)))
			offset = tube(builder,offset,rim,.0019,Color(.31,.17,.057))
			offset = tube(builder,offset,PackedVector3Array([Vector3(sign_x*.069,.067,-.131),Vector3(sign_x*.091,.066,-.018)]),.002,Color(.17,.082,.028))
	if specs: offset = tube(builder,offset,PackedVector3Array([Vector3(-.007,.071,-.146),Vector3(.007,.071,-.146)]),.002,Color(.31,.17,.057))
	builder.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .58
	builder.set_material(mat)
	node.mesh = builder.commit()
	details[key] = node.mesh

static func quad(b: SurfaceTool,i: int,w: int) -> void:
	b.add_index(i-w-1)
	b.add_index(i-w)
	b.add_index(i)
	b.add_index(i-w-1)
	b.add_index(i)
	b.add_index(i-1)

static func tube(b: SurfaceTool,start: int,path: PackedVector3Array,r: float,c: Color,taper:=false) -> int:
	for j in path.size():
		var axis := (path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]).normalized()
		var lateral := axis.cross(Vector3.FORWARD if absf(axis.z)<.92 else Vector3.UP).normalized()
		var radius := r
		if taper: radius *= .24+.91*sin(PI*(.13+.87*j/(path.size()-1)))
		for i in 8:
			b.set_color(c)
			b.add_vertex(path[j]+lateral.rotated(axis,TAU*i/7.)*radius)
			if i and j: quad(b,start+j*8+i,8)
	return start+path.size()*8

# Dress, sleeves, gloves and boots share a weighted base mesh. Retain the
# joint weights and reshape the hem, cuffs and feet for this smaller figure.
static func hem(data: Array,layer: String) -> void:
	var v: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p:=v[i]
		var side:=signf(p.x)
		if layer=="coat" and p.y<.94:
			var a:=atan2(p.x,p.z)
			p*=Vector3(1.,0.,1.)*(1.+(.16+.064*cos(a*14.))*smoothstep(.0,.44,.94-v[i].y))
			p.y=.94-(.94-v[i].y)*.87
		elif layer=="coat" and p.y>1.08 and absf(p.x)<.22:
			p.z*=.86
		elif layer=="leather" and p.y<.32:
			p.x=side*.108+(p.x-side*.108)*.69
			p.y=.028+p.y*.73
			p.z*=.81
		elif layer=="leather":
			p.x=side*.261+(p.x-side*.261)*.86
			p.z*=.79
		elif layer=="face":
			p.x*=1.+.118*(1.-smoothstep(1.59,1.66,p.y))
		v[i]=p
	data[Mesh.ARRAY_VERTEX]=v
