extends StaticBody

## Hinged wooden door. The opening panel disables collision so the player can pass through.
var display_name = "Wooden Door"
var is_open = false
var _closed_rotation = 0.0
var _collision = null
var _tween = null

func _ready():
    _closed_rotation = rotation.y
    _collision = get_node_or_null("DoorCollision")
    _tween = Tween.new()
    add_child(_tween)

func interact(actor):
    is_open = not is_open
    if _collision != null:
        _collision.disabled = is_open
    _tween.stop_all()
    var destination = _closed_rotation + (PI * 0.5 if is_open else 0.0)
    _tween.interpolate_property(self, "rotation:y", rotation.y, destination, 0.34, Tween.TRANS_CUBIC, Tween.EASE_OUT)
    _tween.start()
    AudioManager.play("build_place", -6.0, 0.90 if is_open else 1.04)
    if actor != null and actor.has_method("show_message"):
        actor.call("show_message", "Wooden door opened." if is_open else "Wooden door closed.")
    return true
