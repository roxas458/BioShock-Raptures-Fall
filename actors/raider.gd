extends RefCounted
## Equipment moves with skin attachments. Only the guard, mask and lenses
## need independent transforms after static pieces have been grouped.
const D:=preload("res://world/deco.gd")
const AX:=Vector3(PI/2,0,0)
var guard: Node3D
var mask: Node3D
var glow: Node3D
var hand: Node3D
var raise:=0.
var time:=0.

func build(f: Splicer) -> void:
	var r:=f.rig
	var back:=r.attach(1)
	var head:=D.pivot(r.neck)
	var waist:=r.attach(0)
	var colour: String=["rose","sea","ochre"][f.eid%3]
	for s in [-1,1]:
		D.rod(back,Vector3(.171*s,.31,.069),Vector3(.092*s,-.073,.143),.021,"hide")
		D.box(waist,Vector3(.152*s,.102,.127),Vector3(.095,.126,.063),"leather",Vector3(0,s*.46,0))
		D.box(waist,Vector3(.152*s,.146,.15),Vector3(.113,.023,.052),"brass",Vector3(0,s*.46,0))
	match f.kind:
		Splicer.Kind.BULWARK:
			r.scale=Vector3(1.13,1.04,1.09)
			D.ball(head,Vector3(0,.15,-.02),Vector3(.295,.213,.302),"patina")
			D.disc(head,Vector3(0,.124,-.026),.178,.026,"iron")
			for s in [-1,1]:
				D.ball(back,Vector3(s*.236,.286,.011),Vector3(.245,.211,.261),"plate")
				D.disc(back,Vector3(s*.236,.242,.011),.119,.024,"brass")
			shield(r)
		Splicer.Kind.WELDER:
			# Heavy split apron, torch hooks and the padded collar of the mask.
			D.disc(back,Vector3(0,.347,0),.156,.098,"hide")
			for s in [-1,1]:
				D.box(back,Vector3(.09*s,.094,-.161),Vector3(.197,.391,.038),"hide",Vector3(-.03,s*.06,0.))
				D.rod(back,Vector3(s*.121,.292,-.16),Vector3(s*.157,.352,-.01),.025,"leather")
				D.box(waist,Vector3(.081*s,-.033,-.157),Vector3(.16,.259,.022),"hide",Vector3(.13,0,s*.081))
				for i in 4: D.disc(back,Vector3(s*.156,.257-i*.094,-.18),.009,.013,"brass",AX)
				D.rod(back,Vector3(.14*s,.268,-.193),Vector3(.14*s,.092,-.193),.011,"iron")
			D.box(back,Vector3(.0,.214,-.189),Vector3(.136,.071,.016),"ochre")
			for i in 3: D.box(back,Vector3(i*.034-.043,.214,-.2),Vector3(.014,.059,.006),"coal",Vector3(0,0,-.53))
			for s in [-1,1]:
				D.ball(back,Vector3(s*.222,.285,.0),Vector3(.204,.167,.233),"hide")
			for s in [-1,1]:
				var cylinder:=Vector3(.097*s,.135,.195)
				D.disc(back,cylinder,.082,.48,"patina" if s<0 else "wine")
				for j in [-1,1]:
					D.ball(back,cylinder+Vector3.UP*j*.232,Vector3(.163,.122,.163),"iron")
					D.disc(back,cylinder+Vector3.UP*.11*j,.088,.034,"hide")
				D.disc(back,cylinder+Vector3.UP*.306,.023,.072,"brass")
				D.rod(back,cylinder+Vector3.UP*.324,Vector3(s*.198,.329,.024),.014,"coal")
				D.rod(back,Vector3(s*.198,.329,.024),Vector3(s*.146,.097,-.142),.013,"coal")
			visor(r)
		Splicer.Kind.ORDERLY:
			D.box(back,Vector3(0,.125,.18),Vector3(.32,.33,.13),"hide")
			D.box(back,Vector3(0,.142,.248),Vector3(.249,.229,.013),"ivory")
			for size in [Vector3(.15,.041,.016),Vector3(.041,.15,.016)]:
				D.box(back,Vector3(0,.142,.26),size,"rose")
			D.disc(head,Vector3(0,.153,-.021),.118,.038,"ivory")
			D.disc(head,Vector3(-.052,.137,-.141),.046,.026,"steel",AX)
			D.disc(head,Vector3(-.052,.137,-.156),.015,.007,"ink",AX)
			for s in [-1,1]:
				D.rod(head,Vector3(.021*s,.039,-.142),Vector3(.094*s,.065,-.042),.005,"ivory")
				D.rod(head,Vector3(.055*s,-.026,-.14),Vector3(.091*s,.011,-.038),.005,"ivory")
				D.box(back,Vector3(.088*s,.109,-.144),Vector3(.181,.412,.037),"a69978",Vector3(0,s*.094,s*.031))
				D.box(back,Vector3(.223*s,.258,-.009),Vector3(.151,.049,.213),"ivory",Vector3(0,0,-s*.2))
			D.box(back,Vector3(.099,.209,-.168),Vector3(.112,.084,.013),"ivory")
			for k in [Vector3(.031,.076,.01),Vector3(.078,.031,.01)]: D.box(back,Vector3(.099,.209,-.177),k,"rose")
			D.ball(head,Vector3(0,.007,-.103),Vector3(.176,.099,.091),"ivory")
			for i in 4:
				D.disc(back,Vector3(-.137+i*.039,.172,-.164),.016,.139,"jade")
				D.disc(back,Vector3(-.137+i*.039,.252,-.164),.012,.024,"steel")
			hand=r.attach(15)
			D.disc(hand,Vector3(0,-.071,-.154),.037,.29,"brass",AX)
			D.disc(hand,Vector3(0,-.071,-.192),.04,.144,"neon",AX)
			D.disc(hand,Vector3(0,-.071,-.396),.005,.224,"steel",AX)
			D.batch(hand)
		Splicer.Kind.LEADHEAD,Splicer.Kind.NITRO:
			for i in 9:
				D.disc(back,Vector3(.147-i*.036,.31-.036*i,-.168),.013,.09,"brass",Vector3(0,0,-.73))
			D.rod(head,Vector3(-.079,.066,-.084),Vector3(.076,.09,-.092),.012,"coal")
			D.ball(head,Vector3(.039,.071,-.125),Vector3(.071,.058,.02),"hide")
		Splicer.Kind.SPIDER:
			for s in [-1,1]:
				D.disc(head,Vector3(.043*s,.066,-.116),.046,.052,"brass",AX)
				D.disc(head,Vector3(.043*s,.066,-.145),.032,.013,"ink",AX)
				D.disc(head,Vector3(.043*s,.066,-.154),.019,.011,"neon",AX)
				for i in 4:
					D.box(back,Vector3(s*.135,.069*i,.151),Vector3(.139,.021,.029),"steel",Vector3(0,0,s*.24))
		_:
			D.disc(head,Vector3(0,.125,-.021),.119,.046,colour)
			for s in [-1,1]:
				D.box(back,Vector3(.193*s,.305,0),Vector3(.185,.044,.18),"hide",Vector3(0,0,-s*.4))
				for i in 3: D.ball(back,Vector3(s*(.154+i*.038),.339-.014*i,-.055),Vector3.ONE*.029,"steel")
				D.rod(head,Vector3(s*.075,.021,-.11),Vector3(s*.092,.122,.013),.008,"coal")
	D.batch(head)
	D.batch(back)
	D.batch(waist)

func shield(r: Rig) -> void:
	guard=D.pivot(r)
	D.box(guard,Vector3.ZERO,Vector3(.72,.79,.087),"patina")
	D.box(guard,Vector3(0,.53,0),Vector3(.72,.076,.087),"iron")
	for s in [-1,1]:
		D.box(guard,Vector3(.26*s,.445,0),Vector3(.20,.109,.087),"plate")
		D.box(guard,Vector3(.345*s,.08,0),Vector3(.043,.99,.109),"iron")
		D.box(guard,Vector3(.174*s,.446,0),Vector3(.032,.124,.108),"brass")
		D.box(guard,Vector3(0,.447+.056*s,-.045),Vector3(.427,.025,.02),"brass")
		D.box(guard,Vector3(.141*s,.065,-.047),Vector3(.32,.046,.017),"ochre",Vector3(0,0,s*.53))
		for j in 8:
			D.disc(guard,Vector3(.343*s,-.341+.123*j,-.06),.013,.02,"steel",AX)
	for i in 5:
		D.box(guard,Vector3(-.254+i*.124,-.274,-.046),Vector3(.061,.191,.011),"ochre",Vector3(0,0,-.47))
	for i in 8:
		var y:=.234*cos(i*4.77)
		var x:=.26*sin(i*7.57)
		var a:=Vector3(x,y,-.052)
		D.rod(guard,a,a+Vector3(.087,.054,0),.0025,"steel")
		D.disc(guard,a,.013,.012,"coal",AX)
	D.disc(guard,Vector3(0,.196,-.052),.112,.045,"iron",AX)
	D.disc(guard,Vector3(0,.196,-.082),.083,.019,"brass",AX)
	D.disc(guard,Vector3(0,.196,-.092),.061,.014,"coal",AX)
	D.rod(guard,Vector3(-.112,.09,.118),Vector3(-.112,.26,.118),.025,"hide")
	D.batch(guard)

func visor(r: Rig) -> void:
	mask=D.pivot(r.neck,Vector3(0,.124,0))
	D.box(mask,Vector3(0,-.071,-.165),Vector3(.242,.285,.054),"plate",Vector3(.119,0,0))
	for s in [-1,1]:
		D.box(mask,Vector3(.122*s,-.048,-.089),Vector3(.022,.243,.16),"iron",Vector3(0,-s*.12,0))
		D.disc(mask,Vector3(.132*s,-.035,-.054),.031,.033,"brass",Vector3(0,0,PI/2))
	D.box(mask,Vector3(0,-.054,-.203),Vector3(.21,.089,.036),"brass")
	D.box(mask,Vector3(0,-.054,-.224),Vector3(.176,.05,.011),"sea")
	for j in 4: D.box(mask,Vector3(0,-.12-.021*j,-.192),Vector3(.101,.008,.017),"ink")
	D.batch(mask)
	hand=r.attach(15)
	D.disc(hand,Vector3(0,-.074,-.173),.046,.344,"iron",AX)
	for j in 5: D.disc(hand,Vector3(0,-.074,-.17-.035*j),.052,.019,"brass",AX)
	for s in [-1,1]: D.disc(hand,Vector3(.034*s,-.074,-.391),.014,.14,"steel",AX)
	D.batch(hand)
	glow=D.pivot(hand,Vector3(0,-.074,-.466))
	D.ball(glow,Vector3.ZERO,Vector3(.123,.078,.099),"arc")
	D.lamp(glow,Vector3.ZERO,"56bcff",2.,2.55)
	D.box(mask,Vector3(0,-.054,-.233),Vector3(.159,.033,.007),"arc").name="Arc"

func animate(f: Splicer,dt: float) -> void:
	time+=dt
	var r:=f.rig
	var alive:=f.hp>0
	var working:=alive and f.vulnerable>0.
	if guard:
		raise=move_toward(raise,float(f.braced()),dt*6.8)
		var recoil:=sin(PI*r.kick)
		guard.position=Vector3(-.46+.412*raise,.64+.268*raise+.021*sin(time*3.),-.21-.275*raise-.128*recoil)
		guard.rotation=Vector3(-.17*(1.-raise),.99*(1.-raise),.075*sin(time*3.)-.47*(1.-raise))
		if f.stroke>0.:
			var push:=smoothstep(.18,.39,f.stroke)*(1.-smoothstep(.39,.64,f.stroke))
			guard.position.z+=.074*sin(f.stroke*PI)-.265*push
			guard.rotation.x+=.21*push
		if alive:
			r.field.reach(r.bones,r.bones.get_bone_global_pose(1),10,guard.transform*Vector3(-.112,.205,.168),Vector3(-1,-1,.3),Quaternion(Vector3.RIGHT,1.24))
		else:
			guard.rotation.x=-1.52*smoothstep(0.,.39,f.tomb)
			guard.position.y=lerpf(.62,.119,smoothstep(0.,.39,f.tomb))
	if mask:
		raise=move_toward(raise,float(working),dt*4.)
		mask.rotation.x=.74*(1.-raise)
		glow.visible=working
		mask.get_node("Arc").visible=working
		if working: glow.scale=Vector3.ONE*(1.12+.31*sin(time*37.))
	if hand and alive:
		var action:=raise if mask else (sin(PI*clampf(f.vulnerable,0.,1.)) if working else r.kick)
		r.rotate_joint(10,.25+.98*action+.29*sin(r.step)*r.swing,0.,.17)
		r.rotate_joint(11,.49+.25*action,-.28,.17)
		r.rotate_joint(13,.31+1.22*action-.34*sin(r.step)*r.swing,0.,-.23)
		r.rotate_joint(14,.64-.49*action)
		r.rotate_joint(15,-.87-.64*action)
