extends CanvasLayer
var world: Node3D
var stats: Label
var resources: Label
var objective: Label
var hint: Label
var notice: Label
var location: Label
var pause_panel: PanelContainer
var intro: Label
var touch_root: Control
var joy: Control
var stick: Panel
var look_id := -1
var joy_id := -1
var joy_origin := Vector2.ZERO
var is_touch := false
var notice_time := 0.0
var status := ""

func panel_style(color: Color, edge: Color = Color("#66735d")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(8)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func label(parent: Node, words: String, font_size: int = 18, color: Color = Color("#e5e5d2")) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0,0,0,0.85))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func make_panel(parent: Node, pos: Vector2, sz: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style(Color(0.065,0.09,0.075,0.88)))
	p.position = pos
	p.custom_minimum_size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func button(parent: Node, title: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(90,48)
	b.add_theme_font_size_override("font_size", 18)
	for state in ["normal","hover","pressed"]:
		b.add_theme_stylebox_override(state, panel_style(Color("#303e33") if state == "normal" else Color("#55684c"), Color("#899a73")))
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func _ready() -> void:
	is_touch = OS.has_feature("android") or OS.has_feature("ios")
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var top := make_panel(root, Vector2(22,20), Vector2(290,0))
	var col := VBoxContainer.new()
	top.add_child(col)
	label(col, "S U B S O L O", 25, Color("#e4ba72"))
	location = label(col, "", 16, Color("#b5c6a6"))
	stats = label(col, "", 17)
	resources = label(col, "", 16)
	var goal := make_panel(root, Vector2.ZERO, Vector2(310,0))
	goal.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	goal.offset_left = -340
	goal.offset_right = -22
	goal.offset_top = 20
	var v := VBoxContainer.new()
	goal.add_child(v)
	label(v, "OBJETIVO", 15, Color("#e4ba72"))
	objective = label(v, "", 17)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var cross := label(root, "+", 27)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.offset_left = -8
	cross.offset_top = -18
	hint = label(root, "", 20, Color("#ffe1a0"))
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	hint.offset_left = -350
	hint.offset_right = 350
	hint.offset_top = 35
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice = label(root, "", 20)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	notice.offset_left = -460
	notice.offset_right = 460
	notice.offset_top = -105
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro = label(root, "WASD mover  •  Shift correr  •  E interagir  •  F / clique atacar  •  Esc pausar", 16, Color("#e2decd"))
	intro.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	intro.offset_left = -550
	intro.offset_right = 550
	intro.offset_top = -37
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	touch_root = Control.new()
	touch_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(touch_root)
	joy = Panel.new()
	joy.add_theme_stylebox_override("panel", panel_style(Color(0.09,0.13,0.1,0.58)))
	joy.size = Vector2(160,160)
	joy.position = Vector2(38, get_viewport().get_visible_rect().size.y - 200)
	joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_root.add_child(joy)
	stick = Panel.new()
	stick.add_theme_stylebox_override("panel", panel_style(Color(0.65,0.73,0.57,0.8)))
	stick.size = Vector2(60,60)
	stick.position = Vector2(50,50)
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy.add_child(stick)
	var controls := VBoxContainer.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	controls.offset_left = -165
	controls.offset_right = -25
	controls.offset_top = -215
	controls.offset_bottom = -25
	touch_root.add_child(controls)
	button(controls, "INTERAGIR", world.interact)
	button(controls, "ATAQUE", world.attack)
	var sprint_button := button(controls, "CORRER", func(): pass)
	sprint_button.button_down.connect(func(): world.player.sprint_touch = true)
	sprint_button.button_up.connect(func(): world.player.sprint_touch = false)
	var pause_btn := button(touch_root, "Ⅱ", world.toggle_pause)
	pause_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.offset_left = -68
	pause_btn.offset_right = -20
	pause_btn.offset_top = 142
	pause_btn.offset_bottom = 190
	touch_root.visible = is_touch
	intro.visible = not is_touch
	pause_panel = PanelContainer.new()
	pause_panel.add_theme_stylebox_override("panel", panel_style(Color("#19251e")))
	root.add_child(pause_panel)
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -215
	pause_panel.offset_right = 215
	pause_panel.offset_top = -170
	pause_panel.offset_bottom = 170
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 12)
	pause_panel.add_child(menu)
	label(menu, "SUBSOLO", 34, Color("#e4ba72"))
	label(menu, "Protótipo 0.1.0  /  Pausado", 19)
	button(menu,"Continuar",world.toggle_pause)
	button(menu,"Salvar partida",world.save_game)
	button(menu,"Carregar partida",world.load_game)
	button(menu,"Reiniciar",func(): get_tree().reload_current_scene())
	button(menu,"Sair",func(): get_tree().quit())
	pause_panel.hide()

func show_pause(value: bool) -> void:
	pause_panel.visible = value
	touch_root.visible = is_touch and not value

func flash(words: String) -> void:
	notice.text = words
	notice_time = 4.0

func _process(delta: float) -> void:
	if notice_time > 0:
		notice_time -= delta
		if notice_time <= 0:
			notice.text = ""
	if not is_instance_valid(world.player): return
	var clock: int = int(world.hour)
	location.text = "%s   •   DIA %d  %02d:%02d" % ["SUBSOLO" if world.in_bunker() else "SUPERFÍCIE",world.day,clock,int((world.hour - clock)*60)]
	stats.text = "VIDA %d   FOME %d   SEDE %d\nFÔLEGO %d   ENERGIA %d" % [world.health,world.food,world.water,world.player.stamina,world.energy]
	resources.text = "Madeira %d  •  Metal %d\nComida %d   •  Água %d" % [world.inventory.wood,world.inventory.metal,world.inventory.food,world.inventory.water]
	objective.text = world.get_objective()
	var target = world.get_target()
	hint.text = ("E / TOQUE  •  " if is_touch else "E  •  ") + str(target.get_meta("label", "")) if target != null else ""

func _input(event: InputEvent) -> void:
	if not is_touch or not world.running: return
	if event is InputEventScreenTouch:
		if event.pressed:
			var h := get_viewport().get_visible_rect().size.y
			var w := get_viewport().get_visible_rect().size.x
			if event.position.x < w * 0.44 and event.position.y > h * 0.45 and joy_id == -1:
				joy_id = event.index
				joy_origin = event.position
				joy.position = joy_origin - Vector2(80,80)
			elif event.position.x < w - 170 and event.position.x >= w * 0.42 and look_id == -1:
				look_id = event.index
		else:
			if event.index == joy_id:
				joy_id = -1
				world.player.move_touch = Vector2.ZERO
				stick.position = Vector2(50,50)
			if event.index == look_id:
				look_id = -1
	elif event is InputEventScreenDrag:
		if event.index == joy_id:
			var offset: Vector2 = (event.position - joy_origin).limit_length(55)
			stick.position = Vector2(50,50) + offset
			world.player.move_touch = offset / 55.0
		elif event.index == look_id:
			world.player.look(event.relative, 1.8)
