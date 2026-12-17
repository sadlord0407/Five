extends Node
## Wind bells and score run independently of the combat clock. All sounds were
## synthesized offline, so a phone only decodes one or two music beds at a time.

const CUES := {
	"start": preload("res://sound/start.ogg"),
	"select": preload("res://sound/select.wav"),
	"slash": preload("res://sound/slash.wav"),
	"thrust": preload("res://sound/thrust.wav"),
	"dash": preload("res://sound/dash.wav"),
	"jump": preload("res://sound/jump.wav"),
	"land": preload("res://sound/land.wav"),
	"hurt": preload("res://sound/hurt.wav"),
	"hit": preload("res://sound/hit.wav"),
	"warn": preload("res://sound/warn.wav"),
	"heavy": preload("res://sound/heavy.wav"),
	"boss": preload("res://sound/boss.ogg"),
	"phase": preload("res://sound/phase.ogg"),
	"counter": preload("res://sound/counter.wav"),
	"win": preload("res://sound/win.ogg"),
	"lose": preload("res://sound/lose.ogg"),
	"death": preload("res://sound/death.wav"),
}
const LOOPS := {
	# Wind and bells retain the old ambience path and import UID.
	"rain": preload("res://sound/rain.ogg"),
	"title": preload("res://sound/title.ogg"),
	"battle": preload("res://sound/battle.ogg"),
	"boss": preload("res://sound/duel.ogg"),
	"phase": preload("res://sound/fury.ogg"),
}
const LEVELS := {"title": 0.49, "battle": 0.34, "boss": 0.38, "phase": 0.40}
const GAIN_DB := {"jump": -6.5, "dash": -5.5, "death": -6.5, "counter": -2.5,
	"heavy": -6.0, "hurt": -4.0, "hit": -4.0, "warn": -3.5, "select": -6.0}
const VARY_PITCH := ["slash", "thrust", "dash", "land", "hit", "heavy", "death", "hurt"]
var _mood := "title"
var _muted := false
var _rng := RandomNumberGenerator.new()
var _music: Dictionary = {}
var _gains: Dictionary = {}
var _last: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	for key in LOOPS:
		var track := AudioStreamPlayer.new()
		var stream: AudioStreamOggVorbis = LOOPS[key]
		stream.loop = true
		track.stream = stream
		track.volume_db = -80.0
		add_child(track)
		_music[key] = track
		_gains[key] = 0.0
	for i in range(12):
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)

func play(cue: String) -> void:
	if _muted or _voices.is_empty() or not CUES.has(cue):
		return
	# One sword can hit several enemies during one frame.
	var now := Time.get_ticks_msec()
	if now - int(_last.get(cue, -200)) < (112 if cue == "warn" else 45):
		return
	_last[cue] = now
	var voice := _voices[_next]
	for i in range(_voices.size()):
		if not voice.playing:
			break
		_next = (_next + 1) % _voices.size()
		voice = _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = CUES[cue]
	voice.pitch_scale = _rng.randf_range(0.935, 1.07) if cue in VARY_PITCH else 1.0
	voice.volume_db = float(GAIN_DB.get(cue, -4.5))
	voice.play()

func music(mode: String) -> void:
	if _mood == mode:
		return
	_mood = mode
	if mode == "pause":
		_stop_effects()

func set_muted(value: bool) -> void:
	_muted = value
	if value:
		_stop_effects()
		for key in _music:
			var track: AudioStreamPlayer = _music[key]
			track.stop()
			_gains[key] = 0.0
			track.volume_db = -80.0

func _stop_effects() -> void:
	for voice in _voices:
		voice.stop()
	_last.clear()

func _process(delta: float) -> void:
	if _muted:
		return
	for key in _music:
		var track: AudioStreamPlayer = _music[key]
		var goal := 0.0
		if key == "rain":
			goal = 0.045 if _mood == "pause" else 0.117
		elif key == _mood:
			goal = float(LEVELS[key])
		var gain := float(_gains[key])
		if gain == goal:
			continue
		gain = move_toward(gain, goal, delta * (1.8 if _mood == "pause" else 0.69))
		_gains[key] = gain
		track.volume_db = linear_to_db(maxf(gain, 0.0001))
		if gain == 0.0:
			track.stop()
		elif not track.playing:
			track.play()
