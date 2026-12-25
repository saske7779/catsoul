extends Node
## AudioManager — música con crossfade y efectos de sonido (autoload).
## Todos los audios son OGG Vorbis locales generados proceduralmente.

const MUSIC_NAMES := ["menu", "world", "dungeon"]
const SFX_NAMES := ["attack", "damage", "buy", "portal", "chest", "click", "dodge", "victory", "levelup", "jump", "splash"]
const SFX_POOL_SIZE := 10

var _music: Dictionary = {}
var _sfx: Dictionary = {}
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _using_a: bool = true
var _current_track: String = ""
var _sfx_pool: Array = []
var _sfx_next: int = 0
var _music_bus: int = 1
var _sfx_bus: int = 2


func _ready() -> void:
	_setup_buses()
	_load_streams()
	_music_a = _make_music_player("MusicA")
	_music_b = _make_music_player("MusicB")
	for i in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		p.bus = "SFX"
		add_child(p)
		_sfx_pool.append(p)
	GameData.settings_changed.connect(apply_volumes)
	apply_volumes()


func _setup_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx == -1:
			AudioServer.add_bus()
			idx = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
		if bus_name == "Music":
			_music_bus = idx
		else:
			_sfx_bus = idx


func _load_streams() -> void:
	for n in MUSIC_NAMES:
		var path := "res://assets/audio/music/%s.ogg" % n
		if ResourceLoader.exists(path):
			_music[n] = load(path)
	for n in SFX_NAMES:
		var path := "res://assets/audio/sfx/%s.ogg" % n
		if ResourceLoader.exists(path):
			_sfx[n] = load(path)


func _make_music_player(player_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = player_name
	p.bus = "Music"
	p.volume_db = -60.0
	add_child(p)
	return p


func apply_volumes() -> void:
	var mv := clampf(float(GameData.settings.get("music", 0.7)), 0.0, 1.0)
	var sv := clampf(float(GameData.settings.get("sfx", 0.85)), 0.0, 1.0)
	AudioServer.set_bus_mute(_music_bus, mv <= 0.001)
	AudioServer.set_bus_volume_db(_music_bus, linear_to_db(maxf(mv, 0.001)))
	AudioServer.set_bus_mute(_sfx_bus, sv <= 0.001)
	AudioServer.set_bus_volume_db(_sfx_bus, linear_to_db(maxf(sv, 0.001)))


func play_music(track: String, fade: float = 0.9) -> void:
	if track == _current_track:
		return
	_current_track = track
	var from_player := _music_a if _using_a else _music_b
	var to_player := _music_b if _using_a else _music_a
	_using_a = not _using_a
	var stream: AudioStream = _music.get(track)
	if stream == null:
		to_player.stop()
		from_player.stop()
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	to_player.stream = stream
	to_player.volume_db = -40.0
	to_player.play()
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(to_player, "volume_db", 0.0, fade)
	if from_player.playing:
		tw.tween_property(from_player, "volume_db", -50.0, fade)
		tw.chain().tween_callback(from_player.stop)


func stop_music(fade: float = 0.5) -> void:
	_current_track = ""
	for p in [_music_a, _music_b]:
		if p.playing:
			var tw := create_tween()
			tw.tween_property(p, "volume_db", -50.0, fade)
			tw.tween_callback(p.stop)


func play_sfx(sfx_name: String, pitch_var: float = 0.05, vol_db: float = 0.0) -> void:
	var stream: AudioStream = _sfx.get(sfx_name)
	if stream == null:
		return
	var player: AudioStreamPlayer = null
	for i in SFX_POOL_SIZE:
		var cand: AudioStreamPlayer = _sfx_pool[(_sfx_next + i) % SFX_POOL_SIZE]
		if not cand.playing:
			player = cand
			_sfx_next = (_sfx_next + i + 1) % SFX_POOL_SIZE
			break
	if player == null:
		player = _sfx_pool[_sfx_next]
		_sfx_next = (_sfx_next + 1) % SFX_POOL_SIZE
	player.stream = stream
	player.volume_db = vol_db
	player.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	player.play()


func play_click() -> void:
	play_sfx("click", 0.03, -4.0)
