extends Node
## Procedural, license-clean sound bank. Engine, tyre, UI and race sounds are
## synthesized locally; the game ships with no third-party audio dependency.

const MIX_RATE := 22050
var _streams := {}
var _music_player: AudioStreamPlayer

func _ready() -> void:
	_streams["engine"] = _make_engine()
	_streams["skid"] = _make_noise(0.7, 0.32)
	_streams["click"] = _make_click()
	_streams["collision"] = _make_collision()
	_streams["win"] = _make_win()
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "ProceduralMusic"
	_music_player.bus = "Music"
	_music_player.stream = _make_music()
	_music_player.volume_db = -9.0
	add_child(_music_player)

func start_music() -> void:
	if not _music_player.playing:
		_music_player.play()

func stop_music() -> void:
	_music_player.stop()

func engine_stream() -> AudioStreamWAV:
	return _streams["engine"]

func skid_stream() -> AudioStreamWAV:
	return _streams["skid"]

func play_ui() -> void:
	_play_once(_streams["click"], "SFX", -8.0)

func play_collision(strength: float = 1.0) -> void:
	_play_once(_streams["collision"], "SFX", lerpf(-14.0, -3.0, clampf(strength, 0.0, 1.0)))

func play_win() -> void:
	_play_once(_streams["win"], "SFX", -4.0)

func update_engine(player: AudioStreamPlayer3D, rpm_ratio: float, throttle: float, pitch_bias: float = 1.0) -> void:
	if player == null:
		return
	player.pitch_scale = lerpf(0.62, 2.35, clampf(rpm_ratio, 0.0, 1.0)) * pitch_bias
	player.volume_db = lerpf(-19.0, -5.5, clampf(throttle * 0.75 + rpm_ratio * 0.35, 0.0, 1.0))

func _play_once(stream: AudioStream, bus: String, volume_db: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	player.volume_db = volume_db
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)

func _wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i: int in samples.size():
		var value := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, value)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav

func _make_engine() -> AudioStreamWAV:
	var length := 0.65
	var count := int(MIX_RATE * length)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i: int in count:
		var t := float(i) / MIX_RATE
		var phase := fmod(t * 73.0, 1.0)
		var saw := phase * 2.0 - 1.0
		var fundamental := sin(TAU * 73.0 * t)
		var second := 0.45 * sin(TAU * 146.0 * t + 0.2)
		var third := 0.25 * sin(TAU * 219.0 * t)
		var pulse := 0.84 + 0.16 * sin(TAU * 18.25 * t)
		samples[i] = (saw * 0.24 + fundamental * 0.34 + second + third) * pulse * 0.35
	return _wav(samples, true)

func _make_noise(duration: float, amount: float) -> AudioStreamWAV:
	var count := int(MIX_RATE * duration)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var previous := 0.0
	for i: int in count:
		var white := randf_range(-1.0, 1.0)
		previous = lerpf(previous, white, 0.35)
		samples[i] = previous * amount
	return _wav(samples, true)

func _make_click() -> AudioStreamWAV:
	var count := int(MIX_RATE * 0.07)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i: int in count:
		var t := float(i) / MIX_RATE
		var envelope := exp(-t * 65.0)
		samples[i] = sin(TAU * 920.0 * t) * envelope * 0.4
	return _wav(samples)

func _make_collision() -> AudioStreamWAV:
	var count := int(MIX_RATE * 0.28)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i: int in count:
		var t := float(i) / MIX_RATE
		samples[i] = (randf_range(-1.0, 1.0) * 0.45 + sin(TAU * 65.0 * t) * 0.5) * exp(-t * 13.0)
	return _wav(samples)

func _make_win() -> AudioStreamWAV:
	var duration := 1.8
	var count := int(MIX_RATE * duration)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var notes := [261.63, 329.63, 392.0, 523.25]
	for i: int in count:
		var t := float(i) / MIX_RATE
		var note_index := mini(int(t / 0.34), notes.size() - 1)
		var local_t := fmod(t, 0.34)
		var envelope := clampf(local_t * 12.0, 0.0, 1.0) * exp(-local_t * 2.7)
		samples[i] = (sin(TAU * notes[note_index] * t) + 0.3 * sin(TAU * notes[note_index] * 2.0 * t)) * envelope * 0.32
	return _wav(samples)

func _make_music() -> AudioStreamWAV:
	var duration := 6.0
	var count := int(MIX_RATE * duration)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i: int in count:
		var t := float(i) / MIX_RATE
		var chord := sin(TAU * 110.0 * t) * 0.18 + sin(TAU * 164.81 * t) * 0.12 + sin(TAU * 220.0 * t) * 0.08
		var pulse := 0.7 + 0.3 * sin(TAU * 0.5 * t)
		samples[i] = chord * pulse * 0.45
	return _wav(samples, true)