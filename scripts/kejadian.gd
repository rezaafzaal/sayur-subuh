class_name Kejadian
extends RefCounted
## Makhluk, lalu lintas, dan bahaya jalan. Otaknya di tuan rumah.

const RINGAN := [Npc.MOTOR, Npc.BECAK, Npc.KAYU, Npc.API]

var g: Node3D
var zona := []             # kawanan monyet hari ini yang belum terpicu
var longsoran := []
var mobil_t := 8.0
var petir_t := 14.0
var angin := 0.0           # dorongan angin sekarang (m/s2), kanan positif
var awan := -999.0         # posisi awan panas di sepanjang jalan
var _angin_t := 7.0
var _angin_st := 0
var _angin_ke := 0.0
var _seq := 0
var _hanyut_t := 0.0
var _s_lama := 0.0
var _kereta_cd := 0.0
var _silang_cd := 0.0
var letus: Letusan
var _di_lumpur := false


func _init(game: Node3D) -> void:
	g = game
	letus = Letusan.new(game, self)


func mulai(benih: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = benih + 7
	zona = []
	var semua: Array = D.world.get("monkeys", [])
	var ids := range(semua.size())
	for i in range(ids.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var q = ids[i]
		ids[i] = ids[j]
		ids[j] = q
	var n: int = clampi(int(g.hari().monyet) + int(D.SULIT[D.sulit].monyet), 0, semua.size()) if int(g.hari().monyet) > 0 else 0
	for i in n:
		zona.append(semua[ids[i]])
	longsoran = D.world.get("slides", []).duplicate() if g.fitur("longsor") else []
	mobil_t = 6.0
	angin = 0.0
	awan = -999.0
	_hanyut_t = 0.0
	_s_lama = 0.0
	_hidup()


## Dipanggil di semua komputer tiap awal ronde: siapkan gambar bahaya khusus jalan ini
func siapkan(benih: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = benih + 31
	D.rintang = []
	for q in D.world.get("rintang", []):
		if rng.randf() < float(q[3]) * [0.6, 1.0, 1.35][D.sulit]:
			D.rintang.append(q)
	g.world.khusus.halang(D.rintang)
	D.baca_jalan()


## Musik tegang walau waktu masih banyak
func genting() -> bool:
	return awan > -900.0 and g.truck.s - awan < 70.0


## Kabar khusus tiap jalan (lihat _ev di game.gd)
func kabar(k: String, a: Array) -> void:
	match k:
		"angin_awas":
			Sfx.ui("angin_datang", 0.7)
			g._kabar("ANGIN DARI %s!" % ("KANAN" if a[0] < 0.0 else "KIRI"), Color("9fd8f0"))
		"awan_mulai":
			g.hud.big("AWAN PANAS!", "Jangan sampai terkejar. Gas terus!")
			Sfx.ui("letusan", 0.9)
			g.shake = maxf(g.shake, 0.8)
		"awan_kena":
			g.hud.big("KETERJANG AWAN PANAS!", "Sayurnya gosong, cepat keluar!")
			Sfx.ui("letusan", 0.7)
		"dentum":
			Sfx.ui("letusan", 0.45)
			g.shake = maxf(g.shake, 0.35)
		"hangus":
			g.burst(a[1], Color("ff7a2a"), 7, 0.8, true)
			Sfx.at("desis", a[1], 0.8)
			if a[2]:
				g._kabar("%s gosong jadi arang!" % D.CARGO[a[0]].nama, Color("ff8a6a"))
		"api":
			if g.world.khusus.letus:
				g.world.khusus.letus.tanda(a[0])
			Sfx.at("siul", a[0], 1.0)
		"api_jatuh":
			g._fx("hit", a[0] + Vector3(0, 0.6, 0), 1.5)
			g.burst(a[0] + Vector3(0, 0.4, 0), Color("ff7a2a"), 26, 1.6, true)
			Sfx.at("letusan", a[0], 1.2, 1.5)
			g.shake = maxf(g.shake, clampf(1.0 - a[0].distance_to(g.truck.global_position) / 50.0, 0.0, 0.8))
		"bara":
			g._kabar("BARA API DI BAK! Tepuk sampai padam", Color("ffb35c"))
			Sfx.at("desis", a[0], 0.9)
		"padam":
			g.burst(a[0] + Vector3(0, 0.3, 0), Color("6a6462"), 10)
			Sfx.at("tepuk", a[0], 1.0)
			Sfx.at("desis", a[0], 0.7, 1.4)
		"tilang":
			g.hud.big("KENA TILANG!", "Nerobos lampu merah -%s" % D.rp(D.DENDA.lampu))
			Sfx.ui("priwitan", 0.8)
			g.world.flash()
		"palang":
			g.hud.toast("Nerobos palang kereta! -%s" % D.rp(D.DENDA.palang), Color("ff8a6a"))
			Sfx.ui("priwitan", 0.7)
		"kereta":
			Sfx.at("tabrak", a[0], 1.5, 0.7)
			Sfx.at("kereta", a[0], 1.5, 1.1)
			g._fx("hit", a[0] + Vector3(0, 1.0, 0), 2.0)
			g.shake = maxf(g.shake, 1.5)
			g.hud.toast("KETABRAK KERETA!", Color("ff6a4a"))
		"lumpur":
			g.hud.big("KEJEBAK LUMPUR!", "Turun, dorong dari belakang. Sopir tetap gas" if Net.players.size() + g.jumlah_bot() > 1 else "Turun dan dorong dari belakang")
			Sfx.at("byur", g.truck.global_position, 0.8, 0.7)
		"lepas":
			g.hud.toast("Lepas! Cepat naik lagi!", Color("9be27a"))
			Sfx.at("mesin_nyala", g.truck.global_position, 0.8)
		"kayu":
			Sfx.at("tabrak", a[0], 0.9, 0.8)
			Sfx.at("byur", a[0], 0.9)
			g.burst(a[0] + Vector3(0, 0.7, 0), Color("8a6238"), 16)
			g.hud.toast("Kena kayu hanyut!", Color("ff8a6a"))
			g.shake = maxf(g.shake, 0.5)


# ---------------------------------------------------------------- daftar makhluk

func tambah(kind: int, at: Vector3, s: float) -> Npc:
	var n := Npc.new()
	_seq += 1
	n.id = _seq
	n.kind = kind
	n.pos = at
	n.home = at
	n.road_s = s
	n.st = Npc.IDLE
	g.npcs[n.id] = n
	g.add_child(n.make())
	n.node.position = at
	n.prev = at
	return n


func bebaskan(n: Npc) -> void:
	n.node.queue_free()
	if n.body:
		n.body.queue_free()


func hapus(n: Npc) -> void:
	g.npcs.erase(n.id)
	bebaskan(n)


## Badan untuk tabrakan. Yang ringan (motor, kayu, batu api) tidak menghentikan pikap: dicek lewat _senggol.
func padat(n: Npc, size: Vector3) -> void:
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	b.collision_layer = 32 if n.kind in RINGAN else 16
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	c.shape = sh
	c.position.y = size.y * 0.5 + 0.1
	b.add_child(c)
	b.set_meta("npc", n.id)
	g.add_child(b)
	n.body = b


func _hidup() -> void:
	for c in D.world.get("cross", []):
		var kind: int = {"ayam": Npc.AYAM, "bebek": Npc.BEBEK, "warga": Npc.WARGA, "penyu": Npc.PENYU, "babi": Npc.BABI}[c.kind]
		var a := Vector3(c.a[0], 0, c.a[1])
		var many: int = {Npc.WARGA: 1, Npc.BEBEK: 5, Npc.AYAM: 3, Npc.PENYU: 2, Npc.BABI: 2}[kind]
		for i in many:
			var o := Vector3.ZERO
			if kind == Npc.AYAM:
				o = Vector3(randf_range(-1.4, 1.4), 0, randf_range(-1.4, 1.4))
			elif kind in [Npc.BEBEK, Npc.PENYU, Npc.BABI]:
				o = (a - Vector3(c.b[0], 0, c.b[1])).normalized() * i * {Npc.BEBEK: 0.62, Npc.PENYU: 2.2, Npc.BABI: 2.6}[kind]
			var p := a + o
			p.y = D.ground(p)
			var n := tambah(kind, p, c.s)
			n.other = Vector3(c.b[0], 0, c.b[1]) + o * (0.8 if kind == Npc.AYAM else 1.0)
			n.t = randf_range(0.0, 1.2) if kind != Npc.BEBEK else 0.5
			n.yaw = randf() * TAU if kind == Npc.AYAM else atan2(-(n.other - p).x, -(n.other - p).z)
	if g.fitur("sapi"):
		for c in D.world.get("cows", []):
			var p := D.side_pos(c[0], c[1])
			p.y = D.ground(p)
			var n := tambah(Npc.SAPI, p, c[0])
			n.lane = c[1]
			n.yaw = randf() * TAU
			padat(n, Vector3(0.9, 1.5, 1.9))
	if g.fitur("kambing"):
		var n := tambah(Npc.KAMBING, Vector3(0.5, D.BED_FLOOR, 2.1), 0.0)
		n.t = -6.0


# ---------------------------------------------------------------- rintangan untuk sopir otomatis

func rintangan() -> Array:
	var o := []
	for n in g.npcs.values():
		if n.kendaraan():
			o.append([n.road_s, n.lane, n.spd * n.dir, {Npc.ANGKOT: 0.95, Npc.TRUK: 1.25}.get(n.kind, 0.8)])
		elif n.kind == Npc.SAPI:
			o.append([n.road_s, D.lateral(n.pos, n.road_s), 0.0, 1.0])
		elif n.kind in [Npc.BATU, Npc.API, Npc.KAYU]:
			var p: Vector3 = n.other if n.kind == Npc.API else n.pos       # batu api: titik jatuhnya, bukan posisinya di udara
			var s := D.nearest(p, g.truck.s)
			o.append([s, D.lateral(p, s), 0.0, 0.9 if n.kind == Npc.API else 0.7])
		elif n.kind in [Npc.AYAM, Npc.BEBEK, Npc.WARGA, Npc.PENYU, Npc.BABI] and n.st == Npc.CROSS:
			o.append([n.road_s, D.lateral(n.pos, n.road_s), 0.0, 0.35])
	for h in D.holes:
		o.append([h[4], h[5], 0.0, -0.35])
	for h in D.rintang:
		o.append([h[0], h[1], 0.0, h[2]])
	if g.fitur("hajatan") and D.world.has("hajatan"):
		for k in 8:
			o.append([D.world.hajatan[4] - 7.0 + k * 2.0, 3.0, 0.0, 2.25])
	o.append_array(_tutup())
	return o


## Halangan yang menutup seluruh jalan untuk sementara: ombak besar, kereta, lampu merah
func _tutup() -> Array:
	var o := []
	var t: Truck = g.truck
	for q in D.world.get("ombak", []):
		if t.s < q[0] - 1.0 and t.s > q[0] - 40.0:
			var tiba: float = (q[0] - t.s) / maxf(t.speed, 6.0)
			var u := fposmod(g.time + tiba + float(q[2]), Khusus.OMBAK_T)
			if (u < 2.6 or u > 8.2) and Khusus.ombak_depan(q, g.time + tiba + 0.6) < 0.0:
				o.append([q[0] + 6.0, 0.0, 0.0, 6.0])
	if D.world.has("trotoar"):
		for q in Kota.titik():
			var ds: float = q[0] - Kota.GARIS + 0.6 - t.s
			if ds > 1.0 and ds < 46.0:
				var tiba: float = (ds + 9.0) / maxf(t.speed, 6.0)
				if Kota.tertutup(q[1], q[2], g.time) or Kota.tertutup(q[1], q[2], g.time + tiba * 0.6) or Kota.tertutup(q[1], q[2], g.time + tiba):
					o.append([t.s + ds + 5.2, 0.0, 0.0, 6.0])
	for n in g.npcs.values():       # kayu hanyut: tunggu lewat dulu
		if n.kind == Npc.KAYU and n.road_s - t.s > 3.0 and n.road_s - t.s < 34.0:
			var tiba: float = (n.road_s - t.s - 2.0) / maxf(t.speed, 5.0)
			if absf(n.lane + n.spd * n.dir * tiba - t.lat) < 2.8:
				o.append([n.road_s + 2.0, 0.0, 0.0, 6.0])
	return o


## Angin laut: tenang, tanda, lalu embusan beberapa detik
func _angin(dt: float) -> void:
	var kuat := 0.0
	for q in D.world.get("angin", []):
		if g.truck.s > q[0] and g.truck.s < q[1]:
			kuat = q[2]
	_angin_t -= dt
	if _angin_t <= 0.0:
		match _angin_st:
			0:       # tanda
				_angin_st = 1
				_angin_t = 1.5
				_angin_ke = (-1.0 if randf() < 0.65 else 1.0) * randf_range(4.2, 6.6) * float([0.7, 1.0, 1.2][D.sulit])
				if kuat > 0.0:
					g._ev.rpc("angin_awas", [signf(_angin_ke)])
			1:       # embusan
				_angin_st = 2
				_angin_t = randf_range(2.4, 3.6)
			_:
				_angin_st = 0
				_angin_t = randf_range(5.0, 9.5)
	var tuju := _angin_ke * kuat if _angin_st == 2 else 0.0
	angin = move_toward(angin, tuju, dt * 14.0)


## Batang kayu hanyut melintasi sungai dangkal
func _hanyut(dt: float) -> void:
	_hanyut_t -= dt
	if _hanyut_t > 0.0:
		return
	for q in D.world.hanyut:
		var ds: float = q[0] - g.truck.s
		if ds > -6.0 and ds < 85.0:
			_hanyut_t = randf_range(2.6, 4.4) * [1.4, 1.0, 0.75][D.sulit]
			var ke: float = q[1]
			var s: float = q[0] + randf_range(-5.0, 5.0)
			var n := tambah(Npc.KAYU, D.side_pos(s, -ke * 30.0), s)
			n.dir = ke
			n.lane = -ke * 30.0
			n.spd = randf_range(4.8, 6.4)
			n.st = Npc.RUN
			n.yaw = atan2(-D.flat_dir(s).x, -D.flat_dir(s).z) + randf_range(-0.5, 0.5)
			padat(n, Vector3(3.2, 0.7, 0.7))
			n.body.collision_mask = 0


func _kayu(n: Npc, dt: float) -> void:
	n.lane += n.spd * n.dir * dt
	n.pos = D.side_pos(n.road_s, n.lane)
	n.pos.y = D.pos_at(n.road_s).y + 0.12 + 0.05 * sin(n.life * 3.0)
	if absf(n.lane) > 8.0:       # di luar jalan airnya mengikuti lereng sungai
		n.pos.y = lerpf(n.pos.y, maxf(D.ground(n.pos) + 0.9, n.pos.y - 3.0), clampf((absf(n.lane) - 8.0) / 8.0, 0.0, 1.0))
	n.yaw += dt * 0.25
	if n.lane * n.dir > 30.0:
		hapus(n)
		return
	n.body.global_transform = Transform3D(Basis(Vector3.UP, n.yaw), n.pos)


## Pelanggaran lampu merah dan palang, lalu tertabrak kereta
func _kota(dt: float) -> void:
	var t: Truck = g.truck
	_kereta_cd -= dt
	_silang_cd -= dt
	var depan := t.s + 2.6
	if depan > _s_lama and depan - _s_lama < 3.0:
		for q in Kota.titik():
			var garis: float = q[0] - Kota.GARIS + 1.2
			if _s_lama < garis and depan >= garis:
				if q[1] == 0 and Kota.warna(q[2], g.time) == 2 and Kota.warna(q[2], g.time - 0.5) == 2:
					g.fines += D.DENDA.lampu
					g._ev.rpc("tilang", [])
				elif q[1] == 1 and Kota.rel(q[2], g.time) > 0 and Kota.rel(q[2], g.time - 1.4) > 0:
					g.fines += D.DENDA.palang
					g._ev.rpc("palang", [])
	_s_lama = depan
	if not D.world.has("rel"):
		return
	# pikap memanjang 6 m; cek hidung, tengah, dan buntutnya terhadap badan kereta
	for z in [-3.1, -1.0, 1.0, 3.0]:
		var p: Vector3 = t.global_transform * Vector3(0, 0.5, z)
		var k := Kota.dekat_kereta(p, g.time)
		if k[0] and absf(k[1]) < 1.9 and _kereta_cd <= 0.0 and absf(D.pos_at(t.s).y - t.global_position.y) < 6.0:
			_kereta_cd = 1.2
			var n: Vector3 = (k[2] as Vector3).cross(Vector3.UP)
			var buang := (-t.global_basis.z).dot(n) * signf(z)       # keluarkan dari rel ke arah badan yang di luar
			var ke: Vector3 = n * (signf(buang) if absf(buang) > 0.2 else 1.0)
			t.linear_velocity = (k[2] as Vector3) * 9.0 + ke * 6.5 + Vector3(0, 4.6, 0)
			t.angular_velocity += Vector3(0, signf(z) * 2.4, 0)
			g._ev.rpc("kereta", [p])
			if not g.mogok.aktif:
				g.mogok.rusak(12.0, t.global_basis.inverse() * -(k[2] as Vector3))
			break
	for i in D.N_PL:
		var p = g.pl[i]
		if p.on and p.mode == D.FOOT:
			var k := Kota.dekat_kereta(p.pos, g.time)
			if k[0] and absf(k[1]) < 1.7:
				g._lempar.rpc(i, p.pos + Vector3(0, 0.4, 0), (k[2] as Vector3) * 9.0 + (k[2] as Vector3).cross(Vector3.UP) * 5.0 + Vector3(0, 8.0, 0))


## Kendaraan yang melintang di persimpangan
func _tabrak_silang(b: Node) -> void:
	if _silang_cd > 0.0:
		return
	_silang_cd = 2.0
	var t: Truck = g.truck
	if g.phase == D.DRIVE:
		g.fines += D.DENDA.mobil
	g._ev.rpc("tabrak", [int(b.get_meta("silang")), (b as Node3D).global_position + Vector3(0, 0.8, 0)])
	var d: Vector3 = -(b as Node3D).global_basis.z
	t.apply_central_impulse(d * t.mass * 4.5)
	g.mogok.hantam(maxf(6.0, absf(t.speed) * 0.7), Vector3(signf(t.global_basis.x.dot(d)), 0, 0.3))


## Lajur kendaraan lain: naik trotoar untuk menghindari galian, dan mengalah kalau buntu berhadapan dengan pikap
func _lajur(n: Npc, gap: float) -> float:
	var sisi := 1.0 if n.dir < 0.0 else -1.0
	if n.dir > 0.0 and n.lane < -5.0:
		return n.lane
	for q in D.rintang:
		var ds: float = (q[0] - n.road_s) * n.dir
		if signf(q[1]) == sisi and ds > -6.0 and ds < 13.0:
			return sisi * 5.3
	if n.dir < 0.0 and n.sabar > 0.9 and gap > -6.0 and gap < 36.0:
		return sisi * 5.3
	return sisi * 1.9


## Kendaraan lain ikut berhenti di lampu merah dan palang kereta
func _harus_berhenti(n: Npc) -> bool:
	for q in Kota.titik():
		var ds: float = (q[0] - n.road_s) * n.dir - Kota.GARIS
		if ds > -1.5 and ds < 13.0 and Kota.tertutup(q[1], q[2], g.time):
			return true
	return false


## Terperosok lumpur: kabari sekali saat mulai dan saat lepas
func _lumpur() -> void:
	var t: Truck = g.truck
	if t.terjebak != _di_lumpur:
		_di_lumpur = t.terjebak
		g._ev.rpc("lumpur" if _di_lumpur else "lepas", [])


# ---------------------------------------------------------------- tiap langkah

func langkah(dt: float) -> void:
	var s: float = g.truck.s
	for z in zona.duplicate():
		if s > z.s - 36.0:
			zona.erase(z)
			if s > z.s + 10.0:
				continue
			for i in clampi(1 + Net.players.size() / 2 + (1 if D.sulit > 1 else 0) + (1 if g.camp.hari >= 3 else 0), 1, 4):
				var p := Vector3(z.p[i][0], 0, z.p[i][1])
				p.y = D.ground(p)
				var n := tambah(Npc.MONYET, p, z.s)
				n.st = Npc.RUN
				n.t = -i * 0.35
			g._ev.rpc("monyet", [D.pos_at(z.s)])
	for q in longsoran.duplicate():
		if s > q - 44.0:
			longsoran.erase(q)
			_longsor(q)
	var jeda: float = g.hari().mobil
	if jeda > 0.0:
		mobil_t -= dt
		if mobil_t <= 0.0:
			mobil_t = jeda * randf_range(0.7, 1.3)
			_mobil()
	if D.world.has("angin"):
		_angin(dt)
	if D.world.has("hanyut"):
		_hanyut(dt)
	if D.tanah.size() > 0:
		_lumpur()
	if D.world.has("trotoar"):
		_kota(dt)
	if D.world.has("kejar"):
		letus.langkah(dt)
	if g.world.cuaca == "hujan":
		petir_t -= dt
		if petir_t <= 0.0:
			petir_t = randf_range(16.0, 32.0)
			g._ev.rpc("petir", [])


func gerak(dt: float) -> void:
	for n in g.npcs.values():
		n.t += dt
		n.life += dt
		match n.kind:
			Npc.MONYET: _monyet(n, dt)
			Npc.KAMBING: _kambing(n, dt)
			Npc.ANGKOT, Npc.MOTOR, Npc.TRUK, Npc.BECAK: _jalan_mobil(n, dt)
			Npc.SAPI: _sapi(n, dt)
			Npc.KAYU: _kayu(n, dt)
			Npc.API: letus.api(n, dt)
			Npc.BARA: letus.bara(n, dt)
			Npc.BATU:
				n.pos = n.body.global_position
				if n.life > 16.0 or n.pos.y < -30.0:
					hapus(n)
			_: _penyeberang(n, dt)
		if n.kind in RINGAN and g.npcs.has(n.id):
			_senggol(n)


## Gambar bahaya khusus tiap jalan, di semua komputer
func gambar(dt: float) -> void:
	g.world.khusus.gambar(g, dt)


func _mobil() -> void:
	var s: float = g.truck.s
	var naik := randf() < 0.72
	var at := s + (randf_range(95.0, 120.0) if naik else 62.0)
	if _ruas(at).is_empty() or s < 50.0 or D.on_deck(at):
		return
	for n in g.npcs.values():
		if n.kendaraan() and absf(n.road_s - at) < 16.0:
			return
	var pilih: Array = D.world.get("kendaraan", [Npc.ANGKOT, Npc.ANGKOT, Npc.ANGKOT, Npc.MOTOR, Npc.MOTOR])
	var kind := int(pilih[randi() % pilih.size()])
	var n := tambah(kind, D.side_pos(at, 1.9 if naik else -1.9), at)
	n.dir = -1.0 if naik else 1.0
	n.lane = 1.9 if naik else -1.9
	n.base = randf_range(7.5, 10.0) if naik else randf_range(4.2, 5.6)
	if kind == Npc.TRUK:
		n.base *= 0.75
	elif kind == Npc.BECAK:
		n.base *= 0.5
	n.spd = n.base
	n.st = Npc.RUN
	padat(n, {Npc.ANGKOT: Vector3(1.75, 2.0, 4.2), Npc.TRUK: Vector3(2.4, 3.0, 7.0), Npc.BECAK: Vector3(1.3, 1.6, 2.4)}.get(kind, Vector3(1.4, 1.6, 1.9)))
	_jalan_mobil(n, 0.0)


## Bagian jalan yang boleh dilewati kendaraan lain, [] kalau di luar
func _ruas(s: float) -> Array:
	for q in D.world.get("lalin", [[60.0, D.s_market - 128.0]]):
		if s >= q[0] and s <= q[1]:
			return q
	return []


func _longsor(q: float) -> void:
	var up := 1.0 if D.ground(D.side_pos(q, 11.0)) > D.ground(D.side_pos(q, -11.0)) else -1.0
	g._ev.rpc("longsor", [D.side_pos(q, up * 9.0)])
	for i in 5:
		var s := q + randf_range(-8.0, 15.0)
		var p := D.side_pos(s, up * randf_range(10.0, 15.5))
		p.y = D.ground(p) + 1.0
		batu(p, s, -D.right_at(s) * up * randf_range(3.0, 7.0))


func batu(p: Vector3, s: float, v: Vector3) -> Npc:
	var n := tambah(Npc.BATU, p, s)
	var b := RigidBody3D.new()
	b.mass = 170.0
	b.collision_layer = 16
	b.collision_mask = 1 | 2 | 4 | 16
	b.angular_damp = 0.3
	var c := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.72
	c.shape = sh
	b.add_child(c)
	b.set_meta("npc", n.id)
	g.add_child(b)
	b.global_position = p
	b.linear_velocity = v
	n.body = b
	n.st = Npc.RUN
	return n


# ---------------------------------------------------------------- tabrakan dan suara

func telolet() -> void:
	for n in g.npcs.values():
		var d: float = n.pos.distance_to(g.truck.global_position) if not n.local() else 0.0
		if n.hewan_kecil() and n.st in [Npc.IDLE, Npc.CROSS] and d < 42.0:
			kaget(n)
		elif n.kind == Npc.SAPI and n.st == Npc.IDLE and d < 34.0:
			n.st = Npc.FLEE
			n.t = 0.0
			g._ev.rpc("bunyi", ["sapi", n.pos, 1.0])


func kaget(n: Npc) -> void:
	n.st = Npc.SCARED
	n.t = 0.0
	var base := n.home if n.pos.distance_squared_to(n.home) < n.pos.distance_squared_to(n.other) else n.other
	n.hop_to = base + (base - D.pos_at(n.road_s)).normalized() * 3.0
	n.path = PackedVector3Array()


func denda(n: Npc) -> void:
	if n.fined:
		return
	n.fined = true
	if g.phase == D.DRIVE:
		g.fines += D.DENDA[Npc.DENDA[n.kind]]
	g._ev.rpc("tabrak", [n.kind, (n.pos if not n.local() else g.truck.global_transform * n.pos) + Vector3(0, 0.7, 0)])


func ditabrak(b: Node) -> void:
	if b.has_meta("silang"):
		_tabrak_silang(b)
		return
	if not b.has_meta("npc"):
		return
	var n: Npc = g.npcs.get(b.get_meta("npc"))
	if n != null and n.st != Npc.HIT:
		_hantam_npc(n)


## Benda ringan yang tersentuh badan pikap
func _senggol(n: Npc) -> void:
	if n.st == Npc.HIT or (n.kind == Npc.API and n.st == Npc.RUN):
		return
	var l: Vector3 = g.truck.global_transform.affine_inverse() * n.pos
	if absf(l.x) < (2.1 if n.kind == Npc.KAYU else 1.75) and l.z > -4.0 and l.z < 3.7 and absf(l.y) < 2.2:
		_hantam_npc(n)


func _hantam_npc(n: Npc) -> void:
	var t: Truck = g.truck
	var v := t.linear_velocity.length()
	match n.kind:
		Npc.API:
			g._ev.rpc("api_jatuh", [n.pos])
			t.linear_velocity *= 0.78
			g.mogok.hantam(3.4 + v * 0.13, Vector3(0, 0, 1))
			g.muatan._lontar(8.5, 1.0)
			hapus(n)
		Npc.KAYU:
			g._ev.rpc("kayu", [n.pos])
			t.apply_central_impulse(D.right_at(t.s) * n.dir * t.mass * 1.7 - t.linear_velocity.normalized() * t.mass * 1.0)
			g.mogok.hantam(4.4 + v * 0.16, Vector3(0, 0, 1))
			hapus(n)
		Npc.SAPI:
			if v > 1.5:
				denda(n)
			n.st = Npc.FLEE
			n.t = 0.0
		Npc.ANGKOT, Npc.TRUK:
			denda(n)
			n.st = Npc.HIT
			n.t = 0.0
		Npc.MOTOR, Npc.BECAK:
			denda(n)
			n.st = Npc.HIT
			n.t = 0.0
			n.vel = t.linear_velocity * 0.6 + t.global_basis.x * 3.0 + Vector3(0, 6.5, 0)
			n.body.queue_free()
			n.body = null
			t.linear_velocity *= 0.84
			g.mogok.hantam(2.6 + (v + n.spd) * 0.09, Vector3(signf(n.lane - t.lat) * -0.4, 0, 1))


## Pukul makhluk terdekat dari titik at. r = jangkauan
func pukul(at: Vector3, r: float, i: int) -> bool:
	var best: Npc = null
	for n in g.npcs.values():
		if n.kind == Npc.BARA or (n.kind == Npc.MONYET and n.st != Npc.HIT) or (n.kind == Npc.KAMBING and n.st == Npc.EAT) or (n.kind == Npc.SAPI and n.st == Npc.IDLE):
			var w: Vector3 = g.truck.global_transform * n.pos if n.local() else n.pos
			var d := w.distance_to(at) - (0.5 if n.kind == Npc.MONYET else 0.0)
			if d < r:
				r = d
				best = n
	if best == null:
		return false
	match best.kind:
		Npc.BARA:
			g._ev.rpc("padam", [g.truck.global_transform * best.pos])
			hapus(best)
		Npc.MONYET:
			g.pl[i].stat.tepuk += 1
			pukul_monyet(best)
		Npc.KAMBING:
			best.st = Npc.SCARED
			best.t = 0.0
			best.hop_to = Vector3(-signf(best.pos.x + 0.01) * 0.8, D.BED_FLOOR, randf_range(0.0, 2.4))
			g._ev.rpc("bunyi", ["kambing", g.truck.global_transform * best.pos, 1.1])
		_:
			best.st = Npc.FLEE
			best.t = 0.0
			g._ev.rpc("bunyi", ["sapi", best.pos, 1.0])
	return true


func pukul_monyet(n: Npc) -> void:
	var t: Truck = g.truck
	var w: Vector3 = t.global_transform * n.pos if n.local() else n.pos
	if n.cargo >= 0:
		g.muatan.lepas(g.cargo[n.cargo], w + Vector3(0, 0.9, 0), t.linear_velocity if n.local() else Vector3.ZERO)
		n.cargo = -1
	n.pos = w
	n.st = Npc.HIT
	n.t = 0.0
	n.vel = t.linear_velocity * 0.4 + (t.global_basis.x * (1 if randf() > 0.5 else -1)) * 6.0 + Vector3(0, 6.5, 0)
	g._ev.rpc("kena", [w + Vector3(0, 0.6, 0)])


## Lampu sorot kernet membuat monyet silau dan kabur
func sorot(asal: Vector3, arah: Vector3, dt: float) -> void:
	if g.world.malam < 0.15:
		return
	for n in g.npcs.values():
		if n.kind == Npc.MONYET and n.st == Npc.RUN:
			var d: Vector3 = n.pos + Vector3(0, 0.6, 0) - asal
			if d.length() < 40.0 and d.normalized().dot(arah) > 0.965:
				n.silau += dt
				if n.silau > 0.45:
					n.st = Npc.FLEE
					n.t = 0.0
					n.hop_to = n.pos + (n.pos - D.pos_at(n.road_s)).normalized() * 25.0
					g._ev.rpc("silau", [n.pos])
			else:
				n.silau = maxf(0.0, n.silau - dt)


# ---------------------------------------------------------------- otak tiap makhluk

func _jalan_mobil(n: Npc, dt: float) -> void:
	var t: Truck = g.truck
	var gap: float = n.road_s - t.s
	if gap < -55.0 or gap > 175.0:
		hapus(n)
		return
	var ringan: bool = n.kind in [Npc.MOTOR, Npc.BECAK]
	if n.st == Npc.HIT:
		if ringan:
			n.vel.y -= 14.0 * dt
			n.pos += n.vel * dt
			if n.pos.y < D.ground(n.pos):
				n.pos.y = D.ground(n.pos)
				n.vel = Vector3.ZERO
			if n.t > 3.5:
				hapus(n)
			return
		n.spd = -1.6 if n.t > 0.5 and n.t < 1.6 else 0.0
		if n.t > 1.6:
			n.lane = move_toward(n.lane, 5.6 * signf(n.lane), dt * 2.2)
		if n.t > 3.4:
			n.st = Npc.STOP
	elif n.st == Npc.STOP:
		n.spd = 0.0
	else:
		var want := n.base
		var cu := absf(D.curv[clampi(int((n.road_s + n.dir * 8.0) / D.step), 0, D.curv.size() - 1)])
		if cu > 0.03:
			want = minf(want, 5.5)
		if n.dir < 0.0 and gap > 0.0 and gap < 34.0 and absf(t.lat - n.lane) < 2.3:
			want = 0.0
			n.sabar += dt
			if not n.honked:
				n.honked = true
				g._ev.rpc("bunyi", ["tintin", n.pos, 1.2])
		if D.world.has("trotoar"):
			if _harus_berhenti(n):
				want = 0.0
			for m in g.npcs.values():       # jaga jarak dengan yang di depannya
				if m != n and m.kendaraan() and m.dir == n.dir and absf(m.lane - n.lane) < 1.5:
					var jr: float = (m.road_s - n.road_s) * n.dir
					if jr > 0.0 and jr < 8.0:
						want = minf(want, m.spd * 0.9)
		n.lane = move_toward(n.lane, _lajur(n, gap), dt * 2.8)
		var ru := _ruas(n.road_s)
		if ru.is_empty() or (n.dir < 0.0 and n.road_s < ru[0] + 12.0 and ru[0] > 100.0):
			hapus(n)
			return
		if n.dir > 0.0 and n.road_s > ru[1] - 22.0:
			n.lane = move_toward(n.lane, -5.6, dt * 1.6)
			want = 0.0 if n.lane < -5.0 else 3.0
		n.spd = move_toward(n.spd, want, dt * (11.0 if want < n.spd else 3.5))
		if not n.passed and gap < 1.0 and gap > -4.0:
			n.passed = true
			var dl := absf(t.lat - n.lane)
			var hw := 2.15 if not ringan else 1.95
			if dl > hw - 0.1 and dl < hw + 0.62 and t.speed + n.spd * -n.dir > 9.0:
				g.bonus += D.BONUS_NYARIS
				g._ev.rpc("nyaris", [])
	n.road_s += n.spd * n.dir * dt
	n.pos = D.side_pos(n.road_s, n.lane)
	if not D.on_deck(n.road_s):
		n.pos.y = maxf(D.ground(n.pos), n.pos.y - 1.0)
	var d := D.flat_dir(n.road_s) * n.dir
	n.yaw = lerp_angle(n.yaw, atan2(-d.x, -d.z), 1.0 if n.life < 0.1 else 1.0 - exp(-dt * 9.0))
	if n.body:
		n.body.global_transform = Transform3D(Basis(Vector3.UP, n.yaw), n.pos)


func _sapi(n: Npc, dt: float) -> void:
	var t: Truck = g.truck
	if n.st == Npc.IDLE:
		if n.road_s - t.s > 0.0 and n.road_s - t.s < 14.0 and absf(t.speed) < 2.0 and n.t > 9.0:
			n.st = Npc.FLEE
			n.t = 0.0
		if n.road_s - t.s > 40.0:
			n.t = 0.0
	elif n.st == Npc.FLEE:
		var side := 1.0 if n.lane >= 0.0 else -1.0
		var d := D.right_at(n.road_s) * side
		if absf(D.lateral(n.pos, n.road_s)) < 6.6:
			n.pos += d * dt * 2.1
			n.pos.y = D.ground(n.pos)
			n.yaw = lerp_angle(n.yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 5.0))
		else:
			n.st = Npc.STOP
	n.body.global_transform = Transform3D(Basis(Vector3.UP, n.yaw), n.pos)


func _kambing(n: Npc, dt: float) -> void:
	var inv: Transform3D = g.truck.global_transform.affine_inverse()
	match n.st:
		Npc.IDLE:
			if n.t > 0.0 and g.phase == D.DRIVE:
				var best := -1
				var bd := 99.0
				for k in g.cargo.size():
					var c = g.cargo[k]
					if c.st == 0 and c.in_bed and c.type in ["kol", "tomat", "semangka"]:
						var lp: Vector3 = inv * c.body.global_position
						var d := Vector2(lp.x - n.pos.x, lp.z - n.pos.z).length() + (0.0 if c.type == "kol" else 0.5)
						if d < bd:
							bd = d
							best = k
				if best >= 0:
					n.cargo = best
					n.st = Npc.EAT
					n.t = 0.0
					n.life = 0.0
		Npc.EAT:
			var c = g.cargo[n.cargo]
			if c.st != 0 or not c.in_bed:
				n.st = Npc.IDLE
				n.t = -2.5
				n.cargo = -1
				return
			var lp: Vector3 = inv * c.body.global_position
			var d := Vector2(lp.x - n.pos.x, lp.z - n.pos.z)
			n.yaw = lerp_angle(n.yaw, atan2(-d.x, -d.y), 1.0 - exp(-dt * 6.0))
			if d.length() > 0.72:
				d = d.normalized() * 0.9 * dt
				n.pos.x = clampf(n.pos.x + d.x, -0.85, 0.85)
				n.pos.z = clampf(n.pos.z + d.y, -0.3, 2.5)
				n.t = minf(n.t, 1.0)
			elif n.t > 3.4:
				n.t = 1.0
				c.hp -= 0.34 if c.type == "kol" else 0.14
				g._ev.rpc("dimakan", [c.type, c.body.global_position, c.hp <= 0.12])
				if c.hp <= 0.12:
					g.muatan.hilang(c)
					n.st = Npc.IDLE
					n.t = -9.0
					n.cargo = -1
		Npc.SCARED:
			n.pos = n.pos.move_toward(n.hop_to, dt * 2.6)
			if n.t > 0.8:
				n.st = Npc.IDLE
				n.t = -randf_range(12.0, 18.0)
				n.cargo = -1
	n.pos.y = D.BED_FLOOR


func _monyet(n: Npc, dt: float) -> void:
	var t: Truck = g.truck
	var map: RID = g.get_world_3d().navigation_map
	match n.st:
		Npc.RUN:
			n.walk(map, t.global_position + t.linear_velocity * 0.35, 10.5, dt)
			var l := t.global_transform.affine_inverse() * n.pos
			if Vector2(maxf(absf(l.x) - 1.2, 0.0), maxf(absf(l.z - 0.8) - 2.6, 0.0)).length() < 2.8 and n.t > 0.0:
				n.st = Npc.JUMP
				n.t = 0.0
				n.from = l
				n.hop_to = Vector3(randf_range(-0.7, 0.7), D.BED_FLOOR + 0.25, randf_range(0.2, 2.2))
				n.pos = l
				n.yaw -= t.global_rotation.y
				g._ev.rpc("bunyi", ["monyet", t.global_transform * l, 1.0])
			elif n.life > 9.0:
				hapus(n)
		Npc.JUMP:
			var k := clampf(n.t / 0.6, 0.0, 1.0)
			n.pos = n.from.lerp(n.hop_to, k) + Vector3(0, sin(k * PI) * 1.7, 0)
			if k >= 1.0:
				n.st = Npc.STEAL
				n.t = 0.0
		Npc.STEAL:
			var best := -1
			var bd := 1.7
			var inv := t.global_transform.affine_inverse()
			for k in g.cargo.size():
				var c = g.cargo[k]
				if c.st == 0 and c.in_bed and c.type != "karung":
					var lp: Vector3 = inv * c.body.global_position
					var d := Vector2(lp.x - n.pos.x, lp.z - n.pos.z).length()
					if d < bd:
						bd = d
						best = k
			# makin kencang talinya, makin lama membongkarnya
			var need: float = lerpf(2.4, 5.2, g.muatan.tali[Muatan.zona(n.pos.z)])
			if best < 0:
				n.t = minf(n.t, need * 0.55)
				n.pos.x = clampf(n.pos.x + sin(n.life * 3.0) * dt, -0.9, 0.9)
				n.pos.z = clampf(n.pos.z + cos(n.life * 2.3 + n.id) * dt * 1.2, -0.3, 2.6)
				if n.life > 24.0:
					_turun(n)
			else:
				var lp: Vector3 = inv * g.cargo[best].body.global_position
				n.yaw = atan2(-(lp.x - n.pos.x), -(lp.z - n.pos.z))
				if n.t > need:
					g.muatan.ambil(best, n.id)
					g.cargo[best].st = 2
					n.cargo = best
					_turun(n)
					g._ev.rpc("dicuri", [g.cargo[best].type])
		Npc.FLEE:
			if n.walk(map, n.hop_to, 6.0, dt) or n.t > 7.0:
				if n.cargo >= 0:
					g.muatan.hilang(g.cargo[n.cargo])
				hapus(n)
		Npc.HIT:
			n.vel.y -= 14.0 * dt
			n.pos += n.vel * dt
			if n.pos.y < D.ground(n.pos):
				n.pos.y = D.ground(n.pos)
				n.st = Npc.FLEE
				n.t = 3.0
				n.hop_to = n.pos + (n.pos - D.pos_at(D.nearest(n.pos))).normalized() * 25.0


func _turun(n: Npc) -> void:
	var side: Vector3 = g.truck.global_basis.x * (1.0 if randf() > 0.5 else -1.0)
	n.pos = g.truck.global_transform * n.pos + side * 2.0
	n.pos.y = D.ground(n.pos)
	n.st = Npc.FLEE
	n.t = 0.0
	n.hop_to = n.pos + side * 22.0


func _penyeberang(n: Npc, dt: float) -> void:
	var t: Truck = g.truck
	var map: RID = g.get_world_3d().navigation_map
	var ds: float = n.road_s - t.s
	match n.st:
		Npc.IDLE:
			var mulai_ds: float = {Npc.WARGA: 52.0, Npc.PENYU: 95.0, Npc.BABI: 34.0}.get(n.kind, 60.0)
			if ds > 6.0 and ds < mulai_ds and n.t > 0.6 and g.phase == D.DRIVE:
				n.st = Npc.CROSS
				n.t = 0.0
				if n.kind == Npc.BABI:
					g._ev.rpc("bunyi", ["babi", n.pos, 1.2])
		Npc.CROSS:
			var v: float = {Npc.WARGA: 1.5, Npc.PENYU: 0.75, Npc.BABI: 8.5}.get(n.kind, 1.9)
			if n.walk(map, n.other, v, dt):
				n.st = Npc.IDLE
				n.t = -999.0
				var o := n.home
				n.home = n.other
				n.other = o
		Npc.SCARED:
			if n.walk(map, n.hop_to, 6.5, dt) or n.t > 2.5:
				n.st = Npc.IDLE
				n.t = -999.0
		Npc.HIT:
			n.vel.y -= 14.0 * dt
			n.pos += n.vel * dt
			if n.pos.y < D.ground(n.pos):
				n.pos.y = D.ground(n.pos)
				n.vel = Vector3.ZERO
				if n.t > 2.2:
					kaget(n)
	if n.st != Npc.HIT and absf(t.speed) > 2.5 and n.pos.distance_squared_to(t.global_position) < 25.0:
		var l := t.global_transform.affine_inverse() * n.pos
		var lebar := 1.55 if n.kind == Npc.BABI else 1.3
		if absf(l.x) < lebar and l.z > -3.6 and l.z < 3.0 and l.y < 1.5:
			n.st = Npc.HIT
			n.t = 0.0
			n.vel = t.linear_velocity * 0.6 + t.global_basis.x * signf(l.x + 0.01) * 4.0 + Vector3(0, 6.0, 0)
			if n.kind == Npc.BABI:       # badannya berat, pikap ikut tersentak
				t.apply_central_impulse(-t.linear_velocity.normalized() * t.mass * 2.6 + t.global_basis.x * -signf(l.x + 0.01) * t.mass * 1.6)
				g.mogok.hantam(4.2, Vector3(0, 0, 1))
			denda(n)
