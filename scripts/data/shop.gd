class_name Shop
extends RefCounted
## Market + altın ekonomisi (yalnızca KOZMETİK).
##
## Altın kural korunur: satın alınan hiçbir şey hasarı/canı/hızı değiştirmez.
## Ürünler yalnızca görünümü değiştirir (altın kostüm, zırh, kemer, sandalye).
##
## Altın: galibiyette 50 + zorluk seviyesi x 8, yenilgide 15.
## Sonuç ekranında "2X ALTIN" ödüllü reklamı izleyerek o maçın altını ikiye katlanır.
## Tüm ilerleme `user://brawl_shop.cfg` içinde saklanır.

const SAVE_PATH := "user://brawl_shop.cfg"
const SECTION := "shop"
const WIN_COINS := 50
const WIN_PER_LEVEL := 8
const LOSS_COINS := 15

## Her karakter için ortak kozmetik katalog (görsel; istatistik etkisi YOK).
const ITEMS := [
	{
		"id": "gold", "name": "ALTIN SERİ", "kind": "kostüm", "price": 250,
		"desc": "Siyah-altın kostüm ve altın aksesuarlar",
	},
	{
		"id": "armor", "name": "ZIRH", "kind": "aksesuar", "price": 350,
		"desc": "Altın omuz zırhları (sadece görünüm)",
	},
	{
		"id": "belt", "name": "ŞAMPİYON KEMERİ", "kind": "aksesuar", "price": 450,
		"desc": "Belde parlayan şampiyonluk kemeri",
	},
	{
		"id": "chair", "name": "ÇELİK SANDALYE", "kind": "aksesuar", "price": 600,
		"desc": "Sırtında katlanır çelik sandalye",
	},
]

static var _loaded: bool = false
## Testlerde gerçek `user://brawl_shop.cfg` kaydını bozmamak için kapatılabilir.
static var _persist: bool = true
static var coins: int = 0
static var owned: Dictionary = {}      # {"rhea:gold": true, ...}
static var equipped: Dictionary = {}   # {"rhea": "gold", ...}


# ---------------------------------------------------------------- katalog

static func item_def(id: String) -> Dictionary:
	for it in ITEMS:
		if str(it["id"]) == id:
			return it
	return {}


static func item_key(char_key: String, id: String) -> String:
	return char_key + ":" + id


static func max_price() -> int:
	var m := 0
	for it in ITEMS:
		m = maxi(m, int(it["price"]))
	return m


# ---------------------------------------------------------------- kayıt

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	coins = 0
	owned = {}
	equipped = {}
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	coins = maxi(0, int(cfg.get_value(SECTION, "coins", 0)))
	var raw_owned = cfg.get_value(SECTION, "owned", [])
	if raw_owned is Array:
		for k in raw_owned:
			owned[str(k)] = true
	var raw_eq = cfg.get_value(SECTION, "equipped", {})
	if raw_eq is Dictionary:
		for ck in raw_eq:
			var id := str(raw_eq[ck])
			if not item_def(id).is_empty() and owned.has(item_key(str(ck), id)):
				equipped[str(ck)] = id


static func save_state() -> void:
	if not _persist:
		return
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value(SECTION, "coins", coins)
	var arr: Array = owned.keys()
	arr.sort()
	cfg.set_value(SECTION, "owned", arr)
	cfg.set_value(SECTION, "equipped", equipped.duplicate())
	cfg.save(SAVE_PATH)


## Sadece testler için: bellekteki durumu sıfırlar (diskteki kayda dokunmaz).
static func reset_memory_for_tests() -> void:
	_loaded = true
	_persist = false
	coins = 0
	owned = {}
	equipped = {}


# ---------------------------------------------------------------- altın

static func add_coins(amount: int) -> void:
	_ensure_loaded()
	coins = maxi(0, coins + amount)
	save_state()


## Maç sonu altını: galibiyette 50 + seviye x 8, yenilgide 15.
static func reward_for(won: bool, level: int) -> int:
	if not won:
		return LOSS_COINS
	return WIN_COINS + clampi(level, 0, Difficulty.MAX_LEVEL) * WIN_PER_LEVEL


# ---------------------------------------------------------------- sahiplik / kuşanma

static func is_owned(char_key: String, id: String) -> bool:
	_ensure_loaded()
	return owned.has(item_key(char_key, id))


static func equipped_id(char_key: String) -> String:
	_ensure_loaded()
	return str(equipped.get(char_key, ""))


static func is_equipped(char_key: String, id: String) -> bool:
	return equipped_id(char_key) == id


static func can_buy(char_key: String, id: String) -> bool:
	_ensure_loaded()
	var def := item_def(id)
	if def.is_empty() or is_owned(char_key, id):
		return false
	return coins >= int(def["price"])


## Satın al: altından düşer, sahipliğe ekler ve otomatik kuşandırır.
static func buy(char_key: String, id: String) -> bool:
	_ensure_loaded()
	if not can_buy(char_key, id):
		return false
	coins -= int(item_def(id)["price"])
	owned[item_key(char_key, id)] = true
	equipped[char_key] = id
	save_state()
	return true


## Kuşan: "default" (veya "") verilirse kozmetik çıkarılır. Sahip olunmayan kuşanılamaz.
static func equip(char_key: String, id: String) -> bool:
	_ensure_loaded()
	if id == "" or id == "default":
		equipped.erase(char_key)
		save_state()
		return true
	if not is_owned(char_key, id):
		return false
	equipped[char_key] = id
	save_state()
	return true
