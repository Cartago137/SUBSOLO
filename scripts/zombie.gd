extends CharacterBody3D
var player: CharacterBody3D
var health := 3
var hurt_cooldown := 0.0
var attack_clock := 0.0
var wander_angle := 0.0
var wander_clock := 0.0
var game: Node3D
var avatar: Node3D
var dead := false
var death_left := 0.85
var windup := 0.0

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not game.running:
		return
	if dead:
		death_left -= delta
		avatar.animate(delta,0.0,false)
		if death_left <= 0.0: queue_free()
		return
	hurt_cooldown = maxf(0.0, hurt_cooldown - delta)
	attack_clock = maxf(0.0, attack_clock - delta)
	var to_player := player.global_position - global_position
	var flat := Vector3(to_player.x, 0, to_player.z)
	var active: bool = absf(to_player.y) < 2.5 and flat.length() < (28.0 if game.is_night() else 15.0)
	var direction := Vector3.ZERO
	if active and flat.length() > 1.05:
		direction = flat.normalized()
	elif not active:
		wander_clock -= delta
		if wander_clock <= 0:
			wander_clock = 3.0
			wander_angle += randf_range(-1.1, 1.1)
		direction = Vector3(sin(wander_angle), 0, cos(wander_angle)) * 0.4
	var facing := flat.normalized() if active else direction
	if facing.length() > 0.01:
		rotation.y = lerp_angle(rotation.y,atan2(-facing.x,-facing.z),clampf(delta*8.0,0,1))
	var speed := 2.25 if game.is_night() else 1.5
	if windup > 0.0: speed *= 0.25
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = -0.2 if is_on_floor() else velocity.y - 18 * delta
	move_and_slide()
	if windup > 0.0:
		windup -= delta
		if windup <= 0.0 and active and flat.length() < 1.75:
			var eye := global_position+Vector3(0,1.18,0)
			var chest := player.global_position+Vector3(0,1.16,0)
			var q := PhysicsRayQueryParameters3D.create(eye,chest,1,[get_rid()])
			if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				game.damage_player(9)
	elif active and flat.length() < 1.45 and attack_clock <= 0:
		attack_clock = 1.4
		windup = 0.24
		avatar.strike()
	avatar.animate(delta,Vector2(velocity.x,velocity.z).length(),false)
	if global_position.y < -4:
		queue_free()

func hit(power: int = 1) -> bool:
	if dead or hurt_cooldown > 0:
		return false
	hurt_cooldown = 0.25
	health -= maxi(1,power)
	avatar.stagger()
	if health <= 0:
		game.zombie_defeated(global_position)
		dead = true
		collision_layer = 0
		collision_mask = 0
		avatar.fall()
	return true
