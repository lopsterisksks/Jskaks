extends Node
## Глобальные данные игры: предметы, карты, монеты, инвентарь, ранг, статистика.

const SAVE_PATH := "user://save.json"
const RANKS := ["Бронза", "Серебро", "Золото", "Платина", "Алмаз", "Мастер", "Легенда"]
const RARITY_NAMES := {
	"common": "Обычный", "rare": "Редкий", "epic": "Эпический", "legendary": "Легендарный",
}
const RARITY_COLORS := {
	"common": Color("b0b7c3"), "rare": Color("4b9dff"),
	"epic": Color("b45bff"), "legendary": Color("ffb02e"),
}

var items: Dictionary = {}
var maps: Array = []
var coins: int = 1000
var owned: Array = []
var equipped: Dictionary = {}
var active_slot: String = "rifle"
var selected_map: String = "dust"
var stats: Dictionary = {"matches": 0, "wins": 0, "kills": 0, "deaths": 0, "elo": 1000}


func _ready() -> void:
	_load_items()
	_load_maps()
	_load_save()


func _read_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error(path + " not found")
		return null
	return JSON.parse_string(f.get_as_text())


func _load_items() -> void:
	var data = _read_json("res://data/items.json")
	if typeof(data) != TYPE_DICTIONARY:
		return
	for it in data["items"]:
		items[it["id"]] = it
		if it.get("starter", false):
			owned.append(it["id"])
			equipped[it["slot"]] = it["id"]


func _load_maps() -> void:
	var data = _read_json("res://data/maps.json")
	if typeof(data) == TYPE_DICTIONARY:
		maps = data["maps"]


func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	coins = int(data.get("coins", coins))
	owned = data.get("owned", owned)
	equipped = data.get("equipped", equipped)
	active_slot = str(data.get("active_slot", active_slot))
	selected_map = str(data.get("selected_map", selected_map))
	var s: Dictionary = data.get("stats", {})
	for k in stats.keys():
		stats[k] = int(s.get(k, stats[k]))


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"coins": coins, "owned": owned, "equipped": equipped,
		"active_slot": active_slot, "selected_map": selected_map, "stats": stats,
	}))


func col(s: Variant) -> Color:
	return Color.html(str(s))


func item_color(slot: String) -> Color:
	var id: String = str(equipped.get(slot, ""))
	if id == "" or not items.has(id):
		return Color("8a8f98")
	return col(items[id]["color"])


func current_map() -> Dictionary:
	for m in maps:
		if m["id"] == selected_map:
			return m
	return maps[0]


func buy(id: String) -> bool:
	var it: Dictionary = items[id]
	var price: int = int(it["price"])
	if id in owned or coins < price:
		return false
	coins -= price
	owned.append(id)
	save()
	return true


func equip(id: String) -> void:
	if id in owned:
		equipped[items[id]["slot"]] = id
		save()


func rank_index() -> int:
	return clampi(int((stats["elo"] - 700) / 250.0), 0, RANKS.size() - 1)


func rank_name() -> String:
	return RANKS[rank_index()]


func rarity_name(r: String) -> String:
	return RARITY_NAMES.get(r, r)


func add_match(win: bool, kills: int, deaths: int) -> void:
	stats["matches"] += 1
	stats["kills"] += kills
	stats["deaths"] += deaths
	if win:
		stats["wins"] += 1
	stats["elo"] = maxi(0, stats["elo"] + (25 if win else -20))
	coins += (150 if win else 60) + kills * 5
	save()
