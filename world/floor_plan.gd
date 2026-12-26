class_name FloorPlan
extends RefCounted

# XZ plan in metres. Carve out the actual wall positions and furniture footprints.
const ROOMS := [Rect2(-5,10,10,10),Rect2(-15,4,30,6),Rect2(-11,-12,22,16),
	Rect2(-22,-10,11,12),Rect2(11,-10,11,12)]
const DOORS := [Vector3(0,0,10),Vector3(-11,0,-4),Vector3(11,0,-4)]
const START := Vector3(0,.08,16.9)
const DEFENCE := [Vector3(6,.1,-4),Vector3(8,.1,-9),Vector3(8,.1,1),
	Vector3(2,.1,-2),Vector3(1,.1,-6),Vector3(-1,.1,-4)]
var rooms := ROOMS.duplicate()
var solid: Array[Rect2] = []

func obstruct(p: Vector3,d: Vector3) -> void:
	if p.y-d.y*.5<1.85 and p.y+d.y*.5>.1:
		solid.append(Rect2(Vector2(p.x-d.x*.5,p.z-d.z*.5),Vector2(d.x,d.z)).grow(.39))

func floor_at(p: Vector2) -> bool:
	for r: Rect2 in solid:
		if r.has_point(p): return false
	for room: Rect2 in rooms:
		if room.has_point(p): return true
	return false

func navigation(root: Node3D) -> void:
	var region := NavigationRegion3D.new()
	var nav := NavigationMesh.new()
	var points := PackedVector3Array()
	var faces: Array[PackedInt32Array] = []
	# Shared vertices prevent mismatched edges at doorways.
	for i in 89:
		for j in 65:
			var p := Vector2(-22+i*.5,-12+j*.5)
			points.push_back(Vector3(p.x,0,p.y))
			if i==88 or j==64 or not floor_at(p+Vector2(.25,.25)): continue
			var k := i*65+j
			faces.push_back(PackedInt32Array([k,k+1,k+66,k+65]))
	nav.vertices = points
	for f in faces: nav.add_polygon(f)
	region.navigation_mesh = nav
	root.add_child(region)
