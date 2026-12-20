extends SceneTree
# Build deterministic original assets before export; no mobile CPU synthesis.
const DIR := "res://generated/"
func _initialize() -> void:
	call_deferred("bake")

func own_tree(node: Node, template: Node) -> void:
	var i := 0
	for child in node.get_children():
		if child.name.begins_with("@"):
			child.name = "Part_%d" % i
		i += 1
		child.owner = template
		own_tree(child,template)

func save_asset(resource: Resource, file: String) -> void:
	var err := ResourceSaver.save(resource, DIR+file, ResourceSaver.FLAG_COMPRESS)
	assert(err == OK,"Asset bake failed: "+file)

func bake() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var humanoid = load("res://scripts/humanoid.gd")
	for i in range(4):
		var file := "rig_%d.res" % i
		if FileAccess.file_exists(DIR+file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR+file))
		var rig = humanoid.new()
		rig.make(i>0,maxi(0,i-1),i==0)
		own_tree(rig,rig)
		var packed := PackedScene.new()
		assert(packed.pack(rig)==OK)
		save_asset(packed,file)
		rig.free()
	var art = load("res://scripts/world_art.gd").new()
	for data in [
		[Color("#586a47"),Color("#869268"),0.053,20.0,191],
		[Color("#4e5657"),Color("#73716a"),0.12,11.0,792],
		[Color("#646b65"),Color("#8f9283"),0.085,2.4,772],
		[Color("#3b4a49"),Color("#68716a"),0.11,3.0,774]
	]:
		var file := "surface_%d.res" % data[4]
		if FileAccess.file_exists(DIR+file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR+file))
		save_asset(art.tiled_surface(data[0],data[1],data[2],data[3],data[4]),file)
	art.free()
	var sounds = load("res://scripts/soundscape.gd").new()
	for data in [["wind",2.4,true],["hum",1.0,true],["step",0.18,false],["swing",0.28,false],["hit",0.22,false]]:
		var file := "audio_%s.res" % data[0]
		if FileAccess.file_exists(DIR+file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR+file))
		save_asset(sounds.sound(data[0],data[1],data[2]),file)
	sounds.free()
	var ground = load("res://scripts/terrain.gd").make_mesh()
	save_asset(ground,"terrain_mesh.res")
	save_asset(ground.create_trimesh_shape(),"terrain_collision.res")
	print("SUBSOLO ASSET BAKE PASS")
	await process_frame
	quit()
