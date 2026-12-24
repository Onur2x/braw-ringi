extends Node
## "Sound" autoload'u: SoundPool mantığında çalar.
## Ses dosyası taşımıyoruz; tüm efektler açılışta kısa süre içinde PCM olarak üretilir.
## (Android'de da ek dosya/izin gerektirmez.) İstenirse res://assets/sfx/ altına
## gerçek dosyalar konup _generate_all() içindeki stream'ler değiştirilebilir.

const RATE := 22050
const POOL_SIZE := 10
const CROWD_RATE := 8000

const BASE_DB := {
	"bell": -5.0,
	"punch": -2.0,
	"slam": 0.0,
	"jump": -7.0,
	"whoosh": -9.0,
	"super": -1.0,
	"ko": -3.0,
	"cheer": -5.0,
	"click": -9.0,
	"slam_miss": -6.0,
}

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _crowd_player: AudioStreamPlayer
var _crowd_target_db: float = -60.0
var _crowd_active: bool = false
var _noise_state: int = 123456789


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_generate_all()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "Voices%d" % i
		add_child(p)
		_players.append(p)
	_crowd_player = AudioStreamPlayer.new()
	_crowd_player.name = "CrowdLoop"
	_crowd_player.volume_db = -60.0
	add_child(_crowd_player)
	_crowd_player.stream = _make_crowd_loop()
	if not AudioServer.get_bus_index("Master") == -1:
		pass


func _process(delta: float) -> void:
	if _crowd_player == null:
		return
	var target := -24.0 if _crowd_active else -60.0
	_crowd_player.volume_db = move_toward(_crowd_player.volume_db, target, delta * 45.0)
	if _crowd_active:
		if not _crowd_player.playing:
			_crowd_player.play()
	elif _crowd_player.playing and _crowd_player.volume_db <= -59.0:
		_crowd_player.stop()


## Sahne içi kalabalık uğultusunu açar/kapatır.
func set_crowd(active: bool) -> void:
	_crowd_active = active
	if active and _crowd_player != null and not _crowd_player.playing:
		_crowd_player.volume_db = -46.0
		_crowd_player.play()


func play(sound: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _streams.has(sound) or _players.is_empty():
		return
	var player: AudioStreamPlayer = null
	for i in _players.size():
		var idx := (_next_player + i) % _players.size()
		if not _players[idx].playing:
			player = _players[idx]
			_next_player = (idx + 1) % _players.size()
			break
	if player == null:
		player = _players[_next_player]
		_next_player = (_next_player + 1) % _players.size()
	player.stream = _streams[sound]
	player.volume_db = float(BASE_DB.get(sound, -3.0)) + volume_db
	player.pitch_scale = clampf(pitch, 0.5, 2.0)
	player.play()


func has_sound(sound: String) -> bool:
	return _streams.has(sound)


# ================================================================ sentez

func _generate_all() -> void:
	_streams["bell"] = _make_bell()
	_streams["punch"] = _make_punch()
	_streams["slam"] = _make_slam()
	_streams["jump"] = _make_jump()
	_streams["whoosh"] = _make_whoosh()
	_streams["super"] = _make_super()
	_streams["ko"] = _make_ko()
	_streams["cheer"] = _make_cheer()
	_streams["click"] = _make_click()


func _randf() -> float:
	# Basit, hızlı deterministik gürültü üreteci (her açılışta aynı sesler).
	_noise_state = (_noise_state * 1103515245 + 12345) & 0x7FFFFFFF
	return float(_noise_state) / float(0x3FFFFFFF) - 1.0


func _to_wav(samples: PackedFloat32Array, rate: int = RATE, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	var peak := 0.0001
	for s in samples:
		peak = maxf(peak, absf(s))
	var gain := 0.92 / peak if peak > 0.0001 else 1.0
	for i in samples.size():
		var v := int(clampf(samples[i] * gain, -1.0, 1.0) * 32767.0)
		if v < 0:
			v += 65536
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _make_bell() -> AudioStreamWAV:
	var dur := 2.15
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var strikes := [0.0, 0.68, 1.36]
	var partials := [[720.0, 1.0, 3.2], [1088.0, 0.6, 4.6], [1990.0, 0.38, 7.0], [2930.0, 0.22, 10.0], [4120.0, 0.12, 14.0]]
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for st in strikes:
			var ts: float = t - float(st)
			if ts < 0.0:
				continue
			var click := _randf() * exp(-ts * 380.0) * 0.35
			var attack := 1.0 - exp(-ts * 260.0)
			var body := 0.0
			for p in partials:
				body += sin(TAU * float(p[0]) * ts) * float(p[1]) * exp(-ts * float(p[2]))
			body += sin(TAU * 180.0 * ts) * 0.35 * exp(-ts * 6.0)
			v += (body * attack * 0.42) + click
		out[i] = v
	return _to_wav(out)


func _make_punch() -> AudioStreamWAV:
	var dur := 0.24
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += 0.22 * (_randf() - lp)  # yumruk gövdesi: kalın gürültü
		var freq := 78.0 * exp(-t * 9.0) + 44.0
		phase += TAU * freq / RATE
		var thud := sin(phase) * exp(-t * 19.0)
		var smack := lp * exp(-t * 34.0) * 2.4
		var crack := _randf() * exp(-t * 150.0) * 0.55
		var env := 1.0 - exp(-t * 900.0)
		out[i] = (thud * 0.85 + smack + crack) * env
	return _to_wav(out)


func _make_slam() -> AudioStreamWAV:
	var dur := 0.55
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += 0.10 * (_randf() - lp)
		var freq := 62.0 * exp(-t * 6.5) + 30.0
		phase += TAU * freq / RATE
		var boom := sin(phase) * exp(-t * 7.5)
		var rumble := lp * exp(-t * 12.0) * 3.6
		var crack := _randf() * exp(-t * 90.0) * 0.8
		var env := 1.0 - exp(-t * 700.0)
		out[i] = (boom * 0.95 + rumble + crack) * env
	return _to_wav(out)


func _make_jump() -> AudioStreamWAV:
	var dur := 0.24
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / dur
		var freq := 230.0 + 430.0 * u * u
		phase += TAU * freq / RATE
		var env := sin(PI * u)
		out[i] = (sin(phase) + 0.25 * sin(phase * 2.0)) * env * 0.8
	return _to_wav(out)


func _make_whoosh() -> AudioStreamWAV:
	var dur := 0.18
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / dur
		var white := _randf()
		lp += 0.30 * (white - lp)
		var airy := white - lp  # yüksek frekanslı "şşş"
		lp += 0.05 * (white - lp)
		var env := sin(PI * u)
		env *= env
		out[i] = airy * env * 0.9
	return _to_wav(out)


func _make_super() -> AudioStreamWAV:
	var dur := 1.0
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := t / dur
		var freq := 160.0 + 1150.0 * pow(u, 1.6)
		phase += TAU * freq / RATE
		var saw := 0.0
		for h in range(1, 6):
			saw += sin(phase * h) / float(h)
		saw *= 0.45
		var sparkle := sin(TAU * 1318.5 * t) * 0.25 + sin(TAU * 1975.5 * t) * 0.18 + sin(TAU * 2637.0 * t) * 0.12
		sparkle *= clampf((t - 0.10) * 6.0, 0.0, 1.0) * exp(-maxf(t - 0.12, 0.0) * 3.4)
		lp += 0.35 * (_randf() - lp)
		var riser := (lp - 0.0) * clampf(t * 2.5, 0.0, 1.0) * exp(-t * 5.0) * 0.5
		var env := clampf(t * 60.0, 0.0, 1.0) * exp(-maxf(t - 0.05, 0.0) * 2.2)
		out[i] = saw * env * 0.75 + sparkle + riser * 0.6
	return _to_wav(out)


func _make_ko() -> AudioStreamWAV:
	var dur := 1.1
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var freq := 50.0 + 70.0 * exp(-t * 14.0)
		phase += TAU * freq / RATE
		var boom := sin(phase) * exp(-t * 5.0)
		var gong := sin(TAU * 196.0 * t) * 0.4 + sin(TAU * 294.0 * t) * 0.28 + sin(TAU * 441.0 * t) * 0.2 + sin(TAU * 590.0 * t) * 0.12
		gong *= exp(-t * 3.2)
		var env := 1.0 - exp(-t * 300.0)
		out[i] = (boom * 0.9 + gong) * env
	return _to_wav(out)


func _make_cheer() -> AudioStreamWAV:
	var dur := 2.3
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var whistle_phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var white := _randf()
		lp += 0.22 * (white - lp)    # eller / kalabalık gövdesi
		lp2 += 0.035 * (white - lp2) # uzaktan gelen alçak uğultu
		var crowd := (white - lp) * 0.35 + lp * 0.9 + lp2 * 1.6
		# Yavaş dalgalanma (kalabalık bağırırken yükselip alçalır)
		crowd *= 0.78 + 0.22 * sin(TAU * 1.7 * t + 0.6)
		# Açılış: hızlı yükselme, sonra yavaş sönme
		var env := clampf(t / 0.18, 0.0, 1.0)
		env = env * env * (3.0 - 2.0 * env)
		env *= clampf((dur - t) / 0.55, 0.0, 1.0)
		# İki kısa tezahürat ıslığı (sevimli detay)
		var whistle := 0.0
		for wt in [0.35, 0.95]:
			var ts: float = t - float(wt)
			if ts > 0.0 and ts < 0.32:
				var wu := ts / 0.32
				whistle_phase += TAU * (1900.0 + 900.0 * sin(PI * wu)) / RATE
				whistle += sin(whistle_phase) * sin(PI * wu) * 0.14
		out[i] = crowd * env * 0.6 + whistle * env
	return _to_wav(out)


func _make_click() -> AudioStreamWAV:
	var dur := 0.06
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = (sin(TAU * 940.0 * t) * 0.7 + _randf() * 0.25 * exp(-t * 300.0)) * exp(-t * 70.0)
	return _to_wav(out)


func _make_crowd_loop() -> AudioStreamWAV:
	# Düşük seviyeli, döngüsel kalabalık uğultusu (arena açıkken).
	var dur := 3.0
	var n := int(dur * CROWD_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / CROWD_RATE
		var white := _randf()
		lp += 0.16 * (white - lp)
		lp2 += 0.02 * (white - lp2)
		var swell := 0.7 + 0.3 * sin(TAU * t / dur * 2.0 + 0.4)
		# Kenarları yumuşatmak için hafif çapraz geçiş penceresi
		var edge := clampf(minf(t, dur - t) / 0.4, 0.0, 1.0)
		out[i] = (lp * 1.0 + lp2 * 2.2) * swell * edge
	return _to_wav(out, CROWD_RATE, true)
