extends CanvasLayer
const ItemIcon = preload("res://scripts/item_icon.gd")
const ActionIcon = preload("res://scripts/action_icon.gd")
const INK := Color("#151e20")
const TEXT := Color("#e8e8d9")
const MUTED := Color("#a6b4af")
const ACCENT := Color("#edbc74")
var condition_bars: Array[ProgressBar] = []
var condition_values: Array[Label] = []
var stamina_panel: PanelContainer
var stamina_bar: ProgressBar
var stamina_label: Label
var compass: Label
var overlay: PanelContainer
var overlay_title: Label
var overlay_content: RichTextLabel
var overlay_kind := ""
var bag_body: HBoxContainer
var craft_body: VBoxContainer
var bag_slots := {}
var quick_slots := {}
var selected_item := "axe"
var selected_name: Label
var selected_description: Label
var selected_icon: Control
var use_item_button: Button
var craft_info: Label
var craft_button: Button
var craft_rows := {}
var quickbar: HBoxContainer
var cinema: ColorRect
var cinema_title: Label
var cinema_text: Label
var respawn_button: Button
var sprint_control: Button
var pause_controls: Array[Button] = []
var hot_buttons: Dictionary = {}
var mobile_controls: Array[Button] = []
var interact_control: Button
var attack_control: Button
var show_tip := true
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
var crosshair: Control
var hit_feedback := 0.0
var goal_panel: PanelContainer
var safe_padding := Vector4.ZERO
const JOY_SIZE := Vector2(158, 158)
const JOY_REST := Vector2(51, 51)
const JOY_RADIUS := 55.0
const TOUCH_LOOK_SENSITIVITY := 1.8

func panel_style(color: Color, edge: Color = Color("#66735d")) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = edge
	s.anti_aliasing = true
	s.set_border_width_all(1)
	s.set_corner_radius_all(12)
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
	p.add_theme_stylebox_override("panel", panel_style(Color(0.055,0.085,0.095,0.88)))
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

func place(control: Control, anchor: Control.LayoutPreset, offsets: Vector4) -> void:
	control.set_anchors_and_offsets_preset(anchor)
	control.offset_left = offsets.x
	control.offset_top = offsets.y
	control.offset_right = offsets.z
	control.offset_bottom = offsets.w

func bar(parent: Node, hue: Color, width: float, height: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(width,height)
	b.show_percentage = false
	b.max_value = 100.0
	b.value = 100.0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#354347")
	bg.set_corner_radius_all(5)
	var fg := StyleBoxFlat.new()
	fg.bg_color = hue
	fg.set_corner_radius_all(5)
	b.add_theme_stylebox_override("background",bg)
	b.add_theme_stylebox_override("fill",fg)
	parent.add_child(b)
	return b

func stat_row(parent: Node, title: String, hue: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var n := label(row,title,13,MUTED)
	n.custom_minimum_size.x = 55
	var b := bar(row,hue,92,8)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	condition_bars.append(b)
	var value := label(row,"100",13,TEXT)
	value.custom_minimum_size.x = 33
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	condition_values.append(value)

func action_button(parent: Control, action: String, title: String, anchor: Control.LayoutPreset, rect: Vector4, primary: bool = false) -> Button:
	var b := Button.new()
	b.tooltip_text = title
	b.focus_mode = Control.FOCUS_NONE
	parent.add_child(b)
	place(b,anchor,rect)
	var radius := int(minf(rect.z-rect.x,rect.w-rect.y)/2)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08,0.12,0.14,0.73)
	normal.border_color = ACCENT if primary else Color(0.55,0.67,0.64,0.8)
	normal.set_border_width_all(2 if primary else 1)
	normal.set_corner_radius_all(radius)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#6b6745")
	pressed.border_color = ACCENT
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",pressed)
	b.add_theme_stylebox_override("pressed",pressed)
	var icon := ActionIcon.new()
	icon.action = action
	icon.tint = ACCENT if primary else TEXT
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)
	place(icon,Control.PRESET_CENTER,Vector4(-20,-25 if not title.is_empty() else -20,20,15 if not title.is_empty() else 20))
	if not title.is_empty():
		var legend := label(b,title,12,TEXT)
		legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		place(legend,Control.PRESET_CENTER_BOTTOM,Vector4(-55,-27,55,-8))
	register_touch_button(b,action)
	hot_buttons[action] = b
	return b

func _ready() -> void:
	is_touch = OS.has_feature("android") or OS.has_feature("ios")
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var top := make_panel(root,Vector2(20,18),Vector2(230,0))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",5)
	top.add_child(col)
	location = label(col,"VALE DA CINZA  ·  DIA 01",14,ACCENT)
	stat_row(col,"VIDA",Color("#c76b60"))
	stat_row(col,"FOME",Color("#d9af68"))
	stat_row(col,"SEDE",Color("#77a9bb"))
	resources = label(col,"",12,MUTED)
	stats = resources
	var compass_card := make_panel(root,Vector2.ZERO,Vector2(196,0))
	place(compass_card,Control.PRESET_CENTER_TOP,Vector4(-100,18,100,54))
	compass = label(compass_card,"N   ·   000°",20,TEXT)
	compass.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_panel = make_panel(root,Vector2.ZERO,Vector2(252,0))
	place(goal_panel,Control.PRESET_TOP_RIGHT,Vector4(-284,77,-20,152))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",4)
	goal_panel.add_child(v)
	label(v,"PRÓXIMO PASSO  ·  OPCIONAL",12,ACCENT)
	objective = label(v,"",15,TEXT)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	crosshair = Panel.new()
	var aim_style := StyleBoxFlat.new()
	aim_style.bg_color = Color(0.96,0.96,0.89,0.96)
	aim_style.border_color = Color(0.08,0.12,0.12,0.8)
	aim_style.set_border_width_all(1)
	aim_style.set_corner_radius_all(5)
	crosshair.add_theme_stylebox_override("panel",aim_style)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crosshair)
	place(crosshair,Control.PRESET_CENTER,Vector4(-4,-4,4,4))
	crosshair.pivot_offset = Vector2(4,4)
	hint = label(root,"",18,ACCENT)
	place(hint,Control.PRESET_CENTER,Vector4(-350,28,350,63))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice = label(root,"",17,TEXT)
	place(notice,Control.PRESET_CENTER_BOTTOM,Vector4(-390,-218,390,-183))
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stamina_panel = make_panel(root,Vector2.ZERO,Vector2(250,0))
	place(stamina_panel,Control.PRESET_CENTER_BOTTOM,Vector4(-136,-170,136,-113))
	var stamina_col := VBoxContainer.new()
	stamina_col.add_theme_constant_override("separation",4)
	stamina_panel.add_child(stamina_col)
	stamina_label = label(stamina_col,"FÔLEGO",13,ACCENT)
	stamina_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamina_bar = bar(stamina_col,Color("#e6c475"),224,9)
	stamina_panel.hide()
	intro = label(root,"WASD  mover    Shift  correr    E  usar    F / clique  atacar    J  diário    I  mochila    Esc  menu",15,MUTED)
	place(intro,Control.PRESET_CENTER_BOTTOM,Vector4(-550,-27,550,0))
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	touch_root = Control.new()
	touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(touch_root)
	touch_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	joy = Panel.new()
	var base := panel_style(Color(0.08,0.12,0.14,0.52),Color(0.65,0.74,0.68,0.55))
	base.set_corner_radius_all(80)
	base.set_border_width_all(2)
	joy.add_theme_stylebox_override("panel",base)
	joy.size = JOY_SIZE
	joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_root.add_child(joy)
	stick = Panel.new()
	var knob := panel_style(Color(0.75,0.81,0.71,0.76),Color("#d3dbc5"))
	knob.set_corner_radius_all(28)
	stick.add_theme_stylebox_override("panel",knob)
	stick.size = Vector2(56,56)
	stick.position = JOY_REST
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy.add_child(stick)
	# Three independent positions, not a single vertical stack.
	interact_control = action_button(touch_root,"interact","USAR",Control.PRESET_BOTTOM_RIGHT,Vector4(-245,-122,-155,-32))
	attack_control = action_button(touch_root,"attack","ATACAR",Control.PRESET_BOTTOM_RIGHT,Vector4(-129,-222,-27,-120),true)
	sprint_control = action_button(touch_root,"sprint","CORRER",Control.PRESET_BOTTOM_LEFT,Vector4(207,-245,291,-161))
	mobile_controls = [interact_control,attack_control,sprint_control]
	# The top-right arrangement leaves the action/aim area clear.
	action_button(touch_root,"bag","",Control.PRESET_TOP_RIGHT,Vector4(-187,18,-137,68))
	action_button(touch_root,"journal","",Control.PRESET_TOP_RIGHT,Vector4(-126,18,-76,68))
	pause_button = action_button(touch_root,"pause","",Control.PRESET_TOP_RIGHT,Vector4(-65,18,-15,68))
	touch_root.visible = is_touch
	intro.visible = not is_touch
	quickbar = HBoxContainer.new()
	quickbar.add_theme_constant_override("separation",7)
	root.add_child(quickbar)
	place(quickbar,Control.PRESET_CENTER_BOTTOM,Vector4(-141,-103,141,-22))
	for key in ["axe","food","water"]:
		var slot := item_slot(quickbar,key,true)
		quick_slots[key] = slot
		register_touch_button(slot.button,"quick_"+key)
		if not is_touch: slot.button.focus_mode = Control.FOCUS_NONE

	pause_panel = PanelContainer.new()
	pause_panel.add_theme_stylebox_override("panel",panel_style(INK,Color("#617676")))
	root.add_child(pause_panel)
	place(pause_panel,Control.PRESET_CENTER,Vector4(-220,-285,220,285))
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation",7)
	pause_panel.add_child(menu)
	label(menu,"SUBSOLO",29,ACCENT)
	label(menu,"ABRIGO 07  ·  PAUSADO",14,MUTED)
	pause_controls.append(button(menu,"Continuar",world.toggle_pause))
	pause_controls.append(button(menu,"Mochila",func(): show_overlay("bag")))
	pause_controls.append(button(menu,"Diário",func(): show_overlay("journal")))
	pause_controls.append(button(menu,"Salvar partida",world.save_game))
	pause_controls.append(button(menu,"Carregar partida",world.load_game))
	var quality_button := button(menu,"Qualidade: "+world.quality_name(),func(): world.cycle_quality())
	quality_button.pressed.connect(func(): quality_button.text = "Qualidade: "+world.quality_name())
	pause_controls.append(quality_button)
	var sound_button := button(menu,"Som: "+("Ligado" if world.soundscape.audio_on else "Desligado"),func(): world.soundscape.toggle())
	sound_button.pressed.connect(func(): sound_button.text="Som: "+("Ligado" if world.soundscape.audio_on else "Desligado"))
	pause_controls.append(sound_button)
	pause_controls.append(button(menu,"Sair do jogo",func(): get_tree().quit()))
	pause_panel.hide()
	overlay = PanelContainer.new()
	overlay.add_theme_stylebox_override("panel",panel_style(INK,Color("#617676")))
	root.add_child(overlay)
	place(overlay,Control.PRESET_CENTER,Vector4(-380,-254,380,254))
	var sheet := VBoxContainer.new()
	sheet.add_theme_constant_override("separation",12)
	overlay.add_child(sheet)
	overlay_title = label(sheet,"",26,ACCENT)
	overlay_content = RichTextLabel.new()
	overlay_content.bbcode_enabled = false
	overlay_content.add_theme_font_size_override("normal_font_size",18)
	overlay_content.add_theme_color_override("default_color",TEXT)
	overlay_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	overlay_content.custom_minimum_size.y = 260
	sheet.add_child(overlay_content)
	make_bag(sheet)
	make_craft(sheet)
	button(sheet,"Voltar",close_overlay)
	make_cinema()

	overlay.hide()
	get_viewport().size_changed.connect(refresh_layout)
	touch_root.resized.connect(reset_touch)
	refresh_layout.call_deferred()

func item_slot(parent: Node, key: String, quick: bool = false) -> Dictionary:
	var b := Button.new()
	b.custom_minimum_size = Vector2(86,80) if quick else Vector2(92,91)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal",panel_style(Color("#263538"),Color("#526668")))
	b.add_theme_stylebox_override("hover",panel_style(Color("#394c47"),ACCENT))
	b.add_theme_stylebox_override("pressed",panel_style(Color("#5b6246"),ACCENT))
	parent.add_child(b)
	var icon := ItemIcon.new()
	icon.item = key
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)
	place(icon,Control.PRESET_CENTER,Vector4(-26,-34,26,18))
	var display_name: String = world.ITEMS[key].name if not key.is_empty() else ""
	if quick and not is_touch: display_name = str(["axe","food","water"].find(key)+1)+" "+display_name
	var name := label(b,display_name,12,TEXT)
	place(name,Control.PRESET_CENTER_BOTTOM,Vector4(-42,-24,42,-4))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var count := label(b,"",13,ACCENT)
	place(count,Control.PRESET_TOP_RIGHT,Vector4(-45,2,-5,24))
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if key.is_empty(): b.disabled = true
	elif not quick: b.pressed.connect(func(): select_item(key))
	return {"button":b,"icon":icon,"count":count,"name":name}

func make_bag(parent: Node) -> void:
	bag_body = HBoxContainer.new()
	bag_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bag_body.add_theme_constant_override("separation",22)
	parent.add_child(bag_body)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation",8)
	bag_body.add_child(left)
	label(left,"ITENS CARREGADOS",14,MUTED)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",7)
	grid.add_theme_constant_override("v_separation",7)
	left.add_child(grid)
	for key in ["axe","wood","metal","food","water","","","","","","",""]:
		var slot := item_slot(grid,key)
		if not key.is_empty(): bag_slots[key] = slot
	label(left,"Toque em um item para ver detalhes.",14,MUTED)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 275
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation",12)
	bag_body.add_child(right)
	selected_icon = ItemIcon.new()
	selected_icon.custom_minimum_size = Vector2(108,108)
	right.add_child(selected_icon)
	selected_name = label(right,"Machado",23,ACCENT)
	selected_description = label(right,"",17,TEXT)
	selected_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selected_description.custom_minimum_size.y = 100
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	use_item_button = button(right,"Usar",use_selected_item)
	bag_body.hide()

func make_craft(parent: Node) -> void:
	craft_body = VBoxContainer.new()
	craft_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	craft_body.add_theme_constant_override("separation",8)
	parent.add_child(craft_body)
	craft_info = label(craft_body,"",16,TEXT)
	craft_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	craft_button = button(craft_body,"Melhorar machado",func():
		world.upgrade_axe()
		refresh_craft()
	)
	label(craft_body,"SISTEMAS DO ABRIGO",14,ACCENT)
	for key in ["battery","filter","garden","expansion"]:
		var row := button(craft_body,"",func():
			if world.in_bunker() and world.player.global_position.distance_to(Vector3(3.4,-8.53,2.8))<=4.4:
				world.build_upgrade(key)
			refresh_craft()
		)
		craft_rows[key] = row
	craft_body.hide()

func refresh_craft() -> void:
	var c: Vector2i = world.next_axe_cost()
	craft_info.text = "Machado nível %d  •  Dano %d
Materiais: %d madeira  |  %d sucata" % [world.axe_level,world.axe_level,world.inventory.wood,world.inventory.metal]
	craft_button.text = "Machado no nível máximo" if world.axe_level>=3 else "Melhorar ▶ Nível %d   •   %d madeira + %d sucata" % [world.axe_level+1,c.x,c.y]
	craft_button.disabled = world.axe_level>=3 or world.inventory.wood<c.x or world.inventory.metal<c.y
	var details := {"battery":["Bateria",0,4],"filter":["Filtro de água",2,3],"garden":["Horta",5,2],"expansion":["Expansão",6,6]}
	for key in craft_rows:
		var info: Array = details[key]
		var row: Button = craft_rows[key]
		row.text = "%s  ✓ instalado" % info[0] if world.installed[key] else "%s   •   %d madeira + %d sucata" % info
		row.disabled = world.installed[key] or world.inventory.wood<info[1] or world.inventory.metal<info[2]

func select_item(key: String) -> void:
	selected_item = key
	update_inventory()

func use_selected_item() -> void:
	if selected_item in ["food","water"]: world.consume(selected_item)
	elif selected_item == "axe":
		close_overlay()
		return
	update_inventory()

func update_inventory() -> void:
	for collection in [bag_slots,quick_slots]:
		for key in collection:
			var slot: Dictionary = collection[key]
			var count: int = world.axe_level if key=="axe" else int(world.inventory[key])
			var value := "Nv.%d" % count if key=="axe" else "×%d" % count
			if slot.count.text != value:
				slot.count.text = value
				slot.icon.level = world.axe_level
				slot.icon.queue_redraw()
			if collection == bag_slots:
				slot.button.self_modulate = Color("#f2cf8f") if selected_item==key else Color.WHITE
			else:
				slot.button.self_modulate = Color(1,1,1,0.52) if key!="axe" and count==0 else Color.WHITE
	if overlay_kind == "bag":
		selected_icon.item = selected_item
		selected_icon.level = world.axe_level
		selected_icon.queue_redraw()
		selected_name.text = world.ITEMS[selected_item].name+("  Nv.%d" % world.axe_level if selected_item=="axe" else "  ×%d" % world.inventory[selected_item])
		selected_description.text = world.ITEMS[selected_item].desc+("
Dano: %d" % world.axe_level if selected_item=="axe" else "")
		use_item_button.text = "Voltar ao jogo com machado" if selected_item=="axe" else "Comer ração" if selected_item=="food" else "Beber água" if selected_item=="water" else "Material de fabricação"
		var need_full: bool = (selected_item=="food" and world.food>=99.9) or (selected_item=="water" and world.water>=99.9)
		if need_full: selected_description.text += "\nVocê não precisa consumir agora."
		use_item_button.disabled = selected_item in ["wood","metal"] or need_full or (selected_item!="axe" and world.inventory[selected_item]<=0)

func show_overlay(kind: String) -> void:
	if world.life_state!="awake": return
	if world.running:
		world.toggle_pause()
	overlay_kind = kind
	pause_panel.hide()
	overlay_title.text = "MOCHILA" if kind == "bag" else "BANCADA DE FABRICAÇÃO" if kind=="craft" else "DIÁRIO DE CAMPO"
	bag_body.visible = kind=="bag"
	craft_body.visible = kind=="craft"
	overlay_content.visible = kind=="journal"
	quickbar.hide()
	if kind == "bag":
		update_inventory()
	elif kind == "craft":
		refresh_craft()
	else:
		overlay_content.text = world.journal_text()
	overlay.show()

func make_cinema() -> void:
	cinema = ColorRect.new()
	cinema.color = Color(0.04,0.05,0.05,0)
	cinema.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(cinema)
	cinema.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := VBoxContainer.new()
	cinema.add_child(center)
	place(center,Control.PRESET_CENTER,Vector4(-280,-96,280,98))
	center.add_theme_constant_override("separation",18)
	cinema_title = label(center,"",35,ACCENT)
	cinema_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cinema_text = label(center,"",19,TEXT)
	cinema_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cinema_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	respawn_button = button(center,"Retornar ao abrigo",world.respawn)
	respawn_button.hide()
	cinema.hide()

func begin_cinematic(kind: String) -> void:
	reset_touch()
	touch_root.hide()
	quickbar.hide()
	overlay.hide()
	pause_panel.hide()
	crosshair.hide()
	cinema_title.text = "DESCANSANDO" if kind=="sleep" else ""
	cinema_text.text = "Amanhã começa um novo dia." if kind=="sleep" else ""
	respawn_button.hide()
	cinema.color = Color(0.03,0.05,0.05,0)
	cinema.show()
	if not is_touch: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func update_cinematic(progress: float,sleeping: bool) -> void:
	var alpha := smoothstep(0.17,0.76,progress)
	cinema.color = Color(0.025,0.042,0.045,alpha) if sleeping else Color(0.16,0.025,0.025,alpha*0.94)
	if not sleeping and progress>0.6: cinema_title.text = "VOCÊ NÃO RESISTIU"

func show_death(count: int) -> void:
	cinema_title.text = "VOCÊ MORREU"
	cinema_text.text = "Mortes: %d. Retornar custa 2 horas e uma ração e água, se houver. Seus materiais permanecem." % count
	respawn_button.show()

func end_cinematic() -> void:
	cinema.hide()
	crosshair.show()
	touch_root.visible = is_touch
	quickbar.show()
	if not is_touch and DisplayServer.get_name()!="headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func close_overlay() -> void:
	overlay.hide()
	overlay_kind = ""
	quickbar.show()
	if not world.running:
		world.toggle_pause()

func show_pause(value: bool) -> void:
	reset_touch()
	overlay.hide()
	pause_panel.visible = value
	touch_root.visible = is_touch and not value
	quickbar.visible = not value

func flash(words: String) -> void:
	notice.text = words
	notice_time = 4.0

func confirm_hit() -> void:
	hit_feedback = 0.22
	crosshair.modulate = Color("#ffad69")
	crosshair.scale = Vector2(1.85,1.85)

func _process(delta: float) -> void:
	if hit_feedback > 0:
		hit_feedback = maxf(0.0,hit_feedback-delta)
		if hit_feedback == 0:
			crosshair.modulate = Color.WHITE
			crosshair.scale = Vector2.ONE
	if notice_time > 0:
		notice_time -= delta
		if notice_time <= 0:
			notice.text = ""
	if not is_instance_valid(world.player): return
	update_inventory()
	var clock: int = int(world.hour)
	location.text = "%s  ·  D%02d  %02d:%02d" % ["ABRIGO 07" if world.in_bunker() else ("VALE DA CINZA • NOITE" if world.is_night() else "VALE DA CINZA"),world.day,clock,int((world.hour-clock)*60)]
	var values: Array[float] = [world.health,world.food,world.water]
	for i in range(values.size()):
		condition_bars[i].value = values[i]
		condition_values[i].text = str(int(values[i]))
	resources.text = "MAD %d   MET %d   EN %d%%" % [world.inventory.wood,world.inventory.metal,world.energy]
	var heading := fposmod(-rad_to_deg(world.player.rotation.y),360.0)
	var cardinal := ["N","NE","L","SE","S","SO","O","NO"][int((heading+22.5)/45.0)%8] as String
	compass.text = "%s   ·   %03d°" % [cardinal,int(heading)]
	objective.text = world.get_objective()
	goal_panel.visible = world.running and show_tip
	var target = world.get_target()
	hint.text = ("USAR  ·  " if is_touch else "E  ·  ")+str(target.get_meta("label","")) if target != null else ""
	interact_control.self_modulate = Color.WHITE if target != null else Color(1,1,1,0.66)
	sprint_control.self_modulate = Color(1.4,1.18,0.83) if world.player.sprint_touch else Color.WHITE
	stamina_panel.visible = world.running and world.player.stamina_visible()
	stamina_bar.value = world.player.stamina
	if world.player.is_sprinting:
		stamina_label.text = "FÔLEGO"
	elif world.player.stamina_delay > 0:
		stamina_label.text = "FÔLEGO  ·  %.1fs" % world.player.stamina_delay
	else:
		stamina_label.text = "RECUPERANDO FÔLEGO"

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
	reset_touch()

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
		joy.position = Vector2(35, maxf(0, touch_root.size.y - JOY_SIZE.y - 34.0))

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
		"sprint":
			world.player.sprint_touch = not world.player.sprint_touch
		"bag": show_overlay("bag")
		"journal": show_overlay("journal")
		"pause": world.toggle_pause()
		"quick_axe": world.hud.flash("Machado • nível %d" % world.axe_level)
		"quick_food": world.consume("food")
		"quick_water": world.consume("water")

func release_finger(index: int) -> void:
	captured_fingers.erase(index)
	if index == joy_id:
		joy_id = -1
		world.player.move_touch = Vector2.ZERO
		stick.position = JOY_REST
		joy.position = Vector2(35, maxf(0, touch_root.size.y - JOY_SIZE.y - 34.0))
	if index == look_id:
		look_id = -1
	if button_fingers.has(index):
		var b: Button = button_fingers[index]
		b.modulate = Color.WHITE
		button_fingers.erase(index)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(touch_root):
		reset_touch()
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_instance_valid(touch_root):
		refresh_layout.call_deferred()

# Ownership is decided once at touch-down. Dragging over buttons or the joystick
# never steals the look finger; touches in unused space remain available for look.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if world.life_state != "awake": return
		if world.running and event.keycode in [KEY_1,KEY_2,KEY_3]:
			if event.keycode==KEY_2: world.consume("food")
			elif event.keycode==KEY_3: world.consume("water")
			else: world.hud.flash("Machado • nível %d" % world.axe_level)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_J:
			get_viewport().set_input_as_handled()
			if overlay.visible: close_overlay()
			else: show_overlay("journal")
			return
		if event.keycode == KEY_I:
			get_viewport().set_input_as_handled()
			if overlay.visible: close_overlay()
			else: show_overlay("bag")
			return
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
		var movement_zone: bool = (event.position.x < safe.position.x + safe.size.x * 0.30 and event.position.y >= safe.position.y + safe.size.y * 0.48 and full.has_point(event.position))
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
