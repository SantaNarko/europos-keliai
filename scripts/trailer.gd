extends Node3D
## Puspriekabė. Juda paskui vilkiką pagal kinematinį modelį (kaip tikra priekaba ant balnio).

const LEN := 10.6           # nuo karaliaus kaiščio iki ašių grupės centro
const MAX_ANGLE := 1.45     # didžiausias „sulenkimas“ (rad)

var main
var axle := Vector2.ZERO    # ašių grupės centras duomenų koordinatėse
var _wheels: Array = []
var _spin := 0.0
var _tail: StandardMaterial3D
var _brake := false
var _il: StandardMaterial3D
var _ir: StandardMaterial3D


func _mat(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _cyl(r: float, h: float, pos: Vector3, rot: Vector3, mat: Material, seg := 16) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = seg
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	add_child(mi)
	return mi


## kind: 0 tentinė, 1 cisterna, 2 šaldytuvas
func build(kind: int, col: Color, company: String) -> void:
	for c in get_children():
		c.queue_free()
	_wheels.clear()
	var dark := _mat(Color(0.07, 0.07, 0.08), 0.6)
	var steel := _mat(Color(0.55, 0.57, 0.6), 0.35, 0.8)
	var chrome := _mat(Color(0.85, 0.86, 0.88), 0.12, 1.0)
	var paint := _mat(col, 0.35, 0.2)
	var white := _mat(Color(0.94, 0.94, 0.93), 0.45)
	_tail = _mat(Color(0.6, 0.02, 0.02), 0.3)
	_tail.emission_enabled = true
	_tail.emission = Color(1, 0.05, 0.02)
	_tail.emission_energy_multiplier = 0.5
	_il = _mat(Color(0.9, 0.5, 0.05), 0.3)
	_il.emission_enabled = true
	_il.emission = Color(1, 0.5, 0.0)
	_il.emission_energy_multiplier = 0.0
	_ir = _il.duplicate()
	var amber := _mat(Color(1, 0.55, 0.1), 0.3)
	amber.emission_enabled = true
	amber.emission = Color(1, 0.5, 0.05)
	amber.emission_energy_multiplier = 0.8
	# rėmas, kojos, apsaugos
	_box(Vector3(1.0, 0.32, 13.0), Vector3(0, 1.1, -5.4), dark)
	for sx in [-1.0, 1.0]:
		_box(Vector3(0.14, 1.0, 0.14), Vector3(0.95 * sx, 0.75, -1.6), steel)
		_box(Vector3(0.35, 0.06, 0.35), Vector3(0.95 * sx, 0.27, -1.6), steel)
		_box(Vector3(0.05, 0.35, 6.2), Vector3(1.2 * sx, 0.85, -5.6), steel)
		_box(Vector3(0.3, 0.15, 0.05), Vector3(1.0 * sx, 1.05, -12.25), _tail)
		_box(Vector3(0.22, 0.15, 0.05), Vector3(0.62 * sx, 1.05, -12.25), _il if sx > 0.0 else _ir)
		for z in [-3.0, -6.0, -9.0]:
			_box(Vector3(0.06, 0.1, 0.1), Vector3(1.29 * sx, 1.15, z), amber)
	_box(Vector3(2.4, 0.18, 0.15), Vector3(0, 0.85, -12.25), steel)
	# kėbulas
	match kind:
		1:
			_cyl(1.25, 12.4, Vector3(0, 2.55, -5.6), Vector3(PI * 0.5, 0, 0), chrome, 28)
			_cyl(1.27, 0.25, Vector3(0, 2.55, 0.55), Vector3(PI * 0.5, 0, 0), steel, 28)
			_cyl(1.27, 0.25, Vector3(0, 2.55, -11.75), Vector3(PI * 0.5, 0, 0), steel, 28)
			_box(Vector3(0.6, 0.12, 11.0), Vector3(0, 3.85, -5.6), steel)
			_box(Vector3(2.56, 0.35, 12.0), Vector3(0, 1.45, -5.6), paint)
		2:
			_box(Vector3(2.55, 2.9, 13.4), Vector3(0, 2.75, -5.3), white)
			_box(Vector3(2.0, 1.4, 0.5), Vector3(0, 3.0, 1.6), dark)
			_box(Vector3(2.57, 0.3, 13.42), Vector3(0, 1.45, -5.3), paint)
			_box(Vector3(2.57, 0.12, 13.42), Vector3(0, 4.12, -5.3), paint)
		_:
			_box(Vector3(2.55, 2.9, 13.4), Vector3(0, 2.75, -5.3), paint)
			_box(Vector3(2.57, 0.18, 13.42), Vector3(0, 4.15, -5.3), steel)
			_box(Vector3(2.57, 0.18, 13.42), Vector3(0, 1.35, -5.3), steel)
			for z in range(0, 13):
				_box(Vector3(2.58, 2.6, 0.06), Vector3(0, 2.75, 1.3 - z * 1.08), steel)
	if kind != 1:
		_box(Vector3(2.5, 2.8, 0.05), Vector3(0, 2.75, -12.02), white if kind == 2 else steel)
		for sx in [-0.62, 0.62]:
			_box(Vector3(0.05, 2.7, 0.06), Vector3(sx, 2.75, -12.06), chrome)
	# įmonės pavadinimas ant šonų
	for sx in [-1.0, 1.0]:
		var lb := Label3D.new()
		lb.text = company
		lb.font_size = 140
		lb.pixel_size = 0.012
		lb.outline_size = 0
		lb.modulate = Color(1, 1, 1) if kind != 2 else Color(0.1, 0.2, 0.4)
		lb.double_sided = false
		lb.position = Vector3(1.32 * sx, 2.9 if kind != 1 else 1.45, -5.6)
		lb.rotation = Vector3(0, PI * 0.5 * sx, 0)
		add_child(lb)
	# ratai: 3 ašys
	var tire := _mat(Color(0.06, 0.06, 0.06), 0.9)
	for az in [-LEN - 1.3, -LEN, -LEN + 1.3]:
		for sx in [-1.0, 1.0]:
			var w := Node3D.new()
			w.position = Vector3(0.95 * sx, 0.5, az)
			add_child(w)
			var t := CylinderMesh.new()
			t.top_radius = 0.5
			t.bottom_radius = 0.5
			t.height = 0.6
			t.radial_segments = 16
			var mi := MeshInstance3D.new()
			mi.mesh = t
			mi.material_override = tire
			mi.rotation = Vector3(0, 0, PI * 0.5)
			w.add_child(mi)
			var r := CylinderMesh.new()
			r.top_radius = 0.28
			r.bottom_radius = 0.28
			r.height = 0.62
			r.radial_segments = 10
			var rm := MeshInstance3D.new()
			rm.mesh = r
			rm.material_override = steel
			rm.rotation = Vector3(0, 0, PI * 0.5)
			w.add_child(rm)
			_wheels.append(w)
		_box(Vector3(2.6, 0.08, 1.1), Vector3(0, 1.08, az), dark)


## Prikabinti už vilkiko: hitch – balnio taškas, fwd – vilkiko kryptis (duomenų koord.)
func attach(hitch: Vector2, fwd: Vector2) -> void:
	axle = hitch - fwd.normalized() * LEN
	visible = true


func set_ind(l: bool, r: bool) -> void:
	if _il == null:
		return
	_il.emission_energy_multiplier = 3.0 if l else 0.0
	_ir.emission_energy_multiplier = 3.0 if r else 0.0


func update_pose(hitch: Vector2, truck_fwd: Vector2, braking: bool) -> void:
	var d := hitch - axle
	var L := d.length()
	if L < 0.001:
		return
	var dir := d / L
	# sulenkimo riba
	var tf := truck_fwd.normalized()
	var ang := dir.angle_to(tf)
	if absf(ang) > MAX_ANGLE:
		dir = tf.rotated(-signf(ang) * MAX_ANGLE)
	var old := axle
	axle = hitch - dir * LEN
	_spin += old.distance_to(axle) / 0.5 * (1.0 if (axle - old).dot(dir) >= 0.0 else -1.0)
	for w in _wheels:
		w.rotation.x = _spin
	var o: Vector2 = main.origin
	var hy: float = main.ground_at(hitch.x, hitch.y)
	var ay: float = main.ground_at(axle.x, axle.y)
	var ph := Vector3(hitch.x - o.x, hy, hitch.y - o.y)
	var pa := Vector3(axle.x - o.x, ay, axle.y - o.y)
	var fwd3 := (ph - pa).normalized()
	global_transform = Transform3D(Basis.looking_at(-fwd3, Vector3.UP), ph)
	if braking != _brake:
		_brake = braking
		_tail.emission_energy_multiplier = 3.0 if braking else 0.5
