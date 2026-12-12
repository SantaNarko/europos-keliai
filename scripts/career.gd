extends RefCounted
## Karjera: patirtis, lygiai, įgūdžiai, pasiekimai, įmonė (garažai, vairuotojai), bankas.

const HUDS = preload("res://scripts/hud.gd")

const ACH := [
	["first", "Pirmas krovinys"], ["ten", "10 pristatymų"], ["fifty", "50 pristatymų"],
	["k1000", "1 000 km kelyje"], ["k10000", "10 000 km kelyje"], ["rich", "100 000 € sąskaitoje"],
	["garage", "Pirmas garažas"], ["driver", "Pirmas samdomas vairuotojas"], ["night", "Pristatymas naktį"],
	["perfect", "Tobulas parkavimas prie rampos"], ["countries", "Pristatyta į 10 šalių"], ["v8", "Titan 750 V8 savininkas"],
]
const SKILLS := [
	["adr", "ADR (pavojingi kroviniai)", "Leidžia vežti chemikalus ir cisternas"],
	["long", "Ilgi reisai", "Leidžia ilgesnius užsakymus (iki 1 500 km)"],
	["value", "Brangūs kroviniai", "+8 % užmokesčio už kiekvieną lygį"],
	["eco", "Ekonomiškas vairavimas", "−8 % kuro sąnaudų už kiekvieną lygį"],
]
const NAMES := ["Tomas", "Mantas", "Lukas", "Darius", "Rokas", "Andrius", "Paulius", "Jonas", "Karolis", "Marius", "Eglė", "Rūta", "Ieva", "Greta"]
const SURN := ["K.", "P.", "J.", "S.", "V.", "B.", "M.", "L."]

var main
var xp := 0
var level := 1
var skill_pts := 0
var skills := {"adr": 0, "long": 0, "value": 0, "eco": 0}
var garages: Array = []         # miestų id
var drivers: Array = []         # {name, city, skill}
var loan := 0
var achieved := {}
var countries := {}


func need(l: int) -> int:
	return 600 + l * 300


func add_xp(n: int) -> void:
	xp += n
	while xp >= need(level):
		xp -= need(level)
		level += 1
		skill_pts += 1
		main.hud.toast(tr("Naujas lygis: %d! Gavai įgūdžio tašką (E → Įmonė → Įgūdžiai)") % level)


func unlock(id: String) -> void:
	if achieved.has(id):
		return
	achieved[id] = true
	var nm := id
	for a in ACH:
		if a[0] == id:
			nm = Lang.name(a[1])
	main.money += 500
	main.hud.toast(tr("Pasiekimas: %s  (+500 €)") % nm)


func check_stats() -> void:
	if main.deliveries >= 1:
		unlock("first")
	if main.deliveries >= 10:
		unlock("ten")
	if main.deliveries >= 50:
		unlock("fifty")
	if main.km_total >= 1000.0:
		unlock("k1000")
	if main.km_total >= 10000.0:
		unlock("k10000")
	if main.money >= 100000:
		unlock("rich")
	if countries.size() >= 10:
		unlock("countries")
	if 2 in main.owned:
		unlock("v8")


func max_km() -> float:
	return 600.0 + skills["long"] * 450.0


func pay_mult() -> float:
	return 1.0 + skills["value"] * 0.08


func fuel_mult() -> float:
	return 1.0 - skills["eco"] * 0.08


## Kartą per žaidimo dieną: vairuotojų pajamos, paskolos palūkanos
func daily() -> void:
	var income := 0
	for d in drivers:
		income += 900 + int(d["skill"]) * 300 + randi() % 900 - 450
		if randf() < 0.3:
			d["skill"] = mini(5, int(d["skill"]) + 1)
	var interest := int(loan * 0.004)
	loan += interest
	main.money += income
	if income != 0 or interest != 0:
		main.hud.toast(tr("Diena baigėsi: vairuotojai uždirbo %s €, palūkanos %s €") % [HUDS._fmt(income), HUDS._fmt(interest)])


# ---------------------------------------------------------------- meniu
func open_company() -> void:
	var items := []
	items.append([tr("Lygis %d  ·  patirtis %d / %d  ·  įgūdžių taškai: %d") % [level, xp, need(level), skill_pts], false])
	items.append([tr("Įgūdžiai"), open_skills])
	items.append([tr("Garažai ir vairuotojai (%d garažai, %d vairuotojai)") % [garages.size(), drivers.size()], open_garages])
	items.append([tr("Bankas (paskola: %s €)") % HUDS._fmt(loan), open_bank])
	items.append([tr("Pasiekimai (%d / %d)") % [achieved.size(), ACH.size()], open_ach])
	main.hud.open_menu(tr("Tavo įmonė"), items)


func open_skills() -> void:
	var items := []
	items.append([tr("Laisvi taškai: %d. Kiekvieno įgūdžio daugiausia 3 lygiai.") % skill_pts, false])
	for s in SKILLS:
		var lv: int = skills[s[0]]
		if skill_pts > 0 and lv < 3:
			items.append(["%s – %d/3  (+1)   %s" % [Lang.name(s[1]), lv, Lang.name(s[2])], _learn.bind(s[0])])
		else:
			items.append(["%s – %d/3   %s" % [Lang.name(s[1]), lv, Lang.name(s[2])], false])
	items.append([tr("Atgal"), open_company])
	main.hud.open_menu(tr("Įgūdžiai"), items)


func _learn(id: String) -> void:
	if skill_pts <= 0 or skills[id] >= 3:
		return
	skill_pts -= 1
	skills[id] += 1
	main.apply_skills()
	open_skills()


func open_garages() -> void:
	var items := []
	var c: Dictionary = main.at_city
	if not c.is_empty():
		if c["id"] in garages:
			items.append([tr("Garažas mieste %s jau tavo.") % c["name"], false])
		else:
			items.append([tr("Pirkti garažą mieste %s – 40 000 €") % c["name"], _buy_garage])
	else:
		items.append([tr("Garažą galima pirkti tik būnant mieste."), false])
	var cap := garages.size() * 3
	items.append([tr("Vairuotojai: %d / %d vietų") % [drivers.size(), cap], false])
	for d in drivers:
		items.append([tr("  %s (%s) – įgūdžiai %d/5") % [d["name"], d["city"], d["skill"]], false])
	if drivers.size() < cap:
		items.append([tr("Samdyti vairuotoją – 6 000 €"), _hire])
	items.append([tr("Atgal"), open_company])
	main.hud.open_menu(tr("Garažai ir vairuotojai"), items)


func _buy_garage() -> void:
	if main.money < 40000:
		main.hud.toast(tr("Nepakanka pinigų (reikia 40 000 €). Gali pasiimti paskolą banke."))
		return
	main.money -= 40000
	garages.append(main.at_city["id"])
	unlock("garage")
	main.hud.toast(tr("Nusipirkai garažą mieste %s!") % main.at_city["name"])
	open_garages()


func _hire() -> void:
	if main.money < 6000:
		main.hud.toast(tr("Nepakanka pinigų."))
		return
	main.money -= 6000
	var city_id: String = garages[randi() % garages.size()]
	var cname: String = main.W.city_by_id[city_id]["name"]
	drivers.append({"name": NAMES[randi() % NAMES.size()] + " " + SURN[randi() % SURN.size()], "city": cname, "skill": 1})
	unlock("driver")
	main.hud.toast(tr("Pasamdei vairuotoją! Jis uždirbs kasdien."))
	open_garages()


func open_bank() -> void:
	var items := []
	items.append([tr("Paskola: %s €. Palūkanos 0,4 % per dieną.") % HUDS._fmt(loan), false])
	if loan < 200000:
		items.append([tr("Imti 25 000 €"), _borrow.bind(25000)])
		items.append([tr("Imti 100 000 €"), _borrow.bind(100000)])
	if loan > 0:
		items.append([tr("Grąžinti 10 000 €"), _repay.bind(10000)])
		items.append([tr("Grąžinti viską (%s €)") % HUDS._fmt(loan), _repay.bind(loan)])
	items.append([tr("Atgal"), open_company])
	main.hud.open_menu(tr("Bankas"), items)


func _borrow(n: int) -> void:
	loan += n
	main.money += n
	open_bank()


func _repay(n: int) -> void:
	var p := mini(n, mini(loan, main.money))
	if p <= 0:
		main.hud.toast(tr("Nepakanka pinigų."))
		return
	loan -= p
	main.money -= p
	open_bank()


func open_ach() -> void:
	var items := []
	for a in ACH:
		items.append([("[x]  " if achieved.has(a[0]) else "[  ]  ") + Lang.name(a[1]), false])
	items.append([tr("Atgal"), open_company])
	main.hud.open_menu(tr("Pasiekimai"), items)


# ---------------------------------------------------------------- išsaugojimas
func to_dict() -> Dictionary:
	return {"xp": xp, "level": level, "pts": skill_pts, "skills": skills, "garages": garages, "drivers": drivers,
		"loan": loan, "ach": achieved, "countries": countries}


func from_dict(d: Dictionary) -> void:
	xp = int(d.get("xp", 0))
	level = int(d.get("level", 1))
	skill_pts = int(d.get("pts", 0))
	var sk: Dictionary = d.get("skills", {})
	for k in sk:
		skills[k] = int(sk[k])
	garages = d.get("garages", [])
	drivers = d.get("drivers", [])
	loan = int(d.get("loan", 0))
	achieved = d.get("ach", {})
	countries = d.get("countries", {})
