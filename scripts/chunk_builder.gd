extends RefCounted
## Sukuria vieną pasaulio gabalą (500 x 500 m): reljefą, kelius, miestus, medžius, degalines.

const CH := 500.0
const TSTEP := 20.0

var W                            # world_data.gd
var mat_terrain: ShaderMaterial
var mat_road: Array = []         # pagal rūšį 0..4
var mat_building: ShaderMaterial
var mat_foliage: StandardMaterial3D
var mat_trunk: StandardMaterial3D
var mat_barrier: StandardMaterial3D
var mat_white: StandardMaterial3D
var mat_reflector: StandardMaterial3D
var mat_house: StandardMaterial3D
var mat_roof: StandardMaterial3D
var mat_ring: StandardMaterial3D
var mat_green: StandardMaterial3D
var mat_concrete: StandardMaterial3D
var mat_yard: StandardMaterial3D
var mat_yard_sh: ShaderMaterial
var mat_shoulder: ShaderMaterial
var mat_whouse: StandardMaterial3D
var mat_dock: StandardMaterial3D
var mat_line_w: StandardMaterial3D
var mat_line_y: StandardMaterial3D
var mat_brand: StandardMaterial3D
var mat_carpaint: StandardMaterial3D
var mat_carglass: StandardMaterial3D
var tl_mats: Array = []         # [fazė][0 raudona, 1 geltona, 2 žalia]
var mat_zone: StandardMaterial3D
var mat_rail: StandardMaterial3D
var mat_pole: StandardMaterial3D
var mat_lamp: StandardMaterial3D
var mat_sign: StandardMaterial3D
var mesh_pole: CylinderMesh
var mesh_sign_pole: CylinderMesh
var shape_pole: CylinderShape3D
var mesh_box: BoxMesh
var mesh_cone: CylinderMesh
var mesh_round: SphereMesh
var mesh_trunk: CylinderMesh
var mesh_prism: PrismMesh
var mesh_wheel: CylinderMesh
var shape_trunk: CylinderShape3D
var noise := FastNoiseLite.new()


class MB:
	extends RefCounted
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	func tri_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
		# a-b vienoje pusėje, c-d kitoje: a=kairė0, b=dešinė0, c=kairė1, d=dešinė1
		var o := v.size()
		v.append(a)
		v.append(b)
		v.append(c)
		v.append(d)
		for i in 4:
			n.append(Vector3.UP)
		uv.append(ua)
		uv.append(ub)
		uv.append(uc)
		uv.append(ud)
		idx.append(o)
		idx.append(o + 2)
		idx.append(o + 1)
		idx.append(o + 1)
		idx.append(o + 2)
		idx.append(o + 3)

	func faces() -> PackedVector3Array:
		var f := PackedVector3Array()
		for i in idx:
			f.append(v[i])
		return f

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


class MM:
	## MultiMesh rinkinys: transformacijos + spalvos
	extends RefCounted
	var xf: Array = []
	var col: Array = []

	func add(t: Transform3D, c: Color) -> void:
		xf.append(t)
		col.append(c)


func setup(world) -> void:
	W = world
	noise.seed = 7
	noise.frequency = 0.0022
	noise.fractal_octaves = 3
	mat_terrain = ShaderMaterial.new()
	mat_terrain.shader = load("res://shaders/terrain.gdshader")
	var rs = load("res://shaders/road.gdshader")
	for k in 5:
		var m := ShaderMaterial.new()
		m.shader = rs
		m.set_shader_parameter("kind", k)
		m.set_shader_parameter("zbias", [1.0, 1.0, 2.5, 0.0, 0.0][k])
		mat_road.append(m)
	mat_building = ShaderMaterial.new()
	mat_building.shader = load("res://shaders/building.gdshader")
	mat_foliage = _std(Color.WHITE, 0.9)
	mat_foliage.vertex_color_use_as_albedo = true
	mat_trunk = _std(Color(0.30, 0.22, 0.15), 0.95)
	mat_barrier = _std(Color(0.72, 0.74, 0.76), 0.45)
	mat_barrier.metallic = 0.6
	mat_white = _std(Color(0.94, 0.94, 0.92), 0.6)
	mat_reflector = _std(Color(1.0, 0.55, 0.15), 0.4)
	mat_reflector.emission_enabled = true
	mat_reflector.emission = Color(1.0, 0.45, 0.1)
	mat_reflector.emission_energy_multiplier = 0.6
	mat_house = _std(Color.WHITE, 0.85)
	mat_house.vertex_color_use_as_albedo = true
	mat_roof = _std(Color.WHITE, 0.8)
	mat_roof.vertex_color_use_as_albedo = true
	mat_ring = _std(Color(1.0, 0.78, 0.1), 0.5)
	mat_ring.emission_enabled = true
	mat_ring.emission = Color(1.0, 0.7, 0.05)
	mat_ring.emission_energy_multiplier = 1.4
	mat_green = _std(Color(0.12, 0.55, 0.25), 0.6)
	mat_concrete = _std(Color(0.66, 0.66, 0.63), 0.9)
	var nt := NoiseTexture2D.new()
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.06
	nt.noise = fn
	mat_yard = _std(Color(0.42, 0.42, 0.43), 0.9)
	mat_yard_sh = ShaderMaterial.new()
	mat_yard_sh.shader = rs
	mat_yard_sh.set_shader_parameter("kind", 2)
	mat_yard_sh.set_shader_parameter("local_uv", true)
	mat_yard_sh.set_shader_parameter("zbias", 0.5)
	mat_road.append(mat_yard_sh)
	mat_shoulder = ShaderMaterial.new()
	mat_shoulder.shader = rs
	mat_shoulder.set_shader_parameter("kind", 5)
	mat_shoulder.set_shader_parameter("zbias", 0.3)
	mat_road.append(mat_shoulder)
	mat_whouse = _std(Color(0.80, 0.81, 0.82), 0.45)
	mat_whouse.metallic = 0.35
	mat_dock = _std(Color(0.10, 0.11, 0.13), 0.6)
	mat_line_w = _std(Color(0.88, 0.88, 0.85), 0.7)
	mat_line_y = _std(Color(0.95, 0.72, 0.08), 0.6)
	mat_brand = _std(Color(0.10, 0.32, 0.62), 0.4)
	mat_carpaint = _std(Color.WHITE, 0.3)
	mat_carpaint.vertex_color_use_as_albedo = true
	mat_carpaint.metallic = 0.45
	for g in 2:
		var arr := []
		for col in [Color(1, 0.08, 0.05), Color(1, 0.7, 0.05), Color(0.1, 1, 0.3)]:
			var lm := _std(col * 0.25, 0.3)
			lm.emission_enabled = true
			lm.emission = col
			lm.emission_energy_multiplier = 0.0
			arr.append(lm)
		tl_mats.append(arr)
	mat_zone = _std(Color(0.1, 0.9, 0.3, 0.45), 0.5)
	mat_zone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_zone.emission_enabled = true
	mat_zone.emission = Color(0.1, 0.9, 0.3)
	mat_zone.emission_energy_multiplier = 0.6
	mat_rail = _std(Color(0.75, 0.77, 0.8), 0.4)
	mat_rail.metallic = 0.7
	mat_carglass = _std(Color(0.05, 0.07, 0.1), 0.06)
	mat_carglass.metallic = 0.6
	mat_pole = _std(Color(0.42, 0.45, 0.48), 0.4)
	mat_pole.metallic = 0.7
	mat_lamp = _std(Color(1.0, 0.92, 0.75), 0.3)
	mat_lamp.emission_enabled = true
	mat_lamp.emission = Color(1.0, 0.8, 0.5)
	mat_lamp.emission_energy_multiplier = 0.0
	mat_sign = _std(Color(0.05, 0.42, 0.20), 0.5)
	mesh_pole = CylinderMesh.new()
	mesh_pole.top_radius = 0.09
	mesh_pole.bottom_radius = 0.14
	mesh_pole.height = 8.0
	mesh_pole.radial_segments = 6
	mesh_pole.rings = 1
	mesh_sign_pole = CylinderMesh.new()
	mesh_sign_pole.top_radius = 0.12
	mesh_sign_pole.bottom_radius = 0.12
	mesh_sign_pole.height = 7.0
	mesh_sign_pole.radial_segments = 8
	shape_pole = CylinderShape3D.new()
	shape_pole.radius = 0.25
	shape_pole.height = 8.0
	mesh_box = BoxMesh.new()
	mesh_cone = CylinderMesh.new()
	mesh_cone.top_radius = 0.0
	mesh_cone.bottom_radius = 2.3
	mesh_cone.height = 7.0
	mesh_cone.radial_segments = 8
	mesh_cone.rings = 1
	mesh_round = SphereMesh.new()
	mesh_round.radius = 2.6
	mesh_round.height = 5.0
	mesh_round.radial_segments = 10
	mesh_round.rings = 6
	mesh_trunk = CylinderMesh.new()
	mesh_trunk.top_radius = 0.2
	mesh_trunk.bottom_radius = 0.3
	mesh_trunk.height = 3.0
	mesh_trunk.radial_segments = 6
	mesh_trunk.rings = 1
	mesh_prism = PrismMesh.new()
	mesh_wheel = CylinderMesh.new()
	mesh_wheel.top_radius = 0.32
	mesh_wheel.bottom_radius = 0.32
	mesh_wheel.height = 0.24
	mesh_wheel.radial_segments = 10
	mesh_wheel.rings = 1
	shape_trunk = CylinderShape3D.new()
	shape_trunk.radius = 0.45
	shape_trunk.height = 4.0


func _std(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func set_season(snow: float, autumn: float) -> void:
	mat_terrain.set_shader_parameter("snow", snow)
	mat_terrain.set_shader_parameter("autumn", autumn)


func set_night(v: float) -> void:
	mat_building.set_shader_parameter("night", v)
	mat_lamp.emission_energy_multiplier = clampf((v - 0.3) * 6.0, 0.0, 4.5)


func set_lights(t: float) -> void:
	for g in 2:
		var st: int = W.tl_state(g, t)
		for i in 3:
			var on := (i == 0 and st == 0) or (i == 1 and st == 1) or (i == 2 and st == 2)
			tl_mats[g][i].emission_energy_multiplier = 4.0 if on else 0.0


func set_wet(v: float) -> void:
	for m in mat_road:
		m.set_shader_parameter("wet", v)


# =====================================================================
## Statymas dalimis: tarp etapų palaukiama kadro, kad žaidimas nestrigtų.
## Susidūrimų kūnas (StaticBody3D) neįdedamas į sceną – main.gd jį įjungia tik arti sunkvežimio.
func build_async(key: Vector2i, tree: SceneTree) -> Node3D:
	var root := Node3D.new()
	root.name = "C_%d_%d" % [key.x, key.y]
	var ox := key.x * CH
	var oz := key.y * CH
	root.position = Vector3(ox, 0.0, oz)
	var body := StaticBody3D.new()
	root.set_meta("body", body)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) & 0x7fffffff
	var segs := _segments(key)
	_terrain(root, body, key, ox, oz)
	if tree != null:
		await tree.process_frame
	_roads(root, body, key, ox, oz)
	if tree != null:
		await tree.process_frame
	_cities(root, body, key, ox, oz, rng, segs)
	if tree != null:
		await tree.process_frame
	_trees(root, body, key, ox, oz, rng, segs)
	_village(root, body, key, ox, oz, rng, segs)
	_stations(root, body, key, ox, oz)
	_cams(root, body, key, ox, oz)
	_airports(root, body, key, ox, oz)
	_ports(root, body, key, ox, oz)
	return root


func _add_shape(body: StaticBody3D, shape: Shape3D, xf: Transform3D) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = xf
	body.add_child(cs)


func _add_faces(body: StaticBody3D, faces: PackedVector3Array) -> void:
	if faces.size() < 3:
		return
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	_add_shape(body, sh, Transform3D.IDENTITY)


func _multimesh(root: Node3D, mesh: Mesh, mat: Material, ms: MM, shadows := true, vis := 0.0) -> void:
	if ms.xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = ms.xf.size()
	for i in ms.xf.size():
		mm.set_instance_transform(i, ms.xf[i])
		mm.set_instance_color(i, ms.col[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis > 0.0:
		mi.visibility_range_end = vis
		mi.visibility_range_end_margin = vis * 0.08
	root.add_child(mi)


## Kelių atkarpos šiame ir gretimuose gabaluose (atstumams skaičiuoti)
func _segments(key: Vector2i) -> Array:
	var seen := {}
	var out := []
	var rect := Rect2(key.x * CH - 45.0, key.y * CH - 45.0, CH + 90.0, CH + 90.0)
	for i in range(key.x - 1, key.x + 2):
		for j in range(key.y - 1, key.y + 2):
			var k := Vector2i(i, j)
			if not W.edge_chunks.has(k):
				continue
			for e in W.edge_chunks[k]:
				if seen.has(e):
					continue
				seen[e] = true
				var a := Vector2(W.NX[W.EA[e]], W.NZ[W.EA[e]])
				var b := Vector2(W.NX[W.EB[e]], W.NZ[W.EB[e]])
				var bb := Rect2(a, Vector2.ZERO).expand(b)
				if not bb.intersects(rect, true):
					continue
				out.append([a.x, a.y, b.x, b.y, W.HW[W.EK[e]]])
	return out


## Atstumas iki kelio krašto (neigiamas – ant kelio)
func _road_clear(segs: Array, x: float, z: float) -> float:
	var best := 1e9
	var p := Vector2(x, z)
	for s in segs:
		var q := Geometry2D.get_closest_point_to_segment(p, Vector2(s[0], s[1]), Vector2(s[2], s[3]))
		var d: float = p.distance_to(q) - s[4]
		if d < best:
			best = d
	return best


# ---------------------------------------------------------------- reljefas
func _terrain(root: Node3D, body: StaticBody3D, key: Vector2i, ox: float, oz: float) -> void:
	var N := int(CH / TSTEP)
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var uv2 := PackedVector2Array()
	var cd: Dictionary = W.city_dist(ox + CH * 0.5, oz + CH * 0.5)
	var city_near: bool = cd["d"] < 2600.0
	for j in N + 1:
		for i in N + 1:
			var x := ox + i * TSTEP
			var z := oz + j * TSTEP
			var h: float = W.th(x, z)
			var nm: Vector3 = W.normal_at(x, z)
			v.append(Vector3(i * TSTEP, h, j * TSTEP))
			nrm.append(nm)
			uv2.append(Vector2(x, z))
			var fo := clampf((noise.get_noise_2d(x, z) - 0.1) * 4.0, 0.0, 1.0)
			var farm := 0.0
			if h > 2.0 and h < 160.0:
				farm = clampf(1.0 - ((1.0 - nm.y) - 0.04) / 0.07, 0.0, 1.0) * (1.0 - fo)
			if city_near and farm > 0.0:
				var c = cd["c"]
				var d := Vector2(x - c["x"], z - c["z"]).length()
				var r0: float = c["R"] * 0.8
				farm *= smoothstep(r0, r0 + 500.0, d)
			col.append(Color(farm, fo * 0.8, 0.0, 1.0))
	var idx := PackedInt32Array()
	for j in N:
		for i in N:
			var a := j * (N + 1) + i
			var b := a + 1
			var c2 := a + N + 1
			var d2 := c2 + 1
			idx.append_array(PackedInt32Array([a, c2, b, b, c2, d2]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv2
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat_terrain
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var faces := PackedVector3Array()
	for i in idx:
		faces.append(v[i])
	_add_faces(body, faces)


# ---------------------------------------------------------------- keliai
func _roads(root: Node3D, body: StaticBody3D, key: Vector2i, ox: float, oz: float) -> void:
	if not W.edge_chunks.has(key):
		return
	var mb := [MB.new(), MB.new(), MB.new(), MB.new()]
	var bars := MM.new()
	var rails := MM.new()
	var lpoles := MM.new()
	var lheads := MM.new()
	var dels := MM.new()
	var refl := MM.new()
	var nodes := {}
	for e in W.edge_chunks[key]:
		var a: int = W.EA[e]
		var b: int = W.EB[e]
		var k: int = W.EK[e]
		var ax: float = W.NX[a]
		var az: float = W.NZ[a]
		var bx: float = W.NX[b]
		var bz: float = W.NZ[b]
		var L := Vector2(bx - ax, bz - az).length()
		if L < 0.5:
			continue
		var dx := (bx - ax) / L
		var dz := (bz - az) / L
		var hw: float = W.HW[k]
		var px := -dz * hw
		var pz := dx * hw
		if W.chunk_of(ax, az) == key:
			nodes[a] = true
		if W.chunk_of(bx, bz) == key:
			nodes[b] = true
		var n := maxi(1, int(ceil(L / 10.0)))
		for q in n:
			var t0 := L * q / n
			var t1 := L * (q + 1) / n
			var tm := (t0 + t1) * 0.5
			if W.chunk_of(ax + dx * tm, az + dz * tm) != key:
				continue
			var x0 := ax + dx * t0
			var z0 := az + dz * t0
			var x1 := ax + dx * t1
			var z1 := az + dz * t1
			mb[k].tri_quad(
				Vector3(x0 - px - ox, W.ry(x0 - px, z0 - pz), z0 - pz - oz),
				Vector3(x0 + px - ox, W.ry(x0 + px, z0 + pz), z0 + pz - oz),
				Vector3(x1 - px - ox, W.ry(x1 - px, z1 - pz), z1 - pz - oz),
				Vector3(x1 + px - ox, W.ry(x1 + px, z1 + pz), z1 + pz - oz),
				Vector2(0, t0), Vector2(1, t0), Vector2(0, t1), Vector2(1, t1))
			# kelkraščiai
			var sw := 1.8 if k == 0 else 1.3
			var ux := -dz
			var uz := dx
			for sd in [-1.0, 1.0]:
				var i0 := Vector2(x0 + ux * hw * sd, z0 + uz * hw * sd)
				var i1 := Vector2(x1 + ux * hw * sd, z1 + uz * hw * sd)
				var o0 := Vector2(x0 + ux * (hw + sw) * sd, z0 + uz * (hw + sw) * sd)
				var o1 := Vector2(x1 + ux * (hw + sw) * sd, z1 + uz * (hw + sw) * sd)
				var vi0 := Vector3(i0.x - ox, W.ry(i0.x, i0.y) - 0.01, i0.y - oz)
				var vi1 := Vector3(i1.x - ox, W.ry(i1.x, i1.y) - 0.01, i1.y - oz)
				var vo0 := Vector3(o0.x - ox, maxf(W.th(o0.x, o0.y), 0.8) + 0.1, o0.y - oz)
				var vo1 := Vector3(o1.x - ox, maxf(W.th(o1.x, o1.y), 0.8) + 0.1, o1.y - oz)
				mb[3].tri_quad(vo0, vi0, vo1, vi1, Vector2(0, t0), Vector2(1, t0), Vector2(0, t1), Vector2(1, t1))
				# tiltas: turėklai, kai po keliu vanduo
				var om := (o0 + o1) * 0.5
				if W.th(om.x, om.y) < 0.3:
					var rl := Vector2(x1 - x0, z1 - z0).length()
					var rb := Basis(Vector3.UP, atan2(dx, dz))
					var rp := Vector3(om.x - ox, W.ry(om.x, om.y) + 0.55, om.y - oz)
					rails.add(Transform3D(rb * Basis.from_scale(Vector3(0.12, 0.12, rl + 0.2)), rp + Vector3(0, 0.45, 0)), Color.WHITE)
					rails.add(Transform3D(rb * Basis.from_scale(Vector3(0.1, 1.0, 0.1)), rp), Color.WHITE)
					var rs2 := BoxShape3D.new()
					rs2.size = Vector3(0.3, 1.2, rl + 0.2)
					_add_shape(body, rs2, Transform3D(rb, rp))
		# atitvaros (greitkeliai) ir stulpeliai (kiti keliai)
		var off: float = hw + 0.9
		var s0: float = maxf(3.0, W.trim_at(a, off))
		var s1: float = L - maxf(3.0, W.trim_at(b, off))
		if k == 0:
			var t := s0
			while t < s1 - 1.0:
				var t2 := minf(s1, t + 12.0)
				var tmid := (t + t2) * 0.5
				for sd in [-1.0, 1.0]:
					var mx: float = ax + dx * tmid - dz * off * sd
					var mz: float = az + dz * tmid + dx * off * sd
					if W.chunk_of(mx, mz) != key or W.near_city(mx, mz, 90.0):
						continue
					var y: float = maxf(W.th(mx, mz), 0.8) + 0.45
					var bas := Basis(Vector3.UP, atan2(dx, dz))
					var blen := t2 - t + 0.3
					bars.add(Transform3D(bas * Basis.from_scale(Vector3(0.35, 0.9, blen)), Vector3(mx - ox, y, mz - oz)), Color.WHITE)
					var sh := BoxShape3D.new()
					sh.size = Vector3(0.35, 1.2, blen)
					_add_shape(body, sh, Transform3D(bas, Vector3(mx - ox, y + 0.15, mz - oz)))
				t = t2
		else:
			var t := s0
			while t < s1:
				for sd in [-1.0, 1.0]:
					var mx: float = ax + dx * t - dz * off * sd
					var mz: float = az + dz * t + dx * off * sd
					if W.chunk_of(mx, mz) != key or W.near_city(mx, mz, 60.0):
						continue
					var y: float = maxf(W.th(mx, mz), 0.8)
					dels.add(Transform3D(Basis.from_scale(Vector3(0.12, 1.0, 0.12)), Vector3(mx - ox, y + 0.5, mz - oz)), Color.WHITE)
					refl.add(Transform3D(Basis.from_scale(Vector3(0.14, 0.14, 0.14)), Vector3(mx - ox, y + 0.85, mz - oz)), Color.WHITE)
				t += 50.0
	# šviestuvai prie pagrindinių kelių miestuose ir kelio ženklai
	for e in W.edge_chunks[key]:
		var a: int = W.EA[e]
		var b: int = W.EB[e]
		var k: int = W.EK[e]
		var A := Vector2(W.NX[a], W.NZ[a])
		var B := Vector2(W.NX[b], W.NZ[b])
		var L := A.distance_to(B)
		if L < 30.0:
			continue
		var d := (B - A) / L
		var right := Vector2(-d.y, d.x)
		var hw: float = W.HW[k]
		var mid := (A + B) * 0.5
		var cd: Dictionary = W.city_dist(mid.x, mid.y)
		if cd["d"] < cd["c"]["R"] * 0.95 and cd["d"] > 70.0:
			var t := 20.0
			while t < L - 10.0:
				var p := A + d * t + right * (hw + 2.0)
				if W.chunk_of(p.x, p.y) == key and not W.is_water(p.x, p.y):
					_lamp(lpoles, lheads, body, p.x, p.y, -right, ox, oz)
				t += 45.0
		if k == 0 and L > 420.0 and (e * 7919) % 100 < 45 and cd["d"] > cd["c"]["Rs"] + 200.0:
			for dirn in [1, -1]:
				var dd: Vector2 = d * dirn
				var start: Vector2 = A if dirn == 1 else B
				var p2: Vector2 = start + dd * L * 0.28 + Vector2(-dd.y, dd.x) * (hw + 4.5)
				if W.chunk_of(p2.x, p2.y) == key and not W.is_water(p2.x, p2.y):
					_sign(root, body, p2.x, p2.y, dd, ox, oz)
	# sankryžų ir posūkių „lopai“
	for nd in nodes.keys():
		var l: Array = W.ADJ[nd]
		if W.tl.has(nd):
			_traffic_light(root, body, nd, ox, oz)
		var need := l.size() >= 3
		if l.size() == 2:
			var va := Vector2(W.NX[l[0][0]] - W.NX[nd], W.NZ[l[0][0]] - W.NZ[nd]).normalized()
			var vb := Vector2(W.NX[l[1][0]] - W.NX[nd], W.NZ[l[1][0]] - W.NZ[nd]).normalized()
			need = va.dot(vb) > -0.995
		if not need:
			continue
		if Vector2(W.NX[nd], W.NZ[nd]).distance_to(_nearest_city_pos(nd)) < 50.0:
			continue
		var r := 0.0
		for pr in l:
			r = maxf(r, W.HW[W.EK[pr[1]]])
		r *= 1.12
		var cx: float = W.NX[nd]
		var cz: float = W.NZ[nd]
		var seg := 16
		var cy: float = W.ry(cx, cz) + 0.04
		var m: MB = mb[2]
		for q in seg:
			var a0 := TAU * q / seg
			var a1 := TAU * (q + 1) / seg
			var p0 := Vector2(cx + cos(a0) * r, cz + sin(a0) * r)
			var p1 := Vector2(cx + cos(a1) * r, cz + sin(a1) * r)
			var o := m.v.size()
			m.v.append(Vector3(cx - ox, cy, cz - oz))
			m.v.append(Vector3(p0.x - ox, W.ry(p0.x, p0.y) + 0.04, p0.y - oz))
			m.v.append(Vector3(p1.x - ox, W.ry(p1.x, p1.y) + 0.04, p1.y - oz))
			for i in 3:
				m.n.append(Vector3.UP)
			m.uv.append(Vector2(0.5, cz))
			m.uv.append(Vector2(0.5 + cos(a0) * 0.45, p0.y))
			m.uv.append(Vector2(0.5 + cos(a1) * 0.45, p1.y))
			m.idx.append(o)
			m.idx.append(o + 1)
			m.idx.append(o + 2)
	var faces := PackedVector3Array()
	for k in 4:
		if mb[k].v.is_empty():
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mb[k].mesh()
		mi.material_override = mat_road[k] if k < 3 else mat_shoulder
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		faces.append_array(mb[k].faces())
	_add_faces(body, faces)
	_multimesh(root, mesh_box, mat_barrier, bars, true, 700.0)
	_multimesh(root, mesh_box, mat_rail, rails, true, 600.0)
	_multimesh(root, mesh_box, mat_white, dels, false, 300.0)
	_multimesh(root, mesh_box, mat_reflector, refl, false, 300.0)
	_multimesh(root, mesh_pole, mat_pole, lpoles, false, 600.0)
	_multimesh(root, mesh_box, mat_lamp, lheads, false, 900.0)


func _traffic_light(root: Node3D, body: StaticBody3D, nd: int, ox: float, oz: float) -> void:
	var P := Vector2(W.NX[nd], W.NZ[nd])
	for pr in W.ADJ[nd]:
		var other := Vector2(W.NX[pr[0]], W.NZ[pr[0]])
		if other.distance_to(P) < 30.0:
			continue
		var din := (P - other).normalized()
		var right := Vector2(-din.y, din.x)
		var hw: float = W.HW[W.EK[pr[1]]]
		var pos := P - din * 13.0 + right * (hw + 1.6)
		var y: float = maxf(W.th(pos.x, pos.y), 0.8)
		var g: int = W.tl_group(nd, din)
		var base := Vector3(pos.x - ox, y, pos.y - oz)
		var bas := Basis(Vector3.UP, atan2(din.x, din.y))
		_box(root, Vector3(0.14, 4.6, 0.14), base + Vector3(0, 2.3, 0), mat_pole)
		var head := _box(root, Vector3(0.45, 1.25, 0.32), base + Vector3(0, 4.55, 0), mat_dock)
		head.basis = bas
		for i in 3:
			var lp: Vector3 = base + Vector3(0, 4.95 - i * 0.4, 0) + bas * Vector3(0, 0, -0.17)
			var lamp := _box(root, Vector3(0.26, 0.26, 0.06), lp, tl_mats[g][i])
			lamp.basis = bas
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add_shape(body, shape_pole, Transform3D(Basis.IDENTITY, base + Vector3(0, 2.3, 0)))


func _lamp(poles: MM, heads: MM, body: StaticBody3D, x: float, z: float, toward: Vector2, ox: float, oz: float) -> void:
	var y: float = maxf(W.th(x, z), 0.0)
	poles.add(Transform3D(Basis.IDENTITY, Vector3(x - ox, y + 4.0, z - oz)), Color.WHITE)
	var hp := Vector2(x, z) + toward.normalized() * 1.1
	var yaw := atan2(toward.x, toward.y)
	heads.add(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.45, 0.18, 1.6)), Vector3(hp.x - ox, y + 7.9, hp.y - oz)), Color.WHITE)
	_add_shape(body, shape_pole, Transform3D(Basis.IDENTITY, Vector3(x - ox, y + 4.0, z - oz)))


func _ahead_text(px: float, pz: float, d: Vector2) -> String:
	var best := []
	for c in W.cities:
		var v := Vector2(c["x"] - px, c["z"] - pz)
		var dist := v.length()
		if dist < 400.0 or v.dot(d) / dist < 0.82:
			continue
		best.append([dist, c["name"]])
	best.sort_custom(func(a, b): return a[0] < b[0])
	var lines := []
	for i in mini(2, best.size()):
		lines.append("%s   %d km" % [best[i][1], int(W.real_km(best[i][0]) * 1.15)])
	return "\n".join(lines)


func _sign(root: Node3D, body: StaticBody3D, x: float, z: float, d: Vector2, ox: float, oz: float) -> void:
	var txt := _ahead_text(x, z, d)
	if txt == "":
		return
	var g := Node3D.new()
	g.position = Vector3(x - ox, maxf(W.th(x, z), 0.0), z - oz)
	g.rotation.y = atan2(-d.x, -d.y)
	root.add_child(g)
	for px in [-2.3, 2.3]:
		var p := MeshInstance3D.new()
		p.mesh = mesh_sign_pole
		p.material_override = mat_pole
		p.position = Vector3(px, 3.5, 0)
		g.add_child(p)
		var gb := g.transform.basis
		_add_shape(body, shape_pole, Transform3D(Basis.IDENTITY, g.position + gb * Vector3(px, 4.0, 0)))
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(5.8, 2.5, 0.14)
	board.mesh = bm
	board.material_override = mat_sign
	board.position = Vector3(0, 5.9, 0)
	g.add_child(board)
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(5.95, 2.65, 0.1)
	frame.mesh = fm
	frame.material_override = mat_white
	frame.position = Vector3(0, 5.9, -0.03)
	g.add_child(frame)
	var lb := Label3D.new()
	lb.text = txt
	lb.font_size = 72
	lb.pixel_size = 0.021
	lb.outline_size = 0
	lb.modulate = Color(1, 1, 1)
	lb.double_sided = false
	lb.line_spacing = 6.0
	lb.position = Vector3(0, 5.9, 0.09)
	lb.visibility_range_end = 450.0
	g.add_child(lb)


func _nearest_city_pos(nd: int) -> Vector2:
	var cd: Dictionary = W.city_dist(W.NX[nd], W.NZ[nd])
	return Vector2(cd["c"]["x"], cd["c"]["z"])


# ---------------------------------------------------------------- miestai
func _cities(root: Node3D, body: StaticBody3D, key: Vector2i, ox: float, oz: float, rng: RandomNumberGenerator, segs: Array) -> void:
	var rect := Rect2(ox, oz, CH, CH)
	for c in W.cities:
		var R: float = c["R"]
		var cx: float = c["x"]
		var cz: float = c["z"]
		if not rect.grow(R).has_point(Vector2(cx, cz)):
			continue
		var gc: float = c["gc"]
		var gs: float = c["gs"]
		var Rs: float = c["Rs"]
		var bas := Basis(Vector3.UP, -c["ga"])
		var cy: float = maxf(c["y"], 0.8)
		# centras: logistikos centro kiemas
		if W.chunk_of(cx, cz) == key:
			var base := Vector3(cx - ox, cy, cz - oz)
			var yard := _box(root, Vector3(92, 0.6, 92), base + Vector3(0, 0.08, 0), mat_yard_sh)
			yard.basis = bas
			yard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ys := BoxShape3D.new()
			ys.size = Vector3(92, 0.6, 92)
			_add_shape(body, ys, Transform3D(bas, base + Vector3(0, 0.08, 0)))
			# stovėjimo vietos ir krovos zona
			for i in 9:
				var lx := -22.0 + i * 5.0
				for sv in [-1.0, 1.0]:
					var ln := _box(root, Vector3(0.16, 0.03, 15.0), base + bas * Vector3(lx, 0.395, 30.0 * sv), mat_line_w)
					ln.basis = bas
					ln.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for e2 in [[Vector3(26.0, 0.03, 0.3), Vector3(0, 0.396, 0)], [Vector3(0.3, 0.03, 18.0), Vector3(-13.0, 0.396, 0)], [Vector3(0.3, 0.03, 18.0), Vector3(13.0, 0.396, 0)]]:
				var zl := _box(root, e2[0], base + bas * (e2[1] + Vector3(0, 0, 0)), mat_line_y)
				zl.basis = bas
				zl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# prožektoriai kampuose
			var fpoles := MM.new()
			var fheads := MM.new()
			for q in [Vector2(-44, -44), Vector2(44, -44), Vector2(-44, 44), Vector2(44, 44)]:
				var wpos: Vector3 = base + bas * Vector3(q.x, 0, q.y)
				_lamp(fpoles, fheads, body, wpos.x + ox, wpos.z + oz, Vector2(-q.x, -q.y), ox, oz)
			_multimesh(root, mesh_pole, mat_pole, fpoles, false, 600.0)
			_multimesh(root, mesh_box, mat_lamp, fheads, false, 900.0)
		# sandėlis su krovos rampomis
		if c["has_depot"]:
			var dp: Vector2 = c["depot"]
			var wx: float = cx + dp.x * gc - dp.y * gs
			var wz: float = cz + dp.x * gs + dp.y * gc
			if W.chunk_of(wx, wz) == key:
				var wy: float = maxf(W.th(wx, wz), 0.8)
				var wb := Vector3(wx - ox, wy, wz - oz)
				var face := -signf(dp.y)
				var hall := _box(root, Vector3(60, 11, 24), wb + Vector3(0, 5.2, 0), mat_whouse)
				hall.basis = bas
				var roof := _box(root, Vector3(60.6, 0.6, 24.6), wb + bas * Vector3(0, 10.9, 0), mat_dock)
				roof.basis = bas
				var band := _box(root, Vector3(60.2, 1.6, 24.2), wb + bas * Vector3(0, 9.2, 0), mat_brand)
				band.basis = bas
				for i in 7:
					var dx2 := -24.0 + i * 8.0
					var door := _box(root, Vector3(3.4, 3.8, 0.2), wb + bas * Vector3(dx2, 2.3, 12.05 * face), mat_dock)
					door.basis = bas
					for bx in [-1.0, 1.0]:
						var bump := _box(root, Vector3(0.35, 0.5, 0.35), wb + bas * Vector3(dx2 + bx * 1.9, 1.0, 12.2 * face), mat_line_y)
						bump.basis = bas
				var hs := BoxShape3D.new()
				hs.size = Vector3(60, 11, 24)
				_add_shape(body, hs, Transform3D(bas, wb + Vector3(0, 5.2, 0)))
				# asfaltuota aikštelė prieš rampas ir žalia parkavimo vieta
				var apron_c: Vector3 = wb + bas * Vector3(0, 0.08, (12.0 + 10.0) * face)
				var apron := _box(root, Vector3(64, 0.6, 20), apron_c, mat_yard_sh)
				apron.basis = bas
				apron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var aps := BoxShape3D.new()
				aps.size = Vector3(64, 0.6, 20)
				_add_shape(body, aps, Transform3D(bas, apron_c))
				var zone := _box(root, Vector3(3.4, 0.03, 15.0), wb + bas * Vector3(0, 0.4, (12.1 + 7.5) * face), mat_zone)
				zone.basis = bas
				zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var lb := Label3D.new()
				lb.text = tr("LOGISTIKOS CENTRAS  ·  ") + str(c["name"]).to_upper()
				lb.font_size = 110
				lb.pixel_size = 0.03
				lb.outline_size = 0
				lb.modulate = Color(1, 1, 1)
				lb.double_sided = false
				lb.position = wb + bas * Vector3(0, 9.2, 12.15 * face)
				lb.basis = bas * Basis(Vector3.UP, 0.0 if face > 0.0 else PI)
				root.add_child(lb)
		# gatvės ir šaligatviai
		var streets := MB.new()
		var walks := MB.new()
		var spoles := MM.new()
		var sheads := MM.new()
		var pbody := MM.new()
		var pcab := MM.new()
		var pwheel := MM.new()
		var strees := MM.new()
		var strunks := MM.new()
		var car_cols := [Color(0.8, 0.8, 0.82), Color(0.1, 0.1, 0.11), Color(0.55, 0.08, 0.07), Color(0.12, 0.26, 0.55), Color(0.92, 0.92, 0.9), Color(0.4, 0.42, 0.44), Color(0.15, 0.38, 0.22)]
		var n := int(ceil(Rs / W.SB))
		for dir in 2:
			for kk in range(-n, n + 1):
				for jj in range(-n, n):
					var t0: float = jj * W.SB - W.SHW
					var t1: float = (jj + 1) * W.SB + W.SHW
					var u0: Vector2
					var u1: Vector2
					if dir == 0:
						u0 = Vector2(kk * W.SB, t0)
						u1 = Vector2(kk * W.SB, t1)
					else:
						u0 = Vector2(t0, kk * W.SB)
						u1 = Vector2(t1, kk * W.SB)
					var a := Vector2(cx + u0.x * gc - u0.y * gs, cz + u0.x * gs + u0.y * gc)
					var b := Vector2(cx + u1.x * gc - u1.y * gs, cz + u1.x * gs + u1.y * gc)
					var m := (a + b) * 0.5
					if W.chunk_of(m.x, m.y) != key:
						continue
					var dm := m.distance_to(Vector2(cx, cz))
					if dm > Rs or dm < 70.0:
						continue
					if W.is_water(a.x, a.y) or W.is_water(b.x, b.y) or W.is_water(m.x, m.y):
						continue
					var q1 := a.lerp(b, 0.25)
					var q3 := a.lerp(b, 0.75)
					if _road_clear(segs, m.x, m.y) < W.SHW + 2.0 or _road_clear(segs, q1.x, q1.y) < W.SHW + 2.0 or _road_clear(segs, q3.x, q3.y) < W.SHW + 2.0:
						continue
					var dirv := (b - a).normalized()
					var pv := Vector2(-dirv.y, dirv.x)
					var lift := 0.24 if dir == 1 else 0.21
					_strip(streets, a, b, pv * W.SHW, lift, ox, oz, 32.0, 40.0)
					_strip(walks, a - dirv * 3.4, b + dirv * 3.4, pv * (W.SHW + 3.4), 0.16, ox, oz, 32.0, 8.0)
					# pastatyti automobiliai ir medžiai šaligatvyje
					var segl := a.distance_to(b)
					var yaw_s := atan2(dirv.x, dirv.y)
					var pside := -1.0 if (kk + jj) % 2 == 0 else 1.0
					var tt := 16.0
					while tt < segl - 16.0:
						var cp: Vector2 = a + dirv * tt + pv * (W.SHW - 1.25) * pside
						if rng.randf() < 0.4 and W.chunk_of(cp.x, cp.y) == key:
							var cyy: float = W.th(cp.x, cp.y) + 0.21
							var cb := Basis(Vector3.UP, yaw_s + (PI if rng.randf() < 0.5 else 0.0))
							var cpos := Vector3(cp.x - ox, cyy, cp.y - oz)
							pbody.add(Transform3D(cb * Basis.from_scale(Vector3(1.8, 0.72, 4.3)), cpos + Vector3(0, 0.66, 0)), car_cols[rng.randi() % car_cols.size()])
							pcab.add(Transform3D(cb * Basis.from_scale(Vector3(1.6, 0.6, 2.2)), cpos + cb * Vector3(0, 1.3, -0.2)), Color.WHITE)
							for wpos in [Vector3(0.82, 0.32, 1.4), Vector3(-0.82, 0.32, 1.4), Vector3(0.82, 0.32, -1.4), Vector3(-0.82, 0.32, -1.4)]:
								pwheel.add(Transform3D(cb * Basis(Vector3.FORWARD, PI * 0.5), cpos + cb * wpos), Color.WHITE)
							var cbs := BoxShape3D.new()
							cbs.size = Vector3(1.8, 1.4, 4.3)
							_add_shape(body, cbs, Transform3D(cb, cpos + Vector3(0, 0.75, 0)))
						tt += 6.5
					var tq := 12.0
					while tq < segl - 12.0:
						var tp: Vector2 = a + dirv * tq + pv * (W.SHW + 2.6) * -pside
						if W.chunk_of(tp.x, tp.y) == key and rng.randf() < 0.8:
							var ty: float = W.th(tp.x, tp.y)
							var ts := 0.7 + rng.randf() * 0.35
							var tg := 0.8 + rng.randf() * 0.3
							strees.add(Transform3D(Basis.from_scale(Vector3(ts, ts, ts)), Vector3(tp.x - ox, ty + 4.6 * ts, tp.y - oz)), Color(0.24 * tg, 0.44 * tg, 0.16 * tg))
							strunks.add(Transform3D(Basis.from_scale(Vector3(ts, ts, ts)), Vector3(tp.x - ox, ty + 1.5 * ts, tp.y - oz)), Color.WHITE)
							_add_shape(body, shape_trunk, Transform3D(Basis.IDENTITY, Vector3(tp.x - ox, ty + 2.0, tp.y - oz)))
						tq += 14.0
					if (kk + jj) % 2 == 0:
						var side := 1.0 if dir == 0 else -1.0
						var lp: Vector2 = m + pv * (W.SHW + 2.4) * side
						if W.chunk_of(lp.x, lp.y) == key:
							_lamp(spoles, sheads, body, lp.x, lp.y, -pv * side, ox, oz)
		for pair in [[streets, 3], [walks, 4]]:
			var mbx: MB = pair[0]
			if mbx.v.is_empty():
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = mbx.mesh()
			mi.material_override = mat_road[pair[1]]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
			_add_faces(body, mbx.faces())
		_multimesh(root, mesh_pole, mat_pole, spoles, false, 500.0)
		_multimesh(root, mesh_box, mat_lamp, sheads, false, 800.0)
		_multimesh(root, mesh_box, mat_carpaint, pbody, true, 380.0)
		_multimesh(root, mesh_box, mat_carglass, pcab, false, 300.0)
		_multimesh(root, mesh_wheel, mat_dock, pwheel, false, 160.0)
		_multimesh(root, mesh_round, mat_foliage, strees, true, 700.0)
		_multimesh(root, mesh_trunk, mat_trunk, strunks, false, 300.0)
		# pastatai sklypuose
		var blds := MM.new()
		var roofs := MM.new()
		var corners := [Vector2(ox, oz), Vector2(ox + CH, oz), Vector2(ox, oz + CH), Vector2(ox + CH, oz + CH)]
		var umin := 1e9
		var umax := -1e9
		var vmin := 1e9
		var vmax := -1e9
		for q in corners:
			var ddx: float = q.x - cx
			var ddz: float = q.y - cz
			var u: float = ddx * gc + ddz * gs
			var vv: float = -ddx * gs + ddz * gc
			umin = minf(umin, u)
			umax = maxf(umax, u)
			vmin = minf(vmin, vv)
			vmax = maxf(vmax, vv)
		var L2: float = W.SB / 2.0
		var palette := [Color(0.85, 0.82, 0.76), Color(0.72, 0.70, 0.66), Color(0.80, 0.55, 0.42), Color(0.62, 0.66, 0.72), Color(0.90, 0.86, 0.70), Color(0.55, 0.57, 0.60), Color(0.78, 0.74, 0.66)]
		var bi0 := int(floor(maxf(umin, -R) / L2))
		var bi1 := int(floor(minf(umax, R) / L2))
		var bj0 := int(floor(maxf(vmin, -R) / L2))
		var bj1 := int(floor(minf(vmax, R) / L2))
		for bi in range(bi0, bi1 + 1):
			for bj in range(bj0, bj1 + 1):
				var lu := (bi + 0.5) * L2
				var lv := (bj + 0.5) * L2
				var x := cx + lu * gc - lv * gs
				var z := cz + lu * gs + lv * gc
				if W.chunk_of(x, z) != key:
					continue
				var d := Vector2(lu, lv).length()
				if d < 100.0 or d > R:
					continue
				if c["has_depot"]:
					var dpp: Vector2 = c["depot"]
					if absf(lu - dpp.x) < 44.0 and absf(lv - dpp.y) < 30.0:
						continue
				var inner := d < Rs
				var p := 0.78 if inner else 0.34 * pow(1.0 - (d - Rs) / (R - Rs), 1.6)
				if rng.randf() > p:
					continue
				if _road_clear(segs, x, z) < 20.0 or W.is_water(x, z):
					continue
				var centre := 1.0 - d / R
				var mx: float = L2 - W.SHW - 4.0
				var w := minf(mx, 15.0 + rng.randf() * 24.0) if inner else 12.0 + rng.randf() * 16.0
				var dd := minf(mx, 15.0 + rng.randf() * 24.0) if inner else 12.0 + rng.randf() * 16.0
				var capb := 1.0 if c["cap"] else 0.0
				var h := (7.0 + capb * 3.0) + rng.randf() * (8.0 + centre * centre * (40.0 + capb * 55.0))
				var oxl := (rng.randf() - 0.5) * maxf(0.0, mx - w) * 0.9
				var ozl := (rng.randf() - 0.5) * maxf(0.0, mx - dd) * 0.9
				var xx := x + oxl * gc - ozl * gs
				var zz := z + oxl * gs + ozl * gc
				var gy: float = W.th(xx, zz) - 0.3
				var pos := Vector3(xx - ox, gy + h * 0.5, zz - oz)
				var cc: Color = palette[rng.randi() % palette.size()]
				cc.a = rng.randf()
				blds.add(Transform3D(bas * Basis.from_scale(Vector3(w, h, dd)), pos), cc)
				var bs := BoxShape3D.new()
				bs.size = Vector3(w + 0.4, h, dd + 0.4)
				_add_shape(body, bs, Transform3D(bas, pos))
				if h > 13.0:
					for q in 1 + rng.randi() % 3:
						var rw := 2.0 + rng.randf() * 3.0
						var rh := 1.2 + rng.randf() * 2.2
						var lo := Vector3((rng.randf() - 0.5) * (w - rw - 1.0), h * 0.5 + rh * 0.5, (rng.randf() - 0.5) * (dd - rw - 1.0))
						roofs.add(Transform3D(bas * Basis.from_scale(Vector3(rw, rh, rw * (0.7 + rng.randf() * 0.6))), pos + bas * lo), Color.WHITE)
		_multimesh(root, mesh_box, mat_building, blds, true, 2600.0)
		_multimesh(root, mesh_box, mat_concrete, roofs, false, 500.0)


## Juosta tarp a ir b su plotu pv (pusplotis), sekanti reljefą
func _strip(m: MB, a: Vector2, b: Vector2, pv: Vector2, lift: float, ox: float, oz: float, step: float, uvlen: float) -> void:
	var L := a.distance_to(b)
	var n := maxi(1, int(ceil(L / step)))
	for q in n:
		var p0 := a.lerp(b, float(q) / n)
		var p1 := a.lerp(b, float(q + 1) / n)
		var l0: Vector2 = p0 - pv
		var r0: Vector2 = p0 + pv
		var l1: Vector2 = p1 - pv
		var r1: Vector2 = p1 + pv
		var v0 := L * q / n / uvlen
		var v1 := L * (q + 1) / n / uvlen
		m.tri_quad(
			Vector3(l0.x - ox, W.th(l0.x, l0.y) + lift, l0.y - oz),
			Vector3(r0.x - ox, W.th(r0.x, r0.y) + lift, r0.y - oz),
			Vector3(l1.x - ox, W.th(l1.x, l1.y) + lift, l1.y - oz),
			Vector3(r1.x - ox, W.th(r1.x, r1.y) + lift, r1.y - oz),
			Vector2(0, v0 * uvlen), Vector2(1, v0 * uvlen), Vector2(0, v1 * uvlen), Vector2(1, v1 * uvlen))


# ---------------------------------------------------------------- medžiai
func _trees(root: Node3D, body: StaticBody3D, key: Vector2i, ox: float, oz: float, rng: RandomNumberGenerator, segs: Array) -> void:
	var cones := MM.new()
	var rounds := MM.new()
	var trunks := MM.new()
	var cd: Dictionary = W.city_dist(ox + CH * 0.5, oz + CH * 0.5)
	for i in 260:
		var x := ox + rng.randf() * CH
		var z := oz + rng.randf() * CH
		var nz := noise.get_noise_2d(x, z)
		var forest := nz > 0.1
		var keep := rng.randf() < (0.9 if forest else 0.05)
		if not keep:
			continue
		if cd["d"] < 2400.0:
			var c = cd["c"]
			if Vector2(x - c["x"], z - c["z"]).length() < c["R"] * 0.75:
				continue
		var h: float = W.th(x, z)
		if h < 0.8 or h > 330.0 + rng.randf() * 20.0:
			continue
		if W.normal_at(x, z).y < 0.82:
			continue
		if _road_clear(segs, x, z) < 7.0:
			continue
		if W.is_water(x, z):
			continue
		var s := 0.75 + rng.randf() * 0.7
		var conifer := rng.randf() < (0.65 if h > 60.0 else 0.4)
		var base := Vector3(x - ox, h - 0.2, z - oz)
		var g := 0.75 + rng.randf() * 0.35
		var ang := rng.randf() * TAU
		trunks.add(Transform3D(Basis.from_scale(Vector3(s, s, s)), base + Vector3(0, 1.5 * s, 0)), Color.WHITE)
		if conifer:
			cones.add(Transform3D(Basis(Vector3.UP, ang) * Basis.from_scale(Vector3(s, s * (1.0 + rng.randf() * 0.4), s)), base + Vector3(0, (2.2 + 3.5) * s, 0)), Color(0.16 * g, 0.34 * g, 0.18 * g))
		else:
			rounds.add(Transform3D(Basis(Vector3.UP, ang) * Basis.from_scale(Vector3(s, s * 0.9, s)), base + Vector3(0, 4.8 * s, 0)), Color(0.28 * g, 0.48 * g, 0.18 * g))
		_add_shape(body, shape_trunk, Transform3D(Basis.IDENTITY, base + Vector3(0, 2.0, 0)))
	_multimesh(root, mesh_cone, mat_foliage, cones, true, 1300.0)
	_multimesh(root, mesh_round, mat_foliage, rounds, true, 1300.0)
	_multimesh(root, mesh_trunk, mat_trunk, trunks, false, 400.0)


# ---------------------------------------------------------------- kaimai
func _village(root: Node3D, body: StaticBody3D, key: Vector2i, ox: float, oz: float, rng: RandomNumberGenerator, segs: Array) -> void:
	if rng.randf() > 0.45 or not W.edge_chunks.has(key):
		return
	var cd: Dictionary = W.city_dist(ox + CH * 0.5, oz + CH * 0.5)
	if cd["d"] < cd["c"]["R"] + 400.0:
		return
	var cand := []
	for e in W.edge_chunks[key]:
		if W.EK[e] == 1:
			cand.append(e)
	if cand.is_empty():
		return
	var ve: int = cand[rng.randi() % cand.size()]
	var a: int = W.EA[ve]
	var b: int = W.EB[ve]
	var ax: float = W.NX[a]
	var az: float = W.NZ[a]
	var L := Vector2(W.NX[b] - ax, W.NZ[b] - az).length()
	if L < 60.0:
		return
	var dx: float = (W.NX[b] - ax) / L
	var dz: float = (W.NZ[b] - az) / L
	var houses := MM.new()
	var roofs := MM.new()
	var walls := [Color(0.95, 0.93, 0.88), Color(0.92, 0.86, 0.74), Color(0.94, 0.88, 0.62), Color(0.84, 0.89, 0.93), Color(0.91, 0.83, 0.80)]
	var roofc := [Color(0.60, 0.23, 0.17), Color(0.42, 0.23, 0.17), Color(0.29, 0.31, 0.33), Color(0.54, 0.29, 0.17)]
	var n := mini(24, int(L / 24.0))
	for i in n:
		var t := (i + 0.5) / n
		for sd in [1.0, -1.0]:
			if rng.randf() < 0.3:
				continue
			var off: float = W.HW[1] + 12.0 + rng.randf() * 16.0
			var x: float = ax + dx * L * t - dz * off * sd
			var z: float = az + dz * L * t + dx * off * sd
			if W.chunk_of(x, z) != key or W.is_water(x, z) or _road_clear(segs, x, z) < 8.0:
				continue
			var w := 8.0 + rng.randf() * 4.0
			var h := 4.5 + rng.randf() * 2.0
			var d := 8.0 + rng.randf() * 4.0
			var gy: float = W.th(x, z) - 0.3
			var bas := Basis(Vector3.UP, -atan2(dz, dx))
			var pos := Vector3(x - ox, gy + h * 0.5, z - oz)
			houses.add(Transform3D(bas * Basis.from_scale(Vector3(w, h, d)), pos), walls[rng.randi() % walls.size()])
			roofs.add(Transform3D(bas * Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(d * 1.05, w * 0.45, w * 1.1)), pos + Vector3(0, h * 0.5 + w * 0.225, 0)), roofc[rng.randi() % roofc.size()])
			var bs := BoxShape3D.new()
			bs.size = Vector3(w, h, d)
			_add_shape(body, bs, Transform3D(bas, pos))
	_multimesh(root, mesh_box, mat_house, houses, true, 1400.0)
	_multimesh(root, mesh_prism, mat_roof, roofs, true, 1400.0)


# ---------------------------------------------------------------- degalinės
func _stations(root: Node3D, body: StaticBody3D, key: Vector2i, ox: float, oz: float) -> void:
	for s in W.stations:
		if W.chunk_of(s["x"], s["z"]) != key:
			continue
		var g := Node3D.new()
		var y: float = maxf(W.th(s["x"], s["z"]), 0.8)
		g.position = Vector3(s["x"] - ox, y, s["z"] - oz)
		g.rotation.y = -s["ang"]
		root.add_child(g)
		_box(g, Vector3(38, 0.5, 28), Vector3(0, 0.15, 0), mat_concrete)
		_box(g, Vector3(18, 0.8, 11), Vector3(0, 5.8, 0), mat_white)
		_box(g, Vector3(18.2, 0.35, 11.2), Vector3(0, 5.3, 0), mat_green)
		for px in [-7.5, 7.5]:
			for pz in [-4.0, 4.0]:
				_box(g, Vector3(0.5, 5.4, 0.5), Vector3(px, 2.9, pz), mat_white)
		for px in [-3.5, 3.5]:
			_box(g, Vector3(1.2, 1.8, 0.8), Vector3(px, 1.2, 0), mat_green)
		_box(g, Vector3(12, 4.5, 8), Vector3(0, 2.4, 9.5), mat_white)
		_box(g, Vector3(12.2, 0.8, 8.2), Vector3(0, 4.6, 9.5), mat_green)
		var lb := Label3D.new()
		lb.text = tr("DEGALINĖ")
		lb.font_size = 96
		lb.pixel_size = 0.04
		lb.outline_size = 14
		lb.modulate = Color(0.6, 1.0, 0.7)
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.position = Vector3(0, 9.5, 0)
		lb.visibility_range_end = 900.0
		g.add_child(lb)
		# susidūrimai: parduotuvė ir stulpai
		var gb := g.transform.basis
		var sh := BoxShape3D.new()
		sh.size = Vector3(12, 4.5, 8)
		_add_shape(body, sh, Transform3D(gb, g.position + gb * Vector3(0, 2.4, 9.5)))
		var col := BoxShape3D.new()
		col.size = Vector3(0.6, 5.4, 0.6)
		for px in [-7.5, 7.5]:
			for pz in [-4.0, 4.0]:
				_add_shape(body, col, Transform3D(gb, g.position + gb * Vector3(px, 2.9, pz)))
		# aikštelė važiavimui
		var pad := BoxShape3D.new()
		pad.size = Vector3(38, 0.5, 28)
		_add_shape(body, pad, Transform3D(gb, g.position + gb * Vector3(0, 0.15, 0)))


func _sbox(root: Node3D, body: StaticBody3D, size: Vector3, pos: Vector3, bas: Basis, mat: Material, collide := true) -> void:
	var mi := _box(root, size, pos, mat)
	mi.basis = bas
	if collide:
		var bs := BoxShape3D.new()
		bs.size = size
		_add_shape(body, bs, Transform3D(bas, pos))


# ---------------------------------------------------------------- oro uostai
func _airports(root: Node3D, body: StaticBody3D, key: Vector2i, ox: float, oz: float) -> void:
	for a in W.airports:
		if W.chunk_of(a["x"], a["z"]) != key:
			continue
		var d := Vector2(a["dx"], a["dz"])
		var nrm := Vector2(-d.y, d.x)
		var y: float = maxf(W.th(a["x"], a["z"]), 0.8)
		var c := Vector3(a["x"] - ox, y, a["z"] - oz)
		var bas := Basis(Vector3.UP, atan2(d.x, d.y))
		var P := func(along: float, across: float, h: float) -> Vector3:
			return c + Vector3(d.x * along + nrm.x * across, h, d.y * along + nrm.y * across)
		_sbox(root, body, Vector3(60, 0.6, 1900), c + Vector3(0, 0.08, 0), bas, mat_yard_sh)
		var marks := MM.new()
		var lights := MM.new()
		var t := -900.0
		while t < 900.0:
			marks.add(Transform3D(bas * Basis.from_scale(Vector3(0.9, 0.03, 30.0)), P.call(t, 0.0, 0.395)), Color.WHITE)
			for sd in [-1.0, 1.0]:
				lights.add(Transform3D(bas * Basis.from_scale(Vector3(0.4, 0.4, 0.4)), P.call(t, 29.5 * sd, 0.6)), Color.WHITE)
			t += 60.0
		for end in [-1.0, 1.0]:
			for i in 8:
				var off := -21.0 + i * 6.0
				marks.add(Transform3D(bas * Basis.from_scale(Vector3(1.8, 0.03, 40.0)), P.call(end * 900.0 - end * 35.0, off, 0.395)), Color.WHITE)
		_multimesh(root, mesh_box, mat_line_w, marks, false, 1500.0)
		_multimesh(root, mesh_box, mat_lamp, lights, false, 2000.0)
		# perone, terminalas, bokštas
		_sbox(root, body, Vector3(120, 0.6, 520), P.call(0.0, 95.0, 0.08), bas, mat_yard_sh)
		_sbox(root, body, Vector3(46, 16, 300), P.call(0.0, 180.0, 7.6), bas, mat_whouse)
		_sbox(root, body, Vector3(47, 1.2, 301), P.call(0.0, 180.0, 16.0), bas, mat_dock, false)
		_sbox(root, body, Vector3(47, 4.0, 290), P.call(0.0, 180.0, 10.0), bas, mat_carglass, false)
		_sbox(root, body, Vector3(7, 42, 7), P.call(240.0, 150.0, 21.0), bas, mat_concrete)
		_sbox(root, body, Vector3(12, 6, 12), P.call(240.0, 150.0, 44.0), bas, mat_carglass, false)
		_sbox(root, body, Vector3(13, 1, 13), P.call(240.0, 150.0, 47.5), bas, mat_dock, false)
		var lb := Label3D.new()
		lb.text = tr("ORO UOSTAS  ·  ") + str(a["name"]).to_upper()
		lb.font_size = 160
		lb.pixel_size = 0.06
		lb.double_sided = false
		lb.modulate = Color(1, 1, 1)
		lb.position = P.call(0.0, 156.8, 13.0)
		lb.basis = bas * Basis(Vector3.UP, PI * 0.5)
		root.add_child(lb)


# ---------------------------------------------------------------- jūrų uostai
func _ports(root: Node3D, body: StaticBody3D, key: Vector2i, ox: float, oz: float) -> void:
	for pt in W.ports:
		if W.chunk_of(pt["x"], pt["z"]) != key:
			continue
		var wd: Vector2 = W.water_dir(pt["x"], pt["z"])
		var ld := -wd
		var side := Vector2(-wd.y, wd.x)
		var y: float = maxf(W.th(pt["x"], pt["z"]), 0.8)
		var c := Vector3(pt["x"] - ox, y, pt["z"] - oz)
		var bas := Basis(Vector3.UP, atan2(wd.x, wd.y))
		var P := func(fw: float, sd: float, h: float) -> Vector3:
			return c + Vector3(wd.x * fw + side.x * sd, h, wd.y * fw + side.y * sd)
		_sbox(root, body, Vector3(140, 2.0, 70), P.call(0.0, 0.0, -0.4), bas, mat_concrete)
		_sbox(root, body, Vector3(140, 0.6, 4), P.call(35.0, 0.0, 0.7), bas, mat_line_y, false)
		var conts := MM.new()
		var ccols := [Color(0.75, 0.15, 0.1), Color(0.1, 0.35, 0.65), Color(0.15, 0.5, 0.25), Color(0.85, 0.55, 0.1), Color(0.5, 0.5, 0.52), Color(0.95, 0.95, 0.93)]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(pt["id"])
		for row in 4:
			for col in 6:
				var hgt := 1 + rng.randi() % 3
				for lev in hgt:
					var pos: Vector3 = P.call(-10.0 - row * 6.0, -50.0 + col * 14.0, 0.6 + 1.3 + lev * 2.6)
					conts.add(Transform3D(bas * Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(12.0, 2.6, 2.5)), pos), ccols[rng.randi() % ccols.size()])
				var cbs := BoxShape3D.new()
				cbs.size = Vector3(2.5, 2.6 * hgt, 12.0)
				_add_shape(body, cbs, Transform3D(bas, P.call(-10.0 - row * 6.0, -50.0 + col * 14.0, 0.6 + 1.3 * hgt)))
		_multimesh(root, mesh_box, mat_carpaint, conts, true, 1500.0)
		# kranai prie vandens
		for k in 2:
			var sx := -25.0 + k * 50.0
			for lx in [-6.0, 6.0]:
				for lz in [18.0, 30.0]:
					_sbox(root, body, Vector3(1.2, 26, 1.2), P.call(lz, sx + lx, 13.6), bas, mat_line_y)
			_sbox(root, body, Vector3(14, 2.5, 60), P.call(30.0, sx, 27.0), bas, mat_line_y, false)
			_sbox(root, body, Vector3(6, 5, 8), P.call(16.0, sx, 25.0), bas, mat_dock, false)
		# prišvartuotas laivas
		_sbox(root, body, Vector3(110, 9, 20), P.call(52.0, 0.0, 0.5), bas * Basis(Vector3.UP, PI * 0.5), mat_brand, false)
		_sbox(root, body, Vector3(16, 12, 18), P.call(52.0, -40.0, 11.0), bas * Basis(Vector3.UP, PI * 0.5), mat_white, false)
		var lb := Label3D.new()
		lb.text = tr("UOSTAS  ·  ") + str(pt["name"]).to_upper()
		lb.font_size = 140
		lb.pixel_size = 0.05
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.outline_size = 18
		lb.position = P.call(-20.0, 0.0, 22.0)
		lb.visibility_range_end = 1500.0
		root.add_child(lb)


func _cams(root: Node3D, body: StaticBody3D, key: Vector2i, ox: float, oz: float) -> void:
	for cm in W.cams:
		if W.chunk_of(cm["x"], cm["z"]) != key:
			continue
		var g := Node3D.new()
		var y: float = maxf(W.th(cm["x"], cm["z"]), 0.8)
		g.position = Vector3(cm["x"] - ox, y, cm["z"] - oz)
		g.rotation.y = -cm["ang"] + PI * 0.5
		root.add_child(g)
		var pole := _box(g, Vector3(0.18, 4.2, 0.18), Vector3(0, 2.1, 0), mat_pole)
		pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_box(g, Vector3(0.7, 0.55, 1.0), Vector3(0, 4.3, 0), mat_dock)
		_box(g, Vector3(0.72, 0.12, 1.02), Vector3(0, 4.62, 0), mat_line_y)
		_box(g, Vector3(0.4, 0.3, 0.05), Vector3(0, 4.3, 0.52), mat_carglass)
		_box(g, Vector3(0.8, 0.8, 0.05), Vector3(0, 2.6, 0.12), mat_line_y)
		_add_shape(body, shape_pole, Transform3D(Basis.IDENTITY, g.position + Vector3(0, 2.0, 0)))


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
