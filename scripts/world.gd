extends Node3D
const Terrain = preload("res://scripts/terrain.gd")
const Player = preload("res://scripts/player.gd")
const Zombie = preload("res://scripts/zombie.gd")
const HUD = preload("res://scripts/hud.gd")
const Humanoid = preload("res://scripts/humanoid.gd")
const Story = preload("res://scripts/story.gd")
const Art = preload("res://scripts/world_art.gd")
const Soundscape = preload("res://scripts/soundscape.gd")
var soundscape: Node
var discovered: Array[String] = []
var quality := 1
const QUALITY_FILE := "user://subsolo_video.cfg"
var records: Dictionary = {}
var art: Node
const SAVE_PATH := "user://subsolo_save_v1.json"
var save_path := SAVE_PATH

var player: CharacterBody3D
var hud: CanvasLayer
var sun: DirectionalLight3D
var env: Environment
var rng := RandomNumberGenerator.new()
var materials := {}
var interactables: Array[Node3D] = []
var pickups: Dictionary = {}
var collected: Array[String] = []
var enemies: Array[CharacterBody3D] = []
var inventory := {"wood": 0, "metal": 0, "food": 1, "water": 1}
var axe_level := 1
var last_sleep_wake_day := 0
var deaths := 0
var life_state := "awake"
var life_elapsed := 0.0
var sleep_hours := 0.0
var sleep_wake_day := 0
var sleep_food_cost := 0.0
var sleep_water_cost := 0.0
var terrain_body: StaticBody3D
var house_doors := {}
const HOUR_RATE := 0.045
const SLEEP_DURATION := 3.4
const DEATH_DURATION := 2.2
const ITEMS := {
	"axe":{"name":"Machado","desc":"Ferramenta de combate. Melhore na bancada do abrigo."},
	"wood":{"name":"Madeira","desc":"Tábuas e troncos. Usados na construção e no cabo do machado."},
	"metal":{"name":"Sucata","desc":"Metal recuperado. Necessário para equipamentos e lâminas."},
	"food":{"name":"Ração","desc":"Alimento enlatado. Recupera 36 de fome."},
	"water":{"name":"Água","desc":"Garrafa de água potável. Recupera 42 de sede."}
}
var health := 100.0
var food := 100.0
var water := 100.0
var energy := 24.0
var hour := 10.0
var day := 1
var running := true
var loading := true
var load_overlay: CanvasLayer
var load_label: Label
var load_bar: ProgressBar
var load_started := 0
var stage_started := 0
var box_meshes := {}
var cylinder_meshes := {}
var woodland := {}
var installed := {"battery": false, "filter": false, "garden": false, "expansion": false}
var build_panels := {}
var bunker: Node3D
var expansion_wall: Node3D
var last_hit := 0.0
var pending_strike := 0.0
var garden_timer := 0.0
var water_timer := 0.0
var defeated := 0
var surface_spawn := Vector3(0,0.08,11)
var interior_spawn := Vector3(0,-8.9,3)
var visuals_root: Node3D
var ambient_lights: Array[OmniLight3D] = []

func _ready() -> void:
	var staged := OS.has_feature("android") or OS.has_feature("ios") or "--staged-test" in OS.get_cmdline_user_args()
	load_started = Time.get_ticks_msec()
	stage_started = load_started
	loading = true
	running = false
	if staged:
		make_load_overlay()
		await get_tree().process_frame
		await get_tree().process_frame
	StartupProbe.note("21 • World._ready iniciado")
	rng.seed = 18952
	make_environment()
	load_video_quality()
	stage("Preparando superfície",0.12)
	if staged: await get_tree().process_frame
	visuals_root = Node3D.new()
	visuals_root.name = "Surface"
	add_child(visuals_root)
	make_surface()
	stage("Montando Abrigo 07",0.36)
	if staged: await get_tree().process_frame
	make_bunker()
	art = Art.new()
	art.game = self
	add_child(art)
	stage("Preparando cenário e registros",0.52)
	if staged: await get_tree().process_frame
	art.decorate()
	make_records()
	stage("Preparando personagem e equipamentos",0.70)
	if staged: await get_tree().process_frame
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.enabled = false
	player.position = surface_spawn
	player.interacted.connect(interact)
	player.attacked.connect(attack)
	player.pause_requested.connect(toggle_pause)
	soundscape = Soundscape.new()
	soundscape.world = self
	add_child(soundscape)
	stage("Preparando infectados e interface",0.86)
	if staged: await get_tree().process_frame
	hud = HUD.new()
	hud.world = self
	add_child(hud)
	for p in [Vector3(-24,0.1,-24), Vector3(32,0.1,-12), Vector3(41,0.1,39), Vector3(-39,0.1,25), Vector3(3,0.1,-62)]:
		spawn_zombie(p)
	stage("Finalizando",1.0)
	if staged: await get_tree().process_frame
	loading = false
	running = true
	player.enabled = true
	update_light()
	if is_instance_valid(load_overlay): load_overlay.queue_free()
	StartupProbe.note("28 • Cena completa em %d ms; recursos pré-calculados: %s" % [Time.get_ticks_msec()-load_started,str(ResourceLoader.exists("res://generated/rig_0.res"))])
	confirm_game_running()
	if not OS.has_feature("android") and not OS.has_feature("ios") and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.flash("VALE DA CINZA  ·  Procure suprimentos. O Abrigo 07 é seu ponto seguro.")
	if "--self-test" in OS.get_cmdline_user_args() and not get_tree().has_meta("pending_save"):
		call_deferred("self_test")

func make_load_overlay() -> void:
	load_overlay = CanvasLayer.new()
	load_overlay.layer = 100
	add_child(load_overlay)
	var background := ColorRect.new()
	background.color = Color("#162826")
	load_overlay.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := VBoxContainer.new()
	background.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	center.offset_left = -245
	center.offset_right = 245
	center.offset_top = -75
	center.add_theme_constant_override("separation",16)
	var title := Label.new()
	title.text = "SUBSOLO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",37)
	title.add_theme_color_override("font_color",Color("#f2d08b"))
	center.add_child(title)
	load_label = Label.new()
	load_label.text = "Iniciando Vale da Cinza"
	load_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(load_label)
	load_bar = ProgressBar.new()
	load_bar.max_value = 1
	load_bar.show_percentage = false
	load_bar.custom_minimum_size.y = 12
	center.add_child(load_bar)

func stage(message: String, progress: float) -> void:
	var current := Time.get_ticks_msec()
	StartupProbe.note("Carga %d%%: %s (%d ms na etapa anterior)" % [int(progress*100.0),message,current-stage_started])
	stage_started = current
	if is_instance_valid(load_label):
		load_label.text = message
		load_bar.value = progress

func load_video_quality() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(QUALITY_FILE) == OK:
		quality = clampi(int(cfg.get_value("video","quality",1)),0,2)
	elif not (OS.has_feature("android") or OS.has_feature("ios")):
		quality = 2
	apply_video_quality()

func apply_video_quality() -> void:
	# Only 3D scales; HUD remains resolution-independent and sharp.
	get_viewport().scaling_3d_scale = [0.70,0.85,1.0][quality]
	sun.directional_shadow_max_distance = [38.0,62.0,85.0][quality]

func quality_name() -> String:
	return ["Leve","Equilibrada","Alta"][quality]

func cycle_quality() -> void:
	quality = (quality+1)%3
	apply_video_quality()
	var cfg := ConfigFile.new()
	cfg.set_value("video","quality",quality)
	cfg.save(QUALITY_FILE)

func material(color: Color, glow := false) -> StandardMaterial3D:
	var key := str(color) + str(glow)
	if materials.has(key): return materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.92
	if glow:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.1
	materials[key] = m
	return m

func mesh_node(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, glow := false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material(color, glow)
	instance.position = pos
	parent.add_child(instance)
	return instance

func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, solid := false, glow := false) -> Node3D:
	var node: Node3D
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		shape.shape = b
		body.add_child(shape)
		node = body
	else:
		node = Node3D.new()
	node.position = pos
	parent.add_child(node)
	if not box_meshes.has(size):
		var m := BoxMesh.new()
		m.size = size
		box_meshes[size] = m
	mesh_node(node,box_meshes[size],Vector3.ZERO,color,glow)
	return node

func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, sides := 10, top_ratio := 1.0) -> MeshInstance3D:
	var key := [radius,height,sides,top_ratio]
	if not cylinder_meshes.has(key):
		var m := CylinderMesh.new()
		m.top_radius = radius * top_ratio
		m.bottom_radius = radius
		m.height = height
		m.radial_segments = sides
		m.rings = 1
		cylinder_meshes[key] = m
	return mesh_node(parent,cylinder_meshes[key],pos,color)

func sign_text(parent: Node3D, pos: Vector3, value: String, size := 34) -> Label3D:
	var l := Label3D.new()
	l.text = value
	l.font_size = size
	l.pixel_size = 0.006
	l.modulate = Color("#e7d9b3")
	l.outline_size = 3
	l.position = pos
	parent.add_child(l)
	return l

func light(parent: Node3D, pos: Vector3, color: Color, strength: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = strength
	l.omni_range = reach
	parent.add_child(l)
	return l

func mark(node: Node3D, kind: String, title: String, data = null) -> void:
	node.set_meta("kind",kind)
	node.set_meta("label",title)
	node.set_meta("data",data)
	interactables.append(node)

func make_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#9ea9a8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a6b8c3")
	env.ambient_light_energy = 0.57
	env.fog_enabled = true
	env.fog_light_color = Color("#9eaaa7")
	env.fog_density = 0.006
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52,-31,0)
	sun.light_color = Color("#ffdfb1")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70
	add_child(sun)

func make_surface() -> void:
	var root := visuals_root
	var ground_material := StandardMaterial3D.new()
	ground_material.vertex_color_use_as_albedo = true
	ground_material.vertex_color_is_srgb = true
	ground_material.roughness = 1
	if ResourceLoader.exists("res://generated/surface_191.res"):
		var tex_mat: StandardMaterial3D = load("res://generated/surface_191.res")
		ground_material.albedo_texture = tex_mat.albedo_texture
		ground_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	terrain_body = Terrain.build(root,ground_material)
	# Aged two-lane road and natural meadow dressing from WorldArt.
	box(root,Vector3(12,0.025,0),Vector3(8,0.038,238),Color("#666d68"))
	box(root,Vector3(0,0.028,-8),Vector3(80,0.04,7),Color("#6b726d"))
	for i in range(-110,111,8):
		box(root,Vector3(12,0.06,i),Vector3(0.18,0.015,3.2),Color("#b8b293"))
	# Central service building beside the bunker.
	house(Vector3(-12,0,-13),Vector3(9,3.8,8),Color("#b8ad92"),"OFICINA")
	house(Vector3(26,0,-21),Vector3(11,4.2,9),Color("#aaae9a"),"DEPÓSITO")
	house(Vector3(-26,0,18),Vector3(10,3.5,8),Color("#c2b391"),"MERCADO")
	house(Vector3(33,0,24),Vector3(8,3.5,7),Color("#a6a08b"),"POSTO")
	house(Vector3(-35,0,-33),Vector3(10,4,8),Color("#a79e88"),"CASA")
	for pos in [Vector3(12.8,0,-15),Vector3(8.7,0,15),Vector3(14.7,0,36)]:
		car(pos)
	# Entrance silhouette and landmark.
	var entrance := box(root,Vector3(0,0.5,1),Vector3(3.8,1.0,3),Color("#535e54"),true)
	var hatch := box(root,Vector3(0,1.04,1),Vector3(2.6,0.15,2.2),Color("#c2a268"),true)
	mark(hatch,"enter","Entrar no abrigo")
	box(root,Vector3(0,0.95,2.57),Vector3(3.3,0.15,0.08),Color("#d4b46b"))
	sign_text(root,Vector3(0,1.48,2.6),"ABRIGO  07",48)
	for x in [-1.2,1.2]:
		box(root,Vector3(x,0.5,2.75),Vector3(0.15,1,0.15),Color("#292f2a"),true)
	var spawn_sign := box(root,Vector3(-3,1.4,4),Vector3(1.8,0.7,0.14),Color("#404f42"),true)
	sign_text(spawn_sign,Vector3(0,0,0.081),"SUBSOLO",37)
	box(root,Vector3(-3,0.55,4),Vector3(0.14,1.1,0.14),Color("#51483b"))
	# Salvage sites. The nearest three let the player learn the loop quickly.
	resource("wood_01","wood",Vector3(-4,0,5),6)
	resource("metal_01","metal",Vector3(4,0,6),7)
	resource("food_01","food",Vector3(-6,0,1),2)
	resource("water_01","water",Vector3(6,0,0),2)
	resource("wood_02","wood",Vector3(-16,0,-8),7)
	resource("metal_02","metal",Vector3(-8,0,-8),8)
	resource("food_02","food",Vector3(-25,0,23),5)
	resource("water_02","water",Vector3(-29,0,24),5)
	resource("metal_03","metal",Vector3(22,0,-14),10)
	resource("wood_03","wood",Vector3(29,0,-14),8)
	resource("water_03","water",Vector3(34,0,30),4)
	resource("wood_04","wood",Vector3(-37,0,-27),6)
	resource("metal_04","metal",Vector3(38,0,31),8)
	resource("food_03","food",Vector3(-39,0,-27),4)
	# Keep nearby roads and landmarks clear; horizon woodland.
	for i in range(115):
		var p := Vector3(rng.randf_range(-112,112),0,rng.randf_range(-112,112))
		if p.length() < 42 or absf(p.x-12) < 8 or absf(p.z+8) < 6: continue
		tree(p+Vector3(0,ground_height(p.x,p.z),0))
	batch_woodland()
	for i in range(40):
		var p := Vector3(rng.randf_range(-98,98),0,rng.randf_range(-98,98))
		if p.length() < 25 or absf(p.x-12) < 6 or absf(p.z+8) < 4: continue
		var rock := SphereMesh.new()
		rock.radius = rng.randf_range(0.35,0.9)
		rock.height = rock.radius * 1.15
		rock.radial_segments = 6
		rock.rings = 3
		mesh_node(root,rock,p+Vector3(0,ground_height(p.x,p.z)+0.3,0),Color("#777a67"))
	# Soft edges prevent falling off the prototype map.
	for p in [Vector3(-120,8,0),Vector3(120,8,0)]:
		box(root,p,Vector3(1,16,240),Color("#72805d"),true)
	for p in [Vector3(0,8,-120),Vector3(0,8,120)]:
		box(root,p,Vector3(240,16,1),Color("#72805d"),true)

func ground_height(x: float,z: float) -> float:
	return Terrain.height_at(x,z)

func tree(p: Vector3) -> void:
	var h := rng.randf_range(2.6,4.7)
	var chunk := Vector2i(floori(p.x/60.0),floori(p.z/60.0))
	if not woodland.has(chunk): woodland[chunk] = [[],[],[],[]]
	var groups: Array = woodland[chunk]
	groups[0].append(Transform3D(Basis.IDENTITY.scaled(Vector3(1,h*0.9,1)),p+Vector3(0,h*0.45,0)))
	for j in range(2):
		var radius := 1.25-j*0.22
		groups[1+j].append(Transform3D(Basis.IDENTITY,p+Vector3(0,h+j*1.15,0)))
		groups[3].append(Color("#4e694c").lerp(Color("#7c8960"),rng.randf()))

func batch_woodland() -> void:
	var meshes: Array[CylinderMesh] = []
	for i in range(3):
		var mesh := CylinderMesh.new()
		mesh.radial_segments = 7
		mesh.rings = 1
		mesh.bottom_radius = 0.19 if i==0 else 1.25-(i-1)*0.22
		mesh.top_radius = 0.19 if i==0 else 0.07
		mesh.height = 1.0 if i==0 else 2.4
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#655441") if i==0 else Color.WHITE
		m.vertex_color_use_as_albedo = i>0
		m.vertex_color_is_srgb = true
		m.roughness = 1
		mesh.material = m
		meshes.append(mesh)
	for groups in woodland.values():
		for i in range(3):
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.use_colors = i>0
			multi.mesh = meshes[i]
			multi.instance_count = groups[i].size()
			for j in range(multi.instance_count):
				multi.set_instance_transform(j,groups[i][j])
				if i>0: multi.set_instance_color(j,groups[3][j*2+i-1])
			var instance := MultiMeshInstance3D.new()
			instance.multimesh = multi
			visuals_root.add_child(instance)
	woodland.clear()

func house(p: Vector3, sz: Vector3, shade: Color, title: String) -> void:
	var n := Node3D.new()
	n.name = "Building_"+title
	n.position = p
	visuals_root.add_child(n)
	house_doors[title] = {"center":p,"size":sz}
	var half := sz.x*0.5
	var front := sz.z*0.5
	box(n,Vector3(0,0.016,0),Vector3(sz.x,0.032,sz.z),Color("#998c73"),true)
	box(n,Vector3(0,sz.y/2,-front),Vector3(sz.x,sz.y,0.24),shade,true)
	for x in [-half,half]:
		box(n,Vector3(x,sz.y/2,0),Vector3(0.24,sz.y,sz.z),shade,true)
	# 2.8m clear doorway plus real open window apertures and lintels.
	for side in [-1.0,1.0]:
		var width := half-1.4
		var cx: float = side*(1.4+width/2.0)
		box(n,Vector3(cx,0.62,front),Vector3(width,1.24,0.24),shade,true)
		box(n,Vector3(cx,(sz.y+2.45)*0.5,front),Vector3(width,sz.y-2.45,0.24),shade,true)
		for ex in [-1.0,1.0]:
			box(n,Vector3(cx+ex*(width/2.0-0.18),1.845,front),Vector3(0.36,1.21,0.24),shade,true)
		box(n,Vector3(cx,1.28,front+0.14),Vector3(width,0.08,0.19),Color("#514a40"))
	box(n,Vector3(0,(sz.y+2.55)*0.5,front),Vector3(2.8,sz.y-2.55,0.24),shade,true)
	box(n,Vector3(0,sz.y+0.12,0),Vector3(sz.x+0.6,0.26,sz.z+0.6),Color("#61665f"),true)
	box(n,Vector3(0,sz.y-0.43,front+0.16),Vector3(3.3,0.5,0.12),Color("#3c4840"))
	sign_text(n,Vector3(0,sz.y-0.43,front+0.25),title,38)
	for x in [-1.47,1.47]:
		box(n,Vector3(x,1.27,front-0.04),Vector3(0.15,2.54,0.30),Color("#665846"))
	# Functional rooms: central aisle stays empty; furniture has physical collision.
	var timber := Color("#755b40")
	var frame := Color("#495c5a")
	match title:
		"OFICINA":
			furniture(n,Vector3(-half+0.7,0.5,-0.4),Vector3(1.1,1.0,3.1),timber)
			furniture(n,Vector3(half-0.85,0.54,-front+0.9),Vector3(1.3,1.08,1.2),frame)
			for i in range(3):
				box(n,Vector3(-half+0.7,1.05,-1.3+i*0.65),Vector3(0.38,0.09,0.33),Color("#88928a"))
			resource("interior_workshop","metal",p+Vector3(half-1.15,0,0.0),4)
		"DEPÓSITO":
			for side in [-1,1]:
				shelf(n,Vector3(side*(half-0.8),0,-front+1.5),3.0)
			resource("interior_warehouse","wood",p+Vector3(-half+1.2,0,0.4),5)
			resource("interior_warehouse_water","water",p+Vector3(half-1.25,0,0.3),2)
		"MERCADO":
			for side in [-1,1]:
				shelf(n,Vector3(side*(half-0.75),0,-0.5),3.2)
			furniture(n,Vector3(half-1.25,0.53,front-1.5),Vector3(2.1,1.06,0.8),timber)
			resource("interior_market","food",p+Vector3(-1.65,0,-front+1.15),4)
		"POSTO":
			furniture(n,Vector3(-half+0.85,0.5,-1.1),Vector3(1.2,1.0,2.5),frame)
			for i in range(3):
				cylinder(n,Vector3(half-0.8,0.55,-front+0.75+i*0.9),0.32,1.05,Color("#806348"),10)
			resource("interior_station","water",p+Vector3(-half+1.15,0,front-1.35),3)
		"CASA":
			# Bed, small table, chair, cabinets.
			furniture(n,Vector3(-half+1.0,0.28,-front+1.7),Vector3(1.45,0.55,2.55),timber)
			box(n,Vector3(-half+1.0,0.65,-front+1.7),Vector3(1.35,0.23,2.40),Color("#718072"))
			box(n,Vector3(-half+1.0,0.82,-front+0.87),Vector3(1.15,0.15,0.48),Color("#c8c2ad"))
			furniture(n,Vector3(half-1.1,0.48,-front+1.2),Vector3(1.5,0.96,1.4),timber)
			furniture(n,Vector3(half-1.2,0.75,0.8),Vector3(1.35,1.5,0.75),frame)
			resource("interior_house","food",p+Vector3(1.6,0,front-1.6),3)
	# Exposed ceiling beam and board strips on the floor.
	for z in [-front+0.35,0.0,front-0.35]:
		box(n,Vector3(0,sz.y-0.15,z),Vector3(sz.x-0.2,0.20,0.14),Color("#535c51"))

func furniture(n: Node3D,p: Vector3,sz: Vector3,c: Color) -> void:
	box(n,p,sz,c,true)
	box(n,p+Vector3(0,sz.y*0.5+0.03,0),Vector3(sz.x+0.08,0.06,sz.z+0.08),c.lightened(0.16))

func shelf(n: Node3D,p: Vector3,length: float) -> void:
	box(n,p+Vector3(0,0.95,0),Vector3(0.75,1.9,length),Color("#535c50"),true)
	for y in [0.38,0.95,1.55]:
		box(n,p+Vector3(0,y,0),Vector3(0.90,0.08,length+0.04),Color("#927758"))
	for z in [-length/2,length/2]:
		box(n,p+Vector3(0,0.98,z),Vector3(0.92,1.96,0.08),Color("#474d45"))

func car(p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = rng.randf_range(-0.15,0.15)
	visuals_root.add_child(n)
	box(n,Vector3(0,0.68,0),Vector3(1.8,0.72,3.9),Color("#847b64"),true)
	box(n,Vector3(0,1.2,-0.3),Vector3(1.47,0.55,1.9),Color("#505d5c"))
	box(n,Vector3(0,1.49,-0.3),Vector3(1.52,0.1,1.93),Color("#847b64"))
	for x in [-0.89,0.89]:
		for z in [-1.15,1.15]:
			var wheel := cylinder(n,Vector3(x,0.35,z),0.39,0.2,Color("#343936"),12)
			wheel.rotation.z = PI/2
	for x in [-0.64,0.64]:
		box(n,Vector3(x,0.78,1.97),Vector3(0.33,0.22,0.08),Color("#ddd3af"))

func resource(id: String, kind: String, pos: Vector3, amount: int) -> void:
	# One invisible collision target plus original recognizable low-poly props.
	var node := StaticBody3D.new()
	node.position = pos+Vector3(0,ground_height(pos.x,pos.z)+0.38,0)
	visuals_root.add_child(node)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.12,0.76,0.9)
	collision.shape = shape
	node.add_child(collision)
	match kind:
		"wood":
			for i in range(4):
				var log := cylinder(node,Vector3(-0.32+(i%2)*0.62,-0.20+floori(i/2.0)*0.24,0),0.14,0.85,Color("#846044"),9)
				log.rotation.x = PI/2
				for z in [-0.432,0.432]:
					var cut := cylinder(node,log.position+Vector3(0,0,z),0.135,0.024,Color("#c59a64"),9)
					cut.rotation.x = PI/2
					var ring := cylinder(node,cut.position+Vector3(0,0,signf(z)*0.014),0.065,0.016,Color("#9f764b"),9)
					ring.rotation.x = PI/2
			box(node,Vector3(0,0.16,0.1),Vector3(0.75,0.065,0.2),Color("#b99161"))
		"metal":
			for i in range(3):
				var sheet := box(node,Vector3(0,-0.21+i*0.10,0),Vector3(0.89,0.065,0.59),Color("#6e8589").lerp(Color("#b09377"),i*0.30))
				sheet.rotation.y = -0.18+i*0.21
			for i in range(2):
				var pipe := cylinder(node,Vector3(-0.19+i*0.42,0.07,0.05),0.095,0.75,Color("#545f63"),10)
				pipe.rotation = Vector3(PI/2,0,0.16-i*0.25)
				var cap := cylinder(node,pipe.position+Vector3(0,0,0.37),0.065,0.018,Color("#2b383b"),10)
				cap.rotation.x = PI/2
		"water":
			for i in range(3):
				var p := Vector3(-0.29+i*0.29,-0.10,0.02+(i%2)*0.17)
				cylinder(node,p,0.125,0.48,Color("#7eabbc"),10)
				cylinder(node,p+Vector3(0,0.28,0),0.125,0.09,Color("#9abec9"),10,0.43)
				cylinder(node,p+Vector3(0,0.36,0),0.055,0.08,Color("#346879"),10)
				cylinder(node,p+Vector3(0,-0.015,0),0.129,0.14,Color("#d9e0d8"),10)
		"food":
			for i in range(3):
				var p := Vector3(-0.30+i*0.30,-0.19+(i%2)*0.28,0.05)
				cylinder(node,p,0.132,0.29,Color("#c6a166"),12)
				for y in [-0.145,0.145]:
					cylinder(node,p+Vector3(0,y,0),0.137,0.035,Color("#929d91"),12)
				cylinder(node,p,0.135,0.17,Color("#a66048"),12)
				box(node,p+Vector3(0,0,0.139),Vector3(0.16,0.075,0.012),Color("#e6cf94"))
	mark(node,"pickup","Coletar %s +%d" % [ITEMS[kind].name,amount],{"key":kind,"amount":amount,"id":id})
	pickups[id] = node

func make_bunker() -> void:
	bunker = Node3D.new()
	bunker.name = "Shelter"
	add_child(bunker)
	var concrete := Color("#777d72")
	var floor_color := Color("#545e56")
	box(bunker,Vector3(0,-9.18,0),Vector3(10,0.36,9),floor_color,true)
	box(bunker,Vector3(0,-5.85,0),Vector3(10,0.3,9),concrete,true)
	for x in [-5,5]:
		box(bunker,Vector3(x,-7.47,0),Vector3(0.25,3.1,9),concrete,true)
		box(bunker,Vector3(x-signf(x)*0.15,-7.8,0),Vector3(0.05,0.28,9),Color("#b79b65"))
	box(bunker,Vector3(0,-7.47,4.5),Vector3(10,3.1,0.25),concrete,true)
	for x in [-3.2,3.2]:
		box(bunker,Vector3(x,-7.47,-4.5),Vector3(3.6,3.1,0.25),concrete,true)
	expansion_wall = box(bunker,Vector3(0,-7.47,-4.5),Vector3(2.8,3.1,0.25),Color("#48584e"),true)
	# Ceiling ribs, conduits and practical lights.
	for z in [-3,0,3]:
		box(bunker,Vector3(0,-6.1,z),Vector3(9.7,0.16,0.18),Color("#3b4a43"))
		box(bunker,Vector3(0,-6.26,z),Vector3(1.8,0.08,0.22),Color("#f8dfaa"),false,true)
		ambient_lights.append(light(bunker,Vector3(0,-6.55,z),Color("#ffe1ae"),1.1,5.8))
	for x in [-4.6,4.6]:
		var pipe := cylinder(bunker,Vector3(x,-6.48,0),0.12,8.4,Color("#ad8459"))
		pipe.rotation.x=PI/2
	# Bed, bench, storage and return access.
	box(bunker,Vector3(-3.6,-8.65,2.35),Vector3(1.45,0.7,2.6),Color("#414e43"),true)
	box(bunker,Vector3(-3.6,-8.23,2.35),Vector3(1.38,0.2,2.45),Color("#9d9a7c"))
	box(bunker,Vector3(-3.6,-8.05,3.3),Vector3(1.15,0.15,0.5),Color("#c3c6af"))
	var bed := box(bunker,Vector3(-3.6,-8.14,2.1),Vector3(1.32,0.13,1.7),Color("#687d64"),true)
	mark(bed,"sleep","Dormir (somente à noite)")
	var bench := box(bunker,Vector3(3.4,-8.53,2.8),Vector3(2.3,0.85,0.95),Color("#886b4f"),true)
	sign_text(bench,Vector3(0,0.7,0.52),"BANCADA",35)
	mark(bench,"workbench","Abrir bancada de fabricação")
	var food_box := box(bunker,Vector3(3.55,-8.68,0.9),Vector3(1.3,0.7,0.88),Color("#bf9b63"),true)
	mark(food_box,"eat","Consumir alimento (1)")
	sign_text(food_box,Vector3(0,0.56,0.47),"RAÇÕES",28)
	for x in [-0.42,-0.14,0.14,0.42]:
		cylinder(food_box,Vector3(x,0.50,0),0.12,0.29,Color("#b35f45"),10)
		cylinder(food_box,Vector3(x,0.65,0),0.128,0.035,Color("#a6b0a5"),10)
	var water_box := box(bunker,Vector3(3.55,-8.6,-0.4),Vector3(1.3,0.85,0.88),Color("#587d87"),true)
	mark(water_box,"drink","Beber água (1)")
	sign_text(water_box,Vector3(0,0.64,0.47),"ÁGUA",28)
	for x in [-0.35,0,0.35]:
		cylinder(water_box,Vector3(x,0.57,0.03),0.12,0.37,Color("#7eabbc"),10)
		cylinder(water_box,Vector3(x,0.81,0.03),0.055,0.09,Color("#346879"),10)
		cylinder(water_box,Vector3(x,0.55,0.03),0.123,0.13,Color("#e0e4dc"),10)
	var exit := box(bunker,Vector3(0,-7.62,4.35),Vector3(1.35,2.5,0.2),Color("#a59163"),true)
	mark(exit,"exit","Subir à superfície")
	var exit_sign := sign_text(bunker,Vector3(0,-6.2,4.18),"SAÍDA",42)
	exit_sign.rotation.y = PI
	for y in range(5):
		box(bunker,Vector3(0,-8.7+y*0.5,4.19),Vector3(0.85,0.08,0.13),Color("#474d43"))
	build_panel("battery",Vector3(-3.75,-8.25,-0.6),"BATERIA",Vector3(1.8,1.35,1.1),"Instalar bateria (4 metal)")
	build_panel("filter",Vector3(-3.75,-8.25,-2.5),"FILTRO",Vector3(1.8,1.35,1.1),"Instalar filtro (3 metal, 2 madeira)")
	build_panel("garden",Vector3(3.75,-8.35,-2.7),"HORTA",Vector3(1.8,1.15,1.1),"Construir horta (5 madeira, 2 metal)")
	build_panel("expansion",Vector3(0,-7.55,-4.27),"EXPANSÃO",Vector3(1.85,1.0,0.12),"Expandir abrigo (6 madeira, 6 metal)")

func build_panel(key: String, pos: Vector3, title: String, sz: Vector3, action: String) -> void:
	var n := box(bunker,pos,sz,Color("#3e5147"),true)
	box(n,Vector3(0,sz.y*0.1,sz.z/2+0.012),Vector3(sz.x*0.81,sz.y*0.62,0.035),Color("#26352e"))
	sign_text(n,Vector3(0,0,sz.z/2+0.045),title,35)
	box(n,Vector3(0,-sz.y*0.34,sz.z/2+0.025),Vector3(sz.x*0.55,0.07,0.035),Color("#be9861"),false,true)
	mark(n,"build",action,key)
	build_panels[key] = n

func make_expansion() -> void:
	var concrete := Color("#777d72")
	box(bunker,Vector3(0,-9.18,-8.1),Vector3(10,0.36,7.2),Color("#59685b"),true)
	box(bunker,Vector3(0,-5.85,-8.1),Vector3(10,0.3,7.2),concrete,true)
	for x in [-5,5]:
		box(bunker,Vector3(x,-7.47,-8.1),Vector3(0.25,3.1,7.2),concrete,true)
	box(bunker,Vector3(0,-7.47,-11.7),Vector3(10,3.1,0.25),concrete,true)
	box(bunker,Vector3(0,-6.26,-8.1),Vector3(3,0.08,0.25),Color("#f6e6ba"),false,true)
	light(bunker,Vector3(0,-6.5,-8.1),Color("#ffe1ae"),1.7,8)
	for x in [-3.75,3.75]:
		box(bunker,Vector3(x,-8.45,-9.8),Vector3(1.7,1.1,2.6),Color("#948166"),true)
	sign_text(bunker,Vector3(0,-6.75,-11.55),"MÓDULO 02  /  ESTOQUE",45)

func get_target() -> Node3D:
	if not is_instance_valid(player) or not running: return null
	var camera: Camera3D = player.camera
	var origin := camera.global_position
	var forward := -camera.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(origin,origin+forward*4.2,1,[player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider = hit.collider
		if collider is Node3D and collider.has_meta("kind"):
			return collider
	# A limited aim assist helps both touch and keyboard players.
	var selected: Node3D = null
	var best := 0.65
	for node in interactables:
		if not is_instance_valid(node) or node.is_queued_for_deletion(): continue
		var v := node.global_position - origin
		if v.length() > 2.8 or absf(v.y) > 2.5: continue
		var dot := forward.dot(v.normalized())
		if dot > best:
			var sight := PhysicsRayQueryParameters3D.create(origin,node.global_position,1,[player.get_rid()])
			var obstruction := get_world_3d().direct_space_state.intersect_ray(sight)
			if obstruction.is_empty() or obstruction.collider == node:
				selected = node
				best = dot
	return selected

func interact() -> void:
	if not running: return
	var target := get_target()
	if target == null:
		hud.flash("Aproxime-se e olhe para um objeto interativo.")
		return
	player.animate_interact()
	use_target(target)

func use_target(target: Node3D) -> void:
	if not is_instance_valid(target) or target.is_queued_for_deletion() or life_state != "awake": return
	var kind: String = target.get_meta("kind")
	var data = target.get_meta("data", "")
	match kind:
		"pickup":
			inventory[data.key] += data.amount
			collected.append(data.id)
			hud.flash("Recurso coletado +%d" % data.amount)
			target.queue_free()
		"enter":
			teleport(interior_spawn,0)
			hud.flash("Abrigo 07 • instale os sistemas da base.")
		"exit":
			teleport(Vector3(0,0.12,5),0)
		"eat": consume("food")
		"drink": consume("water")
		"sleep": request_sleep()
		"workbench": hud.show_overlay("craft")
		"build":
			build_upgrade(data)
		"record":
			discover_record(str(data))

func consume(kind: String) -> bool:
	if life_state != "awake" or not kind in ["food","water"]: return false
	if inventory[kind] <= 0:
		hud.flash("Não há "+ITEMS[kind].name.to_lower()+" na mochila.")
		return false
	if (kind == "food" and food >= 99.9) or (kind == "water" and water >= 99.9):
		hud.flash("Você ainda não precisa consumir este item.")
		return false
	inventory[kind] -= 1
	if kind == "food": food = minf(food+36,100)
	else: water = minf(water+42,100)
	hud.flash("Ração consumida." if kind=="food" else "Água consumida.")
	return true

func next_axe_cost() -> Vector2i:
	return Vector2i(3,4) if axe_level == 1 else Vector2i(5,7) if axe_level == 2 else Vector2i.ZERO

func upgrade_axe() -> bool:
	# The UI is only accessible from the bench; validate physical proximity as well.
	if life_state != "awake" or not in_bunker() or player.global_position.distance_to(Vector3(3.4,-8.53,2.8))>4.4:
		hud.flash("Use a bancada do Abrigo 07.")
		return false
	if axe_level >= 3: return false
	var cost := next_axe_cost()
	if inventory.wood < cost.x or inventory.metal < cost.y:
		hud.flash("Materiais insuficientes.")
		return false
	inventory.wood -= cost.x
	inventory.metal -= cost.y
	axe_level += 1
	player.tool_model.set_level(axe_level)
	hud.flash("Machado melhorado para o nível %d." % axe_level)
	return true

func request_sleep() -> bool:
	if life_state != "awake" or not in_bunker(): return false
	if hour >= 6.0 and hour < 20.0:
		hud.flash("Você ainda não está cansado. Durma entre 20h e 6h.")
		return false
	var wake_day := day+1 if hour>=20.0 else day
	if wake_day <= last_sleep_wake_day:
		hud.flash("Você já descansou nesta noite.")
		return false
	var hours := (24.0-hour+7.0) if hour>=20.0 else (7.0-hour)
	var f_cost := 6.0+hours*1.5
	var w_cost := 8.0+hours*1.8
	if food-f_cost < 15.0 or water-w_cost < 15.0:
		hud.flash("Coma e beba antes de dormir. Seu corpo precisa de reservas.")
		return false
	sleep_hours = hours
	sleep_wake_day = wake_day
	sleep_food_cost = f_cost
	sleep_water_cost = w_cost
	life_state = "sleeping"
	life_elapsed = 0
	running = false
	pending_strike = 0
	player.begin_cinematic("sleep",Vector3(-3.6,-7.89,3.05))
	hud.begin_cinematic("sleep")
	return true

func finish_sleep() -> void:
	day = sleep_wake_day
	hour = 7.0
	last_sleep_wake_day = day
	food = maxf(0.0,food-sleep_food_cost)
	water = maxf(0.0,water-sleep_water_cost)
	# Reserve requirements also constrain healing; a weak survivor cannot farm health.
	if food >= 35.0 and water >= 35.0:
		health = minf(100.0,health+minf(16.0,sleep_hours*1.6))
	player.stamina = 100.0
	player.stamina_delay = 0.0
	player.end_cinematic()
	teleport(Vector3(-2.15,-8.9,2.25),0)
	life_state = "awake"
	running = true
	player.enabled = true
	hud.end_cinematic()
	update_light()
	hud.flash("Você acordou. Dia %d • 07:00. Fome e sede consumidas." % day)

func begin_death() -> void:
	if life_state != "awake": return
	health = 0.0
	life_state = "dying"
	life_elapsed = 0.0
	deaths += 1
	running = false
	pending_strike = 0
	player.begin_cinematic("death",player.global_position+Vector3(0,0.22,-0.25))
	hud.begin_cinematic("death")

func respawn() -> void:
	if life_state != "dead": return
	# Keep finite construction materials, but dying costs time and consumables.
	for kind in ["food","water"]:
		inventory[kind] = maxi(0,inventory[kind]-1)
	health = 50.0
	food = 30.0
	water = 30.0
	hour += 2.0
	if hour >= 24.0:
		hour -= 24.0
		day += 1
	player.end_cinematic()
	teleport(interior_spawn,0)
	life_state = "awake"
	running = true
	player.enabled = true
	player.stamina = 100.0
	player.stamina_delay = 0.0
	hud.end_cinematic()
	update_light()
	hud.flash("Você retornou ao abrigo. Recupere seus suprimentos.")

func advance_cinematic(delta: float) -> void:
	if life_state not in ["sleeping","dying"]: return
	life_elapsed += delta
	var sleeping := life_state=="sleeping"
	var duration := SLEEP_DURATION if sleeping else DEATH_DURATION
	var progress := clampf(life_elapsed/duration,0,1)
	player.update_cinematic(delta,progress)
	hud.update_cinematic(progress,sleeping)
	if progress>=1.0:
		if sleeping: finish_sleep()
		else:
			life_state = "dead"
			hud.show_death(deaths)

func make_records() -> void:
	var locations := {
		"radio": [bunker,Vector3(3.4,-7.95,2.8)],
		"workshop": [visuals_root,Vector3(-12,0.62,-11)],
		"warehouse": [visuals_root,Vector3(26,0.62,-20)],
		"relay": [visuals_root,Vector3(4,0.65,-60)]
	}
	for id in Story.ORDER:
		var loc: Array = locations[id]
		if id == "workshop" or id == "warehouse":
			box(loc[0],loc[1]-Vector3(0,0.35,0),Vector3(0.8,0.52,0.64),Color("#686453"),true)
		var device := box(loc[0],loc[1],Vector3(0.58,0.2,0.40),Color("#343d3c"),true)
		box(device,Vector3(0,0.09,0),Vector3(0.48,0.025,0.30),Color("#798277"))
		box(device,Vector3(-0.10,0.113,0.02),Vector3(0.19,0.03,0.16),Color("#c6ae72"),false,true)
		var antenna := cylinder(device,Vector3(0.23,0.27,0.11),0.016,0.42,Color("#949c8c"),6)
		antenna.rotation.z = -0.12
		var l := sign_text(device,Vector3(0,0.5,0),"REGISTRO",24)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.visibility_range_end = 10.0
		mark(device,"record","Ler "+Story.RECORDS[id].title,id)
		records[id] = device

func discover_record(id: String) -> void:
	if not Story.RECORDS.has(id): return
	if id not in discovered:
		discovered.append(id)
		hud.flash("NOVO REGISTRO  ·  "+Story.RECORDS[id].title+"  —  Abra o diário.")
	else:
		hud.flash("Registro já catalogado no diário.")

func journal_text() -> String:
	return Story.render(discovered)

func build_upgrade(key: String, free := false) -> bool:
	if installed[key]: return false
	var costs := {"battery":Vector2i(0,4),"filter":Vector2i(2,3),"garden":Vector2i(5,2),"expansion":Vector2i(6,6)}
	var cost: Vector2i = costs[key]
	if not free and (inventory.wood < cost.x or inventory.metal < cost.y):
		hud.flash("Recursos insuficientes: %d madeira / %d metal" % [cost.x,cost.y])
		return false
	if not free:
		inventory.wood -= cost.x
		inventory.metal -= cost.y
	installed[key] = true
	var old: Node3D = build_panels[key]
	var where := old.position
	old.queue_free()
	match key:
		"battery":
			energy = minf(100,energy+50)
			box(bunker,where,Vector3(1.8,1.35,1.1),Color("#60745d"),true)
			box(bunker,where+Vector3(0,0.2,0.57),Vector3(1.3,0.35,0.08),Color("#a9d08c"),false,true)
			for x in [-0.62,-0.43,0.43,0.62]:
				box(bunker,where+Vector3(x,-0.27,0.57),Vector3(0.09,0.32,0.05),Color("#394b40"))
			for x in [-0.54,0.54]:
				cylinder(bunker,where+Vector3(x,0.72,0),0.12,0.11,Color("#8e9f97"),8)
		"filter":
			box(bunker,where,Vector3(1.6,1.2,1),Color("#6d9291"),true)
			for x in [-0.45,0.0,0.45]:
				cylinder(bunker,where+Vector3(x,0.1,0.57),0.17,0.73,Color("#d9d6bc"))
		"garden":
			box(bunker,where-Vector3(0,0.23,0),Vector3(1.8,0.7,1.15),Color("#8c7958"),true)
			for x in [-0.6,0,0.6]:
				for z in [-0.3,0.3]:
					cylinder(bunker,where+Vector3(x,0.38,z),0.25,0.64,Color("#77a45f"),6,0.15)
			box(bunker,where+Vector3(0,1.15,0),Vector3(1.8,0.1,0.35),Color("#ded9e8"),false,true)
			light(bunker,where+Vector3(0,0.9,0),Color("#d7baff"),0.7,3)
		"expansion":
			expansion_wall.queue_free()
			make_expansion()
	if not free: hud.flash("Melhoria concluída!")
	return true

func teleport(pos: Vector3, angle: float) -> void:
	pending_strike = 0.0
	player.tool_model.elapsed = player.tool_model.DURATION
	player.global_position = pos
	player.rotation.y = angle
	player.velocity = Vector3.ZERO
	player.pitch = 0
	player.camera.rotation.x = 0

func in_bunker() -> bool:
	return player.position.y < -3

func is_night() -> bool:
	return hour < 6 or hour >= 19

func spawn_zombie(p: Vector3) -> void:
	var z := Zombie.new()
	z.player = player
	z.game = self
	z.name = "Infected"
	z.collision_layer = 4
	z.collision_mask = 1 | 2 | 4
	var shape := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.34
	c.height = 1.75
	shape.shape = c
	shape.position.y = 0.875
	z.add_child(shape)
	add_child(z)
	z.position = p+Vector3(0,ground_height(p.x,p.z),0)
	z.wander_angle = rng.randf_range(-PI,PI)
	
	z.avatar = Humanoid.new()
	z.add_child(z.avatar)
	z.avatar.make(true,enemies.size(),false)
	enemies.append(z)

func attack() -> void:
	if not running or life_state != "awake" or last_hit > 0: return
	last_hit = player.tool_model.DURATION
	pending_strike = player.tool_model.STRIKE_AT
	player.animate_attack()

func resolve_strike() -> void:
	soundscape.swing()
	var origin: Vector3 = player.camera.global_position
	var direction: Vector3 = -player.camera.global_basis.z
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin,origin+direction*2.8,1 | 4,[player.get_rid()])
	var result := space.intersect_ray(q)
	var target: Node3D = null
	if not result.is_empty() and result.collider.has_method("hit"):
		target = result.collider
	# Forgive a slightly off-center mobile swipe, without hitting through walls.
	if not is_instance_valid(target):
		var closest := 2.8
		for enemy in enemies:
			if not is_instance_valid(enemy) or enemy.dead: continue
			var aim: Vector3 = enemy.global_position + Vector3(0,1.2,0)
			var offset := aim-origin
			var forward := offset.dot(direction)
			if forward <= 0.0 or offset.length() > closest or (offset-direction*forward).length() > 0.48: continue
			var line := PhysicsRayQueryParameters3D.create(origin,aim,1 | 4,[player.get_rid()])
			var obstruction := space.intersect_ray(line)
			if not obstruction.is_empty() and obstruction.collider == enemy:
				target = enemy
				closest = offset.length()
	if is_instance_valid(target) and target.hit(axe_level):
		soundscape.impact()
		hud.flash("Infectado atingido.")
		hud.confirm_hit()

func zombie_defeated(_pos: Vector3) -> void:
	defeated += 1
	hud.flash("Infectado eliminado.")

func damage_player(amount: float) -> void:
	if life_state != "awake": return
	health = maxf(0,health-amount)
	if amount>0:
		soundscape.impact()
		hud.flash("Você sofreu dano!")
	if health <= 0: begin_death()

func get_objective() -> String:
	if not installed.battery and (inventory.wood < 2 or inventory.metal < 4): return "Busque madeira e metal perto do abrigo."
	if not installed.battery: return "Entre no abrigo e instale a bateria."
	if not installed.filter: return "Instale o filtro para obter água."
	if not installed.garden: return "Construa uma horta subterrânea."
	if not installed.expansion: return "Colete recursos e abra um novo módulo."
	return "Abrigo ampliado! Explore e mantenha os sistemas ativos."

func toggle_pause() -> void:
	if loading or life_state != "awake": return
	running = not running
	player.enabled = running
	player.move_touch = Vector2.ZERO
	player.sprint_touch = false
	hud.show_pause(not running)
	if not OS.has_feature("android") and not OS.has_feature("ios") and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if running else Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	if not running or not is_instance_valid(player): return
	hour += delta * HOUR_RATE
	if hour >= 24:
		hour = 0
		day += 1
	food = maxf(0,food-delta*0.017)
	water = maxf(0,water-delta*0.025)
	last_hit = maxf(0,last_hit-delta)
	if pending_strike > 0:
		pending_strike = maxf(0,pending_strike-delta)
		if pending_strike <= 0: resolve_strike()
	if food <= 0 or water <= 0:
		health = maxf(0,health-delta*1.5)
		if health <= 0:
			begin_death()
			return
	# Battery provides continuous output in the prototype.
	if installed.battery:
		energy = minf(100,energy+delta*0.18)
	else:
		energy = maxf(0,energy-delta*0.015)
	if installed.filter and energy > 5:
		water_timer += delta
		if water_timer >= 40:
			water_timer = 0
			inventory.water += 1
			energy -= 2
	if installed.garden and energy > 5:
		garden_timer += delta
		if garden_timer >= 60:
			garden_timer = 0
			inventory.food += 1
			energy -= 3
	update_light()
	if player.position.y < -14: begin_death()

func update_light() -> void:
	var daylight := clampf(sin((hour-6.0)/12.0*PI),0.0,1.0) if hour>=6.0 and hour<=18.0 else 0.0
	var twilight := smoothstep(4.5,6.0,hour)*(1.0-smoothstep(18.0,20.0,hour))
	var brightness := maxf(daylight,0.15*twilight)
	sun.light_color = Color("#9fb3de").lerp(Color("#ffdfb1"),brightness)
	sun.light_energy = lerpf(0.14,1.25,brightness)
	sun.rotation_degrees.x = -12-brightness*52
	env.background_color = Color("#101a30").lerp(Color("#a5b7b8"),brightness)
	env.fog_light_color = Color("#162538").lerp(Color("#aab7aa"),brightness)
	env.ambient_light_energy = 0.20+brightness*0.44


func save_game() -> void:
	if life_state != "awake": return
	var file := FileAccess.open(save_path,FileAccess.WRITE)
	if file == null:
		hud.flash("Falha ao salvar.")
		return
	var p: Vector3 = player.position
	file.store_string(JSON.stringify({"version":1,"position":[p.x,p.y,p.z],"rotation":player.rotation.y,"inventory":inventory,"health":health,"food":food,"water":water,"day":day,"hour":hour,"energy":energy,"installed":installed,"collected":collected,"garden_timer":garden_timer,"water_timer":water_timer,"discovered":discovered,"axe_level":axe_level,"last_sleep_wake_day":last_sleep_wake_day,"deaths":deaths}))
	file.close()
	hud.flash("Partida salva localmente.")

func load_game() -> void:
	if life_state != "awake": return
	if not FileAccess.file_exists(save_path):
		hud.flash("Nenhuma partida salva.")
		return
	var file := FileAccess.open(save_path,FileAccess.READ)
	if file == null: return
	var data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary or data.get("version") != 1:
		hud.flash("Save incompatível.")
		return
	# Rebuild first to ensure geometry and pickups match precisely.
	get_tree().set_meta("pending_save",data)
	get_tree().reload_current_scene()

func _process(_delta: float) -> void:
	if loading: return
	advance_cinematic(_delta)
	if get_tree().has_meta("pending_save"):
		var data = get_tree().get_meta("pending_save")
		get_tree().remove_meta("pending_save")
		restore(data)
		if get_tree().has_meta("verify_selftest_restore"):
			call_deferred("verify_selftest_restore")

func restore(data: Dictionary) -> void:
	for key in installed:
		if data.installed.get(key,false): build_upgrade(key,true)
	for id in data.collected:
		if pickups.has(id) and is_instance_valid(pickups[id]):
			pickups[id].queue_free()
			collected.append(id)
	inventory = data.inventory
	axe_level = clampi(int(data.get("axe_level",1)),1,3)
	last_sleep_wake_day = int(data.get("last_sleep_wake_day",0))
	deaths = int(data.get("deaths",0))
	player.tool_model.set_level(axe_level)
	health=data.health
	food=data.food
	water=data.water
	energy=data.energy
	day=int(data.day)
	hour=data.hour
	garden_timer=data.get("garden_timer",0.0)
	water_timer=data.get("water_timer",0.0)
	discovered.clear()
	for id in data.get("discovered",[]):
		if Story.RECORDS.has(id) and id not in discovered:
			discovered.append(id)
	teleport(Vector3(data.position[0],data.position[1],data.position[2]),data.rotation)
	update_light()
	hud.flash("Partida carregada.")

func self_test() -> void:
	save_path = "user://subsolo_selftest.json"
	await get_tree().physics_frame
	assert(is_instance_valid(player))
	assert(pickups.size() == 20)
	teleport(Vector3(-4,0.1,7),0)
	player.camera.rotation.x = -0.57
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(get_target() == pickups["wood_01"])
	interact()
	use_target(pickups["metal_01"])
	assert(inventory.wood == 6 and inventory.metal == 7)
	assert(build_upgrade("battery"))
	assert(build_upgrade("filter"))
	assert(not build_upgrade("garden"))
	use_target(pickups["wood_02"])
	use_target(pickups["metal_02"])
	assert(build_upgrade("garden"))
	use_target(pickups["wood_03"])
	use_target(pickups["metal_03"])
	assert(build_upgrade("expansion"))
	assert(installed.values().count(true) == 4)
	food = 15
	inventory.food = 2
	for target in interactables:
		if is_instance_valid(target) and target.get_meta("kind") == "eat":
			use_target(target)
			break
	assert(food > 15 and inventory.food == 1)
	teleport(interior_spawn,0)
	assert(in_bunker())
	for i in range(20):
		await get_tree().physics_frame
	assert(player.is_on_floor())
	discover_record("radio")
	teleport(Vector3(2.4,-8.9,2.0),0)
	assert(upgrade_axe())
	last_sleep_wake_day = day
	deaths = 2
	saving_test()

func saving_test() -> void:
	save_game()
	var file := FileAccess.open(save_path,FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	assert(data.installed.expansion and data.collected.size() == 6 and "radio" in data.discovered)
	assert(data.axe_level==2 and data.last_sleep_wake_day==day and data.deaths==2)
	file.close()
	get_tree().set_meta("verify_selftest_restore",true)
	load_game()

func verify_selftest_restore() -> void:
	await get_tree().physics_frame
	assert(installed.values().count(true) == 4)
	assert(collected.size() == 6 and not is_instance_valid(pickups["wood_01"]))
	assert(in_bunker() and inventory.food == 1 and "radio" in discovered)
	assert(axe_level==2 and player.tool_model.level==2 and last_sleep_wake_day==day and deaths==2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://subsolo_selftest.json"))
	get_tree().remove_meta("verify_selftest_restore")
	print("SUBSOLO SELF TEST PASS: aim ray, pickup, costs, expansion, consumption, travel, floor collision, save & new progression reload")
	get_tree().quit()

func confirm_game_running() -> void:
	await get_tree().create_timer(2.0).timeout
	StartupProbe.note("29 • Cena completa permaneceu ativa por 2s")
