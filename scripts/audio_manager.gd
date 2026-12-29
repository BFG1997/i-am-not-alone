extends Node
## Autoload "Sound". Owns all audio playback: layered ambience loops, one-shots
## and positional cues. Bus layout is created at runtime so project.godot stays simple.

const AUDIO_DIR := "res://assets/audio/"
const BUSES := {"Ambience": -3.0, "SFX": 0.0, "Music": -4.0, "Voice": -1.0}
const POOL_SIZE := 12

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_index := 0
var _loops: Dictionary = {}
var _loop_tweens: Dictionary = {}
var _looping_cache: Dictionary = {}
var master_volume := 0.85


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)


func _setup_buses() -> void:
	for bus_name in BUSES.keys():
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
		var bidx := AudioServer.get_bus_index(bus_name)
		AudioServer.set_bus_volume_db(bidx, BUSES[bus_name])
	apply_master_volume()


func apply_master_volume() -> void:
	var idx := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(idx, master_volume <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(master_volume, 0.001)))


func set_master_volume(v: float) -> void:
	master_volume = clampf(v, 0.0, 1.0)
	apply_master_volume()


func _get_stream(sound: String) -> AudioStream:
	if not _streams.has(sound):
		var path := AUDIO_DIR + sound + ".wav"
		if ResourceLoader.exists(path):
			_streams[sound] = load(path)
		else:
			push_warning("Sound: missing " + path)
			_streams[sound] = null
	return _streams[sound]


func _get_looped(sound: String) -> AudioStream:
	if _looping_cache.has(sound):
		return _looping_cache[sound]
	var s := _get_stream(sound)
	if s == null:
		return null
	if s is AudioStreamWAV:
		var d: AudioStreamWAV = s.duplicate()
		d.loop_mode = AudioStreamWAV.LOOP_FORWARD
		d.loop_begin = 0
		d.loop_end = int(round(d.get_length() * d.mix_rate))
		_looping_cache[sound] = d
		return d
	_looping_cache[sound] = s
	return s


## Non-positional one-shot.
func play(sound: String, db: float = 0.0, pitch: float = 1.0, bus: String = "SFX") -> void:
	var s := _get_stream(sound)
	if s == null:
		return
	var p := _pool[_pool_index]
	_pool_index = (_pool_index + 1) % POOL_SIZE
	p.stop()
	p.stream = s
	p.bus = bus
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


## Positional one-shot, attached to the current scene so it frees itself.
func play_at(sound: String, pos: Vector3, db: float = 0.0, pitch: float = 1.0, unit_size: float = 3.0, bus: String = "SFX") -> void:
	var s := _get_stream(sound)
	if s == null:
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = bus
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = unit_size
	p.max_distance = 30.0
	p.attenuation_filter_cutoff_hz = 9000.0
	p.attenuation_filter_db = -8.0
	p.position = pos
	scene.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## Start or re-target a named looping player.
func loop_start(sound: String, db: float = 0.0, bus: String = "Ambience", fade: float = 0.5, pitch: float = 1.0) -> void:
	var s := _get_looped(sound)
	if s == null:
		return
	var p: AudioStreamPlayer = _loops.get(sound)
	if p == null:
		p = AudioStreamPlayer.new()
		p.bus = bus
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_loops[sound] = p
	p.stream = s
	p.bus = bus
	p.pitch_scale = pitch
	_kill_tween(sound)
	if not p.playing:
		p.volume_db = -50.0
		p.play()
	if fade <= 0.0:
		p.volume_db = db
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", db, fade)
	_loop_tweens[sound] = tw


func loop_stop(sound: String, fade: float = 0.5) -> void:
	var p: AudioStreamPlayer = _loops.get(sound)
	if p == null:
		return
	_kill_tween(sound)
	if fade <= 0.0:
		p.stop()
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -55.0, fade)
	tw.tween_callback(func() -> void:
		if _loops.get(sound) == p:
			p.stop())
	_loop_tweens[sound] = tw


func loop_set_pitch(sound: String, pitch: float) -> void:
	var p: AudioStreamPlayer = _loops.get(sound)
	if p != null:
		p.pitch_scale = pitch


func loop_is_playing(sound: String) -> bool:
	var p: AudioStreamPlayer = _loops.get(sound)
	return p != null and p.playing


func loop_set_volume(sound: String, db: float, fade: float = 0.25) -> void:
	var p: AudioStreamPlayer = _loops.get(sound)
	if p == null or not p.playing:
		return
	_kill_tween(sound)
	var tw := create_tween()
	tw.tween_property(p, "volume_db", db, fade)
	_loop_tweens[sound] = tw


func stop_all(fade: float = 0.2) -> void:
	for key in _loops.keys():
		loop_stop(key, fade)
	for p in _pool:
		p.stop()


## Stop and detach every stream on shutdown so nothing keeps playing while the tree is torn down.
func _exit_tree() -> void:
	for key in _loop_tweens.keys():
		var tw: Tween = _loop_tweens[key]
		if tw != null and tw.is_valid():
			tw.kill()
	_loop_tweens.clear()
	for p in _pool:
		p.stop()
		p.stream = null
	for key in _loops.keys():
		var lp: AudioStreamPlayer = _loops[key]
		lp.stop()
		lp.stream = null
	_loops.clear()
	_streams.clear()
	_looping_cache.clear()


func _kill_tween(sound: String) -> void:
	var tw: Tween = _loop_tweens.get(sound)
	if tw != null and tw.is_valid():
		tw.kill()
	_loop_tweens.erase(sound)
