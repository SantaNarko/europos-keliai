extends Control
## Spidometras su rodykle, pavara, apsukomis ir kuro skale.

var kmh := 0.0
var gear := 1
var rpm := 800.0
var fuel := 1.0
var limit := 0
var ind_l := false
var ind_r := false


func _draw() -> void:
	var c := size * 0.5
	var R := minf(size.x, size.y) * 0.5 - 4.0
	var font := ThemeDB.fallback_font
	draw_circle(c, R + 3.0, Color(0.9, 0.75, 0.4, 0.5))
	draw_circle(c, R, Color(0.04, 0.05, 0.07, 0.88))
	var a0 := deg_to_rad(135.0)
	var a1 := deg_to_rad(405.0)
	var vmax := 140.0
	draw_arc(c, R - 10.0, a0, a1, 64, Color(1, 1, 1, 0.12), 6.0, true)
	var frac := clampf(absf(kmh) / vmax, 0.0, 1.0)
	draw_arc(c, R - 10.0, a0, a0 + (a1 - a0) * frac, 64, Color(1.0, 0.65, 0.2) if absf(kmh) < 95.0 else Color(1.0, 0.3, 0.25), 6.0, true)
	for i in 15:
		var v := i * 10.0
		var ang := a0 + (a1 - a0) * v / vmax
		var dirv := Vector2(cos(ang), sin(ang))
		var major := i % 2 == 0
		draw_line(c + dirv * (R - (24.0 if major else 19.0)), c + dirv * (R - 15.0), Color(1, 1, 1, 0.85 if major else 0.4), 2.5 if major else 1.5, true)
		if major:
			var txt := str(int(v))
			var tp := c + dirv * (R - 40.0) + Vector2(-9.0 if v >= 100.0 else -6.0, 5.0)
			draw_string(font, tp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))
	var na := a0 + (a1 - a0) * frac
	var nd := Vector2(cos(na), sin(na))
	draw_line(c - nd * 12.0, c + nd * (R - 20.0), Color(1.0, 0.35, 0.2), 4.0, true)
	draw_circle(c, 9.0, Color(0.2, 0.22, 0.25))
	var sp := str(int(round(absf(kmh))))
	var fs := 40
	var tw := font.get_string_size(sp, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, c + Vector2(-tw * 0.5, 52.0), sp, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	var g := "R" if kmh < -1.0 else str(gear)
	draw_string(font, c + Vector2(-34.0, 74.0), "km/h  ·  %s" % g, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.65))
	# kuro skalė apačioje
	var fa0 := deg_to_rad(60.0)
	var fa1 := deg_to_rad(120.0)
	draw_arc(c, R - 2.0, fa1, fa0, 24, Color(1, 1, 1, 0.12), 5.0, true)
	draw_arc(c, R - 2.0, fa1, fa1 - (fa1 - fa0) * clampf(fuel, 0.0, 1.0), 24, Color(0.95, 0.76, 0.3) if fuel > 0.15 else Color(1, 0.3, 0.25), 5.0, true)
	# apsukos – maža juosta
	var rw := 70.0
	var rp := c + Vector2(-rw * 0.5, -40.0)
	draw_rect(Rect2(rp, Vector2(rw, 4.0)), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(rp, Vector2(rw * clampf((rpm - 600.0) / 1800.0, 0.0, 1.0), 4.0)), Color(0.4, 0.75, 1.0))
	# greičio ribos ženklas
	if limit > 0:
		var lp := c + Vector2(-R + 6.0, -R + 6.0)
		draw_circle(lp, 21.0, Color(0.85, 0.1, 0.1))
		draw_circle(lp, 16.0, Color.WHITE)
		var lt := str(limit)
		var lw := font.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, lp + Vector2(-lw * 0.5, 5.0), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.BLACK)
	# posūkių rodyklės
	for side in [-1.0, 1.0]:
		var on: bool = ind_l if side < 0.0 else ind_r
		var cpos := c + Vector2(side * 34.0, 22.0)
		var pts := PackedVector2Array([cpos + Vector2(side * 10.0, 0), cpos + Vector2(-side * 4.0, -8.0), cpos + Vector2(-side * 4.0, 8.0)])
		draw_colored_polygon(pts, Color(0.2, 1.0, 0.35) if on else Color(1, 1, 1, 0.12))
