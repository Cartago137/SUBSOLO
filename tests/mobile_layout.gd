extends Node
# Real controls within a SubViewport, synthetic logical touch events; no GPU/device.
var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error("MOBILE LAYOUT FAIL: " + message)

func frames() -> void:
	for i in range(4):
		await get_tree().process_frame

func touch(viewport: SubViewport, idx: int, pos: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = idx
	event.position = pos
	event.pressed = down
	viewport.push_input(event, true)

func drag(viewport: SubViewport, idx: int, pos: Vector2, delta: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = idx
	event.position = pos
	event.relative = delta
	viewport.push_input(event, true)

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	check(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand", "expand aspect")
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280,720)
	viewport.own_world_3d = true
	viewport.handle_input_locally = true
	add_child(viewport)
	var world = load("res://scenes/main.tscn").instantiate()
	viewport.add_child(world)
	var hud = world.hud
	hud.is_touch = true
	hud.touch_root.show()
	hud.intro.hide()
	for dimensions in [Vector2i(1280,720), Vector2i(1440,720), Vector2i(1600,720), Vector2i(1720,720), Vector2i(1280,960)]:
		viewport.size = dimensions
		await frames()
		hud.apply_insets(Vector4(36,8,24,10))
		await frames()
		var full := Rect2(Vector2.ZERO, Vector2(dimensions))
		var safe := Rect2(Vector2(36,8), Vector2(dimensions)-Vector2(60,18))
		check(hud.root.get_global_rect().is_equal_approx(safe), "%s safe HUD rect %s" % [dimensions, hud.root.get_global_rect()])
		check(hud.crosshair.get_global_rect().get_center().distance_to(full.get_center()) < 1.0, "crosshair centered")
		for b in hud.touch_buttons:
			check(safe.encloses(b.get_global_rect()), "%s button %s: %s" % [dimensions,b.text,b.get_global_rect()])
		check(not hud.pause_button.get_global_rect().intersects(hud.goal_panel.get_global_rect()), "pause below objective")
		check(safe.encloses(hud.joy.get_global_rect()), "joystick contained")
		for i in range(3):
			for j in range(i+1,3):
				check(not hud.mobile_controls[i].get_global_rect().grow(10).intersects(hud.mobile_controls[j].get_global_rect()), "action buttons independently spaced")
		var center := full.get_center()
		var right_far := Vector2(safe.end.x-8, safe.position.y+safe.size.y*0.47)
		var yaw: float = world.player.rotation.y
		touch(viewport, 0, right_far, true)
		check(hud.look_id == 0, "right edge begins look")
		drag(viewport, 0, center, Vector2(-80,12))
		check(absf(world.player.rotation.y-yaw) > 0.1, "camera actually turns")
		var left := Vector2(safe.position.x+110,safe.end.y-116)
		touch(viewport, 1, left, true)
		check(hud.joy_id == 1 and hud.look_id == 0, "simultaneous movement and look")
		drag(viewport, 1, left+Vector2(35,-40), Vector2(35,-40))
		check(world.player.move_touch.length() > 0.5, "joystick movement")
		var sprint: Button = hud.touch_buttons[2]
		var sprint_pos := sprint.get_global_rect().get_center()
		touch(viewport, 2, sprint_pos, true)
		check(world.player.sprint_touch and hud.look_id == 0 and hud.joy_id == 1, "third finger sprints")
		# The original look finger passes over an action without activating it.
		drag(viewport, 0, sprint_pos, Vector2(40,0))
		check(hud.look_id == 0 and hud.button_fingers.size() == 1, "look retains ownership over controls")
		touch(viewport, 2, sprint_pos, false)
		check(world.player.sprint_touch, "sprint remains toggled after release")
		touch(viewport, 2, sprint_pos, true)
		touch(viewport, 2, sprint_pos, false)
		check(not world.player.sprint_touch, "second tap turns sprint off")
		touch(viewport, 0, sprint_pos, false)
		touch(viewport, 1, left, false)
		check(hud.look_id == -1 and hud.joy_id == -1 and world.player.move_touch == Vector2.ZERO, "released fingers reset")
		var attack: Button = hud.touch_buttons[1]
		world.last_hit = 0.0
		touch(viewport, 4, attack.get_global_rect().get_center(), true)
		check(world.last_hit > 0 and hud.look_id == -1, "attack touch not camera")
		touch(viewport, 4, attack.get_global_rect().get_center(), false)
		touch(viewport, 5, hud.pause_button.get_global_rect().get_center(), true)
		check(not world.running and hud.pause_panel.visible, "pause tap")
		world.toggle_pause()
		check(world.running and hud.look_id == -1 and hud.joy_id == -1, "resume resets")
		var journal: Button = hud.hot_buttons["journal"]
		touch(viewport, 6, journal.get_global_rect().get_center(), true)
		touch(viewport, 6, journal.get_global_rect().get_center(), false)
		check(hud.overlay.visible and not world.running and hud.overlay_title.text.contains("DIÁRIO"),"journal accessible")
		hud.close_overlay()
		check(world.running and not hud.overlay.visible,"journal close resumes")
		print("MOBILE LAYOUT checked ", dimensions)
	# Exact 3-second stamina gate, actual visual status logic and animation states.
	world.player.stamina = 100.0
	world.player.stamina_delay = 0.0
	world.player.sprint_exhausted = false
	world.player.advance_stamina(1.0,true,true)
	check(is_equal_approx(world.player.stamina,85.0) and world.player.stamina_visible(),"running spends stamina and displays bar")
	world.player.advance_stamina(2.99,false,false)
	check(is_equal_approx(world.player.stamina,85.0),"no recovery for first 2.99 seconds")
	world.player.advance_stamina(0.01,false,false)
	check(is_equal_approx(world.player.stamina,85.0),"no recovery at 3 seconds boundary")
	world.player.advance_stamina(0.5,false,false)
	check(is_equal_approx(world.player.stamina,91.0),"recovery begins after three seconds")
	world.player.advance_stamina(1.0,false,false)
	check(not world.player.stamina_visible(),"full stamina hides bar")
	var avatar = world.player.avatar
	avatar.attack_time = 0.0
	avatar.interact_time = 0.0
	avatar.hurt_time = 0.0
	avatar.phase = 0.0
	avatar.animate(0.15,3.0,false)
	check(avatar.state=="walk" and absf(avatar.thigh[0].rotation.x-avatar.thigh[1].rotation.x)>0.05,"animated walking joints")
	avatar.animate(0.2,5.0,true)
	check(avatar.state=="run","run animation")
	avatar.strike()
	avatar.animate(0.10,0.0,false)
	check(avatar.state=="attack","attack animation")
	avatar.animate(0.5,0.0,false)
	check(avatar.state=="idle","idle animation")
	world.discover_record("radio")
	check("radio" in world.discovered and "Iara" in world.journal_text(),"optional story")
	check(world.records.size()==4,"four discoverable records")
	if not failed:
		print("SUBSOLO MOBILE LAYOUT PASS")
		print("SUBSOLO EVOLUTION PASS")
	get_tree().quit(1 if failed else 0)
