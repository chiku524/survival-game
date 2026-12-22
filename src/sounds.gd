extends RefCounted
## Every sound in the game, made from filtered noise and simple tones when the
## game starts. There are no audio files.

const RATE := 22050
enum { BAND, LOW, HIGH }

## Finished sounds by name.
static var cache := {}
static var silent := false


# --- Playing ----------------------------------------------------------------

## A sound heard at the same volume wherever it happens (the player's own).
static func play(host: Node, sound: String, volume_db: float = 0.0, pitch: float = 1.0, vary: float = 0.06) -> void:
	if silent or not host.is_inside_tree():
		return
	build()
	var p := AudioStreamPlayer.new()
	p.stream = cache[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## A sound at a place in the world, fading out by `reach` metres.
static func play_at(host: Node, pos: Vector3, sound: String, volume_db: float = 0.0, pitch: float = 1.0, reach: float = 45.0, vary: float = 0.08) -> void:
	if silent or not host.is_inside_tree():
		return
	var ear: Camera3D = host.get_viewport().get_camera_3d()
	if ear != null and ear.global_position.distance_to(pos) > reach:
		return
	build()
	var p := AudioStreamPlayer3D.new()
	p.stream = cache[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	p.max_distance = reach
	p.unit_size = reach * 0.15
	host.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()


## A background sound that repeats for as long as `host` exists.
static func loop(host: Node, sound: String, volume_db: float) -> AudioStreamPlayer:
	build()
	var p := AudioStreamPlayer.new()
	p.stream = cache[sound]
	p.volume_db = volume_db
	p.autoplay = true
	host.add_child(p)
	return p


## A repeating sound that comes from `host`, such as a fire.
static func loop_at(host: Node3D, sound: String, volume_db: float, reach: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	if silent:
		# Campfire state still positions and pauses this node.
		host.add_child(p)
		return p
	build()
	p.stream = cache[sound]
	p.volume_db = volume_db
	p.max_distance = reach
	p.unit_size = reach * 0.15
	p.autoplay = true
	host.add_child(p)
	return p


# --- Recipes ----------------------------------------------------------------

static func build() -> void:
	if not cache.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = 2024
	var b: PackedFloat32Array

	# Footsteps: grass, planks, shallow water.
	b = _buf(0.2)
	_noise(b, r, 0.0, 0.2, 900.0, 500.0, 1.2, 1.0, 0.05, 3.0)
	_noise(b, r, 0.0, 0.12, 170.0, 170.0, 1.4, 0.9, 0.05, 3.0, LOW)
	_keep("step", b)

	b = _buf(0.2)
	_tone(b, 0.0, 0.18, 150.0, 95.0, 1.0, 0.02, 4.0)
	_noise(b, r, 0.0, 0.04, 1200.0, 1200.0, 0.8, 0.3, 0.05, 2.0)
	_keep("step_wood", b)

	b = _buf(0.42)
	_noise(b, r, 0.0, 0.4, 700.0, 1800.0, 0.9, 1.0, 0.15, 2.0)
	_noise(b, r, 0.05, 0.3, 2600.0, 2600.0, 1.2, 0.35, 0.3, 2.0, HIGH)
	_keep("step_water", b)

	# Tools and gathering.
	b = _buf(0.26)
	_noise(b, r, 0.0, 0.25, 500.0, 1500.0, 0.5, 1.0, 0.45, 1.5)
	_keep("swing", b)

	b = _buf(0.3)
	_tone(b, 0.0, 0.25, 190.0, 120.0, 1.0, 0.01, 5.0)
	_tone(b, 0.0, 0.08, 420.0, 380.0, 0.3, 0.02, 3.0)
	_noise(b, r, 0.0, 0.06, 1500.0, 800.0, 1.0, 0.6, 0.02, 2.0)
	_keep("chop", b)

	b = _buf(0.35)
	_tone(b, 0.0, 0.3, 2300.0, 2300.0, 0.5, 0.005, 6.0)
	_tone(b, 0.0, 0.25, 3450.0, 3450.0, 0.35, 0.005, 6.0)
	_tone(b, 0.0, 0.2, 5100.0, 5100.0, 0.2, 0.005, 6.0)
	_tone(b, 0.0, 0.1, 160.0, 110.0, 0.5, 0.02, 4.0)
	_noise(b, r, 0.0, 0.03, 3000.0, 3000.0, 1.2, 0.6, 0.05, 2.0, HIGH)
	_keep("mine", b)

	b = _buf(0.45)
	for burst in [[0.0, 0.8], [0.12, 1.0], [0.26, 0.6]]:
		_noise(b, r, burst[0], 0.17, 2000.0, 2000.0, 1.2, burst[1], 0.3, 2.0, HIGH)
	_keep("rustle", b)

	# A creaking trunk, then the crash about a second later.
	b = _buf(1.9)
	_tone(b, 0.0, 1.0, 140.0, 90.0, 0.12, 0.3, 0.5, true, 9.0, 0.2)
	var when: float = 0.05
	var gap: float = 0.16
	while when < 0.95:
		_noise(b, r, when, 0.035, r.randf_range(600.0, 950.0), 500.0, 0.4, 0.35, 0.1, 2.0)
		when += gap
		gap *= 0.84
	_noise(b, r, 1.05, 0.6, 400.0, 400.0, 1.2, 1.0, 0.02, 3.0, LOW)
	_noise(b, r, 1.05, 0.5, 1200.0, 500.0, 1.0, 0.6, 0.03, 2.0)
	_noise(b, r, 1.05, 0.8, 2200.0, 2200.0, 1.2, 0.3, 0.1, 2.0, HIGH)
	_keep("tree_fall", b)

	b = _buf(0.6)
	for i in 6:
		_noise(b, r, r.randf_range(0.0, 0.3), 0.14, r.randf_range(700.0, 1500.0), 500.0, 0.8, r.randf_range(0.5, 1.0), 0.05, 3.0)
	_noise(b, r, 0.0, 0.3, 200.0, 200.0, 1.3, 0.8, 0.03, 3.0, LOW)
	_keep("rock_break", b)

	b = _buf(0.32)
	_tone(b, 0.0, 0.2, 130.0, 85.0, 1.0, 0.02, 4.0)
	_noise(b, r, 0.0, 0.05, 900.0, 900.0, 1.0, 0.5, 0.05, 2.0)
	_tone(b, 0.09, 0.18, 210.0, 160.0, 0.5, 0.02, 4.0)
	_keep("place", b)

	b = _buf(0.45)
	_tone(b, 0.0, 0.07, 320.0, 260.0, 0.9, 0.03, 3.0)
	_tone(b, 0.13, 0.07, 340.0, 280.0, 0.9, 0.03, 3.0)
	_tone(b, 0.26, 0.17, 1900.0, 1900.0, 0.45, 0.01, 4.0)
	_tone(b, 0.26, 0.12, 2850.0, 2850.0, 0.2, 0.01, 4.0)
	_keep("craft", b)

	# Fighting.
	b = _buf(0.2)
	_tone(b, 0.0, 0.2, 120.0, 60.0, 1.0, 0.02, 4.0)
	_noise(b, r, 0.0, 0.08, 500.0, 500.0, 1.2, 0.8, 0.05, 2.0, LOW)
	_keep("hit", b)

	b = _buf(0.25)
	_noise(b, r, 0.0, 0.06, 1800.0, 900.0, 0.7, 0.8, 0.05, 2.0)
	_tone(b, 0.01, 0.22, 100.0, 55.0, 1.0, 0.02, 4.0)
	_keep("bite", b)

	# Animal voices.
	b = _buf(0.9)
	_tone(b, 0.0, 0.9, 78.0, 68.0, 1.0, 0.2, 1.0, true, 31.0, 0.04)
	_tone(b, 0.0, 0.9, 117.0, 101.0, 0.4, 0.2, 1.0, true)
	_tremolo(b, 24.0, 0.6)
	_lowpass(b, 900.0)
	_noise(b, r, 0.0, 0.9, 500.0, 420.0, 0.6, 0.08, 0.2, 1.0)
	_keep("growl", b)

	_keep("howl", _howl(r))

	b = _buf(0.42)
	_tone(b, 0.0, 0.16, 95.0, 78.0, 1.0, 0.15, 1.0, true)
	_tone(b, 0.2, 0.2, 100.0, 72.0, 0.8, 0.15, 1.0, true)
	_tremolo(b, 38.0, 0.8)
	_lowpass(b, 700.0)
	_keep("grunt", b)

	b = _buf(0.25)
	_tone(b, 0.0, 0.24, 950.0, 520.0, 1.0, 0.05, 1.5)
	_tone(b, 0.0, 0.24, 1900.0, 1040.0, 0.3, 0.05, 1.5)
	_keep("yelp", b)

	b = _buf(0.4)
	_tone(b, 0.0, 0.38, 650.0, 980.0, 1.0, 0.08, 1.2, true, 18.0, 0.05)
	_lowpass(b, 3000.0)
	_keep("squeal", b)

	b = _buf(0.45)
	_tone(b, 0.0, 0.43, 380.0, 330.0, 1.0, 0.1, 1.0, true, 11.0, 0.06)
	_tremolo(b, 11.0, 0.5)
	_lowpass(b, 1800.0)
	_keep("bleat", b)

	# Eating, drinking, cooking.
	b = _buf(0.5)
	for bite_at in [0.0, 0.17, 0.33]:
		_noise(b, r, bite_at, 0.1, 1500.0, 900.0, 0.8, 1.0, 0.05, 2.0)
	_keep("eat", b)

	b = _buf(0.6)
	for gulp_at in [0.0, 0.2, 0.4]:
		_tone(b, gulp_at, 0.1, 260.0, 420.0, 1.0, 0.3, 1.0)
	_keep("drink", b)

	b = _buf(1.0)
	_noise(b, r, 0.0, 1.0, 3000.0, 3000.0, 1.2, 1.0, 0.05, 1.5, HIGH)
	_tremolo(b, 23.0, 0.3)
	_keep("sizzle", b)

	# Fishing.
	b = _buf(0.3)
	_plop(b, r, 0.0, 1.0)
	_keep("plop", b)

	b = _buf(0.8)
	_noise(b, r, 0.0, 0.3, 600.0, 1800.0, 0.5, 0.7, 0.5, 1.5)
	_plop(b, r, 0.5, 1.0)
	_keep("cast", b)

	b = _buf(0.09)
	_tone(b, 0.0, 0.09, 880.0, 880.0, 1.0, 0.05, 2.0)
	_tone(b, 0.0, 0.09, 1760.0, 1760.0, 0.3, 0.05, 2.0)
	_keep("tick", b)

	b = _buf(0.5)
	_noise(b, r, 0.0, 0.25, 800.0, 1500.0, 0.9, 0.4, 0.1, 2.0)
	_tone(b, 0.0, 0.22, 330.0, 220.0, 0.8, 0.05, 1.5)
	_tone(b, 0.2, 0.28, 247.0, 160.0, 0.8, 0.05, 1.5)
	_keep("fail", b)

	b = _buf(0.8)
	_noise(b, r, 0.0, 0.35, 700.0, 2000.0, 0.9, 0.7, 0.1, 2.0)
	_tone(b, 0.1, 0.2, 523.0, 523.0, 0.5, 0.05, 2.0)
	_tone(b, 0.22, 0.2, 659.0, 659.0, 0.5, 0.05, 2.0)
	_tone(b, 0.34, 0.4, 784.0, 784.0, 0.5, 0.03, 2.0)
	_keep("catch", b)

	# A skill going up a level.
	b = _buf(0.9)
	_tone(b, 0.0, 0.2, 523.0, 523.0, 0.6, 0.03, 2.0)
	_tone(b, 0.12, 0.2, 659.0, 659.0, 0.6, 0.03, 2.0)
	_tone(b, 0.24, 0.2, 784.0, 784.0, 0.6, 0.03, 2.0)
	_tone(b, 0.36, 0.5, 1047.0, 1047.0, 0.7, 0.02, 2.0)
	_tone(b, 0.36, 0.5, 2094.0, 2094.0, 0.2, 0.02, 3.0)
	_keep("level_up", b)
	b = _buf(2.3)
	for partial in [1.0, 2.01, 2.72, 4.1]:
		_tone(b, 0, 2.25, 392.0 * partial, 392.0 * partial, 0.45 / partial, 0.005, 2.4)
	_keep("vault_bell", b)

	# Birds.
	b = _buf(0.6)
	for chirp in [[0.0, 3200.0, 4200.0, 0.07], [0.11, 3300.0, 4300.0, 0.07], [0.22, 3200.0, 4200.0, 0.07], [0.4, 2800.0, 3700.0, 0.13]]:
		_tone(b, chirp[0], chirp[3], chirp[1], chirp[2], 1.0, 0.2, 1.0)
	_keep("bird1", b)

	b = _buf(0.6)
	for chirp_at in [0.0, 0.2, 0.4]:
		_tone(b, chirp_at, 0.13, 4500.0, 3000.0, 1.0, 0.2, 1.0)
	_keep("bird2", b)

	b = _buf(0.5)
	for i in 8:
		_tone(b, i * 0.055, 0.035, 3700.0, 3900.0, 1.0, 0.3, 1.0)
	_keep("bird3", b)

	# Background loops.
	b = _buf(3.3)
	_noise(b, r, 0.0, 3.3, 1500.0, 1500.0, 1.4, 1.0, 0.0001, 0.0)
	_noise(b, r, 0.0, 3.3, 2500.0, 2500.0, 1.4, 0.45, 0.0001, 0.0, HIGH)
	_lowpass(b, 5000.0)
	_keep("rain", b, 0.3)

	# Rain heard from under a roof: a dull drumming with drips.
	b = _buf(3.3)
	_noise(b, r, 0.0, 3.3, 450.0, 450.0, 1.4, 1.0, 0.0001, 0.0, LOW)
	for i in 50:
		_noise(b, r, r.randf_range(0.0, 3.2), 0.025, r.randf_range(800.0, 1600.0), 700.0, 0.5, r.randf_range(0.15, 0.5), 0.1, 3.0)
	_keep("rain_roof", b, 0.3)

	_keep("wind", _moving(6.0, 0.5, r, 300.0, 750.0, 0.35, BAND, 0.45, 1), 0.5)
	_keep("waves", _moving(5.0, 0.4, r, 450.0, 1500.0, 1.2, LOW, 0.2, 1), 0.4)

	b = _buf(3.3)
	_noise(b, r, 0.0, 3.3, 220.0, 220.0, 1.4, 0.55, 0.0001, 0.0, LOW)
	for i in 48:
		_noise(b, r, r.randf_range(0.0, 3.2), r.randf_range(0.012, 0.05), r.randf_range(1200.0, 3200.0), 900.0, 0.6, r.randf_range(0.2, 1.0), 0.05, 3.0)
	_keep("fire", b, 0.3)

	_keep("crickets", _crickets(), 0.0)

	# Thunder: a crack, then a long low roll. Made last, so that every
	# sound above is what it was before there was thunder.
	b = _buf(4.0)
	_noise(b, r, 0.0, 0.3, 900.0, 300.0, 0.8, 1.0, 0.005, 2.0)
	_noise(b, r, 0.1, 3.8, 110.0, 60.0, 1.2, 0.9, 0.15, 1.5, LOW)
	for i in 5:
		_noise(b, r, 0.4 + i * 0.5 + r.randf() * 0.3, 0.6, 140.0, 70.0, 1.0, 0.5, 0.05, 2.0, LOW)
	_keep("thunder", b)


# --- Building blocks --------------------------------------------------------

static func _buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


## Add filtered noise to `buf`, `at` seconds in. The filter glides from `f0`
## to `f1` Hz; a smaller `damp` makes it more tuned. The loudest point is
## `gain`. It swells over the first `attack` of its length and then dies away,
## faster for a bigger `power` (0 keeps it level).
static func _noise(buf: PackedFloat32Array, r: RandomNumberGenerator, at: float, length: float, f0: float, f1: float, damp: float, gain: float, attack: float = 0.02, power: float = 2.0, mode: int = BAND) -> void:
	var start: int = int(at * RATE)
	var n: int = mini(int(length * RATE), buf.size() - start)
	if n <= 0:
		return
	var tmp := PackedFloat32Array()
	tmp.resize(n)
	var low := 0.0
	var band := 0.0
	var peak := 0.0001
	var glide: bool = not is_equal_approx(f0, f1)
	var f: float = 2.0 * sin(PI * minf(f0, 3400.0) / RATE)
	for i in n:
		var u: float = float(i) / n
		if glide and i % 16 == 0:
			f = 2.0 * sin(PI * minf(lerpf(f0, f1, u), 3400.0) / RATE)
		var high: float = r.randf_range(-1.0, 1.0) - low - damp * band
		band += f * high
		low += f * band
		var v: float = band
		if mode == LOW:
			v = low
		elif mode == HIGH:
			v = high
		v *= minf(u / attack, 1.0)
		if power > 0.0:
			v *= pow(1.0 - u, power)
		tmp[i] = v
		peak = maxf(peak, absf(v))
	var k: float = gain / peak
	for i in n:
		buf[start + i] += tmp[i] * k


## Add a tone gliding from `f0` to `f1` Hz: a pure one, or a buzzy one if
## `saw`. `vib` wobbles the pitch by that fraction, `vib_hz` times a second.
static func _tone(buf: PackedFloat32Array, at: float, length: float, f0: float, f1: float, gain: float, attack: float = 0.02, power: float = 2.0, saw: bool = false, vib_hz: float = 0.0, vib: float = 0.0) -> void:
	var start: int = int(at * RATE)
	var n: int = mini(int(length * RATE), buf.size() - start)
	var phase := 0.0
	for i in n:
		var u: float = float(i) / n
		var f: float = lerpf(f0, f1, u)
		if vib > 0.0:
			f *= 1.0 + vib * sin(TAU * vib_hz * i / RATE)
		phase += f / RATE
		var v: float = (fmod(phase, 1.0) * 2.0 - 1.0) if saw else sin(phase * TAU)
		buf[start + i] += v * gain * minf(u / attack, 1.0) * pow(1.0 - u, power)


## Something small dropping into water.
static func _plop(buf: PackedFloat32Array, r: RandomNumberGenerator, at: float, gain: float) -> void:
	_tone(buf, at, 0.09, 300.0, 700.0, gain, 0.1, 1.5)
	_noise(buf, r, at + 0.03, 0.2, 900.0, 1600.0, 0.8, gain * 0.35, 0.2, 2.0)


static func _lowpass(buf: PackedFloat32Array, hz: float) -> void:
	var a: float = 1.0 - exp(-TAU * hz / RATE)
	var y := 0.0
	for i in buf.size():
		y += a * (buf[i] - y)
		buf[i] = y


## Make the loudness flutter `hz` times a second.
static func _tremolo(buf: PackedFloat32Array, hz: float, depth: float) -> void:
	for i in buf.size():
		buf[i] *= 1.0 - depth * (0.5 + 0.5 * sin(TAU * hz * i / RATE))


## Noise that rises and falls `cycles` times, for wind and waves. Returns
## `fade` extra seconds for blending the end into the start.
static func _moving(seconds: float, fade: float, r: RandomNumberGenerator, f_lo: float, f_hi: float, damp: float, mode: int, quiet: float, cycles: int) -> PackedFloat32Array:
	var n: int = int(seconds * RATE)
	var b := _buf(seconds + fade)
	var low := 0.0
	var band := 0.0
	var f := 0.1
	var m := 0.0
	for i in b.size():
		if i % 16 == 0:
			m = 0.5 - 0.5 * cos(TAU * cycles * i / n)
			f = 2.0 * sin(PI * lerpf(f_lo, f_hi, m) / RATE)
		var high: float = r.randf_range(-1.0, 1.0) - low - damp * band
		band += f * high
		low += f * band
		b[i] = (low if mode == LOW else band) * lerpf(quiet, 1.0, m * m)
	return b


## A long rising and falling call.
static func _howl(r: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _buf(2.6)
	var n: int = b.size()
	var phase := 0.0
	for i in n:
		var u: float = float(i) / n
		var f: float = 300.0 + 170.0 * smoothstep(0.0, 0.25, u) - 90.0 * smoothstep(0.7, 1.0, u)
		f *= 1.0 + 0.008 * sin(TAU * 5.0 * i / RATE)
		phase += f / RATE
		var env: float = smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.75, 1.0, u))
		var p: float = phase * TAU
		b[i] = (sin(p) + 0.35 * sin(p * 2.0) + 0.12 * sin(p * 3.0)) * env
	_noise(b, r, 0.0, 2.6, 900.0, 900.0, 0.8, 0.04, 0.2, 1.0)
	return b


## Two crickets chirping in bursts. It repeats exactly, so needs no blending.
static func _crickets() -> PackedFloat32Array:
	var b := _buf(2.4)
	# Each cricket: pitch, seconds between bursts, pulses per burst, loudness.
	for cricket in [[4300.0, 0.3, 3, 1.0], [3900.0, 0.4, 4, 0.55]]:
		var bursts: int = roundi(2.4 / cricket[1])
		for k in bursts:
			for pulse in cricket[2]:
				var start: int = int((k * cricket[1] + pulse * 0.03) * RATE)
				var n: int = int(0.018 * RATE)
				for i in n:
					if start + i < b.size():
						var env: float = sin(PI * i / n)
						b[start + i] += sin(TAU * cricket[0] * i / RATE) * env * env * cricket[3]
	return b


## Blend the last `fade` seconds into the first so the sound repeats smoothly.
static func _seamless(buf: PackedFloat32Array, fade: float) -> PackedFloat32Array:
	var f: int = int(fade * RATE)
	var n: int = buf.size() - f
	var out := buf.slice(0, n)
	for i in f:
		var t: float = float(i) / f
		out[i] = buf[i] * sqrt(t) + buf[n + i] * sqrt(1.0 - t)
	return out


## Store a finished sound at full volume. A `loop_fade` of 0 or more makes it
## repeat, blending that many seconds of the end into the start.
static func _keep(sound: String, buf: PackedFloat32Array, loop_fade: float = -1.0) -> void:
	if loop_fade > 0.0:
		buf = _seamless(buf, loop_fade)
	var count: int = buf.size()
	if loop_fade < 0.0:
		# No click when a one-off sound ends.
		for i in mini(64, count):
			buf[count - 1 - i] *= i / 64.0
	var peak := 0.0001
	for v in buf:
		peak = maxf(peak, absf(v))
	var k: float = 0.9 * 32767.0 / peak
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		bytes.encode_s16(i * 2, int(buf[i] * k))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	if loop_fade >= 0.0:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = count
	cache[sound] = wav
