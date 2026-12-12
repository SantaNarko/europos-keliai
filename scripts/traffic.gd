extends Node3D
## Eismas: automobiliai, furgonai, sunkvežimiai ir autobusai važiuoja keliais dešine puse.

const MAXC := 20
var max_cars := 14
const DESPAWN := 1700.0

var main
var W
var cars: Array = []
var _spawn_t := 0.0
var _paints: Array = []
var _dark: StandardMaterial3D
var _glass: StandardMaterial3D
var _tire: StandardMaterial3D
var _head: StandardMaterial3D
var _tail: StandardMaterial3D
var _white: StandardMaterial3D
var _rng := RandomNumberGenerator.new()


func setup(m) -> void:
	main = m
	W = m.W
	_rng.randomize()
	for c in [Color(0.85, 0.85, 0.86), Color(0.12, 0.12, 0.13), Color(0.70, 0.12, 0.10), Color(0.12, 0.30, 0.66),
			Color(0.92, 0.92, 0.90), Color(0.42, 0.44, 0.46), Color(0.16, 0.45, 0.24), Color(0.80, 0.62, 0.10), Color(0.35, 0.20, 0.45)]:
		var pm := StandardMaterial3D.new()
		pm.albedo_color = c
		pm.metallic = 0.4
		pm.roughness = 0.3
		_paints.append(pm)
	_dark = _m(Color(0.06, 0.06, 0.07), 0.7)
	_glass = _m(Color(0.05, 0.08, 0.11), 0.08)
	_glass.metallic = 0.5
	_tire = _m(Color(0.05, 0.05, 0.05), 0.9)
	_white = _m(Color(0.93, 0.93, 0.92), 0.5)
	_head = _m(Color(1, 1, 0.9), 0.2)
	_head.emission_enabled = true
	_head.emission = Color(1, 0.95, 0.8)
	_head.emission_energy_multiplier = 0.4
	_tail = _m(Color(0.6, 0.02, 0.02), 0.3)
	_tail.emission_enabled = true
	_tail.emission = Color(1, 0.05, 0.02)
	_tail.emission_energy_multiplier = 0.6


func set_night(v: float) -> void:
	_head.emission_energy_multiplier = 0.4 + v * 4.0
	_tail.emission_energy_multiplier = 0.6 + v * 1.6


func _m(c: Color, r: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = r
	return m


func _box(p: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	p.add_child(mi)


func _wheel(p: Node3D, r: float, pos: Vector3) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.3
	cm.radial_segments = 12
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = _tire
	mi.position = pos
	mi.rotation = Vector3(0, 0, PI * 0.5)
	p.add_child(mi)


## Sukuria transporto priemonę. Grąžina [kūnas, ilgis]
func _make(kind: int) -> Array:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = true
	var paint: StandardMaterial3D = _paints[_rng.randi() % _paints.size()]
	var size := Vector3.ONE
	match kind:
		0:  # lengvasis
			size = Vector3(1.8, 1.4, 4.5)
			_box(body, Vector3(1.8, 0.7, 4.5), Vector3(0, 0.7, 0), paint)
			_box(body, Vector3(1.6, 0.6, 2.3), Vector3(0, 1.32, -0.25), _glass)
			_box(body, Vector3(1.62, 0.08, 2.0), Vector3(0, 1.64, -0.3), paint)
			for sx in [-1.0, 1.0]:
				_wheel(body, 0.33, Vector3(0.82 * sx, 0.33, 1.45))
				_wheel(body, 0.33, Vector3(0.82 * sx, 0.33, -1.45))
				_box(body, Vector3(0.35, 0.12, 0.05), Vector3(0.6 * sx, 0.8, 2.26), _head)
				_box(body, Vector3(0.35, 0.12, 0.05), Vector3(0.6 * sx, 0.85, -2.26), _tail)
		1:  # furgonas
			size = Vector3(2.0, 2.5, 5.6)
			_box(body, Vector3(2.0, 2.0, 5.0), Vector3(0, 1.4, -0.3), paint if _rng.randf() < 0.5 else _white)
			_box(body, Vector3(1.96, 0.9, 1.2), Vector3(0, 0.85, 2.6), paint)
			_box(body, Vector3(1.9, 0.75, 0.06), Vector3(0, 1.75, 2.22), _glass)
			for sx in [-1.0, 1.0]:
				_wheel(body, 0.36, Vector3(0.9 * sx, 0.36, 1.9))
				_wheel(body, 0.36, Vector3(0.9 * sx, 0.36, -1.9))
				_box(body, Vector3(0.3, 0.15, 0.05), Vector3(0.7 * sx, 0.9, 3.22), _head)
				_box(body, Vector3(0.2, 0.3, 0.05), Vector3(0.85 * sx, 0.9, -2.82), _tail)
		2:  # sunkvežimis su puspriekabe
			size = Vector3(2.5, 3.9, 16.0)
			_box(body, Vector3(2.5, 2.6, 2.3), Vector3(0, 2.0, 6.7), paint)
			_box(body, Vector3(2.3, 0.9, 0.06), Vector3(0, 2.45, 7.86), _glass)
			_box(body, Vector3(2.55, 2.9, 13.4), Vector3(0, 2.75, -1.4), _white if _rng.randf() < 0.6 else paint)
			_box(body, Vector3(1.1, 0.35, 15.5), Vector3(0, 0.75, 0), _dark)
			for sx in [-1.0, 1.0]:
				for z in [6.4, 3.6, 2.3, -5.6, -6.9, -8.2]:
					_wheel(body, 0.52, Vector3(0.95 * sx, 0.52, z))
				_box(body, Vector3(0.4, 0.2, 0.05), Vector3(0.85 * sx, 1.0, 7.88), _head)
				_box(body, Vector3(0.3, 0.18, 0.05), Vector3(1.0 * sx, 1.0, -8.12), _tail)
		_:  # autobusas
			size = Vector3(2.55, 3.2, 12.2)
			_box(body, Vector3(2.55, 2.4, 12.2), Vector3(0, 1.75, 0), paint)
			_box(body, Vector3(2.58, 1.0, 10.8), Vector3(0, 2.1, -0.3), _glass)
			_box(body, Vector3(2.3, 1.4, 0.06), Vector3(0, 2.0, 6.11), _glass)
			_box(body, Vector3(2.5, 0.3, 12.0), Vector3(0, 3.05, 0), _white)
			for sx in [-1.0, 1.0]:
				_wheel(body, 0.5, Vector3(1.0 * sx, 0.5, 4.2))
				_wheel(body, 0.5, Vector3(1.0 * sx, 0.5, -3.6))
				_box(body, Vector3(0.4, 0.2, 0.05), Vector3(0.85 * sx, 0.9, 6.12), _head)
				_box(body, Vector3(0.3, 0.3, 0.05), Vector3(1.0 * sx, 1.0, -6.12), _tail)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = Vector3(0, size.y * 0.5 + 0.2, 0)
	body.add_child(cs)
	return [body, size.z]


func _physics_process(dt: float) -> void:
	if main == null or not main.started:
		return
	var pp: Vector2 = main.player_data_pos()
	_spawn_t -= dt
	if _spawn_t <= 0.0:
		_spawn_t = 0.6
		_manage(pp)
	for c in cars:
		_drive(c, dt, pp)


func _manage(pp: Vector2) -> void:
	for i in range(cars.size() - 1, -1, -1):
		var c: Dictionary = cars[i]
		if c["p"].distance_to(pp) > DESPAWN:
			c["node"].queue_free()
			cars.remove_at(i)
	if cars.size() >= max_cars:
		return
	var edges: Array = W.edges_near(pp.x, pp.y, 1100.0)
	if edges.is_empty():
		return
	for attempt in 6:
		var e: int = edges[_rng.randi() % edges.size()]
		var A := Vector2(W.NX[W.EA[e]], W.NZ[W.EA[e]])
		var B := Vector2(W.NX[W.EB[e]], W.NZ[W.EB[e]])
		var L := A.distance_to(B)
		if L < 20.0:
			continue
		var s := _rng.randf() * L
		var fwd := _rng.randf() < 0.5
		var pos := A.lerp(B, s / L) if fwd else B.lerp(A, s / L)
		var dd := pos.distance_to(pp)
		if dd < 220.0 or dd > 1150.0:
			continue
		var r := _rng.randf()
		var kind := 0 if r < 0.55 else (1 if r < 0.72 else (2 if r < 0.92 else 3))
		var dd0 := (B - A).normalized() * (1.0 if fwd else -1.0)
		var lp := _lane_pt(e, fwd, s)
		for o in cars:
			if o["p"].distance_to(lp) < 30.0:
				return
		var made := _make(kind)
		add_child(made[0])
		cars.append({"node": made[0], "len": made[1], "e": e, "fwd": fwd, "s": s, "v": 12.0, "p": lp, "dir": dd0, "kind": kind, "init": true, "ne": -1, "nf": true, "turn": 1.0})
		return


func _ends(e: int, fwd: bool) -> Array:
	var a: int = W.EA[e] if fwd else W.EB[e]
	var b: int = W.EB[e] if fwd else W.EA[e]
	return [a, b]


## Taškas eismo juostoje (dešinė pusė) briaunoje e, atstumu s nuo pradžios
func _lane_pt(e: int, fwd: bool, s: float) -> Vector2:
	var ab := _ends(e, fwd)
	var A := Vector2(W.NX[ab[0]], W.NZ[ab[0]])
	var B := Vector2(W.NX[ab[1]], W.NZ[ab[1]])
	var L := maxf(A.distance_to(B), 0.01)
	var d := (B - A) / L
	var lane := 3.7 if W.EK[e] == 0 else 2.6
	return A + d * s + Vector2(-d.y, d.x) * lane


func _elen(e: int) -> float:
	return Vector2(W.NX[W.EB[e]] - W.NX[W.EA[e]], W.NZ[W.EB[e]] - W.NZ[W.EA[e]]).length()


func _pick_next(c: Dictionary) -> void:
	var e: int = c["e"]
	var ab := _ends(e, c["fwd"])
	var b: int = ab[1]
	var opts := []
	for pr in W.ADJ[b]:
		if pr[1] != e:
			opts.append(pr)
	if opts.is_empty():
		c["ne"] = e
		c["nf"] = not c["fwd"]
	else:
		var nx: Array = opts[_rng.randi() % opts.size()]
		c["ne"] = nx[1]
		c["nf"] = W.EA[nx[1]] == b
	# posūkio kampas – kiek reikia sulėtinti
	var d1 := (_lane_pt(e, c["fwd"], _elen(e)) - _lane_pt(e, c["fwd"], 0.0)).normalized()
	var d2 := (_lane_pt(c["ne"], c["nf"], _elen(c["ne"])) - _lane_pt(c["ne"], c["nf"], 0.0)).normalized()
	c["turn"] = d1.dot(d2)


func _drive(c: Dictionary, dt: float, pp: Vector2) -> void:
	var e: int = c["e"]
	var fwd: bool = c["fwd"]
	var L := maxf(_elen(e), 0.01)
	var r := minf(11.0, L * 0.45)
	var s: float = c["s"]
	if c["ne"] < 0 and s > L - r - 30.0:
		_pick_next(c)
	var here: Vector2 = c["p"]
	var dir: Vector2 = c["dir"]
	var k: int = W.EK[e]
	# greičio riba
	var vt := 24.0 if k == 0 else 17.0
	if c["kind"] >= 2:
		vt = minf(vt, 22.0)
	c["ct"] = c.get("ct", 0.0) - dt
	if c["ct"] <= 0.0:
		c["ct"] = 1.0
		var cd: Dictionary = W.city_dist(here.x, here.y)
		c["slow"] = cd["d"] < cd["c"]["Rs"] + 150.0
	if c.get("slow", false):
		vt = 13.0
	if c["ne"] >= 0 and s > L - r - 25.0:
		var tr: float = c["turn"]
		if tr < 0.9:
			vt = minf(vt, lerpf(4.0, 12.0, clampf((tr + 1.0) / 1.9, 0.0, 1.0)))
	# šviesoforas mazgo gale
	var ab0 := _ends(e, fwd)
	var bn: int = ab0[1]
	if W.tl.has(bn) and s < L - r - 1.0 and s > L - r - 50.0:
		var din := (Vector2(W.NX[bn], W.NZ[bn]) - Vector2(W.NX[ab0[0]], W.NZ[ab0[0]])).normalized()
		var stt: int = W.tl_state(W.tl_group(bn, din), main.tl_t)
		if stt != 2:
			var stop_gap := (L - r - 2.0) - s
			if stt == 0 or stop_gap > 10.0:
				vt = minf(vt, maxf(0.0, (stop_gap - 1.0) * 0.55))
	# kliūtys priekyje: kitos mašinos ir žaidėjas
	var right := Vector2(-dir.y, dir.x)
	var gap := 1e9
	for o in cars:
		if is_same(o, c):
			continue
		var rel: Vector2 = o["p"] - here
		var f := rel.dot(dir)
		if f > 0.0 and f < 60.0 and absf(rel.dot(right)) < 2.4:
			var odir: Vector2 = o["dir"]
			if odir.dot(dir) > -0.3:
				gap = minf(gap, f - (o["len"] + c["len"]) * 0.5)
	var relp := pp - here
	var fp := relp.dot(dir)
	if fp > 0.0 and absf(relp.dot(right)) < 3.4:
		gap = minf(gap, fp - c["len"] * 0.5 - 9.0)
	if gap < 50.0:
		vt = minf(vt, maxf(0.0, (gap - 5.0) * 0.55))
	var v: float = c["v"]
	v = move_toward(v, vt, dt * (2.0 if vt > v else 6.5))
	c["v"] = v
	s += v * dt
	var pos: Vector2
	if c["ne"] < 0 or s < L - r:
		pos = _lane_pt(e, fwd, minf(s, L))
	else:
		var ne: int = c["ne"]
		var nf: bool = c["nf"]
		var L2 := maxf(_elen(ne), 0.01)
		var r2 := minf(11.0, L2 * 0.45)
		var u := (s - (L - r)) / (r + r2)
		if u >= 1.0:
			c["e"] = ne
			c["fwd"] = nf
			s = r2 + (u - 1.0) * (r + r2)
			c["ne"] = -1
			pos = _lane_pt(ne, nf, minf(s, L2))
		else:
			var p0 := _lane_pt(e, fwd, L - r)
			var p2 := _lane_pt(ne, nf, r2)
			var p1 := (_lane_pt(e, fwd, L) + _lane_pt(ne, nf, 0.0)) * 0.5
			var iu := 1.0 - u
			pos = p0 * iu * iu + p1 * 2.0 * iu * u + p2 * u * u
	c["s"] = s
	var mv := pos - here
	if mv.length() > 0.02:
		var nd := mv.normalized()
		c["dir"] = dir.slerp(nd, minf(1.0, dt * 10.0)) if not c["init"] else nd
	c["p"] = pos
	var yaw := atan2(c["dir"].x, c["dir"].y)
	c["init"] = false
	var o2: Vector2 = main.origin
	var y: float = W.ry(pos.x, pos.y)
	var node: AnimatableBody3D = c["node"]
	node.global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(pos.x - o2.x, y, pos.y - o2.y))


func clear_all() -> void:
	for c in cars:
		c["node"].queue_free()
	cars.clear()
