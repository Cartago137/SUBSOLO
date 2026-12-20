extends Node3D
## Original articulated, low-poly survivor / infected. Local +X right, -Z forward.
## Each upper/lower limb has its own joint, animated independently.
var hips: Node3D
var torso: Node3D
var head: Node3D
var arm: Array[Node3D] = []
var forearm: Array[Node3D] = []
var thigh: Array[Node3D] = []
var shin: Array[Node3D] = []
var feet: Array[Node3D] = []
var phase := 0.0
var attack_time := 0.0
var interact_time := 0.0
var hurt_time := 0.0
var death_time := 0.0
var infected := false
var local_avatar := false
var state := "idle"
var palette: Dictionary = {}
var mats: Dictionary = {}
var gear: Color
var cloth: Color
var pants: Color
var flesh: Color
var leather: Color
var metal: Color

func make(zombie: bool, variant: int = 0, first_person: bool = false) -> void:
	infected = zombie
	local_avatar = first_person
	var template := "res://generated/rig_%d.res" % (variant%3+1 if zombie else 0)
	if ResourceLoader.exists(template):
		var packed: PackedScene = load(template)
		var root := packed.instantiate()
		for child in root.get_children():
			clear_owners(child)
			root.remove_child(child)
			add_child(child)
		root.free()
		bind_joints()
		animate(0.0,0.0,false)
		return
	gear = Color("#57634f") if not zombie else [Color("#754d39"),Color("#526561"),Color("#66624c")][variant%3]
	cloth = Color("#7d8874") if not zombie else gear.lightened(0.15)
	pants = Color("#374746") if not zombie else Color("#414844")
	flesh = Color("#ac947b") if not zombie else Color("#879879")
	leather = Color("#282d2a")
	metal = Color("#9aa18c")
	hips = joint(self,Vector3(0,0.87,0))
	hips.name = "Hips"
	oval(hips,Vector3(0,0.025,0),Vector3(0.39,0.22,0.25),pants)
	torso = joint(hips,Vector3(0,0.08,0))
	torso.name = "Torso"
	segment(torso,Vector3(0,0.25,0),0.20,0.265,0.50,Vector3(1.08,1,0.68),cloth)
	segment(torso,Vector3(0,0.27,-0.015),0.188,0.245,0.36,Vector3(1.08,1,0.76),gear)
	cuboid(torso,Vector3(0,0.045,0),Vector3(0.43,0.092,0.29),leather)
	cuboid(torso,Vector3(0,0.045,-0.161),Vector3(0.11,0.065,0.025),metal)
	# Harness, vest seam, two utility pouches, and pack. No brand assets.
	for side in [-1.0,1.0]:
		cuboid(torso,Vector3(0.145*side,0.28,-0.174),Vector3(0.052,0.32,0.038),leather)
		cuboid(torso,Vector3(0.115*side,0.135,-0.175),Vector3(0.15,0.13,0.07),gear.darkened(0.23))
		cuboid(torso,Vector3(0.115*side,0.20,-0.205),Vector3(0.155,0.025,0.02),metal.darkened(0.3))
	if not zombie:
		cuboid(torso,Vector3(0,0.25,0.185),Vector3(0.34,0.39,0.19),gear.darkened(0.28))
		cuboid(torso,Vector3(0,0.35,0.29),Vector3(0.29,0.12,0.07),cloth)
	else:
		cuboid(torso,Vector3(-0.075,0.28,-0.19),Vector3(0.12,0.10,0.025),Color("#9b765c"))
	head = joint(torso,Vector3(0,0.52,0))
	head.name = "Head"
	segment(head,Vector3(0,0.026,0),0.07,0.075,0.095,Vector3.ONE,flesh)
	oval(head,Vector3(0,0.16,-0.012),Vector3(0.28,0.32,0.26),flesh)
	oval(head,Vector3(0,0.115,-0.044),Vector3(0.22,0.19,0.23),flesh.darkened(0.08))
	oval(head,Vector3(0,0.15,-0.135),Vector3(0.065,0.085,0.07),flesh.lightened(0.1))
	for side in [-1.0,1.0]:
		oval(head,Vector3(side*0.145,0.15,0),Vector3(0.045,0.085,0.055),flesh)
		cuboid(head,Vector3(side*0.067,0.184,-0.129),Vector3(0.055,0.026,0.019),Color("#dfc984") if zombie else Color("#323a37"))
	cuboid(head,Vector3(0,0.09,-0.132),Vector3(0.08,0.019,0.018),flesh.darkened(0.4))
	if zombie:
		oval(head,Vector3(0,0.276,0.01),Vector3(0.282,0.115,0.25),Color("#40473d"))
	else:
		oval(head,Vector3(0,0.265,0.012),Vector3(0.31,0.145,0.29),leather)
		cuboid(head,Vector3(0,0.235,-0.155),Vector3(0.28,0.032,0.13),leather)
		cuboid(head,Vector3(0,0.13,-0.135),Vector3(0.245,0.075,0.036),gear.darkened(0.2))
	if local_avatar:
		# Keep the full head for external cameras/shadows; hide it from the FPS view.
		set_render_layer(head, 2)
	for side in [-1.0,1.0]:
		var a := joint(torso,Vector3(side*0.26,0.41,0))
		a.name = "ArmL" if side < 0 else "ArmR"
		arm.append(a)
		oval(a,Vector3(0,-0.035,0),Vector3(0.21,0.22,0.22),cloth)
		segment(a,Vector3(0,-0.15,0),0.085,0.105,0.30,Vector3(1,1,1),cloth)
		var elbow := joint(a,Vector3(0,-0.28,0))
		elbow.name = "Elbow"
		forearm.append(elbow)
		segment(elbow,Vector3(0,-0.12,0),0.066,0.093,0.24,Vector3.ONE,cloth.darkened(0.07))
		cuboid(elbow,Vector3(0,-0.205,0),Vector3(0.145,0.068,0.145),gear.darkened(0.1))
		oval(elbow,Vector3(0,-0.285,-0.012),Vector3(0.135,0.17,0.125),flesh if zombie else leather)
		var leg := joint(hips,Vector3(side*0.119,-0.035,0))
		leg.name = "LegL" if side < 0 else "LegR"
		thigh.append(leg)
		segment(leg,Vector3(0,-0.20,0),0.102,0.13,0.40,Vector3.ONE,pants)
		var knee := joint(leg,Vector3(0,-0.36,0))
		knee.name = "Knee"
		shin.append(knee)
		segment(knee,Vector3(0,-0.18,0),0.085,0.10,0.37,Vector3.ONE,pants.darkened(0.12))
		cuboid(knee,Vector3(0,-0.015,-0.094),Vector3(0.16,0.16,0.07),gear.darkened(0.09))
		var ankle := joint(knee,Vector3(0,-0.34,0))
		ankle.name = "Ankle"
		feet.append(ankle)
		oval(ankle,Vector3(0,-0.03,-0.07),Vector3(0.20,0.17,0.35),leather)
		cuboid(ankle,Vector3(0,-0.10,-0.065),Vector3(0.21,0.045,0.35),Color("#202421"))
		for f in [0.0,0.04]:
			cuboid(ankle,Vector3(0,0.043,-0.09-f),Vector3(0.135,0.016,0.018),metal.darkened(0.2))
	if local_avatar:
		# FPS view keeps hips and legs; close torso/arms cannot clip through the lens.
		for child in torso.get_children():
			if child is MeshInstance3D:
				child.layers = 2
		set_render_layer(arm[0],2)
		set_render_layer(arm[1],2)
	batch_parts(self)
	animate(0.0,0.0,false)

func clear_owners(node: Node) -> void:
	node.owner = null
	for child in node.get_children(): clear_owners(child)

func bind_joints() -> void:
	hips = get_node("Hips")
	torso = hips.get_node("Torso")
	head = torso.get_node("Head")
	for suffix in ["L","R"]:
		var a: Node3D = torso.get_node("Arm"+suffix)
		arm.append(a)
		forearm.append(a.get_node("Elbow"))
		var leg: Node3D = hips.get_node("Leg"+suffix)
		thigh.append(leg)
		var knee: Node3D = leg.get_node("Knee")
		shin.append(knee)
		feet.append(knee.get_node("Ankle"))

# Reduce draw calls by baking all same-joint geometry into one colored mesh.
# Joints remain individually animated; head stays on its separate FPS layer.
func batch_parts(parent: Node3D) -> void:
	var parts: Array[MeshInstance3D] = []
	for child in parent.get_children():
		if child is MeshInstance3D:
			parts.append(child)
		elif child is Node3D:
			batch_parts(child)
	if parts.size() < 2:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece in parts:
		if piece.mesh == null or piece.mesh.get_surface_count() < 1:
			return
		var arrays: Array = piece.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if vertices.is_empty() or normals.size() != vertices.size():
			return
		var col: Color = piece.material_override.albedo_color
		var normal_basis := piece.transform.basis.inverse().transposed()
		var total := indices.size() if not indices.is_empty() else vertices.size()
		for i in range(total):
			var j := indices[i] if not indices.is_empty() else i
			st.set_color(col)
			st.set_normal((normal_basis*normals[j]).normalized())
			st.add_vertex(piece.transform*vertices[j])
	var merged := st.commit()
	if merged == null: return
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.92
	merged.surface_set_material(0,m)
	var instance := MeshInstance3D.new()
	instance.mesh = merged
	instance.layers = parts[0].layers
	for p in parts:
		parent.remove_child(p)
		p.queue_free()
	parent.add_child(instance)

func set_render_layer(node: Node3D, layer: int) -> void:
	if node is MeshInstance3D:
		node.layers = layer
	for c in node.get_children():
		if c is Node3D:
			set_render_layer(c,layer)

func joint(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func material_for(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.92
		mats[key] = m
	return mats[key]

func part(parent: Node3D, mesh: Mesh, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material_for(color)
	m.position = pos
	m.scale = size
	parent.add_child(m)
	return m

func oval(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 7
	m.rings = 4
	return part(parent,m,pos,size,color)

func cuboid(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = Vector3.ONE
	return part(parent,m,pos,size,color)

func segment(parent: Node3D, pos: Vector3, bottom: float, top: float, length: float, size: Vector3, color: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = length
	m.radial_segments = 8
	return part(parent,m,pos,size,color)

func strike() -> void:
	attack_time = 0.48

func reach() -> void:
	interact_time = 0.35

func stagger() -> void:
	hurt_time = 0.26

func fall() -> void:
	death_time = 0.001

func animate(delta: float, speed: float, sprint: bool) -> void:
	if death_time > 0.0:
		state = "death"
		death_time += delta
		rotation.z = lerpf(rotation.z,1.52,clampf(delta*8.0,0,1))
		position.y = lerpf(position.y,-0.69,clampf(delta*8.0,0,1))
		return
	var moving := speed > 0.16
	attack_time = maxf(0.0,attack_time-delta)
	interact_time = maxf(0.0,interact_time-delta)
	hurt_time = maxf(0.0,hurt_time-delta)
	phase += delta * (11.5 if sprint else 7.5 if moving else 2.0)
	var gait := minf(speed/3.3,1.0)
	var weight := (0.83 if sprint else 0.46) * gait if moving else 0.0
	var attack := sin((1.0-attack_time/0.48)*PI) if attack_time>0 else 0.0
	var reach_pose := sin((1.0-interact_time/0.35)*PI) if interact_time>0 else 0.0
	state = "attack" if attack_time>0 else "interact" if interact_time>0 else "hurt" if hurt_time>0 else "run" if sprint else "walk" if moving else "idle"
	hips.position.y = 0.87 + (absf(sin(phase))*0.027*gait if moving else sin(phase)*0.008)
	torso.rotation.x = (0.19 if sprint else 0.08 if infected else 0.0) - attack*0.12
	torso.rotation.z = sin(phase)*0.045*gait + (0.13*hurt_time/0.26)
	head.rotation.z = 0.09 if infected else -torso.rotation.z*0.6
	head.rotation.x = -torso.rotation.x*0.55
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var step := sin(phase + i*PI)
		thigh[i].rotation.x = step*weight
		shin[i].rotation.x = -maxf(0.0,-step)*weight*1.3
		feet[i].rotation.x = -shin[i].rotation.x*0.55
		arm[i].rotation.z = side*(0.11 + (0.17 if infected else 0.0))
		arm[i].rotation.x = (0.98 + step*0.17 + side*0.10 if infected else -step*weight*0.83)
		forearm[i].rotation.x = 0.32 if infected else 0.22+absf(step)*weight*0.55
		if attack_time > 0 and (i == 1 or infected):
			arm[i].rotation.x = (0.92+attack*0.48 if infected else 0.6+attack*1.28)
			arm[i].rotation.z = side*(0.11+attack*0.12)
			forearm[i].rotation.x = 0.12+attack*0.45
		if interact_time > 0 and i == 0:
			arm[i].rotation.x = reach_pose*1.22
			forearm[i].rotation.x = 0.30+reach_pose*0.35
