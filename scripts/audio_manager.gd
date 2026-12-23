extends Node

## Pooled game sound effects plus a quiet looping coastal ambience bed.
const SOUND_PATHS = {
	"wood_hit": "res://assets/audio/wood_hit.wav",
	"stone_hit": "res://assets/audio/stone_hit.wav",
	"pickup": "res://assets/audio/pickup.wav",
	"footstep": "res://assets/audio/footstep.wav",
	"build_place": "res://assets/audio/build_place.wav",
	"fire_add": "res://assets/audio/fire_add.wav",
	"enemy_hit": "res://assets/audio/enemy_hit.wav",
	"enemy_growl": "res://assets/audio/enemy_growl.wav"
}

const AMBIENCE_PATH = "res://assets/audio/shore_ambience.wav"

var _players = []
var _streams = {}
var _next_player = 0
var _ambience_player = null


func _ready():
	for index in range(10):
		var player = AudioStreamPlayer.new()
		player.name = "SFXPlayer%d" % index
		add_child(player)
		_players.append(player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "CoastalAmbience"
	_ambience_player.volume_db = -23.0
	add_child(_ambience_player)

	var ambience = load(AMBIENCE_PATH)
	if ambience != null:
		if ambience is AudioStreamSample:
			ambience.loop_mode = AudioStreamSample.LOOP_FORWARD
			ambience.loop_begin = 0
			ambience.loop_end = int(ambience.data.size() / 2)
		_ambience_player.stream = ambience


func start_ambience():
	if _ambience_player == null or _ambience_player.stream == null:
		return false
	if not _ambience_player.playing:
		_ambience_player.play()
	return true


func stop_ambience():
	if _ambience_player != null:
		_ambience_player.stop()


func play(sound_id, volume_db = -5.0, pitch_scale = 1.0):
	if not SOUND_PATHS.has(sound_id):
		push_warning("Unknown sound: " + str(sound_id))
		return false

	if not _streams.has(sound_id):
		var stream = load(SOUND_PATHS[sound_id])
		if stream == null:
			push_error("Could not load sound: " + SOUND_PATHS[sound_id])
			return false
		_streams[sound_id] = stream

	if _players.empty():
		return false

	var player = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stop()
	player.stream = _streams[sound_id]
	player.volume_db = volume_db
	player.pitch_scale = clamp(pitch_scale, 0.65, 1.45)
	player.play()
	return true
