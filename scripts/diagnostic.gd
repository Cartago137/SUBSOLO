extends Control

var trace: RichTextLabel
var viewport: SubViewport
var preview: SubViewportContainer
var status: Label
var run_buttons: Array[Button] = []
var test_running := false

func _ready() -> void:
	StartupProbe.note("01 • Cena inicial 2D carregada")
	if "--self-test" in OS.get_cmdline_user_args():
		get_tree().call_deferred("change_scene_to_file", "res://scenes/main.tscn")
		return
	var background := ColorRect.new()
	background.color = Color("#18221f")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margins.add_theme_constant_override("margin_"+side, 24)
	add_child(margins)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",10)
	margins.add_child(col)
	var heading := Label.new()
	heading.text = "SUBSOLO  /  DIAGNÓSTICO VULKAN 0.1.2"
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color",Color("#e5b875"))
	col.add_child(heading)
	status = Label.new()
	status.text = "Interface 2D iniciada. Faça um teste por vez."
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 20)
	col.add_child(status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	col.add_child(row)
	make_button(row,"1. 3D simples",func(): test_3d(false))
	make_button(row,"2. Sombras e névoa",func(): test_3d(true))
	make_button(row,"3. Abrir jogo",launch_game)
	var text_row := HBoxContainer.new()
	text_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_row.add_theme_constant_override("separation",16)
	col.add_child(text_row)
	trace = RichTextLabel.new()
	trace.scroll_active = true
	trace.selection_enabled = true
	trace.bbcode_enabled = false
	trace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	trace.add_theme_font_size_override("normal_font_size", 18)
	trace.custom_minimum_size = Vector2(400,240)
	text_row.add_child(trace)
	preview = SubViewportContainer.new()
	preview.stretch = true
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.custom_minimum_size = Vector2(300,240)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_row.add_child(preview)
	var copy := Button.new()
	copy.text = "Copiar relatório"
	copy.custom_minimum_size.y = 52
	copy.add_theme_font_size_override("font_size",20)
	copy.pressed.connect(func(): DisplayServer.clipboard_set(StartupProbe.summary()); status.text="Relatório copiado. Cole na conversa.")
	col.add_child(copy)
	StartupProbe.note("02 • Interface de diagnóstico criada")
	refresh()
	confirm_2d()
	if "--probe-smoke" in OS.get_cmdline_user_args():
		call_deferred("smoke_test")

func make_button(parent: Node, title: String, action: Callable) -> void:
	var b := Button.new()
	b.text = title
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 56
	b.add_theme_font_size_override("font_size",20)
	b.pressed.connect(action)
	parent.add_child(b)
	run_buttons.append(b)

func refresh() -> void:
	if is_instance_valid(trace):
		trace.text = StartupProbe.summary()

func confirm_2d() -> void:
	await get_tree().create_timer(1.0).timeout
	StartupProbe.note("03 • Interface 2D permaneceu ativa por 1s")
	refresh()

func lock_tests(value: bool) -> void:
	test_running = value
	for b in run_buttons:
		b.disabled = value

func test_3d(advanced: bool) -> void:
	if test_running: return
	lock_tests(true)
	var label_name := "sombras e névoa" if advanced else "3D simples"
	StartupProbe.note("10 • Iniciando teste: "+label_name)
	if is_instance_valid(viewport):
		preview.remove_child(viewport)
		viewport.queue_free()
		await get_tree().process_frame
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(320,240)
	preview.add_child(viewport)
	var stage := Node3D.new()
	viewport.add_child(stage)
	var camera := Camera3D.new()
	camera.position = Vector3(2,1.7,3)
	stage.add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	var geometry := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.2,1.2,1.2)
	geometry.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#d1ac6f")
	geometry.material_override = mat
	stage.add_child(geometry)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6,6)
	floor_mesh.mesh = plane
	floor_mesh.position.y = -0.62
	stage.add_child(floor_mesh)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50,-35,0)
	sun.shadow_enabled = advanced
	stage.add_child(sun)
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#8aa0a2")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b6c4ce")
	environment.ambient_light_energy = 0.6
	environment.fog_enabled = advanced
	environment.fog_density = 0.02
	world_env.environment = environment
	stage.add_child(world_env)
	StartupProbe.note("11 • Objetos 3D criados: "+label_name)
	refresh()
	status.text = "Aguarde o teste e confirme se o cubo aparece."
	await get_tree().create_timer(2.0).timeout
	StartupProbe.note("12 • Teste permaneceu ativo por 2s: "+label_name)
	status.text = "Teste concluído. Confira se o cubo está visível; depois avance."
	refresh()
	lock_tests(false)

func launch_game() -> void:
	if test_running: return
	lock_tests(true)
	StartupProbe.note("20 • Solicitado carregamento do jogo completo")
	refresh()
	status.text = "Carregando cenário original..."
	await get_tree().process_frame
	get_tree().call_deferred("change_scene_to_file","res://scenes/main.tscn")

func smoke_test() -> void:
	await get_tree().create_timer(1.1).timeout
	await test_3d(false)
	await test_3d(true)
	assert(StartupProbe.current.contains("12 • Teste permaneceu ativo por 2s: 3D simples"))
	assert(StartupProbe.current.contains("12 • Teste permaneceu ativo por 2s: sombras e névoa"))
	print("SUBSOLO DIAGNOSTIC SMOKE PASS")
	get_tree().quit()
