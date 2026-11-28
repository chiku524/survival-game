extends Node
## Background sound that follows the local player: rain, wind, waves at the
## shore, crickets at night, and birds by day.

const Sounds := preload("res://src/sounds.gd")

var world
var rain: AudioStreamPlayer
var roof: AudioStreamPlayer
var wind: AudioStreamPlayer
var waves: AudioStreamPlayer
var crickets: AudioStreamPlayer
## 1 under a roof, 0 in the open; eased so walking indoors is not a hard cut.
var cover := 0.0
var night := 0.0
## How close the water is, from 0 (out of earshot) to 1 (standing in it).
var shore := 0.0
var shore_target := 0.0
var shore_timer := 0.0
var bird_timer := 4.0


func _ready() -> void:
	rain = Sounds.loop(self, "rain", -80.0)
	roof = Sounds.loop(self, "rain_roof", -80.0)
	wind = Sounds.loop(self, "wind", -80.0)
	waves = Sounds.loop(self, "waves", -80.0)
	crickets = Sounds.loop(self, "crickets", -80.0)
	night = 1.0 if world.is_night() else 0.0


func _process(delta: float) -> void:
	var player = world.player
	var wet: float = world.rain_amount
	# Snow falls without a sound.
	var rainy: float = wet * (1.0 - world.snow_here)
	cover = move_toward(cover, 1.0 if player.sheltered else 0.0, delta * 2.5)
	night = move_toward(night, 1.0 if world.is_night() else 0.0, delta * 0.15)

	shore_timer -= delta
	if shore_timer <= 0.0:
		shore_timer = 0.5
		shore_target = _water_nearby(player.global_position)
	shore = move_toward(shore, shore_target, delta * 0.6)

	_level(rain, rainy * (1.0 - 0.8 * cover), -9.0)
	_level(roof, rainy * cover, -7.0)
	_level(wind, lerpf(0.35, 1.0, maxf(rainy, world.storm_amount)) * (1.0 - 0.5 * cover), lerpf(-19.0, -12.0, world.storm_amount))
	_level(waves, shore, -15.0)
	_level(crickets, night * (1.0 - wet), -27.0)

	# A bird calls from somewhere in the trees every few seconds on a dry day.
	bird_timer -= delta
	if bird_timer <= 0.0:
		bird_timer = randf_range(3.0, 10.0)
		if night < 0.3 and wet < 0.3:
			var a: float = randf() * TAU
			var far: float = randf_range(12.0, 30.0)
			var at: Vector3 = player.global_position + Vector3(cos(a) * far, randf_range(4.0, 9.0), sin(a) * far)
			Sounds.play_at(world, at, ["bird1", "bird2", "bird3"].pick_random(), -9.0, randf_range(0.85, 1.25), 70.0)


## Loudness from 0 to 1, where 1 plays at `peak_db`.
func _level(player: AudioStreamPlayer, amount: float, peak_db: float) -> void:
	player.stream_paused = amount < 0.002
	player.volume_db = linear_to_db(maxf(amount, 0.002)) + peak_db


func _water_nearby(from: Vector3) -> float:
	var terrain = world.terrain
	if from.y < terrain.water_level + 0.5:
		return 1.0
	var rings := [[5.0, 0.9], [12.0, 0.55], [20.0, 0.25]]
	for ring in rings:
		for i in 8:
			var a: float = i * TAU / 8.0
			if terrain.height_at(from.x + cos(a) * ring[0], from.z + sin(a) * ring[0]) < terrain.water_level - 0.1:
				return ring[1]
	return 0.0
