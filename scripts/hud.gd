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
var root: Control
var actions: VBoxContainer
var touch_buttons: Array[Button] = []
var touch_actions: Dictionary = {}
var button_fingers: Dictionary = {}
var captured_fingers: Dictionary = {}
var pause_button: Button
var crosshair: Label
var goal_panel: PanelContainer
var safe_padding := Vector4.ZERO
const JOY_SIZE := Vector2(160, 160)
const JOY_REST := Vector2(50, 50)
const JOY_RADIUS := 55.0
const TOUCH_LOOK_SENSITIVITY := 1.8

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
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var top := make_panel(root, Vector2(22,20), Vector2(290,0))
	var col := VBoxContainer.new()
	top.add_child(col)
	label(col, "S U B S O L O", 25, Color("#e4ba72"))
	location = label(col, "", 16, Color("#b5c6a6"))
	stats = label(col, "", 17)
	resources = label(col, "", 16)
	var goal := make_panel(root, Vector2.ZERO, Vector2(310,0))
	goal_panel = goal
	goal.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	goal.offset_left = -340
	goal.offset_right = -22
	goal.offset_top = 20
	var v := VBoxContainer.new()
	goal.add_child(v)
	label(v, "OBJETIVO", 15, Color("#e4ba72"))
	objective = label(v, "", 17)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# The aim ray is the geometric center of the viewport, not the safe HUD area.
	crosshair = label(self, "+", 27)
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.offset_left = -20
	crosshair.offset_right = 20
	crosshair.offset_top = -20
	crosshair.offset_bottom = 20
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
	touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(touch_root)
	touch_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	joy = Panel.new()
	joy.add_theme_stylebox_override("panel", panel_style(Color(0.09,0.13,0.1,0.58)))
	joy.size = Vector2(160,160)
	joy.position = Vector2(38, 0)
	joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_root.add_child(joy)
	stick = Panel.new()
	stick.add_theme_stylebox_override("panel", panel_style(Color(0.65,0.73,0.57,0.8)))
	stick.size = Vector2(60,60)
	stick.position = Vector2(50,50)
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy.add_child(stick)
	actions = VBoxContainer.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation", 8)
	touch_root.add_child(actions)
	actions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.offset_left = -175
	actions.offset_right = -26
	actions.offset_top = -222
	actions.offset_bottom = -26
	var interact_button := button(actions, "INTERAGIR", world.interact)
	var attack_button := button(actions, "ATAQUE", world.attack)
	var sprint_button := button(actions, "CORRER", func(): pass)
	pause_button = button(touch_root, "Ⅱ", world.toggle_pause)
	pause_button.custom_minimum_size = Vector2(58, 48)
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -84
	pause_button.offset_right = -26
	pause_button.offset_top = 142
	pause_button.offset_bottom = 190
	register_touch_button(interact_button, "interact")
	register_touch_button(attack_button, "attack")
	register_touch_button(sprint_button, "sprint")
	register_touch_button(pause_button, "pause")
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
	label(menu, "Protótipo 0.1.3  /  Pausado", 19)
	button(menu,"Continuar",world.toggle_pause)
	button(menu,"Salvar partida",world.save_game)
	button(menu,"Carregar partida",world.load_game)
	button(menu,"Reiniciar",func(): get_tree().reload_current_scene())
	button(menu,"Sair",func(): get_tree().quit())
	pause_panel.hide()
	# Recompute from the viewport, including rotation/window-size changes.
	get_viewport().size_changed.connect(refresh_layout)
	touch_root.resized.connect(reset_touch)
	goal_panel.resized.connect(align_pause_button)
	refresh_layout.call_deferred()

func show_pause(value: bool) -> void:
	reset_touch()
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

# Safe insets affect HUD controls only. The 3D view and aim center use the full viewport.
func display_insets() -> Vector4:
	if not (OS.has_feature("android") or OS.has_feature("ios")):
		return Vector4.ZERO
	var screen_safe := Rect2(DisplayServer.get_display_safe_area())
	if screen_safe.size.x <= 0 or screen_safe.size.y <= 0:
		return Vector4.ZERO
	var transform := get_viewport().get_screen_transform().affine_inverse()
	var safe := transform * screen_safe
	var full := get_viewport().get_visible_rect()
	safe = safe.intersection(full)
	if safe.size.x < full.size.x * 0.7 or safe.size.y < full.size.y * 0.7:
		return Vector4.ZERO
	return Vector4(safe.position.x - full.position.x, safe.position.y - full.position.y,
		full.end.x - safe.end.x, full.end.y - safe.end.y)

func refresh_layout() -> void:
	apply_insets(display_insets())

func apply_insets(insets: Vector4) -> void:
	safe_padding = insets
	root.offset_left = insets.x
	root.offset_top = insets.y
	root.offset_right = -insets.z
	root.offset_bottom = -insets.w
	align_pause_button()
	reset_touch()

func align_pause_button() -> void:
	pause_button.offset_top = maxf(142.0, goal_panel.position.y + goal_panel.size.y + 16.0)
	pause_button.offset_bottom = pause_button.offset_top + 48.0

func reset_touch() -> void:
	joy_id = -1
	look_id = -1
	for b in touch_buttons:
		b.modulate = Color.WHITE
	button_fingers.clear()
	captured_fingers.clear()
	if is_instance_valid(world.player):
		world.player.move_touch = Vector2.ZERO
		world.player.sprint_touch = false
	if is_instance_valid(stick):
		stick.position = JOY_REST
	if is_instance_valid(joy):
		joy.position = Vector2(38, maxf(0, touch_root.size.y - JOY_SIZE.y - 40.0))

func register_touch_button(b: Button, action: String) -> void:
	touch_buttons.append(b)
	touch_actions[b] = action
	# Raw screen fingers own gameplay actions. This avoids duplicate mouse emulation
	# and allows movement, camera, and actions on separate fingers.
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_mode = Control.FOCUS_NONE

func button_at(pos: Vector2) -> Button:
	for b in touch_buttons:
		if b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
			return b
	return null

func claim_button(index: int, b: Button) -> void:
	if b in button_fingers.values():
		return
	button_fingers[index] = b
	b.modulate = Color(1.26, 1.32, 1.12)
	match touch_actions[b]:
		"interact": world.interact()
		"attack": world.attack()
		"sprint": world.player.sprint_touch = true
		"pause": world.toggle_pause()

func release_finger(index: int) -> void:
	captured_fingers.erase(index)
	if index == joy_id:
		joy_id = -1
		world.player.move_touch = Vector2.ZERO
		stick.position = JOY_REST
		joy.position = Vector2(38, maxf(0, touch_root.size.y - JOY_SIZE.y - 40.0))
	if index == look_id:
		look_id = -1
	if button_fingers.has(index):
		var b: Button = button_fingers[index]
		b.modulate = Color.WHITE
		if touch_actions[b] == "sprint":
			world.player.sprint_touch = false
		button_fingers.erase(index)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(touch_root):
		reset_touch()
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_instance_valid(touch_root):
		refresh_layout.call_deferred()

# Ownership is decided once at touch-down. Dragging over buttons or the joystick
# never steals the look finger; touches in unused space remain available for look.
func _input(event: InputEvent) -> void:
	if not is_touch or not is_instance_valid(world.player):
		return
	if event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			var owned := captured_fingers.has(event.index)
			release_finger(event.index)
			if owned:
				get_viewport().set_input_as_handled()
			return
		if not world.running:
			return
		var b := button_at(event.position)
		if b != null:
			captured_fingers[event.index] = true
			get_viewport().set_input_as_handled()
			claim_button(event.index, b)
			return
		var full := get_viewport().get_visible_rect()
		var safe := touch_root.get_global_rect()
		# Only the lower-left movement zone is reserved. The upper left, center,
		# right side and gaps between controls are all valid looking surfaces.
		var movement_zone: bool = (event.position.x < safe.position.x + safe.size.x * 0.36 and event.position.y >= safe.position.y + safe.size.y * 0.48 and full.has_point(event.position))
		if movement_zone and joy_id == -1:
			joy_id = event.index
			joy_origin = event.position
			var local_origin := joy_origin - safe.position
			joy.position = (local_origin - JOY_SIZE * 0.5).clamp(Vector2.ZERO, (touch_root.size - JOY_SIZE).max(Vector2.ZERO))
			stick.position = JOY_REST
		elif not movement_zone and look_id == -1 and full.has_point(event.position):
			look_id = event.index
		else:
			return
		captured_fingers[event.index] = true
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and captured_fingers.has(event.index):
		get_viewport().set_input_as_handled()
		if not world.running:
			return
		if event.index == joy_id:
			var offset: Vector2 = (event.position - joy_origin).limit_length(JOY_RADIUS)
			stick.position = JOY_REST + offset
			world.player.move_touch = offset / JOY_RADIUS
		elif event.index == look_id:
			world.player.look(event.relative, TOUCH_LOOK_SENSITIVITY)
