extends Node

## Pooled original WAV sound effects for Project Outlands.
const SOUND_PATHS = {
 "wood_hit":"res://assets/audio/wood_hit.wav",
 "stone_hit":"res://assets/audio/stone_hit.wav",
 "pickup":"res://assets/audio/pickup.wav",
 "footstep":"res://assets/audio/footstep.wav",
 "build_place":"res://assets/audio/build_place.wav",
 "fire_add":"res://assets/audio/fire_add.wav",
 "enemy_hit":"res://assets/audio/enemy_hit.wav",
 "enemy_growl":"res://assets/audio/enemy_growl.wav"
}
var _players=[]
var _streams={}
var _next_player=0
func _ready():
 for i in range(10):
  var p=AudioStreamPlayer.new()
  p.name="SFXPlayer%d"%i
  add_child(p)
  _players.append(p)
func play(sound_id,volume_db=-5.0,pitch_scale=1.0):
 if not SOUND_PATHS.has(sound_id):
  push_warning("Unknown sound: "+str(sound_id))
  return false
 if not _streams.has(sound_id):
  var stream=load(SOUND_PATHS[sound_id])
  if stream==null:
   push_error("Could not load sound: "+SOUND_PATHS[sound_id])
   return false
  _streams[sound_id]=stream
 if _players.empty():
  return false
 var p=_players[_next_player]
 _next_player=(_next_player+1)%_players.size()
 p.stop()
 p.stream=_streams[sound_id]
 p.volume_db=volume_db
 p.pitch_scale=clamp(pitch_scale,0.65,1.45)
 p.play()
 return true
