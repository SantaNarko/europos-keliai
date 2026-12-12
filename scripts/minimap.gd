extends Control
## Apvalus žemėlapis: keliai, jūra, miestai, degalinės, maršrutas. Kryptis – į viršų.

var main
var mpp := 5.0      # metrai viename pikselyje


func _inside(p: Vector2, c: Vector2, r: float) -> bool:
	return p.distance_to(c) <= r


func _clip_line(a: Vector2, b: Vector2, c: Vector2, r: float, col: Color, w: float) -> void:
	var ia := _inside(a, c, r)
	var ib := _inside(b, c, r)
	if not ia and not ib:
		return
	if ia and not ib:
		var t := Geometry2D.segment_intersects_circle(a, b, c, r)
		if t >= 0.0:
			b = a.lerp(b, t)
	elif ib and not ia:
		var t2 := Geometry2D.segment_intersects_circle(b, a, c, r)
		if t2 >= 0.0:
			a = b.lerp(a, t2)
	draw_line(a, b, col, w, true)


func _draw() -> void:
	if main == null or not main.started:
		return
	var W = main.W
	var c := size * 0.5
	var R := minf(size.x, size.y) * 0.5 - 2.0
	draw_circle(c, R + 2.0, Color(0.05, 0.06, 0.08, 0.9))
	draw_circle(c, R, Color(0.36, 0.47, 0.30, 0.95))
	var p: Vector2 = main.player_data_pos()
	var a: float = main.player_heading()
	var rot := -PI * 0.5 - a
	var cs := cos(rot)
	var sn := sin(rot)
	var reach := R * mpp
	var font := ThemeDB.fallback_font
	# jūra ir ežerai (grubus tinklelis)
	var g := 14
	var cell := 2.0 * R / g
	for i in g:
		for j in g:
			var sp := Vector2(c.x - R + (i + 0.5) * cell, c.y - R + (j + 0.5) * cell)
			if sp.distance_to(c) > R:
				continue
			var d := (sp - c) * mpp
			var wx := p.x + d.x * cs + d.y * sn
			var wz := p.y - d.x * sn + d.y * cs
			if W.th(wx, wz) < 0.3:
				draw_rect(Rect2(sp - Vector2(cell, cell) * 0.5, Vector2(cell + 1, cell + 1)), Color(0.27, 0.47, 0.66, 0.95))
	# keliai
	var minor := []
	var major := []
	for e in W.edges_near(p.x, p.y, reach):
		var a1 := Vector2(W.NX[W.EA[e]], W.NZ[W.EA[e]]) - p
		var b1 := Vector2(W.NX[W.EB[e]], W.NZ[W.EB[e]]) - p
		var s1 := c + Vector2(a1.x * cs - a1.y * sn, a1.x * sn + a1.y * cs) / mpp
		var s2 := c + Vector2(b1.x * cs - b1.y * sn, b1.x * sn + b1.y * cs) / mpp
		if W.EK[e] == 0:
			major.append([s1, s2])
		else:
			minor.append([s1, s2])
	for l in minor:
		_clip_line(l[0], l[1], c, R, Color(0.93, 0.92, 0.86), 3.0)
	for l in major:
		_clip_line(l[0], l[1], c, R, Color(0.98, 0.72, 0.30), 4.5)
	# maršrutas
	var rt: PackedVector2Array = main.route
	if rt.size() > 1:
		var prev := Vector2.ZERO
		var have := false
		for q in rt:
			var d2 := q - p
			if d2.length() > reach * 3.0:
				have = false
				continue
			var s := c + Vector2(d2.x * cs - d2.y * sn, d2.x * sn + d2.y * cs) / mpp
			if have:
				_clip_line(prev, s, c, R, Color(0.2, 0.62, 1.0), 5.0)
			prev = s
			have = true
	# degalinės
	for st in W.stations:
		var d3 := Vector2(st["x"], st["z"]) - p
		if d3.length() > reach:
			continue
		var s3 := c + Vector2(d3.x * cs - d3.y * sn, d3.x * sn + d3.y * cs) / mpp
		draw_circle(s3, 6.0, Color(0.1, 0.55, 0.25))
		draw_string(font, s3 + Vector2(-4, 4), "D", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
	# miestai
	var target: Dictionary = main.job_target()
	for ct in W.cities:
		var d4 := Vector2(ct["x"], ct["z"]) - p
		var s4 := c + Vector2(d4.x * cs - d4.y * sn, d4.x * sn + d4.y * cs) / mpp
		var is_t: bool = not target.is_empty() and target["id"] == ct["id"]
		if d4.length() <= reach:
			draw_circle(s4, 7.0, Color(1.0, 0.8, 0.2) if not is_t else Color(0.2, 0.62, 1.0))
			draw_string(font, s4 + Vector2(9, 5), ct["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		elif is_t:
			var dir := (s4 - c).normalized()
			var tip := c + dir * (R - 4.0)
			var side := Vector2(-dir.y, dir.x)
			draw_colored_polygon(PackedVector2Array([tip, tip - dir * 16.0 + side * 9.0, tip - dir * 16.0 - side * 9.0]), Color(0.2, 0.62, 1.0))
	# šiaurė
	var nd := Vector2(0.0 * cs - (-1.0) * sn, 0.0 * sn + (-1.0) * cs)
	var np := c + nd * (R - 12.0)
	draw_circle(np, 10.0, Color(0.05, 0.06, 0.08, 0.9))
	draw_string(font, np + Vector2(-5, 5), tr("Š"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	# žaidėjas
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11), c + Vector2(8, 9), c + Vector2(0, 4), c + Vector2(-8, 9)]), Color(0.9, 0.2, 0.15))
	draw_arc(c, R, 0.0, TAU, 72, Color(0.9, 0.75, 0.4, 0.8), 2.5, true)
