extends Node

signal died
signal changed

const MAX_VALUE = 100.0
const HUNGER_DRAIN_PER_SECOND = 0.055
const THIRST_DRAIN_PER_SECOND = 0.09
const STAMINA_DRAIN_PER_SECOND = 15.0
const STAMINA_REGEN_PER_SECOND = 13.0
const STARVATION_DAMAGE_PER_SECOND = 2.0

var health = MAX_VALUE
var hunger = MAX_VALUE
var thirst = MAX_VALUE
var stamina = MAX_VALUE
var _dead = false

func advance(delta, sprinting):
    if _dead:
        return
    hunger = max(0.0, hunger - HUNGER_DRAIN_PER_SECOND * delta)
    thirst = max(0.0, thirst - THIRST_DRAIN_PER_SECOND * delta)
    if sprinting:
        stamina = max(0.0, stamina - STAMINA_DRAIN_PER_SECOND * delta)
    else:
        stamina = min(MAX_VALUE, stamina + STAMINA_REGEN_PER_SECOND * delta)
    if hunger <= 0.0 or thirst <= 0.0:
        health = max(0.0, health - STARVATION_DAMAGE_PER_SECOND * delta)
    elif hunger > 25.0 and thirst > 25.0 and health < MAX_VALUE:
        health = min(MAX_VALUE, health + 0.04 * delta)
    emit_signal("changed")
    if health <= 0.0:
        _dead = true
        emit_signal("died")

func restore_hunger(amount):
    if amount <= 0 or _dead:
        return 0.0
    var before = hunger
    hunger = min(MAX_VALUE, hunger + amount)
    emit_signal("changed")
    return hunger - before

func restore_thirst(amount):
    if amount <= 0 or _dead:
        return 0.0
    var before = thirst
    thirst = min(MAX_VALUE, thirst + amount)
    emit_signal("changed")
    return thirst - before

func take_damage(amount):
    if amount <= 0 or _dead:
        return 0.0
    var before = health
    health = max(0.0, health - amount)
    emit_signal("changed")
    if health <= 0.0:
        _dead = true
        emit_signal("died")
    return before - health

func restore_health(amount):
    if amount <= 0 or _dead:
        return 0.0
    var before = health
    health = min(MAX_VALUE, health + amount)
    emit_signal("changed")
    return health - before

func consume_stamina(amount):
    if amount <= 0 or _dead or stamina < amount:
        return false
    stamina = max(0.0, stamina - amount)
    emit_signal("changed")
    return true

func can_sprint():
    return not _dead and stamina > 0.5

func is_dead():
    return _dead

func consume_selected_food():
    if _dead:
        return false
    var item_id = InventoryManager.get_selected_item_id()
    var definition = InventoryManager.get_item_definition(item_id)
    if not bool(definition.get("consumable", false)):
        return false
    var hunger_restore = int(definition.get("hunger_restore", 0))
    var thirst_restore = int(definition.get("thirst_restore", 0))
    if hunger_restore <= 0 and thirst_restore <= 0:
        return false
    if not InventoryManager.remove_selected_item(1):
        return false
    restore_hunger(hunger_restore)
    restore_thirst(thirst_restore)
    return true

func get_summary():
    return "HEALTH %d   HUNGER %d   THIRST %d   STAMINA %d" % [
        int(round(health)),
        int(round(hunger)),
        int(round(thirst)),
        int(round(stamina))
    ]


func validate_state(data):
    if typeof(data) != TYPE_DICTIONARY:
        return false
    for key in ["health", "hunger", "thirst", "stamina"]:
        if not data.has(key):
            return false
        var kind = typeof(data[key])
        if kind != TYPE_INT and kind != TYPE_REAL:
            return false
        var value = float(data[key])
        if value < 0.0 or value > MAX_VALUE or is_nan(value) or is_inf(value):
            return false
    return true


func export_state():
    return {
        "health": health,
        "hunger": hunger,
        "thirst": thirst,
        "stamina": stamina
    }


func import_state(data):
    if not validate_state(data):
        return false
    health = float(data["health"])
    hunger = float(data["hunger"])
    thirst = float(data["thirst"])
    stamina = float(data["stamina"])
    _dead = health <= 0.0
    emit_signal("changed")
    if _dead:
        emit_signal("died")
    return true
