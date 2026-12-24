class_name CharacterData
extends RefCounted
## TEK VERI KAYNAGI: karakter isimleri, süper adlari ve renkleri.
## Yayin oncesi gercek WWE isimlerini degistirmek icin yalnizca bu dosyayi duzenleyin.
## (Oyun mekanigi/guc degerleri burada DEGIL, EqualStats'tadir: herkes esit.)

const ORDER: Array[String] = ["rhea", "iosky", "cena", "undertaker", "rey", "dominik"]

const DATA := {
	"rhea": {
		"name": "Rhea Ripley",
		"short": "RHEA",
		"super": "RIPTIDE!",
		"accent": Color(0.62, 0.36, 0.95),      # mor
		"accent2": Color(0.94, 0.74, 0.25),     # altin
		"bio": "Siyah deri ceket, mor detay, zincirli kemer",
	},
	"iosky": {
		"name": "Iyo Sky",
		"short": "IYO SKY",
		"super": "MOONSAULT!",
		"accent": Color(0.13, 0.83, 0.93),      # camgobegi
		"accent2": Color(0.92, 0.22, 0.27),     # kirmizi
		"bio": "Siyah sac + camgobegi tutamlar, kirmizi-altin pelerin",
	},
	"cena": {
		"name": "John Cena",
		"short": "CENA",
		"super": "ATTITUDE ADJ.!",
		"accent": Color(0.20, 0.82, 0.30),      # yesil
		"accent2": Color(1.0, 0.84, 0.16),      # sari
		"bio": "Yesil sapka ve tisort, mavi kot sort, yesil-beyaz ayakkabi",
	},
	"undertaker": {
		"name": "Undertaker",
		"short": "UNDERTAKER",
		"super": "TOMBSTONE!",
		"accent": Color(0.55, 0.34, 0.97),      # mor
		"accent2": Color(0.62, 0.64, 0.70),     # gri
		"bio": "Genis siyah sapka, uzun pardoesu, mor kravat ve eldiven",
	},
	"rey": {
		"name": "Rey Mysterio",
		"short": "REY",
		"super": "619!",
		"accent": Color(0.23, 0.51, 0.96),      # mavi
		"accent2": Color(1.0, 0.78, 0.20),      # altin
		"bio": "Mavi-kirmizi-altin Lucha maskesi, altin kemer, bol pantolon",
	},
	"dominik": {
		"name": "Dominik Mysterio",
		"short": "DOMINIK",
		"super": "FROG SPLASH!",
		"accent": Color(0.68, 0.38, 0.96),      # acik mor
		"accent2": Color(0.35, 0.20, 0.55),     # koyu mor
		"bio": "Mullet, mor bandana, ince biyik, Judgment Day yeleji",
	},
}


static func get_char(id: String) -> Dictionary:
	if DATA.has(id):
		return DATA[id]
	return DATA[ORDER[0]]


static func display_name(id: String) -> String:
	return str(get_char(id)["name"])


static func super_name(id: String) -> String:
	return str(get_char(id)["super"])


static func accent(id: String) -> Color:
	return get_char(id)["accent"]


static func accent2(id: String) -> Color:
	return get_char(id)["accent2"]


static func random_id(rng: RandomNumberGenerator) -> String:
	return ORDER[rng.randi_range(0, ORDER.size() - 1)]


## Rakip icin rastgele karakter: mumkunse oyuncununkinden farkli.
static func random_opponent(rng: RandomNumberGenerator, exclude_id: String = "") -> String:
	var pool: Array[String] = []
	for id in ORDER:
		if id != exclude_id:
			pool.append(id)
	if pool.is_empty():
		return ORDER[0]
	return pool[rng.randi_range(0, pool.size() - 1)]
