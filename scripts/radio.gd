extends Node
## Radijas: sugeneruota muzika (akordai, bosas, būgnai). U – įjungti/kita stotis.

const STATIONS := [
	["Kelio FM", 96.0, 0], ["Baltic Drive", 112.0, 1], ["Naktinis greitkelis", 78.0, 2], ["Euro Hits", 124.0, 1],
]
const RATE := 22050.0

var on := false
var station := 0
var _pb: AudioStreamGeneratorPlayback
var _player: AudioStreamPlayer
var _t := 0.0
var _ph := [0.0, 0.0, 0.0, 0.0]
var _bass_ph := 0.0
var _kick_ph := 0.0
var _rng := RandomNumberGenerator.new()
var _prog: Array = []
var _root := 0


func _ready() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = RATE
	gen.buffer_length = 0.2
	_player = AudioStreamPlayer.new()
	_player.stream = gen
	_player.volume_db = -14.0
	add_child(_player)
	_set_station(0)


func toggle() -> String:
	if not on:
		on = true
		_player.play()
		_pb = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	else:
		station += 1
		if station >= STATIONS.size():
			station = 0
			on = false
			_player.stop()
			_pb = null
			return tr("Radijas išjungtas")
	_set_station(station)
	return tr("Radijas: ") + STATIONS[station][0]


func _set_station(i: int) -> void:
	_rng.seed = 1000 + i * 77
	_root = 45 + _rng.randi() % 7
	var progs := [[0, 7, 9, 5], [0, 5, 7, 5], [9, 5, 0, 7], [0, 9, 5, 7]]
	_prog = progs[_rng.randi() % progs.size()]
	_t = 0.0


func _midi(n: float) -> float:
	return 440.0 * pow(2.0, (n - 69.0) / 12.0)


func _process(_dt: float) -> void:
	if not on or _pb == null:
		return
	var bpm: float = STATIONS[station][1]
	var style: int = STATIONS[station][2]
	var beat := 60.0 / bpm
	var n := _pb.get_frames_available()
	for i in n:
		_t += 1.0 / RATE
		var b := _t / beat
		var bar := int(b / 4.0)
		var chord: int = _prog[bar % 4]
		var minor := chord == 9
		var base := _root + chord
		var notes := [base, base + (3 if minor else 4), base + 7, base + 12]
		var s := 0.0
		# akordai (švelnus „pad“)
		for k in 3:
			var f := _midi(notes[k] + 12.0)
			_ph[k] = fmod(_ph[k] + TAU * f / RATE, TAU)
			s += sin(_ph[k]) * 0.11 + sin(_ph[k] * 2.0) * 0.03
		# bosas – kiekvieną mušimą
		var bf := _midi(base - 12.0)
		_bass_ph = fmod(_bass_ph + TAU * bf / RATE, TAU)
		var bfrac := fmod(b, 1.0)
		s += sin(_bass_ph) * 0.22 * exp(-bfrac * 3.0)
		# būgnai
		if style != 2:
			var kf := fmod(b, 1.0)
			if kf < 0.25:
				_kick_ph += TAU * (50.0 + 90.0 * exp(-kf * 40.0)) / RATE
				s += sin(_kick_ph) * 0.35 * exp(-kf * 18.0)
			var hf := fmod(b * 2.0, 1.0)
			if hf < 0.08:
				s += (_rng.randf() - 0.5) * 0.12 * (1.0 - hf / 0.08)
			if style == 1 and fmod(b, 2.0) > 1.0 and fmod(b, 2.0) < 1.12:
				s += (_rng.randf() - 0.5) * 0.25 * (1.0 - (fmod(b, 2.0) - 1.0) / 0.12)
		s = clampf(s, -1.0, 1.0)
		_pb.push_frame(Vector2(s, s))
