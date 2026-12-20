extends Node
func _ready() -> void:
	call_deferred("capture")

func capture() -> void:
	var launcher = load("res://scenes/diagnostic.tscn").instantiate()
	add_child(launcher)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/preview-menu.png")
	remove_child(launcher)
	launcher.queue_free()
	var world = load("res://scenes/main.tscn").instantiate()
	add_child(world)
	world.hud.is_touch = true
	world.hud.touch_root.show()
	world.hud.intro.hide()
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/preview-surface.png")
	world.player.pitch = -1.1
	world.player.camera.rotation.x = -1.1
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/preview-body.png")
	world.teleport(world.interior_spawn,0)
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/preview-bunker.png")
	get_tree().quit()
