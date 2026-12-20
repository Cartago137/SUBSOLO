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
		hud.show_overlay("bag")
		await frames()
		check(safe.encloses(hud.overlay.get_global_rect()),"inventory contained "+str(dimensions))
		for key in hud.bag_slots:
			check(hud.overlay.get_global_rect().encloses(hud.bag_slots[key].button.get_global_rect()),"bag item contained")
		hud.close_overlay()
		await frames()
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
	var infected = world.enemies[0].avatar
	infected.attack_time = 0
	infected.animate(0.0,0.0,false)
	for i in range(2):
		var elbow_local: Vector3 = infected.to_local(infected.forearm[i].global_position)
		check(elbow_local.z < -0.12,"infected elbow reaches forward, not behind")
		check(infected.forearm[i].rotation.x > 0.0,"elbow flexes forward")
	infected.strike()
	infected.animate(0.22,0.0,false)
	check(infected.arm[0].rotation.x > 0.9 and infected.arm[1].rotation.x > 0.9,"infected attack reaches forward")
	var axe = world.player.tool_model
	axe.begin_strike()
	axe.pose(0.10,false,false,0.0,0.0)
	var raised: Vector3 = axe.grip.position
	axe.pose(0.08,false,false,0.0,0.0)
	check(absf(axe.grip.position.x-raised.x)<0.2 and axe.grip.position.z < raised.z-0.4 and axe.grip.position.y < raised.y-0.1,"axe chops forward after wind-up")
	var wrist: Vector3 = axe.grip.transform * Vector3(0.045,-0.025,0.067)
	check((axe.sleeve.position+axe.sleeve.basis.y*0.5).distance_to(wrist)<0.01,"sleeve stays connected to wrist")
	axe.pose(0.30,false,false,0.0,0.0)
	check(axe.grip.position.is_equal_approx(axe.REST),"axe returns to rest")
	for child in avatar.torso.get_children():
		if child is MeshInstance3D: check(child.layers==1,"local torso restored on camera-visible layer")
	check(ResourceLoader.exists("res://generated/rig_0.res"),"prebaked rig in test build")
	check(ResourceLoader.exists("res://generated/audio_wind.res"),"prebaked audio in test build")
	check(ResourceLoader.exists("res://generated/surface_191.res"),"prebaked terrain in test build")
	# Real physics query: strike is delayed to the visible chop, not instant.
	world.running = true
	world.player.enabled = true
	world.teleport(Vector3(0,0.08,11),0.0)
	world.player.move_touch = Vector2.ZERO
	world.player.sprint_touch = false
	var target = world.enemies[0]
	target.global_position = Vector3(0.16,0.08,8.7)
	target.health = 3
	target.hurt_cooldown = 0.0
	world.last_hit = 0.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	world.attack()
	check(target.health==3 and world.pending_strike>0.0,"hit waits for chop")
	await get_tree().create_timer(0.26).timeout
	check(target.health==2 and hud.hit_feedback>0.0,"strike lands and confirms hit")
	# Sleep requires evening and supplies, then applies costs only once and persists a wake day.
	world.teleport(world.interior_spawn,0)
	world.health = 50.0
	world.food = 100.0
	world.water = 100.0
	world.hour = 12.0
	check(not world.request_sleep() and world.life_state=="awake","daytime sleep denied")
	world.hour = 22.0
	world.food = 0
	check(not world.request_sleep() and world.health==50.0,"starvation denies sleep and healing")
	world.food = 100
	var previous_day: int = world.day
	check(world.request_sleep() and world.life_state=="sleeping" and not world.running and hud.cinema.visible,"sleep cinematic begins")
	var sleep_start: Vector3 = world.player.camera.position
	world.advance_cinematic(1.2)
	check(world.player.camera.position.distance_to(sleep_start)>0.1,"sleep moves camera")
	world.advance_cinematic(3)
	check(world.day==previous_day+1 and is_equal_approx(world.hour,7.0) and world.health>50 and world.food<100 and world.water<100,"sleep costs supplies and wakes at dawn")
	check(not world.request_sleep(),"no infinite sleep at dawn")
	world.hour = 2.0
	check(not world.request_sleep(),"same night wake guard")
	world.hour = 12.0
	world.update_light()
	var day_light: float = world.sun.light_energy
	world.hour = 0.0
	world.update_light()
	check(world.sun.light_energy<day_light*0.3,"night is substantially darker")
	# Death is deliberate and persistent; it is not an instant free revive.
	world.damage_player(200)
	check(world.life_state=="dying" and world.health==0 and not world.running,"death cinematic not immediate respawn")
	world.advance_cinematic(3)
	check(world.life_state=="dead" and hud.respawn_button.visible and world.health==0,"death screen")
	world.respawn()
	check(world.life_state=="awake" and world.health==50 and world.food==30 and world.in_bunker(),"respawn with consequences")
	# Grid selection, consumables, costed weapon tiers and physical workshop.
	world.teleport(Vector3(2.4,-8.9,2.0),0)
	hud.show_overlay("bag")
	check(hud.bag_body.visible and hud.bag_slots.size()==5 and not world.running,"interactive inventory grid")
	hud.select_item("water")
	world.inventory.water = 2
	world.water = 20
	hud.use_selected_item()
	check(world.inventory.water==1 and world.water==62,"consume from backpack")
	hud.close_overlay()
	world.inventory.wood = 8
	world.inventory.metal = 11
	hud.show_overlay("craft")
	check(hud.craft_body.visible and not hud.craft_button.disabled,"bench shows affordable recipe")
	check(world.upgrade_axe() and world.axe_level==2 and world.inventory.wood==5 and world.inventory.metal==7,"costed axe tier 2")
	check(world.upgrade_axe() and world.axe_level==3 and world.inventory.wood==0 and world.inventory.metal==0 and not world.upgrade_axe(),"tier 3 and max cap")
	hud.close_overlay()
	# Confirm terrain is not merely decoration: collision and actual movement through doorways.
	check(world.ground_height(-83,75)>1.0 or world.ground_height(-95,-72)>1.0,"terrain has relief")
	check(ResourceLoader.exists("res://generated/terrain_mesh.res") and ResourceLoader.exists("res://generated/terrain_collision.res"),"terrain prebaked")
	world.running = false
	world.player.enabled = true
	for name in world.house_doors:
		var entry: Dictionary = world.house_doors[name]
		var p: Vector3 = entry.center+Vector3(0,0.08,entry.size.z/2+1.5)
		world.teleport(p,0)
		world.player.move_touch = Vector2(0,-1)
		for frame in range(65):
			await get_tree().physics_frame
		check(world.player.position.z < entry.center.z+entry.size.z/2-0.5,"walk through doorway "+name)
		check(world.player.is_on_floor(),"house floor "+name)
	world.player.move_touch = Vector2.ZERO
	world.running = true
	world.teleport(Vector3(-83,world.ground_height(-83,75)+0.30,75),0)
	for frame in range(40):
		await get_tree().physics_frame
	check(world.player.is_on_floor() and world.player.position.y>1.0,"physical elevated ground")
	world.teleport(world.interior_spawn,0)
	world.discover_record("radio")
	check("radio" in world.discovered and "Iara" in world.journal_text(),"optional story")
	check(world.records.size()==4,"four discoverable records")
	if not failed:
		print("SUBSOLO MOBILE LAYOUT PASS")
		print("SUBSOLO EVOLUTION PASS")
		print("SUBSOLO POLISH PASS")
		print("SUBSOLO SURVIVAL PASS")
	get_tree().quit(1 if failed else 0)
