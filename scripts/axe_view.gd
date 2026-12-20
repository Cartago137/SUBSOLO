extends Node3D
## Original bearded hatchet: the cutting edge is a real tapered steel mesh.
## All rotation is about the closed grip; the sleeve follows the wrist.
const DURATION := 0.48
const STRIKE_AT := 0.18
const REST := Vector3(0.34,-0.41,-0.82)
var grip: Node3D
var sleeve: MeshInstance3D
var elapsed := DURATION
var blade_material: StandardMaterial3D
var level := 1

func mat(c: String, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.metallic = metallic
	m.roughness = 0.85 if metallic == 0 else 0.48
	return m

func piece(parent: Node3D, mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = pos
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func block(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return piece(parent,mesh,pos,material)

func tube(parent: Node3D, pos: Vector3, top: float, bottom: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 1
	return piece(parent,mesh,pos,material)

func blade_face(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func blade_mesh() -> ArrayMesh:
	# XY silhouette faces the camera. Wedge thickness narrows toward cutting edge.
	var profile := [Vector2(0.048,0.42),Vector2(-0.057,0.45),Vector2(-0.235,0.50),
		Vector2(-0.285,0.44),Vector2(-0.292,0.32),Vector2(-0.251,0.235),
		Vector2(-0.135,0.31),Vector2(-0.055,0.35),Vector2(0.048,0.35)]
	var front: Array[Vector3] = []
	var back: Array[Vector3] = []
	for p in profile:
		var thick := 0.008 if p.x < -0.23 else 0.032
		front.append(Vector3(p.x,p.y,thick))
		back.append(Vector3(p.x,p.y,-thick))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,front.size()-1):
		blade_face(st,front[0],front[i+1],front[i])
		blade_face(st,back[0],back[i],back[i+1])
	for i in range(front.size()):
		var j := (i+1)%front.size()
		blade_face(st,front[i],back[i],front[j])
		blade_face(st,front[j],back[i],back[j])
	st.generate_normals()
	return st.commit()

func _ready() -> void:
	grip = Node3D.new()
	add_child(grip)
	var wood := mat("#946540")
	var wrap := mat("#413a32")
	var steel := mat("#708584",0.45)
	blade_material = steel
	var edge := mat("#c2d1cb",0.35)
	var glove := mat("#343d36")
	var cuff := mat("#6d795d")
	tube(grip,Vector3(0,0.135,0),0.028,0.037,0.64,wood)
	tube(grip,Vector3(0,-0.18,0),0.043,0.047,0.07,wood)
	block(grip,Vector3(0.005,0.385,0),Vector3(0.135,0.105,0.105),steel)
	block(grip,Vector3(0.085,0.385,0),Vector3(0.075,0.10,0.10),steel)
	var blade := blade_mesh()
	# Double-sided keeps silhouette visible from both sides through the swing.
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	piece(grip,blade,Vector3.ZERO,steel)
	# Bright sharpened bevel follows the curved cutting edge.
	for segment in [[Vector3(-0.235,0.50,0.009),Vector3(-0.285,0.44,0.009)],[Vector3(-0.285,0.44,0.009),Vector3(-0.292,0.32,0.009)],[Vector3(-0.292,0.32,0.009),Vector3(-0.251,0.235,0.009)]]:
		var a: Vector3 = segment[0]
		var b: Vector3 = segment[1]
		var bevel := block(grip,(a+b)*0.5,Vector3(0.018,a.distance_to(b),0.023),edge)
		bevel.rotation.z = atan2(-(b-a).x,(b-a).y)
	for i in range(5):
		tube(grip,Vector3(0,-0.14+i*0.04,0),0.042,0.042,0.024,wrap)
	# Closed fist encloses the shaft, fingers and thumb aligned with its axis.
	block(grip,Vector3(0.022,-0.015,0.035),Vector3(0.106,0.155,0.097),glove)
	for i in range(4):
		var finger := CapsuleMesh.new()
		finger.radius = 0.022
		finger.height = 0.107
		finger.radial_segments = 6
		finger.rings = 2
		var f := piece(grip,finger,Vector3(-0.009,-0.066+i*0.036,-0.027),glove)
		f.rotation.z = PI/2
	var thumb := block(grip,Vector3(-0.057,0.032,0.02),Vector3(0.042,0.085,0.06),glove)
	thumb.rotation.z = -0.33
	sleeve = tube(self,Vector3.ZERO,0.070,0.096,1.0,cuff)
	pose(0.0,false,false,0.0,0.0)

func set_level(value: int) -> void:
	level = clampi(value,1,3)
	if blade_material != null:
		blade_material.albedo_color = [Color("#708584"),Color("#a2b4b8"),Color("#c7bfa3")][level-1]
		blade_material.metallic = 0.45+0.13*(level-1)

func begin_strike() -> void:
	elapsed = 0.0

func pose(delta: float, walking: bool, sprint: bool, bob: float, interact: float) -> void:
	elapsed = minf(DURATION,elapsed+delta)
	var pos := REST + Vector3(sin(bob*0.5)*0.018, sin(bob)*0.012,0) * float(walking)
	var rot := Vector3(-0.12,-0.12,-0.30+sin(bob*0.5)*0.025*float(walking))
	if sprint:
		pos += Vector3(0.06,-0.11,0.04)
		rot.z -= 0.17
	pos.y -= sin(interact*PI)*0.10
	if elapsed < DURATION:
		var raised := Vector3(0.24,0.10,-0.61)
		var chopped := Vector3(0.15,-0.28,-1.12)
		var raised_rot := Vector3(0.48,-0.35,-0.16)
		var chopped_rot := Vector3(-1.02,-1.16,-0.10)
		if elapsed < 0.10:
			var t := smoothstep(0.0,0.10,elapsed)
			pos = pos.lerp(raised,t)
			rot = rot.lerp(raised_rot,t)
		elif elapsed < STRIKE_AT:
			var t := smoothstep(0.10,STRIKE_AT,elapsed)
			pos = raised.lerp(chopped,t)
			rot = raised_rot.lerp(chopped_rot,t)
		else:
			var t := smoothstep(STRIKE_AT,DURATION,elapsed)
			pos = chopped.lerp(pos,t)
			rot = chopped_rot.lerp(rot,t)
	grip.position = pos
	grip.rotation = rot
	var wrist := grip.transform * Vector3(0.045,-0.025,0.067)
	var elbow := Vector3(0.56,-0.68,-0.24)
	var axis := wrist-elbow
	sleeve.position = (wrist+elbow)*0.5
	sleeve.quaternion = Quaternion(Vector3.UP,axis.normalized())
	sleeve.scale.y = axis.length()
