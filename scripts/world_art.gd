extends Node
## Original mobile-conscious world dressing: shared materials, procedural textures
## and a single batched grass mesh. Decorative details do not add collision bodies.
var game: Node3D
var rng := RandomNumberGenerator.new()
var terrain: Node3D
var shelter: Node3D

func decorate() -> void:
	rng.seed = 731773
	terrain = game.visuals_root
	shelter = game.bunker
	apply_surface_materials()
	make_ground_cover()
	make_roadside()
	dress_houses()
	relay_tower()
	dress_shelter()

func tiled_surface(base: Color, accent: Color, frequency: float, scale: float, seed_value: int) -> StandardMaterial3D:
	# Deterministic RGBA8 texture; no high-precision or imported texture dependency.
	var path := "res://generated/surface_%d.res" % seed_value
	if ResourceLoader.exists(path):
		return load(path)
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = frequency
	noise.fractal_octaves = 3
	var img := Image.create_empty(128,128,false,Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var n := clampf(noise.get_noise_2d(x,y)*0.75+0.5,0.0,1.0)
			var grain := float((x*71+y*131+x*y*13)%17)/17.0
			img.set_pixel(x,y,base.lerp(accent,clampf(n*0.85+grain*0.15,0,1)))
	var m := StandardMaterial3D.new()
	m.roughness = 0.97
	m.uv1_scale = Vector3(scale,scale,1)
	img.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

func mesh_child(n: Node3D) -> MeshInstance3D:
	for c in n.get_children():
		if c is MeshInstance3D: return c
	return null

func apply_surface_materials() -> void:
	var grass := tiled_surface(Color("#586a47"),Color("#869268"),0.053,20.0,191)
	var asphalt := tiled_surface(Color("#4e5657"),Color("#73716a"),0.12,11.0,792)
	var concrete := tiled_surface(Color("#646b65"),Color("#8f9283"),0.085,2.4,772)
	var floor_mat := tiled_surface(Color("#3b4a49"),Color("#68716a"),0.11,3.0,774)
	for n in terrain.get_children():
		if n is Node3D:
			var mesh := mesh_child(n)
			if mesh != null and mesh.mesh is BoxMesh:
				var sz: Vector3 = mesh.mesh.size
				if sz.x > 230 and sz.z > 230:
					mesh.material_override = grass
				elif (sz.x > 70 and sz.z<8) or (sz.z > 200 and sz.x < 10):
					mesh.material_override = asphalt
	for n in shelter.get_children():
		if n is Node3D:
			var mesh := mesh_child(n)
			if mesh != null and mesh.mesh is BoxMesh:
				var sz: Vector3 = mesh.mesh.size
				if sz.y > 2.9 and (sz.x>3.0 or sz.z>3.0):
					mesh.material_override = concrete
				elif sz.x >= 9.9 and sz.y < 0.5:
					mesh.material_override = floor_mat if n.position.y < -8.5 else concrete

func make_ground_cover() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(5):
		var x := rng.randf_range(-0.17,0.17)
		var z := rng.randf_range(-0.17,0.17)
		var h := rng.randf_range(0.19,0.48)
		var ang := rng.randf_range(0,TAU)
		var side := Vector3(cos(ang)*0.046,0,sin(ang)*0.046)
		var p := Vector3(x,0,z)
		st.add_vertex(p-side)
		st.add_vertex(p+side)
		st.add_vertex(p+Vector3(rng.randf_range(-0.14,0.14),h,rng.randf_range(-0.12,0.12)))
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1
	mesh.surface_set_material(0,mat)
	var points: Array[Vector3] = []
	for i in range(1700):
		var p := Vector3(rng.randf_range(-108,108),0.018,rng.randf_range(-108,108))
		if absf(p.x-12)<5.3 or (absf(p.z+8)<4.5 and absf(p.x)<41) or p.length()<8.5:
			continue
		if p.distance_to(Vector3(-12,0,-13))<7 or p.distance_to(Vector3(26,0,-21))<8 or p.distance_to(Vector3(-26,0,18))<7 or p.distance_to(Vector3(33,0,24))<7:
			continue
		p.y = game.ground_height(p.x,p.z)+0.018
		points.append(p)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = points.size()
	for i in range(points.size()):
		var scale := rng.randf_range(0.7,1.7)
		var basis := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*scale)
		multi.set_instance_transform(i,Transform3D(basis,points[i]))
		multi.set_instance_color(i,Color("#758257").lerp(Color("#b49c67"),rng.randf()))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = multi
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.add_child(inst)
	# Small stones and dry brush close to points of interest.
	for p in [Vector3(-6,0,8),Vector3(7,0,7),Vector3(-9,0,-4),Vector3(20,0,-13),Vector3(31,0,5),Vector3(-20,0,20)]:
		for i in range(3):
			var shape := SphereMesh.new()
			shape.radius = rng.randf_range(0.1,0.28)
			shape.height = shape.radius*1.2
			shape.radial_segments = 5
			shape.rings = 2
			game.mesh_node(terrain,shape,p+Vector3(rng.randf_range(-1.7,1.7),0.11,rng.randf_range(-1.2,1.2)),Color("#666f62"))

func detail_box(parent: Node3D,pos: Vector3,sz: Vector3,c: Color) -> Node3D:
	var n: Node3D = game.box(parent,pos,sz,c)
	var m := mesh_child(n)
	if m != null:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func make_roadside() -> void:
	# Broken asphalt patches, curbs, road reflectors and fallen debris.
	for z in range(-98,100,9):
		for x in [7.65,16.35]:
			detail_box(terrain,Vector3(x,0.10,z),Vector3(0.26,0.18,6.5),Color("#83857a"))
		if z%2 == 0:
			detail_box(terrain,Vector3(10.2,0.067,z+1),Vector3(rng.randf_range(0.6,2.4),0.014,rng.randf_range(0.7,1.9)),Color("#505958"))
	for z in [-36,-16,5,30,53]:
		var pole: MeshInstance3D = game.cylinder(terrain,Vector3(17.9,2.45,z),0.075,4.9,Color("#727d78"),8)
		pole.rotation.z = 0.025 if z%2==0 else -0.02
		detail_box(terrain,Vector3(17.3,4.83,z),Vector3(1.3,0.085,0.09),Color("#4e5754"))
		detail_box(terrain,Vector3(16.7,4.77,z),Vector3(0.55,0.19,0.26),Color("#a2a69a"))
		detail_box(terrain,Vector3(17.9,0.15,z),Vector3(0.5,0.3,0.5),Color("#59615e"))
	for x in [-15,-12,-9,-6,6,9,12,15]:
		var post := Vector3(x,0,-2.7)
		detail_box(terrain,post+Vector3(0,0.59,0),Vector3(0.15,1.18,0.15),Color("#535c50"))
		detail_box(terrain,post+Vector3(0,0.97,0),Vector3(0.14,0.11,0.17),Color("#b0a27a"))
	for x in [-13.5,-10.5,7.5,10.5,13.5]:
		detail_box(terrain,Vector3(x,0.45,-2.7),Vector3(2.85,0.075,0.075),Color("#8c8d75"))
		detail_box(terrain,Vector3(x,0.82,-2.7),Vector3(2.85,0.075,0.075),Color("#8c8d75"))
	# Road signs, distinctive colors and supply containers.
	var sign: Node3D = detail_box(terrain,Vector3(-7,1.5,-4.4),Vector3(1.7,0.62,0.105),Color("#3b5855"))
	game.sign_text(sign,Vector3(0,0,0.065),"VALE DA CINZA",26)
	detail_box(terrain,Vector3(-7,0.59,-4.4),Vector3(0.08,1.20,0.08),Color("#666c61"))
	for p in [Vector3(-16,0,-10),Vector3(24,0,-13),Vector3(29,0,17)]:
		for i in range(2):
			var drum: MeshInstance3D = game.cylinder(terrain,p+Vector3(i*0.74,0.48,0),0.32,0.96,Color("#887048") if i==0 else Color("#536b6c"),9)
			for h in [0.16,0.75]:
				game.cylinder(terrain,p+Vector3(i*0.74,h,0),0.335,0.065,Color("#4b5553"),9)

func dress_houses() -> void:
	var places := [
		[Vector3(-12,0,-13),Vector3(9,3.8,8)],
		[Vector3(26,0,-21),Vector3(11,4.2,9)],
		[Vector3(-26,0,18),Vector3(10,3.5,8)],
		[Vector3(33,0,24),Vector3(8,3.5,7)],
		[Vector3(-35,0,-33),Vector3(10,4,8)]
	]
	for site in places:
		var p: Vector3 = site[0]
		var sz: Vector3 = site[1]
		var front := sz.z/2+0.25
		for side in [-1.0,1.0]:
			detail_box(terrain,p+Vector3(side*(sz.x/4+0.7),0.06,front),Vector3(sz.x/2-1.4,0.12,0.6),Color("#817d70"))
		detail_box(terrain,p+Vector3(0,sz.y-0.11,front),Vector3(sz.x+0.3,0.16,0.29),Color("#566565"))
		for side in [-1.0,1.0]:
			var x: float = side*(sz.x/4+0.7)
			var winpos := p+Vector3(x,1.85,front)
			for y in [-0.53,0.53]:
				detail_box(terrain,winpos+Vector3(0,y,0.04),Vector3(1.64,0.09,0.09),Color("#454f4c"))
			for xx in [-0.78,0.0,0.78]:
				detail_box(terrain,winpos+Vector3(xx,0,0.04),Vector3(0.08,1.07,0.08),Color("#46534e"))
			if rng.randf() < 0.75:
				var wood := detail_box(terrain,winpos+Vector3(0,-0.08,0.12),Vector3(1.8,0.12,0.10),Color("#846e54"))
				wood.rotation.z = rng.randf_range(-0.32,0.32)
			detail_box(terrain,p+Vector3(side*(sz.x/2-0.13),sz.y/2,front),Vector3(0.18,sz.y,0.13),Color("#748079"))
		detail_box(terrain,p+Vector3(0,2.7,front+0.42),Vector3(3.18,0.13,1.0),Color("#4b605e"))
		detail_box(terrain,p+Vector3(-sz.x*0.27,sz.y+0.54,0.9),Vector3(1.05,0.78,0.87),Color("#68716a"))
		for i in range(4):
			detail_box(terrain,p+Vector3(-sz.x*0.27,sz.y+0.28+i*0.16,1.36),Vector3(0.88,0.065,0.04),Color("#424e49"))

func relay_tower() -> void:
	var base := Vector3(4,0,-60)
	# A recognizable landmark with an optional record; no story gate.
	game.box(terrain,base+Vector3(0,0.25,0),Vector3(3.6,0.5,3.6),Color("#686d63"),true)
	var metal := Color("#78817a")
	for x in [-1.15,1.15]:
		for z in [-1.15,1.15]:
			var beam: Node3D = game.box(terrain,base+Vector3(x,4.0,z),Vector3(0.13,8,0.13),metal)
			beam.rotation.z = -signf(x)*0.055
			beam.rotation.x = signf(z)*0.055
	for y in [1.8,3.6,5.4,7.1]:
		for z in [-0.82,0.82]:
			detail_box(terrain,base+Vector3(0,y,z),Vector3(2.0,0.11,0.11),metal)
			var brace := detail_box(terrain,base+Vector3(0,y+0.63,z),Vector3(2.35,0.065,0.065),Color("#596b66"))
			brace.rotation.z = 0.62 if int(y*10)%2==0 else -0.62
	var mast: MeshInstance3D = game.cylinder(terrain,base+Vector3(0,8.4,0),0.075,2.6,metal,8)
	for h in [8.2,8.8,9.35]:
		detail_box(terrain,base+Vector3(0,h,0),Vector3(2.5,0.08,0.08),metal)
	game.box(terrain,base+Vector3(0,9.78,0),Vector3(0.18,0.22,0.18),Color("#c5684f"),false,true)
	game.sign_text(terrain,base+Vector3(0,1.2,1.86),"RELÉ NORTE",34)

func dress_shelter() -> void:
	var trim := Color("#465554")
	for z in [-3.8,-1.6,0.7,2.9]:
		for x in [-4.80,4.80]:
			detail_box(shelter,Vector3(x,-7.5,z),Vector3(0.15,2.7,0.14),trim)
	# Repeating nonsolid floor seams avoid z-fighting with the physical floor.
	for z in [-3.0,-1.5,0,1.5,3.0]:
		detail_box(shelter,Vector3(0,-8.989,z),Vector3(9.6,0.014,0.034),Color("#354343"))
	for x in [-1.1,1.1]:
		detail_box(shelter,Vector3(x,-8.985,0),Vector3(0.055,0.015,8.3),Color("#aa965f"))
	var console: Node3D = detail_box(shelter,Vector3(3.4,-8.03,2.83),Vector3(1.35,0.19,0.57),Color("#343f40"))
	for x in [-0.43,-0.18,0.07,0.32]:
		game.box(console,Vector3(x,0.103,0.08),Vector3(0.12,0.025,0.13),Color("#b5c596") if x<0 else Color("#cba366"),false,true)
	for y in [-8.58,-8.24,-7.9]:
		detail_box(shelter,Vector3(-4.58,y,1.25),Vector3(0.35,0.065,1.2),Color("#626f6a"))
	for z in [-0.55,-2.5]:
		for y in [-8.47,-8.31,-8.15]:
			detail_box(shelter,Vector3(-2.83,y,z),Vector3(0.045,0.055,0.73),Color("#283936"))
	# Exit hazard markings and equipment panels, warm practical lights preserved.
	for i in range(8):
		var stripe := detail_box(shelter,Vector3(-0.7+i*0.20,-8.98,3.84),Vector3(0.10,0.018,0.3),Color("#c6a464") if i%2==0 else Color("#35403b"))
		stripe.rotation.y = 0.38
	game.sign_text(shelter,Vector3(-3.1,-6.56,-4.34),"ESTAÇÃO 07  •  MANUTENÇÃO",27)
