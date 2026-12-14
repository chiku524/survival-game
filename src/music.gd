extends Node
## Music, made in code like every other sound: a short piece now and then,
## with long quiet between, in the manner of a region's own mood.
##
## Each region has its own scale, key, and pace, and a slower, darker piece
## for the night. A piece is a few chords held as a soft pad, with a plucked
## tune wandering over them and an echo behind. Pieces are made on another
## thread the first time they are wanted, so making one never holds up a
## frame, and kept once made.
##
## The level is Settings.music, apart from the sound level of everything.

const Settings := preload("res://src/settings.gd")

const RATE := 22050
## Quiet before the first piece, and between pieces, in seconds.
const FIRST_WAIT := Vector2(40.0, 90.0)
const BETWEEN := Vector2(180.0, 360.0)
## How loud a piece is at full music level.
const PEAK_DB := -14.0

## For each region (1 to 5): the scale as steps from the key note, the key as
## a MIDI note, the chords as steps of the scale, seconds a chord is held, and
## how many tune notes to a chord.
const MOODS := {
	1: {"scale": [0, 2, 4, 7, 9], "key": 62, "chords": [0, 3, 1, 4], "hold": 5.0, "notes": 6},
	2: {"scale": [0, 2, 3, 5, 7, 9, 10], "key": 64, "chords": [0, 3, 6, 4], "hold": 6.0, "notes": 5},
	3: {"scale": [0, 2, 4, 5, 7, 9, 10], "key": 67, "chords": [0, 6, 3, 0], "hold": 5.5, "notes": 5},
	4: {"scale": [0, 2, 3, 5, 7, 8, 10], "key": 57, "chords": [0, 5, 3, 4], "hold": 7.0, "notes": 4},
	5: {"scale": [0, 2, 4, 6, 7, 9, 11], "key": 65, "chords": [0, 1, 4, 0], "hold": 7.5, "notes": 3},
	# The moons: a low, smouldering Phrygian for the Ember Moon, a dreamy
	# whole-tone drift for the Glimmer Moon, and a slow, bright, cold one
	# for the Rime Moon.
	6: {"scale": [0, 1, 3, 5, 7, 8, 10], "key": 52, "chords": [0, 1, 5, 0], "hold": 6.5, "notes": 4},
	7: {"scale": [0, 2, 4, 6, 8, 10], "key": 66, "chords": [0, 2, 4, 1], "hold": 8.0, "notes": 4},
	8: {"scale": [0, 2, 4, 7, 9, 11], "key": 71, "chords": [0, 4, 2, 3], "hold": 9.0, "notes": 3},
}

var world
var player: AudioStreamPlayer
var wait := 0.0
## Pieces made, by "region-night", and those being made.
var pieces := {}
var making := {}
var lock := Mutex.new()


func _ready() -> void:
	player = AudioStreamPlayer.new()
	add_child(player)
	wait = randf_range(FIRST_WAIT.x, FIRST_WAIT.y)


func _process(delta: float) -> void:
	player.volume_db = PEAK_DB + linear_to_db(maxf(Settings.music, 0.0001))
	if Settings.music <= 0.0 or player.playing:
		return
	wait -= delta
	var region: int = clampi(world.player.region, 1, MOODS.size())
	var key: String = "%d-%s" % [region, "night" if world.is_night() else "day"]
	# Start making the piece a little before it is wanted.
	if wait < 20.0 and not pieces.has(key) and not making.has(key):
		making[key] = WorkerThreadPool.add_task(_make.bind(key, region, world.is_night()))
	if wait > 0.0:
		return
	lock.lock()
	var ready = pieces.get(key)
	lock.unlock()
	if ready == null:
		return
	player.stream = ready
	player.play()
	wait = randf_range(BETWEEN.x, BETWEEN.y)


func _exit_tree() -> void:
	for key in making:
		WorkerThreadPool.wait_for_task_completion(making[key])


## On another thread: make the piece and keep it.
func _make(key: String, region: int, night: bool) -> void:
	var made: AudioStreamWAV = piece(region, night)
	lock.lock()
	pieces[key] = made
	lock.unlock()


static func _hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## The note `step` places up the scale from the key, any number of octaves.
static func _note(scale: Array, key: int, step: int) -> int:
	var octave: int = floori(float(step) / scale.size())
	return key + 12 * octave + int(scale[posmod(step, scale.size())])


## One whole piece for a region, by day or by night.
static func piece(region: int, night: bool) -> AudioStreamWAV:
	var mood: Dictionary = MOODS[clampi(region, 1, MOODS.size())]
	var scale: Array = mood["scale"]
	var key: int = mood["key"] - (5 if night else 0)
	var hold: float = mood["hold"] * (1.35 if night else 1.0)
	var chords: Array = mood["chords"]
	var notes: int = maxi(mood["notes"] - (2 if night else 0), 2)
	var r := RandomNumberGenerator.new()
	r.seed = region * 101 + (7 if night else 0)

	var tail := 4.0
	var length: float = hold * chords.size() + tail
	var n: int = int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)

	# The pad: each chord's three notes an octave below the tune, two voices
	# each, a hair apart, swelling in and out.
	for c in chords.size():
		var start: int = int(c * hold * RATE)
		var span: int = int((hold + 1.2) * RATE)
		for k in 3:
			var midi: int = _note(scale, key - 12, int(chords[c]) + k * 2)
			for detune in [-0.06, 0.06]:
				_pad(out, start, span, _hz(midi + detune), 0.07)

	# The tune: a walk up and down the scale, mostly by step, landing on a
	# note of the chord at the start of each.
	var step: int = int(chords[0]) + scale.size()
	for c in chords.size():
		var beat: float = hold / notes
		for i in notes:
			if i == 0:
				step = int(chords[c]) + scale.size() + 2 * r.randi_range(0, 2)
			else:
				var moves: Array = [-2, -1, -1, 1, 1, 2, 0]
				step += int(moves[r.randi_range(0, moves.size() - 1)]) if r.randf() < 0.85 else r.randi_range(-3, 3)
				step = clampi(step, scale.size() - 2, scale.size() * 2 + 2)
			# Now and then a note is left out, which lets the tune breathe.
			if i > 0 and r.randf() < (0.35 if night else 0.2):
				continue
			var at: float = c * hold + i * beat + r.randf_range(-0.03, 0.03)
			_pluck(out, int(maxf(at, 0.0) * RATE), _hz(_note(scale, key, step)), 0.16 if not night else 0.12)

	_echo(out, 0.37, 0.32)
	_echo(out, 0.53, 0.22)

	# Fade the very end, and keep it under full scale.
	var peak: float = 0.0001
	for i in n:
		peak = maxf(peak, absf(out[i]))
	var gain: float = 0.8 / peak
	var fade: int = int(1.5 * RATE)
	for i in n:
		var f: float = 1.0 if i < n - fade else float(n - i) / fade
		out[i] = out[i] * gain * f
	return _wav(out)


## A soft held note that swells in and dies away.
static func _pad(out: PackedFloat32Array, start: int, span: int, hz: float, level: float) -> void:
	var step: float = TAU * hz / RATE
	var phase := 0.0
	var rise: float = span * 0.35
	var fall: float = span * 0.45
	for i in span:
		var j: int = start + i
		if j >= out.size():
			return
		var env: float = minf(1.0, i / rise) * minf(1.0, (span - i) / fall)
		env = env * env * (3.0 - 2.0 * env)
		out[j] += (sin(phase) + 0.25 * sin(phase * 2.0) + 0.08 * sin(phase * 3.0)) * env * level
		phase += step


## A plucked note, like a soft marimba or a harp.
static func _pluck(out: PackedFloat32Array, start: int, hz: float, level: float) -> void:
	var length: int = int(2.2 * RATE)
	var step: float = TAU * hz / RATE
	var phase := 0.0
	for i in length:
		var j: int = start + i
		if j >= out.size():
			return
		var t: float = float(i) / RATE
		var attack: float = minf(1.0, t / 0.006)
		var body: float = exp(-t * 2.6)
		var bright: float = exp(-t * 9.0)
		out[j] += (sin(phase) * body + 0.35 * sin(phase * 2.0) * bright + 0.12 * sin(phase * 4.0) * bright * bright) * attack * level
		phase += step


## A repeating echo `seconds` behind, each repeat `keep` as loud as the last.
static func _echo(out: PackedFloat32Array, seconds: float, keep: float) -> void:
	var lag: int = int(seconds * RATE)
	for i in range(lag, out.size()):
		out[i] += out[i - lag] * keep


static func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, clampi(int(samples[i] * 32767.0), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav
