extends RefCounted
## Europos žemėlapio duomenys: reljefas, keliai, miestai, ežerai, maršrutai.

var HW := [7.5, 5.2]          # kelio pusplotis: greitkelis, kelias
var SCALE := 35.0             # 1 žaidimo metras = 35 tikrų metrų
var CH := 500.0                 # gabalo (chunk) dydis metrais
var SB := 96.0                # miesto kvartalo dydis
var SHW := 6.0                # gatvės pusplotis

var NX := PackedFloat32Array()
var NZ := PackedFloat32Array()
var EA := PackedInt32Array()
var EB := PackedInt32Array()
var EK := PackedInt32Array()
var ADJ: Array = []             # ADJ[n] = [[kaimynas, briauna], ...]
var cities: Array = []          # Dictionary sąrašas
var city_by_id := {}
var stations: Array = []        # degalinės: {x, z, ang}
var cams: Array = []            # greičio kameros: {x, z, ang, id}
var station_chunks := {}
var lake_chunks := {}
var airports: Array = []
var ports: Array = []
var tl := {}                    # šviesoforų mazgai: mazgas -> miesto tinklelio kampas
var tl_chunks := {}
var cam_chunks := {}
var TB := PackedFloat32Array()
var TW := 0
var THh := 0
var TC := 200.0
var TX0 := 0.0
var TZ0 := 0.0
var lakes: Array = []           # {poly: PackedVector2Array, lv: float, bb: Rect2}
var edge_chunks := {}           # Vector2i -> Array briaunų


func load_data(path: String) -> bool:
	var txt := FileAccess.get_file_as_string(path)
	if txt.is_empty():
		push_error(tr("Nerastas duomenų failas: ") + path)
		return false
	var d = JSON.parse_string(txt)
	if typeof(d) != TYPE_DICTIONARY:
		push_error(tr("Blogas duomenų failas"))
		return false
	var nodes: Array = d["nodes"]
	var nn := nodes.size() / 2
	NX.resize(nn)
	NZ.resize(nn)
	for i in nn:
		NX[i] = nodes[2 * i]
		NZ[i] = nodes[2 * i + 1]
	ADJ.resize(nn)
	for i in nn:
		ADJ[i] = []
	var edges: Array = d["edges"]
	var ne := edges.size() / 3
	EA.resize(ne)
	EB.resize(ne)
	EK.resize(ne)
	for i in ne:
		var a := int(edges[3 * i])
		var b := int(edges[3 * i + 1])
		EA[i] = a
		EB[i] = b
		EK[i] = clampi(int(edges[3 * i + 2]), 0, 1)
		ADJ[a].append([b, i])
		ADJ[b].append([a, i])
	# reljefas
	var t: Dictionary = d["terrain"]
	TW = int(t["w"])
	THh = int(t["h"])
	TC = float(t["c"])
	TX0 = float(t["x0"])
	TZ0 = float(t["z0"])
	var raw := Marshalls.base64_to_raw(t["b64"])
	TB.resize(TW * THh)
	for i in TW * THh:
		TB[i] = raw.decode_s16(i * 2) * 0.1
	# miestai
	for c in d["cities"]:
		var node := int(c[4])
		var city := {
			"i": cities.size(), "id": str(c[0]), "name": str(c[1]), "country": str(c[2]),
			"cap": int(c[3]) == 1, "node": node, "x": NX[node], "z": NZ[node],
		}
		var ga := 0.0
		if ADJ[node].size() > 0:
			var o: int = ADJ[node][0][0]
			ga = atan2(NZ[o] - NZ[node], NX[o] - NX[node])
		city["ga"] = ga
		city["gc"] = cos(ga)
		city["gs"] = sin(ga)
		city["R"] = 1300.0 if city["cap"] else 850.0
		city["Rs"] = (520.0 if city["cap"] else 380.0) * 0.86
		city["y"] = th(NX[node], NZ[node])
		cities.append(city)
		city_by_id[city["id"]] = city
	# oro uostai ir jūrų uostai
	for a in d["airports"]:
		var ang := float(a[3])
		var aid := str(a[0])
		var nm: String = city_by_id[aid]["name"] if city_by_id.has(aid) else aid.capitalize()
		airports.append({"id": aid, "name": nm, "x": float(a[1]), "z": float(a[2]), "a": ang, "dx": cos(ang), "dz": sin(ang), "L": 1900.0})
	for pt in d["ports"]:
		var pid := str(pt[0])
		var pn: String = city_by_id[pid]["name"] if city_by_id.has(pid) else pid.capitalize()
		ports.append({"id": pid, "name": pn, "x": float(pt[1]), "z": float(pt[2])})
	# ežerai
	var lv: Array = d["lakeLv"]
	var li := 0
	for ring in d["lakes"]:
		var poly := PackedVector2Array()
		var r: Array = ring
		for k in range(0, r.size() - 1, 2):
			poly.append(Vector2(r[k], r[k + 1]))
		if poly.size() >= 3:
			var bb := Rect2(poly[0], Vector2.ZERO)
			for p in poly:
				bb = bb.expand(p)
			lakes.append({"poly": poly, "lv": float(lv[li]) if li < lv.size() else 1.0, "bb": bb})
		li += 1
	_index_edges()
	for li2 in lakes.size():
		var bb: Rect2 = lakes[li2]["bb"]
		var c0 := chunk_of(bb.position.x, bb.position.y)
		var c1 := chunk_of(bb.end.x, bb.end.y)
		for i in range(c0.x, c1.x + 1):
			for j in range(c0.y, c1.y + 1):
				var k := Vector2i(i, j)
				if not lake_chunks.has(k):
					lake_chunks[k] = []
				lake_chunks[k].append(li2)
	_make_stations()
	_make_depots()
	_make_lights()
	for st in stations:
		_index_pt(station_chunks, st)
	for cm in cams:
		_index_pt(cam_chunks, cm)
	return true


## Sandėlio vieta kiekvienam miestui: kvartalas šalia centro, kur nėra kelio
func _make_depots() -> void:
	for c in cities:
		c["depot"] = Vector2.ZERO
		c["has_depot"] = false
		for cand in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var cu: float = cand.x * 42.0
			var cv: float = cand.y * 64.0
			var ok := true
			for du in [-30.0, 0.0, 30.0]:
				for dv in [-12.0, 0.0, 12.0]:
					var lu: float = cu + du
					var lv: float = cv + dv
					var x: float = c["x"] + lu * c["gc"] - lv * c["gs"]
					var z: float = c["z"] + lu * c["gs"] + lv * c["gc"]
					var nr := nearest_road(x, z, 40.0)
					if nr["e"] >= 0 and nr["d"] < HW[EK[nr["e"]]] + 4.0:
						ok = false
					if is_water(x, z):
						ok = false
			if ok:
				c["depot"] = Vector2(cu, cv)
				c["has_depot"] = true
				var face := -signf(cv)
				var lu2 := cu
				var lv2 := cv + (12.05 + 0.9) * face
				c["dock"] = Vector2(c["x"] + lu2 * c["gc"] - lv2 * c["gs"], c["z"] + lu2 * c["gs"] + lv2 * c["gc"])
				c["dock_n"] = Vector2(-face * c["gs"], face * c["gc"])
				break


func _index_edges() -> void:
	for e in EA.size():
		var ax := NX[EA[e]]
		var az := NZ[EA[e]]
		var bx := NX[EB[e]]
		var bz := NZ[EB[e]]
		var i0 := int(floor(minf(ax, bx) / CH))
		var i1 := int(floor(maxf(ax, bx) / CH))
		var j0 := int(floor(minf(az, bz) / CH))
		var j1 := int(floor(maxf(az, bz) / CH))
		for i in range(i0, i1 + 1):
			for j in range(j0, j1 + 1):
				var k := Vector2i(i, j)
				if not edge_chunks.has(k):
					edge_chunks[k] = []
				edge_chunks[k].append(e)


## Šviesoforai miestų sankryžose (3+ keliai, ne centre)
func _make_lights() -> void:
	for c in cities:
		var R: float = c["R"] * 0.72
		for e in edges_near(c["x"], c["z"], R):
			for n in [EA[e], EB[e]]:
				if n == c["node"] or tl.has(n) or ADJ[n].size() < 3:
					continue
				var d := Vector2(NX[n] - c["x"], NZ[n] - c["z"]).length()
				if d > R or d < 80.0:
					continue
				tl[n] = c["ga"]
				var k := chunk_of(NX[n], NZ[n])
				if not tl_chunks.has(k):
					tl_chunks[k] = []
				tl_chunks[k].append(n)


## Kuriai fazei priklauso atvažiavimo kryptis (0 arba 1)
func tl_group(n: int, dir: Vector2) -> int:
	var ga: float = tl[n]
	return 0 if absf(cos(atan2(dir.y, dir.x) - ga)) > 0.707 else 1


## 0 raudona, 1 geltona, 2 žalia. Ciklas 46 s, visos sankryžos sinchroniškai.
func tl_state(group: int, t: float) -> int:
	var p := fmod(t, 46.0)
	if group == 0:
		return 2 if p < 20.0 else (1 if p < 23.0 else 0)
	return 0 if p < 23.0 else (2 if p < 43.0 else 1)


func _index_pt(dict: Dictionary, item: Dictionary) -> void:
	var k := chunk_of(item["x"], item["z"])
	if not dict.has(k):
		dict[k] = []
	dict[k].append(item)


## Elementai šiame ir gretimuose gabaluose
func near_list(dict: Dictionary, x: float, z: float) -> Array:
	var c := chunk_of(x, z)
	var out := []
	for i in range(c.x - 1, c.x + 2):
		for j in range(c.y - 1, c.y + 2):
			var k := Vector2i(i, j)
			if dict.has(k):
				out.append_array(dict[k])
	return out


func _make_stations() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	for e in EA.size():
		var k := EK[e]
		var a := EA[e]
		var b := EB[e]
		var L := Vector2(NX[b] - NX[a], NZ[b] - NZ[a]).length()
		var rr := rng.randf()
		if L < 120.0:
			continue
		if rr > 0.975 and rr < 0.988:
			var cdx := (NX[b] - NX[a]) / L
			var cdz := (NZ[b] - NZ[a]) / L
			var coff: float = HW[k] + 3.0
			var cx := NX[a] + cdx * L * 0.5 - cdz * coff
			var cz := NZ[a] + cdz * L * 0.5 + cdx * coff
			if not is_water(cx, cz):
				cams.append({"x": cx, "z": cz, "ang": atan2(cdz, cdx), "id": cams.size()})
			continue
		if (k == 0 and rr < 0.06) or (k == 1 and rr < 0.03):
			var dx := (NX[b] - NX[a]) / L
			var dz := (NZ[b] - NZ[a]) / L
			var off: float = HW[k] + 24.0
			var x := NX[a] + dx * L * 0.5 - dz * off
			var z := NZ[a] + dz * L * 0.5 + dx * off
			if near_city(x, z, 120.0) or is_water(x, z):
				continue
			stations.append({"x": x, "z": z, "ang": atan2(dz, dx)})


# ---------------------------------------------------------------- reljefas
func th(x: float, z: float) -> float:
	var fx := (x - TX0) / TC - 0.5
	var fz := (z - TZ0) / TC - 0.5
	if fx < 0.0 or fz < 0.0 or fx >= TW - 1 or fz >= THh - 1:
		return -6.0
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var b := j * TW + i
	var a0 := lerpf(TB[b], TB[b + 1], fx)
	var a1 := lerpf(TB[b + TW], TB[b + TW + 1], fx)
	return lerpf(a0, a1, fz)


func ry(x: float, z: float) -> float:
	return maxf(th(x, z), 0.8) + 0.3


func normal_at(x: float, z: float) -> Vector3:
	var e := 8.0
	var hx := th(x + e, z) - th(x - e, z)
	var hz := th(x, z + e) - th(x, z - e)
	return Vector3(-hx, 2.0 * e, -hz).normalized()


func in_lake(x: float, z: float) -> bool:
	var k := chunk_of(x, z)
	if not lake_chunks.has(k):
		return false
	var p := Vector2(x, z)
	for li in lake_chunks[k]:
		var l: Dictionary = lakes[li]
		if l["bb"].has_point(p) and Geometry2D.is_point_in_polygon(p, l["poly"]):
			return true
	return false


func is_water(x: float, z: float) -> bool:
	return th(x, z) < 0.3 or in_lake(x, z)


# ---------------------------------------------------------------- keliai
func chunk_of(x: float, z: float) -> Vector2i:
	return Vector2i(int(floor(x / CH)), int(floor(z / CH)))


func edges_near(x: float, z: float, r: float) -> Array:
	var out := {}
	var c0 := chunk_of(x - r, z - r)
	var c1 := chunk_of(x + r, z + r)
	for i in range(c0.x, c1.x + 1):
		for j in range(c0.y, c1.y + 1):
			var k := Vector2i(i, j)
			if edge_chunks.has(k):
				for e in edge_chunks[k]:
					out[e] = true
	return out.keys()


## Grąžina {d: atstumas, e: briauna} iki artimiausio kelio
func nearest_road(x: float, z: float, r: float = 60.0) -> Dictionary:
	var bd := 1e9
	var be := -1
	var p := Vector2(x, z)
	for e in edges_near(x, z, r):
		var a := Vector2(NX[EA[e]], NZ[EA[e]])
		var b := Vector2(NX[EB[e]], NZ[EB[e]])
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := p.distance_to(q)
		if d < bd:
			bd = d
			be = e
	return {"d": bd, "e": be}


func degree(n: int) -> int:
	return ADJ[n].size()


## Kiek atitraukti atitvarą nuo mazgo (sankryžos, staigūs posūkiai)
func trim_at(n: int, off: float) -> float:
	var l: Array = ADJ[n]
	if l.size() > 2:
		return 34.0
	if l.size() < 2:
		return 0.0
	var a := Vector2(NX[l[0][0]] - NX[n], NZ[l[0][0]] - NZ[n]).normalized()
	var b := Vector2(NX[l[1][0]] - NX[n], NZ[l[1][0]] - NZ[n]).normalized()
	var dev := PI - acos(clampf(a.dot(b), -1.0, 1.0))
	if dev < 0.04:
		return 0.0
	return minf(34.0, (absf(off) + 2.5) * tan(minf(1.3, dev) / 2.0) + 3.0)


func near_city(x: float, z: float, margin: float) -> bool:
	for c in cities:
		var r: float = c["Rs"] + margin
		if (x - c["x"]) * (x - c["x"]) + (z - c["z"]) * (z - c["z"]) < r * r:
			return true
	return false


func city_dist(x: float, z: float) -> Dictionary:
	var best := {}
	var bd := 1e12
	for c in cities:
		var d := Vector2(x - c["x"], z - c["z"]).length()
		if d < bd:
			bd = d
			best = c
	return {"d": bd, "c": best}


func on_street(x: float, z: float) -> bool:
	for c in cities:
		var dx: float = x - c["x"]
		var dz: float = z - c["z"]
		var d2 := dx * dx + dz * dz
		var r: float = c["Rs"] + 10.0
		if d2 > r * r:
			continue
		if d2 < 56.0 * 56.0:
			return false
		var u: float = dx * c["gc"] + dz * c["gs"]
		var v: float = -dx * c["gs"] + dz * c["gc"]
		var du := absf(u - round(u / SB) * SB)
		var dv := absf(v - round(v / SB) * SB)
		return minf(du, dv) < SHW + 1.5
	return false


func nearest_node(x: float, z: float) -> int:
	var best := -1
	var bd := 1e12
	for e in edges_near(x, z, 400.0):
		for n in [EA[e], EB[e]]:
			var d := Vector2(NX[n] - x, NZ[n] - z).length_squared()
			if d < bd:
				bd = d
				best = n
	if best >= 0:
		return best
	for n in NX.size():
		var d := Vector2(NX[n] - x, NZ[n] - z).length_squared()
		if d < bd:
			bd = d
			best = n
	return best


## A* maršrutas tarp mazgų. Grąžina taškų sąrašą (Vector2).
func route(from_n: int, to_n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	if from_n < 0 or to_n < 0:
		return out
	var nn := NX.size()
	var g := PackedFloat32Array()
	g.resize(nn)
	g.fill(1e30)
	var prev := PackedInt32Array()
	prev.resize(nn)
	prev.fill(-1)
	var closed := PackedByteArray()
	closed.resize(nn)
	_hf = PackedFloat32Array()
	_hn = PackedInt32Array()
	var tx := NX[to_n]
	var tz := NZ[to_n]
	g[from_n] = 0.0
	_hpush(0.0, from_n)
	var it := 0
	while _hn.size() > 0 and it < 400000:
		it += 1
		var n := _hn[0]
		_hpop()
		if closed[n] == 1:
			continue
		closed[n] = 1
		if n == to_n:
			break
		for pair in ADJ[n]:
			var m: int = pair[0]
			if closed[m] == 1:
				continue
			var e: int = pair[1]
			var l := Vector2(NX[m] - NX[n], NZ[m] - NZ[n]).length()
			l *= 0.82 if EK[e] == 0 else 1.0   # greitkeliai patrauklesni
			var ng := g[n] + l
			if ng < g[m]:
				g[m] = ng
				prev[m] = n
				var h := Vector2(tx - NX[m], tz - NZ[m]).length() * 0.82
				_hpush(ng + h, m)
	if prev[to_n] < 0 and from_n != to_n:
		return out
	var cur := to_n
	var guard := 0
	while cur >= 0 and guard < nn:
		out.append(Vector2(NX[cur], NZ[cur]))
		if cur == from_n:
			break
		cur = prev[cur]
		guard += 1
	out.reverse()
	return out


var _hf := PackedFloat32Array()
var _hn := PackedInt32Array()


func _hpush(f: float, n: int) -> void:
	_hf.append(f)
	_hn.append(n)
	var i := _hf.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if _hf[p] <= _hf[i]:
			break
		var tf := _hf[p]
		_hf[p] = _hf[i]
		_hf[i] = tf
		var tn := _hn[p]
		_hn[p] = _hn[i]
		_hn[i] = tn
		i = p


func _hpop() -> void:
	var last := _hf.size() - 1
	_hf[0] = _hf[last]
	_hn[0] = _hn[last]
	_hf.resize(last)
	_hn.resize(last)
	var i := 0
	var n := _hf.size()
	while true:
		var l := 2 * i + 1
		var r := l + 1
		var s := i
		if l < n and _hf[l] < _hf[s]:
			s = l
		if r < n and _hf[r] < _hf[s]:
			s = r
		if s == i:
			break
		var tf := _hf[s]
		_hf[s] = _hf[i]
		_hf[i] = tf
		var tn := _hn[s]
		_hn[s] = _hn[i]
		_hn[i] = tn
		i = s


## Pakilimo tako aukštis (arba -1000, jei ne ant tako)
func runway_height(x: float, z: float) -> float:
	for a in airports:
		var rx: float = x - a["x"]
		var rz: float = z - a["z"]
		if absf(rx) > 1100.0 or absf(rz) > 1100.0:
			continue
		var along: float = rx * a["dx"] + rz * a["dz"]
		var across: float = -rx * a["dz"] + rz * a["dx"]
		if absf(along) < 960.0 and absf(across) < 31.0:
			return maxf(th(a["x"], a["z"]), 0.8) + 0.38
	return -1000.0


## Kryptis į vandenį nuo taško (uostams)
func water_dir(x: float, z: float) -> Vector2:
	var best := Vector2(1, 0)
	var bw := -1
	for i in 16:
		var a := TAU * i / 16.0
		var d := Vector2(cos(a), sin(a))
		var w := 0
		for r in [120.0, 260.0, 420.0]:
			if th(x + d.x * r, z + d.y * r) < 0.0:
				w += 1
		if w > bw:
			bw = w
			best = d
	return best


func real_km(meters: float) -> float:
	return meters * SCALE / 1000.0
