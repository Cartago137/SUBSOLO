extends CharacterBody3D
const Humanoid = preload("res://scripts/humanoid.gd")
const AxeView = preload("res://scripts/axe_view.gd")
const MAX_STAMINA := 100.0
const STAMINA_RECOVERY_DELAY := 3.0
var stamina_delay := 0.0
var sprint_exhausted := false
var is_sprinting := false
var avatar: Node3D
var interact_pose := 0.0

var camera: Camera3D
var pitch := 0.0
var move_touch := Vector2.ZERO
var sprint_touch := false
var enabled := true
var mouse_sensitivity := 0.0025
var gravity := 18.0
var stamina := 100.0
var walking := false
var bob := 0.0
var tool_model: Node3D
var swing := 0.0
signal interacted
signal attacked
signal pause_requested

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.75
	shape.shape = capsule
	shape.position.y = 0.875
	add_child(shape)
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.62, -0.10)
	camera.fov = 79.0
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = 0.05
	camera.far = 210.0
	add_child(camera)
	camera.current = true
	camera.set_cull_mask_value(2,false)
	avatar = Humanoid.new()
	add_child(avatar)
	avatar.make(false,0,true)
	tool_model = AxeView.new()
	camera.add_child(tool_model)

func animate_attack() -> void:
	tool_model.begin_strike()
	avatar.strike()

func animate_interact() -> void:
	interact_pose = 1.0
	avatar.reach()

func advance_stamina(delta: float, wants_sprint: bool, moving: bool) -> bool:
	# Release/re-tap after exhaustion; the three-second delay starts on stopping.
	if not wants_sprint:
		sprint_exhausted = false
	var can_run := wants_sprint and moving and not sprint_exhausted and stamina > 0.0
	if can_run:
		stamina = maxf(0.0,stamina-15.0*delta)
		stamina_delay = STAMINA_RECOVERY_DELAY
		if stamina <= 0.0:
			sprint_exhausted = true
			sprint_touch = false
	else:
		var recovery_time := maxf(0.0, delta-stamina_delay)
		stamina_delay = maxf(0.0,stamina_delay-delta)
		stamina = minf(MAX_STAMINA,stamina+12.0*recovery_time)
	is_sprinting = can_run
	return can_run

func stamina_visible() -> bool:
	return is_sprinting or stamina < MAX_STAMINA-0.01 or stamina_delay > 0.0

func look(delta: Vector2, sens: float = 1.0) -> void:
	if not enabled:
		return
	rotate_y(-delta.x * mouse_sensitivity * sens)
	pitch = clampf(pitch - delta.y * mouse_sensitivity * sens, -1.45, 1.45)
	camera.rotation.x = pitch

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			pause_requested.emit()
		if enabled and event.keycode == KEY_E:
			interacted.emit()
		if enabled and event.keycode == KEY_F:
			attacked.emit()
	if enabled and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative)
	if enabled and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		attacked.emit()

func _physics_process(delta: float) -> void:
	var intent := Vector2.ZERO
	if enabled:
		intent = Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
		) + move_touch
		intent = intent.limit_length(1.0)
	var sprint := false
	if enabled:
		sprint = advance_stamina(delta,Input.is_physical_key_pressed(KEY_SHIFT) or sprint_touch,intent.length()>0.1)
	else:
		is_sprinting = false
	var speed := 7.0 if sprint else 4.5
	var dir := (transform.basis * Vector3(intent.x, 0, intent.y))
	velocity.x = move_toward(velocity.x, dir.x * speed, delta * 22)
	velocity.z = move_toward(velocity.z, dir.z * speed, delta * 22)
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif enabled and Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = 6.0
	else:
		velocity.y = -0.1
	move_and_slide()
	walking = is_on_floor() and intent.length() > 0.1
	bob += delta * (12.0 if sprint else 8.0)
	camera.position.y = lerpf(camera.position.y, 1.62 + (sin(bob) * 0.035 if walking else 0.0), delta * 14.0)
	if enabled:
		interact_pose = move_toward(interact_pose,0.0,delta*3.2)
		tool_model.pose(delta,walking,sprint,bob,interact_pose)
	# Actual body shares the world/collision and is visible when looking down.
	if enabled:
		avatar.animate(delta,Vector2(velocity.x,velocity.z).length(),sprint)
