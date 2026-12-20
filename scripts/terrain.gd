extends RefCounted
## Rolling hills with maintained flat foundations, roads and spawn.
const SITES := [Vector3(-12,0,-13),Vector3(26,0,-21),Vector3(-26,0,18),Vector3(33,0,24),Vector3(-35,0,-33),Vector3(4,0,-60),Vector3(4,0,6),Vector3(-6,0,1),Vector3(29,0,-14),Vector3(38,0,31)]
static func height_at(x: float,z: float) -> float:
	var p := Vector2(x,z)
	var raw := 3.9 + 2.6*sin(x*0.072+z*0.028)+2.05*cos(z*0.067-x*0.032)+1.15*sin((x+z)*0.11)
	# Soft shoulders around two flat roads, the shelter, and structure footprints.
	var weight := smoothstep(5.5,19.0,absf(x-12.0))
	if absf(x)<44:
		var across := lerpf(smoothstep(5.5,15.0,absf(z+8)),1.0,smoothstep(35.0,44.0,absf(x)))
		weight *= across
	weight *= smoothstep(15.0,30.0,p.length())
	for site in SITES:
		weight = minf(weight,smoothstep(11.0,24.0,p.distance_to(Vector2(site.x,site.z))))
	return maxf(0.0,raw)*weight

static func make_mesh() -> ArrayMesh:
	# 2-m grid, indexed by neighboring triangles, with matching physics geometry.
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	const N := 121
	for iz in range(N):
		for ix in range(N):
			var x := -120.0+ix*2.0
			var z := -120.0+iz*2.0
			var y := height_at(x,z)
			vertices.append(Vector3(x,y,z))
			normals.append(Vector3(height_at(x-0.5,z)-height_at(x+0.5,z),1.0,height_at(x,z-0.5)-height_at(x,z+0.5)).normalized())
			uv.append(Vector2(x/9.0,z/9.0))
			var grain := (sin(x*0.31+z*0.15)*0.5+0.5)*0.13
			colors.append(Color("#d3dfc2").lerp(Color("#bcb49a"),clampf(y/13.0+grain,0,1)))
	for iz in range(N-1):
		for ix in range(N-1):
			var a := iz*N+ix
			var b := a+1
			var c := a+N
			var d := c+1
			# Godot clockwise winding as viewed from above.
			indices.append_array(PackedInt32Array([a,b,c,b,d,c]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func build(parent: Node3D, material: Material) -> StaticBody3D:
	var mesh: ArrayMesh = load("res://generated/terrain_mesh.res") if ResourceLoader.exists("res://generated/terrain_mesh.res") else make_mesh()
	var terrain := StaticBody3D.new()
	terrain.name = "RollingTerrain"
	parent.add_child(terrain)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	terrain.add_child(visual)
	var collider := CollisionShape3D.new()
	collider.shape = load("res://generated/terrain_collision.res") if ResourceLoader.exists("res://generated/terrain_collision.res") else mesh.create_trimesh_shape()
	terrain.add_child(collider)
	return terrain
