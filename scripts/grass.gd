extends Node3D
## Žolė aplink kamerą (tik arti – pigu). Ląstelės 16 m, spindulys ~64 m.

const CELL := 16.0
const RAD := 4
const PER := 46

var main
var W
var mat: ShaderMaterial
var mesh: ArrayMesh
var cells := {}
var enabled := true


func setup(m) -> void:
	main = m
	W = m.W
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/grass.gdshader")
	# trys sukryžiuoti keturkampiai
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in 3:
		var a := k * PI / 3.0
		var dx := cos(a) * 0.55
		var dz := sin(a) * 0.55
		var o := v.size()
		v.append_array(PackedVector3Array([Vector3(-dx, 0, -dz), Vector3(dx, 0, dz), Vector3(-dx, 0.75, -dz), Vector3(dx, 0.75, dz)]))
		for i in 4:
			n.append(Vector3.UP)
		uv.append_array(PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]))
		idx.append_array(PackedInt32Array([o, o + 2, o + 1, o + 1, o + 2, o + 3]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


func set_season(s: float, autumn: float) -> void:
	mat.set_shader_parameter("snow", s)
	mat.set_shader_parameter("autumn", autumn)


func clear_all() -> void:
	for k in cells:
		cells[k].queue_free()
	cells.clear()


func update(dt: float) -> void:
	if not enabled:
		if not cells.is_empty():
			clear_all()
		return
	var p: Vector2 = main.player_data_pos()
	var c := Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL)))
	for k in cells.keys():
		if absi(k.x - c.x) > RAD + 1 or absi(k.y - c.y) > RAD + 1:
			cells[k].queue_free()
			cells.erase(k)
	var built := 0
	for r in RAD + 1:
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r:
					continue
				var k := Vector2i(c.x + i, c.y + j)
				if cells.has(k):
					continue
				cells[k] = _build(k)
				built += 1
				if built >= 3:
					return


func _build(k: Vector2i) -> Node3D:
	var x0 := k.x * CELL
	var z0 := k.y * CELL
	var node := Node3D.new()
	main.world_root.add_child(node)
	node.position = Vector3(x0, 0, z0)
	var cx := x0 + CELL * 0.5
	var cz := z0 + CELL * 0.5
	var cd: Dictionary = W.city_dist(cx, cz)
	if cd["d"] < cd["c"]["R"] * 0.6:
		return node
	var segs := []
	for e in W.edges_near(cx, cz, 30.0):
		segs.append([Vector2(W.NX[W.EA[e]], W.NZ[W.EA[e]]), Vector2(W.NX[W.EB[e]], W.NZ[W.EB[e]]), W.HW[W.EK[e]] + 2.5])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(k)
	var xf := []
	var cols := []
	for i in PER:
		var x := x0 + rng.randf() * CELL
		var z := z0 + rng.randf() * CELL
		var h: float = W.th(x, z)
		if h < 0.6 or h > 300.0:
			continue
		var p := Vector2(x, z)
		var ok := true
		for s in segs:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])) < s[2]:
				ok = false
				break
		if not ok:
			continue
		var sc := 0.7 + rng.randf() * 0.8
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(sc, sc, sc)), Vector3(x - x0, h - 0.05, z - z0)))
		cols.append(Color(rng.randf(), 0, 0))
	if xf.is_empty():
		return node
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	return node
