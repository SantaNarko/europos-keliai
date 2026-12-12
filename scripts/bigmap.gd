extends Control
## Didelis Europos žemėlapis (M). Ratukas – mastelis, tempimas pele – judinti.

var main
var zoom := 0.01            # pikseliai metrui
var center := Vector2.ZERO
var _tex: ImageTexture
var _drag := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func open() -> void:
	if _tex == null:
		_make_texture()
	center = main.player_data_pos()
	visible = true
	queue_redraw()


func _make_texture() -> void:
	var W = main.W
	var img := Image.create(W.TW, W.THh, false, Image.FORMAT_RGB8)
	for j in W.THh:
		for i in W.TW:
			var h: float = W.TB[j * W.TW + i]
			var c: Color
			if h < 0.0:
				c = Color(0.23, 0.42, 0.62).lerp(Color(0.16, 0.30, 0.50), clampf(-h / 6.0, 0.0, 1.0))
			elif h < 60.0:
				c = Color(0.55, 0.68, 0.45).lerp(Color(0.62, 0.70, 0.48), h / 60.0)
			elif h < 200.0:
				c = Color(0.62, 0.70, 0.48).lerp(Color(0.72, 0.66, 0.50), (h - 60.0) / 140.0)
			else:
				c = Color(0.72, 0.66, 0.50).lerp(Color(0.95, 0.95, 0.96), clampf((h - 200.0) / 250.0, 0.0, 1.0))
			img.set_pixel(i, j, c)
	_tex = ImageTexture.create_from_image(img)


func _to_screen(p: Vector2) -> Vector2:
	return (p - center) * zoom + size * 0.5


func _draw() -> void:
	if main == null or not main.started:
		return
	var W = main.W
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.30, 0.50))
	if _tex != null:
		var tl := _to_screen(Vector2(W.TX0, W.TZ0))
		draw_texture_rect(_tex, Rect2(tl, Vector2(W.TW * W.TC, W.THh * W.TC) * zoom), false)
	var font := ThemeDB.fallback_font
	# ežerai
	for l in W.lakes:
		var poly: PackedVector2Array = l["poly"]
		var bb: Rect2 = l["bb"]
		var sb := Rect2(_to_screen(bb.position), bb.size * zoom)
		if not sb.intersects(Rect2(Vector2.ZERO, size)) or sb.size.x < 2.0:
			continue
		var sp := PackedVector2Array()
		for p in poly:
			sp.append(_to_screen(p))
		var tri := Geometry2D.triangulate_polygon(sp)
		if not tri.is_empty():
			draw_polygon(sp, PackedColorArray([Color(0.23, 0.42, 0.62)]))
	# keliai
	var view := Rect2(center - size * 0.5 / zoom, size / zoom).grow(200.0)
	var minor_w := 1.0 if zoom < 0.02 else 2.0
	for pass_k in [1, 0]:
		if pass_k == 1 and zoom < 0.004:
			continue
		var col := Color(0.97, 0.96, 0.92, 0.85) if pass_k == 1 else Color(0.98, 0.62, 0.22)
		var w := minor_w if pass_k == 1 else minor_w + 1.5
		for e in W.EA.size():
			if W.EK[e] != pass_k:
				continue
			var a := Vector2(W.NX[W.EA[e]], W.NZ[W.EA[e]])
			if not view.has_point(a):
				var b0 := Vector2(W.NX[W.EB[e]], W.NZ[W.EB[e]])
				if not view.has_point(b0):
					continue
			var b := Vector2(W.NX[W.EB[e]], W.NZ[W.EB[e]])
			draw_line(_to_screen(a), _to_screen(b), col, w)
	# maršrutas
	var rt: PackedVector2Array = main.route
	if rt.size() > 1:
		var pts := PackedVector2Array()
		for q in rt:
			pts.append(_to_screen(q))
		draw_polyline(pts, Color(0.2, 0.62, 1.0), 4.0, true)
	# degalinės
	if zoom > 0.03:
		for st in W.stations:
			var s := _to_screen(Vector2(st["x"], st["z"]))
			if Rect2(Vector2.ZERO, size).has_point(s):
				draw_circle(s, 5.0, Color(0.1, 0.55, 0.25))
	# miestai
	var target: Dictionary = main.job_target()
	for c in W.cities:
		var s := _to_screen(Vector2(c["x"], c["z"]))
		if not Rect2(Vector2.ZERO, size).grow(40).has_point(s):
			continue
		var is_t: bool = not target.is_empty() and target["id"] == c["id"]
		var r := 6.0 if c["cap"] else 4.5
		draw_circle(s, r + 1.5, Color(0.1, 0.1, 0.1))
		draw_circle(s, r, Color(0.2, 0.62, 1.0) if is_t else (Color(1, 0.85, 0.3) if c["cap"] else Color.WHITE))
		if c["cap"] or zoom > 0.008 or is_t:
			var fs := 15 if c["cap"] else 13
			draw_string_outline(font, s + Vector2(8, -6), c["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.7))
			draw_string(font, s + Vector2(8, -6), c["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	# žaidėjas
	var pp := _to_screen(main.player_data_pos())
	var a: float = main.player_heading()
	var fwd := Vector2(cos(a), sin(a))
	var side := Vector2(-fwd.y, fwd.x)
	draw_colored_polygon(PackedVector2Array([pp + fwd * 13.0, pp - fwd * 8.0 + side * 8.0, pp - fwd * 4.0, pp - fwd * 8.0 - side * 8.0]), Color(0.95, 0.2, 0.15))
	draw_string_outline(font, Vector2(20, size.y - 24), tr("M – uždaryti   ·   ratukas – mastelis   ·   tempk pele – judinti"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0, 0, 0, 0.7))
	draw_string(font, Vector2(20, size.y - 24), tr("M – uždaryti   ·   ratukas – mastelis   ·   tempk pele – judinti"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_drag = mb.pressed
		elif mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var f := 1.2 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2
			var before := center + (mb.position - size * 0.5) / zoom
			zoom = clampf(zoom * f, 0.0015, 0.2)
			center = before - (mb.position - size * 0.5) / zoom
			queue_redraw()
	elif event is InputEventMouseMotion and _drag:
		var mm := event as InputEventMouseMotion
		center -= mm.relative / zoom
		queue_redraw()
