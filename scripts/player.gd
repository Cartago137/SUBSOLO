extends CharacterBody3D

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
	camera.position = Vector3(0, 1.58, 0)
	camera.fov = 79.0
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = 0.05
	camera.far = 210.0
	add_child(camera)
	camera.current = true
	# Original low-poly first-person gloves and salvaged tool.
	tool_model = Node3D.new()
	tool_model.position = Vector3(0.38,-0.38,-0.64)
	camera.add_child(tool_model)
	var handle := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = 0.035
	rod.bottom_radius = 0.035
	rod.height = 0.69
	rod.radial_segments = 7
	handle.mesh = rod
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#80918e")
	steel.roughness = 0.8
	handle.material_override = steel
	handle.rotation.z = -0.35
	handle.position = Vector3(0,0.13,-0.11)
	tool_model.add_child(handle)
	var cap := MeshInstance3D.new()
	var cap_mesh := BoxMesh.new()
	cap_mesh.size = Vector3(0.15,0.09,0.12)
	cap.mesh = cap_mesh
	cap.material_override = steel
	cap.position = Vector3(0.13,0.44,-0.11)
	tool_model.add_child(cap)
	var hand := MeshInstance3D.new()
	var hand_mesh := BoxMesh.new()
	hand_mesh.size = Vector3(0.18,0.21,0.22)
	hand.mesh = hand_mesh
	var glove := StandardMaterial3D.new()
	glove.albedo_color = Color("#414e40")
	hand.material_override = glove
	hand.position = Vector3(-0.07,-0.12,-0.1)
	tool_model.add_child(hand)
	var sleeve := MeshInstance3D.new()
	var sleeve_mesh := BoxMesh.new()
	sleeve_mesh.size = Vector3(0.18,0.22,0.48)
	sleeve.mesh = sleeve_mesh
	sleeve.material_override = glove
	sleeve.position = Vector3(-0.01,-0.18,0.18)
	sleeve.rotation.x = -0.27
	tool_model.add_child(sleeve)

func animate_attack() -> void:
	swing = 1.0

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
	var sprint := enabled and (Input.is_physical_key_pressed(KEY_SHIFT) or sprint_touch) and intent.length() > 0.1 and stamina > 1.0
	var speed := 7.0 if sprint else 4.5
	stamina = clampf(stamina + (-15.0 if sprint else 12.0) * delta, 0, 100)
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
	camera.position.y = lerpf(camera.position.y, 1.58 + (sin(bob) * 0.035 if walking else 0.0), delta * 14.0)
	swing = move_toward(swing,0.0,delta*2.8)
	tool_model.rotation.x = -sin(swing*PI)*1.5
	tool_model.rotation.y = -sin(swing*PI)*0.8
	tool_model.position.y = -0.38 + (sin(bob*0.5)*0.018 if walking else 0.0)
