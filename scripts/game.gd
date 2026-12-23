extends Node3D
## Alur ronde, pemain, kursi, sinkronisasi, dan kamera. Tuan rumah yang menghitung semuanya.
## Bagian lain: muatan.gd (tali dan sayur), awak.gd (badan orang di pikap), bot.gd, mogok.gd (perbaikan), kejadian.gd (makhluk dan bahaya).

class Pl:
	var on := false
	var name := ""
	var peran := D.BED           # kursi yang dipilih; mode bisa berubah saat jatuh atau turun
	var mode := D.FOOT
	var pos := Vector3.ZERO      # koordinat pikap saat menumpang, selain itu dunia
	var yaw := 0.0
	var pitch := 0.0
	var sisi := -1.0             # kernet: -1 kiri, 1 kanan
	var condong := 0.0
	var vel := Vector3.ZERO
	var grip := false
	var napas := 100.0           # tenaga pegangan
	var lelah := 0.0
	var miring := 0.0            # 1 = jatuh
	var jatuh_t := 0.0
	var item := -1
	var cd := 0.0
	var jaring_t := 0.0
	# gambar
	var aksi := ""
	var aksi_t := 0.0
	var avatar: Node3D
	var jaring: Node3D           # di tangan saat diayun
	var punggung: Node3D         # tersimpan di punggung
	var tag: Label3D
	var bubble: Label3D
	var bub_t := 0.0
	var walk := 0.0
	var last := Vector3.ZERO
	var spin := 0.0
	var jongkok := 0.0
	var stat := {}

const STAT0 := {"tepuk": 0, "jatuh": 0, "angkut": 0, "tarik": 0, "aba": 0, "jaring": 0, "bengkel": 0}
const SNAP := 3            # kirim tiap 3 langkah fisika = 20 kali per detik
const SIMPAN := "user://minggu.cfg"
const ABA_T := ["kiri", "kanan", "loncat", "rem", "gas"]

var world: World
var truck: Truck
var cam: Camera3D
var hud: Hud
var me_body: CharacterBody3D
var pl: Array[Pl] = []
var cargo: Array = []            # Muatan.Barang
var npcs := {}
var muatan: Muatan
var mogok: Mogok
var jadi: Kejadian
var bot: Bot
var phase := D.LOBBY
var time := 0.0
var fines := 0
var bonus := 0
var playing := false
var siap := false
var my := 0
var camp := {"hari": 0, "dompet": 0, "nyawa": D.NYAWA, "upg": [], "total": 0, "sulit": 1, "bebas": ""}
var rekor := 0
var benih := 1
var cam_yaw := 0.0
var cam_pitch := -0.18
var menu_open := true
var finish_t := 0.0
var sudah_aba := {}              # tikungan dan puncak yang sudah diteriakkan
var result := {}
var snaps: Array = []
var clock_off := INF
var jitter := 0.03
var _jeda := 0.11
var rt := -1.0                # jam putar di komputer teman
var delay := 0.11          # jeda interpolasi, menyesuaikan kestabilan jaringan
var tick := 0
var stuck_t := 0.0
var jauh_t := 0.0
var good_s := 18.0
var crowed := 0
var shake := 0.0
var horn_t := 0.0
var auto := false
var auto_skill := 1.0
var auto_ugal := false
var auto_orang := false
var _telat: Array = []
var zona_now := -1
var memuat := {}              # peer yang masih memuat jalan
var memuat_t := 0.0
var _fire_t := -99.0
var _beat := 0.0
var _kepala := Vector3.ZERO   # guncangan kepala sopir
var _kepala_v := Vector3.ZERO
# permainan ketepatan: jarum bolak-balik, tekan E saat di hijau
var jarum_t := 0.0
var hijau := 0.6
var tarik_cd := 0.0
var kena := -1                # hasil terakhir untuk HUD
var kena_t := 0.0


func hari() -> Dictionary:
	if camp.bebas != "":
		for h in D.HARI:
			if h.peta == camp.bebas:
				return h
	return D.HARI[camp.hari]


func fitur(f: String) -> bool:
	return f in hari().fitur


func target() -> int:
	return int(round(int(hari().target) * float(D.SULIT[D.sulit].target) / 10000.0)) * 10000


func _ready() -> void:
	hud = Hud.new()
	hud.game = self
	add_child(hud)
	hud.loading(true)
	await get_tree().process_frame
	await get_tree().process_frame
	muatan = Muatan.new(self)
	mogok = Mogok.new(self)
	jadi = Kejadian.new(self)
	bot = Bot.new(self)
	cam = Camera3D.new()
	cam.fov = 68
	cam.far = 700
	cam.near = 0.08
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.current = true
	for i in D.N_PL:
		var p := Pl.new()
		p.stat = STAT0.duplicate()
		p.avatar = Models.person(D.COLORS[i], i)
		p.avatar.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		p.avatar.visible = false
		add_child(p.avatar)
		p.jaring = Models.jaring()
		p.avatar.get_node("ArmL").add_child(p.jaring)
		p.punggung = Models.jaring()
		p.punggung.position = Vector3(-0.42, 0.55, 0.24)
		p.punggung.rotation = Vector3(PI * 0.5, 0.0, -0.45)
		p.avatar.add_child(p.punggung)
		p.jaring.visible = false
		p.punggung.visible = false
		p.tag = _label(p.avatar, 2.15, 40, D.COLORS[i].lightened(0.45))
		p.bubble = _label(p.avatar, 2.55, 64, Color("fff3c0"))
		pl.append(p)
	me_body = CharacterBody3D.new()
	me_body.collision_layer = 0
	me_body.collision_mask = 1 | 2 | 4 | 16
	me_body.floor_max_angle = deg_to_rad(60)
	var c := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.6
	c.shape = cap
	c.position.y = 0.8
	me_body.add_child(c)
	add_child(me_body)
	Net.joined.connect(_start_session)
	Net.failed.connect(func(m): hud.menu_error(m))
	Net.closed.connect(func(m): _end_session(); hud.show_menu(); hud.menu_error(m))
	Net.players_changed.connect(_roster)
	Net.tunnel.connect(func(s, u): hud.tunnel_info(s, u))
	_load()
	_args_awal()
	D.muat_peta(hari().peta)
	_bangun_dunia()
	_spawn_truck(true)
	_reset_round()
	siap = true
	Sfx.play_music("kebun")
	Sfx.ambience("jangkrik", 0.3)
	hud.loading(false)
	hud.show_menu()
	_args()


func _bangun_dunia() -> void:
	if world:
		world.free()
	world = World.new()
	add_child(world)
	move_child(world, 0)
	world.build()
	world.terrain.set_camera(cam)
	world.quality(hud.kualitas)


## Ganti jalan. Layar memuat muncul dulu, lalu dunia lama dibuang dan yang baru dibangun.
func _muat(id: String) -> void:
	if not D.ada_peta(id) or id == D.peta:
		return
	siap = false
	hud.loading(true, "Menuju %s..." % D.PETA[id].nama)
	for i in 3:
		await get_tree().process_frame
	for n in npcs.values():
		jadi.bebaskan(n)
	npcs.clear()
	D.muat_peta(id)
	_bangun_dunia()
	hud.loading(false)
	siap = true


func _label(parent: Node3D, y: float, size: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	l.font_size = size
	l.outline_size = 14
	l.pixel_size = 0.0045
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = col
	l.outline_modulate = Color("1c1730")
	l.position.y = y
	parent.add_child(l)
	return l


func _args_awal() -> void:
	if "--tes" in OS.get_cmdline_user_args():      # uji selalu mulai dari nol
		camp = {"hari": 0, "dompet": 0, "nyawa": D.NYAWA, "upg": [], "total": 0, "sulit": 1, "bebas": ""}
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--hari="): camp.hari = int(q.get_slice("=", 1)) - 1; camp.bebas = ""
		if q.begins_with("--upg="): camp.upg = Array(q.get_slice("=", 1).split(","))
		if q.begins_with("--sulit="): camp.sulit = int(q.get_slice("=", 1))
		if q.begins_with("--bebas="): camp.bebas = q.get_slice("=", 1)
	D.sulit = camp.sulit


func _args() -> void:
	var a := OS.get_cmdline_user_args()
	for q in a:
		if q.begins_with("--name="): Net.my_name = q.get_slice("=", 1)
		if q == "--auto": auto = true
		if q == "--ugal": auto_ugal = true
		if q == "--orang": auto_orang = true
		if q == "--noasep": bot.mati = true
		if q.begins_with("--skill="): auto_skill = float(q.get_slice("=", 1))
	for q in a:
		if q == "--solo": Net.solo()
		elif q == "--host": Net.host()
		elif q.begins_with("--join="): Net.join(q.get_slice("=", 1))
	if "--tes" in a and FileAccess.file_exists("res://tools/tes.gd"):
		add_child(load("res://tools/tes.gd").new())


func _load() -> void:
	var c := ConfigFile.new()
	if c.load(SIMPAN) == OK:
		rekor = int(c.get_value("m", "rekor", 0))
		var h := int(c.get_value("m", "hari", 0))
		var u := Array(c.get_value("m", "upg", [])).filter(func(k): return D.TOKO.has(k))
		camp = {"hari": clampi(h, 0, D.HARI.size() - 1), "dompet": int(c.get_value("m", "dompet", 0)), "nyawa": clampi(int(c.get_value("m", "nyawa", D.NYAWA)), 1, D.NYAWA), "upg": u, "total": int(c.get_value("m", "total", 0)), "sulit": clampi(int(c.get_value("m", "sulit", 1)), 0, 2), "bebas": ""}
	D.sulit = camp.sulit


func _save() -> void:
	if auto or camp.bebas != "" or "--tes" in OS.get_cmdline_user_args():
		return
	var c := ConfigFile.new()
	for k in camp:
		c.set_value("m", k, camp[k])
	c.set_value("m", "rekor", rekor)
	c.save(SIMPAN)


func new_week() -> void:
	camp = {"hari": 0, "dompet": 0, "nyawa": D.NYAWA, "upg": [], "total": 0, "sulit": camp.sulit, "bebas": ""}
	_save()


# ======================================================== sesi dan ronde

func srv() -> bool:
	return multiplayer.is_server()


func _spawn_truck(sim: bool) -> void:
	for p in pl:
		if p.avatar.get_parent() != self:
			p.avatar.reparent(self, false)
	if truck:
		truck.free()
	truck = Truck.new()
	add_child(truck)
	truck.setup(sim)
	if sim:
		truck.nabrak.connect(func(b): jadi.ditabrak(b))
		truck.mendarat.connect(_mendarat)
		truck.hantam.connect(func(dv, arah): mogok.hantam(dv, arah))


func _start_session() -> void:
	_spawn_truck(srv())
	playing = true
	my = Net.my_slot()
	snaps.clear()
	clock_off = INF
	rt = -1.0
	benih = randi() % 100000
	memuat.clear()
	bot.mulai()
	if srv():
		await _muat(hari().peta)
	_reset_round()
	_roster()
	hud.show_game()
	menu_open = false
	hud.day_card()
	_mouse()


func _end_session() -> void:
	get_tree().paused = false
	playing = false
	Net.leave()
	for p in pl:
		p.on = false
		p.avatar.visible = false
	_load()
	_spawn_truck(true)
	_reset_round()
	menu_open = true
	_mouse()
	Sfx.play_music("kebun")
	Sfx.ambience("jangkrik", 0.3)
	for n in ["hujan", "hajatan", "ombak", "angin", "gemuruh"]:
		Sfx.ambience(n, 0.0)
	Sfx.duck = 1.0


func _roster() -> void:
	if not playing:
		return
	var seen := {}
	for id in Net.players:
		var q: Dictionary = Net.players[id]
		var p := pl[q.slot]
		seen[q.slot] = true
		p.name = q.name
		if not p.on:
			p.on = true
			p.stat = STAT0.duplicate()
			if srv():
				if id != 1:
					memuat[id] = true
					memuat_t = 0.0
					_sync_day.rpc_id(id, camp, benih, phase)
				p.peran = _peran_kosong(q.slot)
				_atur_bot()
				_srv_seat(q.slot, p.peran)
			if q.slot != my:
				hud.toast("%s ikut naik" % q.name, D.COLORS[q.slot])
				Sfx.ui("hei", 0.6)
	for id in memuat.keys():
		if not Net.players.has(id):
			memuat.erase(id)
	for i in D.MAX_PLAYERS:
		if pl[i].on and not seen.has(i):
			hud.toast("%s pulang duluan" % pl[i].name, D.COLORS[i])
			if srv() and pl[i].item >= 0:
				turunkan(i, false)
			pl[i].on = false
			pl[i].avatar.visible = false
	if srv():
		for i in D.MAX_PLAYERS:
			if pl[i].on:
				_seat.rpc(i, pl[i].mode if pl[i].mode != D.FALLEN else D.FOOT, pl[i].pos, pl[i].sisi)
		_atur_bot()


## Kursi untuk pemain baru: peran yang belum dipegang orang lain
func _peran_kosong(siapa: int) -> int:
	var ada := []
	for i in D.MAX_PLAYERS:
		if i != siapa and pl[i].on:
			ada.append(pl[i].peran)
	for m in [D.DRIVER, D.BED, D.KERNET]:
		if m not in ada:
			return m
	return D.BED


## Bot mengisi peran yang belum dipegang orang. Dengan 3 orang atau lebih, bot pulang.
func _atur_bot() -> void:
	if not srv() or not playing:
		return
	var perlu := [D.DRIVER, D.BED, D.KERNET]
	var orang := 0
	for i in D.MAX_PLAYERS:
		if pl[i].on:
			orang += 1
			perlu.erase(pl[i].peran)
	perlu = perlu.slice(0, clampi(3 - orang, 0, 2))
	var aktif := []
	for b in range(D.BOT, D.N_PL):
		if aktif.size() < clampi(3 - orang, 0, 2):
			aktif.append(b)
		elif pl[b].on:
			if pl[b].item >= 0:
				turunkan(b, true)
			pl[b].on = false
			pl[b].avatar.visible = false
			pl[b].mode = D.FOOT
	var bebas := []
	for b in aktif:
		var p := pl[b]
		if p.on and p.peran in perlu:
			perlu.erase(p.peran)
			if p.mode not in [D.FOOT, D.FALLEN, p.peran]:
				_srv_seat(b, p.peran)
		else:
			bebas.append(b)
	for b in bebas:
		if perlu.is_empty():
			continue
		var p := pl[b]
		p.peran = perlu.pop_front()
		if not p.on:
			p.on = true
			p.name = D.NAMA_BOT[b - D.BOT]
			p.stat = STAT0.duplicate()
			p.mode = p.peran
		if p.mode not in [D.FOOT, D.FALLEN]:
			_srv_seat(b, p.peran)


func _driver() -> int:
	for i in D.N_PL:
		if pl[i].on and pl[i].mode == D.DRIVER:
			return i
	return -1


func jumlah(mode: int) -> int:
	var n := 0
	for p in pl:
		if p.on and p.mode == mode:
			n += 1
	return n


func jumlah_bot() -> int:
	var n := 0
	for i in range(D.BOT, D.N_PL):
		n += 1 if pl[i].on else 0
	return n


## Dekat buntut pikap yang terperosok
func bisa_dorong(p: Pl, longgar := 0.0) -> bool:
	if not truck.terjebak or p.mode != D.FOOT:
		return false
	var l := truck.global_transform.affine_inverse() * p.pos
	return absf(l.x) < 1.5 + longgar and l.z > 2.8 - longgar and l.z < 4.7 + longgar


func ada_kernet_orang() -> bool:
	for i in D.MAX_PLAYERS:
		if pl[i].on and pl[i].mode == D.KERNET:
			return not auto
	return false


func belum_siap() -> bool:
	return memuat.size() > 0 and memuat_t < 30.0


@rpc("authority", "reliable")
func _sync_day(c: Dictionary, b: int, ph: int) -> void:
	camp = c
	benih = b
	D.sulit = camp.sulit
	await _muat(hari().peta)
	_reset_round()
	phase = ph
	hud.day_card()
	_muat_beres.rpc_id(1)


@rpc("any_peer", "reliable")
func _muat_beres() -> void:
	memuat.erase(multiplayer.get_remote_sender_id())


func _reset_round() -> void:
	phase = D.LOBBY
	time = 0.0
	fines = 0
	bonus = 0
	finish_t = 0.0
	result = {}
	crowed = 0
	sudah_aba.clear()
	zona_now = -1
	good_s = D.s_start
	stuck_t = 0.0
	_fire_t = -99.0
	D.sulit = camp.sulit
	D.t_batas = float(D.PETA[D.peta].t) * float(D.SULIT[D.sulit].waktu) * float(hari().get("waktu", 1.0))
	for n in npcs.values():
		jadi.bebaskan(n)
	npcs.clear()
	muatan.mulai()
	mogok.mulai()
	bot.mulai()
	world.lampu = "lampu" in camp.upg
	world.apply_day(hari(), benih)
	truck.apply_upgrades(camp.upg)
	truck.licin = 0.77 if hari().cuaca == "hujan" else 0.92 if hari().cuaca == "abu" else 1.0
	truck.place(D.start_xform())
	truck.in_gas = 0.0
	truck.in_steer = 0.0
	truck.angin = 0.0
	mogok.pasang()
	for c in cargo:
		c.body.queue_free()
	cargo.clear()
	for l in D.muatan(hari()):
		cargo.append(_make_cargo(l[0], truck.global_transform * Vector3(l[1])))
	for p in pl:
		p.item = -1
		p.miring = 0.0
		p.napas = 100.0
		p.vel = Vector3.ZERO
	if srv() or not playing:
		jadi.mulai(benih)
	jadi.siapkan(benih)
	world.set_dawn(0.0)


func _make_cargo(t: String, at: Vector3) -> Muatan.Barang:
	var c := Muatan.Barang.new()
	c.type = t
	var b := RigidBody3D.new()
	b.mass = D.CARGO[t].massa
	b.collision_layer = 8
	b.collision_mask = 1 | 2 | 4 | 8 | 16
	b.can_sleep = false
	b.angular_damp = 1.2 if t in ["semangka", "kol"] else 0.6
	var pm := PhysicsMaterial.new()
	pm.friction = {"karung": 0.50, "tomat": 0.36, "telur": 0.38, "semangka": 0.42, "kol": 0.42}[t]
	pm.bounce = {"karung": 0.0, "tomat": 0.14, "telur": 0.10, "semangka": 0.28, "kol": 0.40}[t]
	b.physics_material_override = pm
	var cs := CollisionShape3D.new()
	cs.shape = Models.cargo_shape(t)
	b.add_child(cs)
	c.mesh = MeshInstance3D.new()
	c.mesh.mesh = Models.cargo_mesh(t)
	b.add_child(c.mesh)
	add_child(b)
	if not srv():
		b.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		b.freeze = true
		b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	b.global_transform = Transform3D(truck.global_basis, at)
	b.reset_physics_interpolation()
	c.body = b
	c.mark = _label(self, 0, 90, Color("ffd84a"))
	c.mark.text = "▼"
	c.mark.visible = false
	b.tree_exiting.connect(c.mark.queue_free)
	return c


@rpc("authority", "call_local", "reliable")
func _round(c: Dictionary, b: int) -> void:
	camp = c
	benih = b
	D.sulit = camp.sulit
	hud.hide_result()
	await _muat(hari().peta)
	snaps.clear()
	_reset_round()
	menu_open = false
	hud.pause(false)
	hud.day_card()
	_mouse()
	if srv():
		for i in D.N_PL:
			if pl[i].on:
				_srv_seat(i, pl[i].peran)
		_atur_bot()
	else:
		_muat_beres.rpc_id(1)


## Tombol lanjut di layar hasil (tuan rumah)
func again() -> void:
	if not srv():
		return
	if result.get("akhir", "") != "":
		new_week()
	_save()
	mulai_ronde()


func mulai_ronde() -> void:
	memuat.clear()
	memuat_t = 0.0
	for id in Net.players:
		if id != 1:
			memuat[id] = true
	_round.rpc(camp, randi() % 100000)


func buy(k: String) -> void:
	if not srv() or k in camp.upg or camp.dompet < D.TOKO[k].harga:
		return
	camp.dompet -= D.TOKO[k].harga
	camp.upg.append(k)
	_save()
	_bought.rpc(camp, k)


@rpc("authority", "call_local", "reliable")
func _bought(c: Dictionary, k: String) -> void:
	camp = c
	world.lampu = "lampu" in camp.upg
	truck.apply_upgrades(camp.upg)
	Sfx.ui("terbeli", 0.8)
	hud.refresh_shop()
	hud.toast("%s terpasang di pikap" % D.TOKO[k].nama, Color("9be27a"))


# ======================================================== kursi

func _srv_seat(i: int, mode: int) -> void:
	var p := pl[i]
	if mode == D.DRIVER:
		for k in D.N_PL:
			if k != i and pl[k].on and pl[k].mode == D.DRIVER and pl[k].peran == D.DRIVER:
				mode = D.BED
	if mode == D.KERNET:
		var isi := []
		for k in D.N_PL:
			if k != i and pl[k].on and pl[k].mode == D.KERNET and pl[k].peran == D.KERNET:
				isi.append(pl[k].sisi)
		if p.sisi in isi:
			p.sisi = -p.sisi
		if p.sisi in isi:
			mode = D.BED
	p.peran = mode
	var at := D.KURSI_SOPIR
	if mode == D.BED:
		at = Vector3([-0.6, 0.6, 0.0, -0.3, 0.35, -0.35][i], D.BED_FLOOR, [2.45, 2.45, 2.3, 2.6, 2.4, 2.5][i])
	elif mode == D.KERNET:
		at = Vector3(D.KERNET_X * p.sisi, 0.585, D.KERNET_Z)
	_seat.rpc(i, mode, at, p.sisi)


@rpc("authority", "call_local", "reliable")
func _seat(i: int, mode: int, at: Vector3, sisi: float) -> void:
	var p := pl[i]
	p.mode = mode
	if mode in [D.DRIVER, D.BED, D.KERNET]:
		p.peran = mode
	p.sisi = sisi
	p.pos = at
	p.last = at
	p.vel = Vector3.ZERO
	p.grip = false
	p.condong = 0.0
	p.miring = 0.0
	p.napas = 100.0
	p.lelah = 0.0
	p.spin = 0.0
	if i == my and playing:
		cam_yaw = 0.0
		cam_pitch = 0.0 if mode == D.DRIVER else -0.2 if mode == D.KERNET else -0.3
		if mode == D.FOOT:
			me_body.global_position = at
			me_body.velocity = Vector3.ZERO
			cam_yaw = truck.global_rotation.y
		hud.role(mode)


## Terlempar dari pikap: melayang dulu, lalu jalan kaki
@rpc("authority", "call_local", "reliable")
func _lempar(i: int, at: Vector3, v: Vector3) -> void:
	var p := pl[i]
	p.mode = D.FALLEN
	p.pos = at
	p.last = at
	p.vel = v
	p.jatuh_t = 0.0
	p.spin = 0.0
	p.grip = false
	p.miring = 0.0
	if i == my and playing:
		cam_yaw = truck.global_rotation.y + (cam_yaw if p.peran != D.DRIVER else 0.0)
		cam_pitch = -0.25
		hud.role(D.FALLEN)
	if srv() and p.item >= 0:
		turunkan(i, false)


func fisika_jatuh(i: int, dt: float) -> void:
	var p := pl[i]
	p.jatuh_t += dt
	p.vel.y -= 13.0 * dt
	p.pos += p.vel * dt
	var gy := D.pijak(p.pos, D.nearest(p.pos, truck.s))
	if p.pos.y < gy:
		p.pos.y = gy
		p.vel = Vector3(p.vel.x * 0.88, maxf(0.0, -p.vel.y * 0.25), p.vel.z * 0.88)
	if p.jatuh_t > 1.5:
		p.mode = D.FOOT
		p.vel = Vector3.ZERO
		if i == my:
			me_body.global_position = p.pos + Vector3(0, 0.1, 0)
			me_body.velocity = Vector3.ZERO
			var ke := truck.global_position - p.pos       # bangun langsung menghadap pikap
			cam_yaw = atan2(-ke.x, -ke.z)
			cam_pitch = -0.22
			hud.role(D.FOOT)


## Jatuh karena oleng. Pemain di komputer teman melapor lewat req_jatuh.
func jatuhkan(i: int) -> void:
	var p := pl[i]
	var at := truck.global_transform * (p.pos + Vector3(0, 0.6, 0))
	var v := Awak.lempar(truck, p.pos)
	if srv():
		p.stat.jatuh += 1
		_lempar.rpc(i, at, v)
		_ev.rpc("orang_jatuh", [i])
	else:
		_lempar(i, at, v)
		req_jatuh.rpc_id(1, at, v)


@rpc("any_peer", "reliable")
func req_jatuh(at: Vector3, v: Vector3) -> void:
	var i := _sender()
	if i < 0 or pl[i].mode not in [D.BED, D.KERNET]:
		return
	pl[i].stat.jatuh += 1
	if pl[i].item >= 0:
		turunkan(i, false)
	pl[i].mode = D.FALLEN
	pl[i].pos = at
	pl[i].vel = v
	pl[i].spin = 0.0
	_ev.rpc("orang_jatuh", [i])


func _bilang(i: int, t: String) -> void:
	_ev.rpc("toast_to", [i, t])


@rpc("any_peer", "call_local", "reliable")
func req_seat(mode: int) -> void:
	var i := _sender()
	if i < 0 or phase == D.RESULT:
		return
	var p := pl[i]
	if mogok.aktif:
		_bilang(i, "Benerin dulu pikapnya!")
		return
	var d := _driver()
	if mode == D.DRIVER and d >= 0 and d < D.BOT and d != i:
		_bilang(i, "Sopirnya masih %s" % pl[d].name)
		return
	var ganti_sopir := mode == D.DRIVER or p.mode == D.DRIVER or (p.peran == D.DRIVER and mode != D.DRIVER)
	if ganti_sopir and absf(truck.speed) > 5.0 and mode != p.mode and p.mode != D.FOOT:
		_bilang(i, "Pelan dulu sebelum tukar sopir")
		return
	if mode == D.KERNET:
		var n := 0
		for k in D.MAX_PLAYERS:
			if k != i and pl[k].on and pl[k].peran == D.KERNET:
				n += 1
		if n >= 2:
			_bilang(i, "Kiri dan kanan sudah ada kernetnya")
			return
	if p.item >= 0:
		turunkan(i, true)
	p.peran = mode
	_atur_bot()
	_srv_seat(i, mode)
	_atur_bot()


@rpc("any_peer", "call_local", "reliable")
func req_exit() -> void:
	var i := _sender()
	if i < 0 or pl[i].mode not in [D.DRIVER, D.BED, D.KERNET]:
		return
	var p := pl[i]
	if p.item >= 0:
		turunkan(i, true)
	if absf(truck.speed) > 5.0:
		if p.mode == D.DRIVER:
			_bilang(i, "Berhenti dulu sebelum turun")
		else:
			_lempar.rpc(i, truck.global_transform * (p.pos + Vector3(0, 0.5, 0)), Awak.lempar(truck, p.pos))
		return
	var side := Vector3(1.9, 0.6, -1.4) if p.mode == D.DRIVER else Vector3(2.0 * p.sisi, 0.4, D.KERNET_Z) if p.mode == D.KERNET else Vector3(clampf(p.pos.x, -0.6, 0.6), 0.6, 3.9)
	var w := truck.global_transform * side
	w.y = maxf(w.y, D.pijak(w, truck.s) + 0.1)
	_seat.rpc(i, D.FOOT, w, p.sisi)


@rpc("any_peer", "call_local", "reliable")
func req_ojek() -> void:
	var i := _sender()
	if i < 0 or pl[i].mode != D.FOOT or phase != D.DRIVE or mogok.aktif:
		return
	ojek(i)


func ojek(i: int) -> void:
	if pl[i].item >= 0:
		turunkan(i, true)
	fines += D.DENDA.ojek
	_ev.rpc("ojek", [i])
	_srv_seat(i, pl[i].peran)
	_atur_bot()


@rpc("any_peer", "call_local", "reliable")
func req_reset() -> void:
	var i := _sender()
	if i < 0 or phase == D.RESULT:
		return
	if mogok.aktif:
		if mogok.t > 12.0:
			mogok.montir()
		return
	if pl[i].mode == D.DRIVER:
		_tow()


## Pindahkan pikap ke tempat rata di jalan bersama isinya
func rapikan(lat: float) -> void:
	var keep := []
	var inv := truck.global_transform.affine_inverse()
	for c in cargo:
		keep.append(inv * c.body.global_transform if c.in_bed and c.st == 0 else null)
	var s := clampf(good_s, D.s_start, D.s_market - 2.0)
	for d in D.decks:
		if s > d[0] - 6.0 and s < d[1] + 6.0:
			s = d[0] - 8.0
	for d in D.world.get("arus", []):       # jangan ditaruh lagi di tengah sungai
		if s > d[0] - 7.0 and s < d[1] + 7.0:
			s = d[1] + 9.0
	for d in D.world.get("celah", []):
		if s > d[0] - 26.0 and s < d[1] + 3.0:
			s = d[0] - 60.0 if lat == INF else d[1] + 6.0
	truck.place(Transform3D(Basis.looking_at(D.dir_at(s), Vector3.UP), D.side_pos(s, lat if lat != INF else -1.0) + Vector3(0, 0.25, 0)))
	for k in cargo.size():
		if keep[k] != null:
			var b: RigidBody3D = cargo[k].body
			b.global_transform = truck.global_transform * (keep[k] as Transform3D)
			b.linear_velocity = Vector3.ZERO
			b.angular_velocity = Vector3.ZERO
			cargo[k].pv = Vector3.ZERO
			b.reset_physics_interpolation()
	stuck_t = 0.0
	jauh_t = 0.0


func _tow() -> void:
	rapikan(INF)
	if phase == D.DRIVE:
		time += 6.0
	_ev.rpc("tow", [])


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	if id == 0:
		id = multiplayer.get_unique_id()
	var q = Net.players.get(id)
	return q.slot if q else -1


# ======================================================== masukan pemain

@rpc("any_peer", "call_local", "unreliable_ordered")
func _drive_in(gas: float, steer: float, hand: bool) -> void:
	var i := _sender()
	if i >= 0 and pl[i].mode == D.DRIVER:
		setir(clampf(gas, -1, 1), clampf(steer, -1, 1), hand)


func setir(gas: float, steer: float, hand: bool) -> void:
	if mogok.aktif or (phase == D.LOBBY and belum_siap()):
		gas = 0.0
		hand = true
	truck.in_gas = gas
	truck.in_steer = steer
	truck.in_hand = hand


@rpc("any_peer", "call_local", "reliable")
func req_telolet() -> void:
	var i := _sender()
	if i >= 0 and pl[i].mode in [D.DRIVER, D.KERNET]:
		telolet()


func telolet() -> void:
	if horn_t > 0.0:
		return
	horn_t = 1.7
	_ev.rpc("telolet", [])
	jadi.telolet()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _me_in(mode: int, pos: Vector3, yaw: float, pitch: float, grip: bool, miring: float, condong: float) -> void:
	var i := _sender()
	if i < 0:
		return
	var p := pl[i]
	if mode != p.mode and not (p.mode == D.FALLEN and mode == D.FOOT):
		return
	p.mode = mode
	p.pos = pos
	p.yaw = yaw
	p.pitch = pitch
	p.grip = grip
	p.miring = miring
	p.condong = condong


## Titik barang yang sedang digendong
func titik_gendong(i: int) -> Transform3D:
	var p := pl[i]
	var b := Basis(Vector3.UP, p.yaw)
	var t := Transform3D(b, p.pos + Vector3(0, 1.15, 0) - b.z * 0.55)
	return truck.global_transform * t if p.mode == D.BED else t


@rpc("any_peer", "call_local", "reliable")
func req_tepuk() -> void:
	var i := _sender()
	if i >= 0:
		tepuk(i)


func tepuk(i: int) -> void:
	_ev.rpc("aksi", [i, "tepuk"])
	jadi.pukul(_world_pos(i), 2.4, i)


@rpc("any_peer", "call_local", "reliable")
func req_jaring(yaw: float, pitch: float) -> void:
	var i := _sender()
	if i >= 0 and pl[i].mode == D.KERNET:
		pl[i].yaw = yaw
		pl[i].pitch = pitch
		jaring(i)


## Kernet mengayun jaring: menangkap sayur yang melayang keluar, juga menyambar monyet
func jaring(i: int) -> void:
	if pl[i].jaring_t > 0.0:
		return
	pl[i].jaring_t = 0.5
	_ev.rpc("aksi", [i, "jaring"])


func _jaring_kena(i: int) -> void:
	var p := pl[i]
	var pusat: Vector3 = p.pos + Vector3(0, 0.9, 0) + Basis.from_euler(Vector3(clampf(p.pitch, -0.7, 0.5), p.yaw, 0)) * Vector3(0, 0, -2.2)
	var w := truck.global_transform * pusat
	for c in cargo:
		if c.st == 0 and not c.in_bed and c.out_t < 1.8 and (muatan.lokal(c) - pusat).length() < (2.1 if i < D.BOT else 3.2):
			muatan.ke_bak(c)
			p.stat.jaring += 1
			p.jaring_t = 0.0
			bonus += D.BONUS_JARING
			_ev.rpc("terjaring", [i, c.type, w])
			return
	if jadi.pukul(w, 1.7, i):
		p.jaring_t = 0.0


@rpc("any_peer", "call_local", "reliable")
func req_tarik(k: int, q: int) -> void:
	var i := _sender()
	if i < 0 or k < 0 or k > 2 or pl[i].mode != D.BED or pl[i].cd > 0.0 or absf(pl[i].pos.z - D.TALI_Z[k]) > 1.1:
		return
	tarik(i, k, clampi(q, 0, 2))


func tarik(i: int, k: int, q: int) -> void:
	pl[i].cd = 0.28
	if q == 2:
		pl[i].stat.tarik += 1
	muatan.tarik(k, q)
	_ev.rpc("tarik", [i, k, q])


@rpc("any_peer", "call_local", "reliable")
func req_kerja(k: String, q: int) -> void:
	var i := _sender()
	if i < 0 or pl[i].mode != D.FOOT or pl[i].cd > 0.0:
		return
	if (k == "dorong" and not bisa_dorong(pl[i], 0.8)) or (k != "dorong" and mogok.dekat(pl[i].pos, 2.4) == ""):
		return
	bekerja(i, k, clampi(q, 0, 2))


func bekerja(i: int, k: String, q: int) -> void:
	pl[i].cd = 0.28
	if q == 2:
		pl[i].stat.bengkel += 1
	var macet := k == "ban" and mogok.dongkrak <= 0.68
	if k == "dorong":
		truck.didorong(q)
	else:
		mogok.kerja(k, q)
	_ev.rpc("kerja", [i, k, q, macet])


@rpc("any_peer", "call_local", "reliable")
func req_item() -> void:
	var i := _sender()
	if i < 0 or pl[i].mode != D.FOOT:
		return
	if pl[i].item >= 0:
		turunkan(i, _near_bed(pl[i].pos))
		return
	var best := muatan.dekat(pl[i].pos)
	if best >= 0:
		angkat(i, best)


## Penjaga bak mengangkat satu barang supaya aman saat pikap mau meloncat
@rpc("any_peer", "call_local", "reliable")
func req_angkat() -> void:
	var i := _sender()
	if i < 0 or pl[i].mode != D.BED:
		return
	if pl[i].item >= 0:
		turunkan(i, true)
		return
	var best := muatan.dekat_bak(pl[i].pos)
	if best >= 0:
		angkat(i, best)


func _near_bed(p: Vector3) -> bool:
	var l := truck.global_transform.affine_inverse() * p
	return absf(l.x) < 3.2 and l.z > -2.0 and l.z < 5.6


func angkat(i: int, k: int) -> void:
	muatan.ambil(k, i)
	pl[i].item = k
	_ev.rpc("angkat", [i])


func turunkan(i: int, ke_bak: bool) -> void:
	var p := pl[i]
	var c = cargo[p.item]
	p.item = -1
	if ke_bak:
		if p.mode == D.BED:
			var b := Basis(Vector3.UP, p.yaw)
			var l := p.pos + Vector3(0, 0.9, 0) - b.z * 0.55
			l.x = clampf(l.x, -0.75, 0.75)
			l.z = clampf(l.z, -0.35, 2.6)
			muatan.lepas(c, truck.global_transform * l, truck.linear_velocity)
			_ev.rpc("bunyi", ["peti", truck.global_transform * l, 0.4])
		else:
			muatan.ke_bak(c)
			p.stat.angkut += 1
			_ev.rpc("balik", [i, c.type])
	else:
		var at := _world_pos(i) + Vector3(0, 0.9, 0) - Basis(Vector3.UP, p.yaw).z * 0.8
		muatan.lepas(c, at, truck.linear_velocity * 0.6 if p.mode in [D.BED, D.KERNET, D.FALLEN] else Vector3.ZERO)


@rpc("any_peer", "call_local", "reliable")
func req_teriak(k: int) -> void:
	var i := _sender()
	if i < 0 or k < 0 or k > 4:
		return
	if pl[i].mode == D.KERNET:
		aba(i, k)
	else:
		_ev.rpc("teriak", [i, k])


## Aba-aba kernet. Kalau cocok dengan jalan di depan, sopir dapat tanda yang lebih jelas dan tim dapat bonus.
func aba(i: int, k: int) -> void:
	var tingkat := 0
	var jauh := 0.0
	if phase == D.DRIVE:
		for q in D.fitur.size():
			var f: Dictionary = D.fitur[q]
			var ds: float = f.s - truck.s
			if ds < 4.0:
				continue
			if ds > 95.0:
				break
			if f.t == ABA_T[k] and not sudah_aba.has(q):
				sudah_aba[q] = true
				tingkat = f.k
				jauh = ds
				if i < D.BOT:
					bonus += D.BONUS_ABA
					pl[i].stat.aba += 1
				break
	_ev.rpc("aba", [i, k, tingkat, jauh])


# ======================================================== langkah fisika

func _physics_process(dt: float) -> void:
	if not siap:
		return
	if not playing:
		truck.in_hand = true
		return
	tick += 1
	truck.siram = Khusus.siram(truck, time) if phase == D.DRIVE else 0.0
	if not auto:
		_local_input(dt)
	if srv():
		_server(dt)
		if tick % SNAP == 0 and Net.online and Net.players.size() > 1:
			_send_snap()
	elif tick % SNAP == 0:
		var p := pl[my]
		if p.mode != D.DRIVER:
			_me_in.rpc_id(1, p.mode, p.pos, p.yaw, p.pitch, p.grip, p.miring, p.condong)


func _local_input(dt: float) -> void:
	var p := pl[my]
	var act := not menu_open and phase != D.RESULT
	var mv := Vector2.ZERO
	if act:
		mv = Vector2(Input.get_axis("kiri", "kanan"), Input.get_axis("mundur", "maju"))
	tarik_cd -= dt
	match p.mode:
		D.DRIVER:
			var a := [mv.y, mv.x, act and Input.is_action_pressed("spasi")]
			if srv():
				_drive_in(a[0], a[1], a[2])
			elif tick % 2 == 0:
				_drive_in.rpc_id(1, a[0], a[1], a[2])
		D.BED:
			p.grip = act and Input.is_action_pressed("spasi") and p.item < 0
			if phase == D.RESULT:
				p.miring = 0.0
				return
			var jalan := Vector2.ZERO
			if mv != Vector2.ZERO and not p.grip:
				var d := Vector3(mv.x, 0, -mv.y).limit_length(1.0).rotated(Vector3.UP, cam_yaw)
				var v := 2.7 if p.item < 0 else 1.7
				if tarik_cd > 0.0:
					v *= 0.35
				jalan = Vector2(d.x, d.z) * v
				p.yaw = lerp_angle(p.yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 14.0))
			jalan += _desak(p)
			if Awak.bak(truck, p, jalan, dt) and phase == D.DRIVE:
				jatuhkan(my)
		D.KERNET:
			p.grip = act and Input.is_action_pressed("spasi")
			p.yaw = cam_yaw
			p.pitch = cam_pitch
			if phase == D.RESULT:
				p.miring = 0.0
				return
			var arah := mv.x * (1.0 if cos(cam_yaw) > -0.2 else -1.0)
			if (Awak.kernet(truck, p, arah, dt) or Awak.kesenggol(self, p)) and phase == D.DRIVE:
				jatuhkan(my)
		D.FALLEN:
			fisika_jatuh(my, dt)
		D.FOOT:
			_jalan_kaki(p, mv, act, dt)


## Muatan dan orang lain mendorong badan penjaga supaya tidak saling tembus
func _desak(p: Pl) -> Vector2:
	var o := Vector2.ZERO
	var inv := truck.global_transform.affine_inverse()
	for c in cargo:
		if c.st == 0 and c.in_bed:
			var lp: Vector3 = inv * c.body.global_position
			var v := Vector2(p.pos.x - lp.x, p.pos.z - lp.z)
			if v.length() < 0.36 and v.length() > 0.01:
				o += v.normalized() * (0.36 - v.length()) * 2.4
	for i in D.N_PL:
		if pl[i] != p and pl[i].on and pl[i].mode == D.BED:
			var v := Vector2(p.pos.x - pl[i].pos.x, p.pos.z - pl[i].pos.z)
			if v.length() < 0.62:
				if v.length() < 0.02:
					v = Vector2.from_angle(my * 1.6)
				o += v.normalized() * (0.62 - v.length()) * 5.0
	return o


func _jalan_kaki(p: Pl, mv: Vector2, act: bool, dt: float) -> void:
	var heavy: bool = p.item >= 0 and cargo[p.item].type == "karung"
	var spd := 3.4 if heavy else (7.8 if act and Input.is_action_pressed("lari") else 5.4)
	var d := Vector3(mv.x, 0, -mv.y).limit_length(1.0).rotated(Vector3.UP, cam_yaw)
	if tarik_cd > 0.0 and (mogok.aktif or truck.terjebak):
		d *= 0.2
	if D.permukaan(D.nearest(p.pos, truck.s)) != "" and absf(D.lateral(p.pos, D.nearest(p.pos, truck.s))) < 6.0:
		spd *= 0.72          # lumpur dan air berat dilangkahi
	me_body.velocity.x = d.x * spd
	me_body.velocity.z = d.z * spd
	if me_body.is_on_floor():
		if act and Input.is_action_just_pressed("spasi"):
			me_body.velocity.y = 4.8
	else:
		me_body.velocity.y -= 12.0 * dt
	me_body.move_and_slide()
	var gy := D.ground(me_body.global_position)
	if me_body.global_position.y < gy - 0.3:
		me_body.global_position.y = gy + 0.05
	p.pos = me_body.global_position
	if d.length() > 0.1:
		p.yaw = lerp_angle(p.yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 14.0))
	elif bisa_dorong(p):
		p.yaw = lerp_angle(p.yaw, truck.global_rotation.y, 1.0 - exp(-dt * 10.0))
	elif mogok.aktif:
		var k := mogok.dekat(p.pos)
		if k != "":
			var w := mogok.sasaran(k)
			p.yaw = lerp_angle(p.yaw, atan2(-(w.x - p.pos.x), -(w.z - p.pos.z)), 1.0 - exp(-dt * 10.0))


func _world_pos(i: int) -> Vector3:
	var p := pl[i]
	return truck.global_transform * p.pos if p.mode in [D.BED, D.DRIVER, D.KERNET] else p.pos


# ======================================================== tuan rumah

func _server(dt: float) -> void:
	horn_t -= dt
	memuat_t += dt
	for p in pl:
		p.cd = maxf(0.0, p.cd - dt)
	if auto:
		_otomatis(dt)
	bot.langkah(dt)
	if _driver() < 0:
		setir(0.0, 0.0, true)
	if phase == D.LOBBY and absf(truck.speed) > 1.2 and truck.in_gas > 0.0:
		phase = D.DRIVE
		_ev.rpc("mulai", [])
	# lacak ulang kalau pikap terjun ke jalan di bawahnya
	if absf(truck.lat) > 13.0 and tick % 20 == 0:
		var s2 := D.nearest(truck.global_position)
		if absf(D.lateral(truck.global_position, s2)) < 6.0:
			truck.s = s2
	if absf(truck.lat) < 4.2 and truck.global_basis.y.y > 0.7:
		good_s = truck.s
	var cd := 0.0
	for i in D.N_PL:
		var p := pl[i]
		if p.on and p.mode == D.KERNET:
			cd += p.condong
			if p.jaring_t > 0.0:
				p.jaring_t -= dt
				if p.jaring_t < 0.42 and p.jaring_t > 0.05:
					_jaring_kena(i)
			if not p.grip and phase == D.DRIVE:
				var b := truck.global_basis * Basis.from_euler(Vector3(p.pitch, p.yaw, 0))
				jadi.sorot(truck.global_transform * (p.pos + Vector3(0, 1.4, 0)), -b.z, dt)
	truck.condong = clampf(cd, -1.0, 1.0)
	if phase == D.DRIVE:
		time += dt
		jadi.langkah(dt)
		_finish_check(dt)
	truck.angin = jadi.angin - truck.siram * 8.0
	mogok.langkah(dt)
	muatan.langkah(dt)
	jadi.gerak(dt)
	var bad := truck.global_basis.y.y < 0.3 and absf(truck.speed) < 2.5
	if truck.global_position.y < D.pos_at(good_s).y - 9.0 and absf(truck.lat) > 6.0 and absf(D.pos_at(good_s).y - D.ground(truck.global_position)) > 9.0:
		bad = true
	stuck_t = stuck_t + dt if bad and not mogok.aktif else 0.0
	if stuck_t > 2.4:
		_tow()
	# terseret sungai atau nyasar jauh dari jalan: ditarik warga
	jauh_t = jauh_t + dt if absf(truck.lat) > 10.5 and phase == D.DRIVE and not mogok.aktif else 0.0
	if jauh_t > 3.0:
		_tow()


## --auto: pemain dijalankan otak bot (dipakai untuk uji)
func _otomatis(dt: float) -> void:
	var p := pl[my]
	if not p.on:
		return
	if not bot.otak.has(my):
		bot.otak[my] = Bot.Otak.new()
	var o: Bot.Otak = bot.otak[my]
	o.kerja -= dt
	o.aba -= dt
	o.omel -= dt
	o.cd -= dt
	match p.mode:
		D.DRIVER:
			var sk := auto_skill
			if auto_orang:          # tiruan orang: kadang kekencangan, gas dan rem mentok, telat sedikit
				sk *= 1.0 + 0.24 * sin(time * 0.31 + benih) * sin(time * 0.13 + benih * 0.7) + 0.12 * sin(time * 0.9 + benih * 1.3)
			var a := truck.autopilot(sk, jadi.rintangan().filter(func(x): return not auto_ugal or x[3] > -0.3))
			if auto_orang:
				a.y = clampf(a.y + 0.10 * sin(tick * 0.047 + benih) + 0.07 * sin(tick * 0.11), -1, 1)
				a.x = 1.0 if a.x > 0.10 else (-1.0 if a.x < -0.30 else 0.0)
				_telat.append(a)
				a = _telat[0]
				if _telat.size() > 11:
					_telat.pop_front()
			if auto_ugal:
				a.y = clampf(a.y + 0.16 * sin(tick * 0.052) + 0.12 * sin(tick * 0.095 + 1.0), -1, 1)
				a.x = 1.0 if a.x > 0.12 else (-1.0 if a.x < -0.25 else 0.0)
			setir(a.x, a.y, false)
			for n in npcs.values():
				var ds: float = n.road_s - truck.s
				if ds > 0.0 and ds < 34.0 and ((n.hewan_kecil() and n.st in [Npc.CROSS, Npc.IDLE]) or (n.kind == Npc.SAPI and n.st == Npc.IDLE)):
					telolet()
		D.BED: bot._penjaga(my, p, o, dt)
		D.KERNET: bot._kernet(my, p, o, dt)
		D.FALLEN: fisika_jatuh(my, dt)
		D.FOOT: bot._kaki(my, p, o, dt)


func money() -> int:
	var v := 0.0
	for c in cargo:
		if c.st == 1 and pl[c.by].mode == D.BED or c.st == 0 and c.in_bed:
			v += D.CARGO[c.type].nilai * c.hp
	return int(v / 1000.0) * 1000 * int(hari().harga)


func _finish_check(dt: float) -> void:
	var close := absf(truck.s - D.s_market) < 13.0 and absf(truck.lat) < 9.0
	finish_t = finish_t + dt if close and absf(truck.speed) < 1.5 and not mogok.aktif else 0.0
	if finish_t < 1.0 and time < D.t_batas * 1.5:
		return
	var ok := finish_t >= 1.0
	for i in D.N_PL:
		if pl[i].on and pl[i].item >= 0 and pl[i].mode == D.BED:
			turunkan(i, true)
	var gross := money() if ok else 0
	var late := time > D.t_batas
	var items := {}
	var full := true
	for c in cargo:
		if not items.has(c.type):
			items[c.type] = [0, 0]
		items[c.type][1] += 1
		if c.st == 0 and (c.in_bed or c.hit_t > 0.3) and ok:
			items[c.type][0] += 1
		else:
			full = false
	var extra := bonus if ok else 0
	var goat := D.TITIP_KAMBING if fitur("kambing") and ok else 0
	var rapi := 50000 if ok and full and fines == 0 else 0
	var net := maxi(0, (gross / 2 if late else gross) + extra + goat + rapi - fines)
	var tgt := target()
	var lolos := net >= tgt
	var stars := 0
	if lolos:
		var top := float(D.total_value(hari()) * int(hari().harga))
		var f := (net - tgt) / maxf(top * 0.86 - tgt, 1.0)
		stars = 3 if f >= 1.0 else 2 if f >= 0.45 else 1
	var st := []
	for i in D.N_PL:
		if pl[i].on:
			st.append([pl[i].name, i, pl[i].stat])
	var sisa := maxi(0, net - tgt)       # setoran untuk juragan, sisanya tabungan
	var akhir := ""
	var hari_ini: int = camp.hari
	var h := hari()
	if camp.bebas == "":
		camp.dompet += sisa
		camp.total += net
		if lolos:
			if camp.hari >= D.HARI.size() - 1:
				akhir = "tamat"
			else:
				camp.hari += 1
		else:
			camp.nyawa -= 1
			if camp.nyawa <= 0:
				akhir = "bangkrut"
		if camp.total > rekor:
			rekor = camp.total
		if akhir != "":
			var keep := camp.duplicate(true)
			new_week()
			camp = keep
		else:
			_save()
	phase = D.RESULT
	_done.rpc({"ok": ok, "gross": gross, "late": late, "fines": fines, "bonus": extra, "goat": goat, "rapi": rapi, "net": net, "sisa": sisa, "target": tgt, "lolos": lolos, "stars": stars, "items": items, "time": time, "stat": st, "camp": camp, "hari": hari_ini, "akhir": akhir,
		"nama": h.nama if camp.bebas == "" else D.PETA[camp.bebas].nama, "ganda": int(h.harga) > 1, "jatuh": muatan.jatuh, "mogok": mogok.total})


@rpc("authority", "call_local", "reliable")
func _done(r: Dictionary) -> void:
	phase = D.RESULT
	result = r
	camp = r.camp
	Sfx.play_music("menang" if r.lolos else "gagal")
	for n in ["hajatan", "ombak", "angin", "gemuruh"]:
		Sfx.ambience(n, 0.0)
	Sfx.ambience("hujan", 0.12 if world.cuaca == "hujan" else 0.0)
	Sfx.duck = 1.0
	if r.ok:
		Sfx.ui("sorak", 0.75 if r.lolos else 0.3)
	_fire_t = 0.0 if r.lolos else -99.0
	hud.show_result(r)
	_mouse()


func _mendarat(lama: float) -> void:
	if phase != D.DRIVE:
		return
	if lama > 0.5:
		bonus += D.BONUS_TERBANG
		_ev.rpc("terbang", [lama])
	if lama > 1.25:
		mogok.kondisi -= (lama - 1.0) * 45.0 * (0.6 if "per" in truck.upg else 1.0)
		if mogok.kondisi <= 0.0:
			mogok.rusak(3.0, Vector3(randf_range(-1, 1), 0, 0.3))


# ======================================================== kejadian (semua komputer)

## Sopir hanya melihat jalan: kabar dari bak tidak muncul di layarnya
func _buta() -> bool:
	return pl[my].mode == D.DRIVER and phase != D.RESULT


func _kabar(t: String, c: Color, bunyi := "", v := 0.5) -> void:
	if _buta():
		return
	hud.toast(t, c)
	if bunyi != "":
		Sfx.ui(bunyi, v)


@rpc("authority", "call_local", "reliable")
func _ev(k: String, a: Array) -> void:
	if not siap:
		return
	match k:
		"toast_to":
			if a[0] == my:
				hud.toast(a[1], Color("ffd84a"))
		"mulai":
			phase = D.DRIVE
			hud.big("GAS KE PASAR!", "Sampai sebelum 05:00, setor %s" % D.rp(target()))
			Sfx.ui("hop")
		"telolet":
			Sfx.at("telolet", truck.global_position, 0.9, 1.0)
		"aksi":
			_aksi(a[0], a[1], 0.45)
			Sfx.at("wus" if a[1] == "jaring" else "hop", _world_pos(a[0]), 0.4)
		"tarik":
			_aksi(a[0], "tarik", 0.42)
			var at := truck.global_transform * Vector3(0, 1.6, D.TALI_Z[a[1]])
			Sfx.at("tali", at, [0.35, 0.6, 0.9][a[2]], [0.8, 1.0, 1.2][a[2]])
			if a[0] == my:
				_nilai(a[2])
		"kerja" when a[1] == "dorong":
			_aksi(a[0], "dorong", 0.5)
			var at := truck.global_transform * Vector3(0, 0.5, 3.2)
			Sfx.at("tali", at, [0.3, 0.5, 0.8][a[2]], 0.6)
			Sfx.at("byur", at, 0.25 + a[2] * 0.15, 1.3)
			burst(at, Color("5a3f28"), 5 + a[2] * 6, 1.2)
			if a[2] == 2:
				_say(a[0], ["DORONG!", "SATU DUA!", "HIYAAA!"][randi() % 3])
			if a[0] == my:
				_nilai(a[2])
		"kerja":
			_aksi(a[0], {"dongkrak": "pompa", "ban": "kunci", "mesin": "palu"}[a[1]], 0.45)
			var at := mogok.sasaran(a[1])
			if a[3]:
				Sfx.at("klontang", at, 0.7, 0.7)
				if a[0] == my:
					hud.toast("Dongkraknya turun, pompa dulu!", Color("ffb35c"))
			else:
				Sfx.at({"dongkrak": "dongkrak", "ban": "kunci", "mesin": "palu"}[a[1]], at, [0.35, 0.6, 0.9][a[2]], [0.85, 1.0, 1.12][a[2]])
				if a[1] != "dongkrak" and a[2] > 0:
					burst(at, Color("ffd05a"), 4 + a[2] * 5, 0.5, true)
			if a[0] == my:
				_nilai(a[2] if not a[3] else 0)
		"kena":
			Sfx.at("tepuk", a[0], 1.2)
			Sfx.at("monyet", a[0], 0.8, 1.35)
			_fx("hit", a[0], 0.55)
			shake = maxf(shake, 0.25)
		"silau":
			Sfx.at("monyet", a[0], 1.0, 1.5)
			_kabar("Monyetnya silau, kabur!", Color("9be27a"))
		"terjaring":
			burst(a[2], Color("b8f09a"), 8)
			Sfx.at("tepuk", a[2], 0.9, 1.3)
			_kabar("%s menjaring %s! +%s" % [pl[a[0]].name, D.CARGO[a[1]].nama.to_lower(), D.rp(D.BONUS_JARING)], Color("9be27a"), "koin")
		"tabrak":
			var kind: int = a[0]
			_fx("hit", a[1], 0.6)
			var dn: int = D.DENDA[Npc.DENDA[kind]]
			hud.toast("%s%s" % [Npc.NAMA[kind], " -" + D.rp(dn) if dn > 0 else ""], Color("ff8a6a"))
			shake = maxf(shake, 0.45)
			_sentak(Vector3(0, 0, -2.0))
			match kind:
				Npc.AYAM:
					Sfx.at("ayam", a[1], 1.0, 1.25)
					burst(a[1], Color("fff6e8"), 14)
				Npc.BEBEK:
					Sfx.at("bebek", a[1], 1.0, 1.2)
					burst(a[1], Color("fff6e8"), 14)
				Npc.WARGA:
					Sfx.at("aduh", a[1], 1.2)
				Npc.SAPI:
					Sfx.at("sapi", a[1], 1.2)
					Sfx.at("buk", a[1], 1.0)
				Npc.BABI:
					Sfx.at("babi", a[1], 1.2, 1.2)
					Sfx.at("tabrak", a[1], 0.7)
				Npc.PENYU:
					Sfx.at("buk", a[1], 1.0)
				_:
					Sfx.at("tabrak", a[1], 0.9)
					Sfx.at("waaa" if kind in [Npc.MOTOR, Npc.BECAK] else "tintin", a[1], 0.8)
					burst(a[1], Color("f0b83a") if kind == Npc.MOTOR else Color("c0c8d0"), 18)
			if kind in [Npc.AYAM, Npc.BEBEK]:
				Sfx.at("buk", a[1], 0.7)
		"benturan":
			Sfx.at("tabrak", a[0], 0.8 * a[1])
			shake = maxf(shake, 0.7 * a[1])
			_sentak(Vector3(0, 0, -3.5 * a[1]))
		"ngebul":
			hud.toast("Pikapnya ngebul, jangan nabrak lagi!", Color("ff8a6a"))
			Sfx.at("klontang", truck.global_position, 0.7)
		"mogok":
			hud.big("PIKAPNYA RUSAK!", "Semua turun: dongkrak, ganti ban, benerin mesin")
			Sfx.at("tabrak", a[0], 1.3, 0.8)
			Sfx.at("klontang", a[0], 1.0)
			_fx("hit", a[0] + Vector3(0, 1.2, 0) - truck.global_basis.z * 2.6, 1.4)
			burst(a[0] + Vector3(0, 1.4, 0) - truck.global_basis.z * 2.8, Color("8d949c"), 26)
			shake = maxf(shake, 1.2)
		"montir":
			hud.toast("Montir panggilan -%s" % D.rp(Mogok.MONTIR), Color.WHITE)
			Sfx.ui("koin", 0.6)
		"beres":
			hud.big("BERES! NAIK SEMUA!", "Tekan F untuk naik lagi")
			Sfx.at("mesin_nyala", truck.global_position, 1.0)
			Sfx.ui("sorak", 0.35)
		"sayur_jatuh":
			_kabar("%s jatuh!" % D.CARGO[a[0]].nama, Color("ffb35c"), "jatuh", 0.45)
		"rusak":
			var telur: bool = a[0] == "telur"
			burst(a[1], Color("ffc83a") if telur else Color("e23b2e"), 7)
			Sfx.at("retak" if telur else "penyok", a[1], 0.7)
		"selamat":
			Sfx.at("tali", a[0], 0.7, 1.5)
			burst(a[0], Color("b8f09a"), 5)
		"dimakan":
			burst(a[1], Color("9bd060"), 6)
			Sfx.at("kriuk", a[1], 0.9)
			if a[2]:
				_kabar("%s habis dimakan kambing!" % D.CARGO[a[0]].nama, Color("ff8a6a"))
				Sfx.at("kambing", a[1], 0.9)
		"dicuri":
			_kabar("%s dicuri monyet!" % D.CARGO[a[0]].nama, Color("ff8a6a"), "jatuh", 0.6)
		"balik":
			_kabar("%s menyelamatkan %s" % [pl[a[0]].name, D.CARGO[a[1]].nama.to_lower()], Color("9be27a"), "koin")
		"angkat":
			Sfx.at("hop", _world_pos(a[0]), 0.7)
		"orang_jatuh":
			_kabar("%s terlempar dari pikap!" % pl[a[0]].name, D.COLORS[a[0]].lightened(0.3))
			Sfx.at("waaa", _world_pos(a[0]), 1.0, 1.0 + 0.07 * a[0])
			pl[a[0]].spin = 0.0
		"ojek":
			hud.toast("%s naik ojek. -%s" % [pl[a[0]].name, D.rp(D.DENDA.ojek)], Color.WHITE)
			Sfx.ui("koin", 0.5)
		"tow":
			hud.toast("Pikap didorong warga ke jalan", Color.WHITE)
			Sfx.ui("sorak", 0.25)
			snaps.clear()
		"monyet":
			if not _buta():
				hud.big("ADA MONYET!", "Sorot dari samping, atau tepuk kalau sudah naik")
			Sfx.at("monyet", a[0], 1.3)
		"longsor":
			hud.big("LONGSOR!", "Hindari batunya")
			Sfx.at("longsor", a[0], 1.6, 1.0)
			shake = maxf(shake, 0.6)
			for i in 5:
				burst(a[0] + Vector3(randf_range(-6, 6), 1, randf_range(-6, 6)), Color("8a7058"), 10)
		"petir":
			world.flash()
			get_tree().create_timer(randf_range(0.5, 1.4)).timeout.connect(func(): Sfx.ui("guntur", 0.6))
		"terbang":
			hud.big("TERBANG!", "+%s" % D.rp(D.BONUS_TERBANG))
			Sfx.at("buk", truck.global_position, 1.0)
			shake = maxf(shake, 0.5)
			_sentak(Vector3(0, -3.0, 0))
		"nyaris":
			hud.toast("Nyaris! +%s" % D.rp(D.BONUS_NYARIS), Color("9be27a"))
			Sfx.ui("wus", 0.7)
		"bunyi":
			Sfx.at(a[0], a[1], a[2])
		"omong":
			_say(a[0], a[1])
			Sfx.at(a[2], _world_pos(a[0]), 0.9, 0.9)
		"aba":
			_say(a[0], D.ABA[a[1]])
			Sfx.at("aba%d" % (a[1] + 1), _world_pos(a[0]), 1.6, _nada(a[0]))
			if pl[my].mode == D.DRIVER:
				hud.aba(a[1], a[2], a[3])
			elif a[0] == my and a[2] > 0:
				hud.toast("Aba-aba pas! +%s" % D.rp(D.BONUS_ABA), Color("9be27a"))
			if a[2] > 0 and a[0] == my:
				Sfx.ui("koin", 0.35)
			for q in D.fitur.size():        # di komputer teman: tandai yang sudah diteriakkan
				if not srv() and a[2] > 0 and D.fitur[q].t == ABA_T[a[1]] and absf(D.fitur[q].s - truck.s - a[3]) < 12.0:
					sudah_aba[q] = true
		"teriak":
			_say(a[0], D.OMEL[a[1]])
			Sfx.at("suara%d" % (a[1] + 1), _world_pos(a[0]), 1.4, _nada(a[0]))
			if a[0] != my:
				hud.toast("%s: %s" % [pl[a[0]].name, D.OMEL[a[1]]], D.COLORS[a[0]].lightened(0.4))
		_:
			jadi.kabar(k, a)


func _nada(i: int) -> float:
	return [1.0, 1.16, 0.88, 1.28, 0.94, 1.08][i]


func _aksi(i: int, n: String, lama: float) -> void:
	pl[i].aksi = n
	pl[i].aksi_t = lama


## Hasil tarikan atau pukulan sendiri, untuk kilasan di HUD
func _nilai(q: int) -> void:
	kena = q
	kena_t = 0.6
	Sfx.ui(["klik", "hop", "koin"][q], [0.3, 0.4, 0.45][q])


func _sentak(v: Vector3) -> void:
	_kepala_v += v


func _say(i: int, t: String) -> void:
	pl[i].bubble.text = t
	pl[i].bub_t = 2.4


func _fx(n: String, at: Vector3, sc := 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var path := "res://assets/fx/hit/ToonHit.efkefc" if n == "hit" else "res://assets/fx/api/Simple_Turbulence_Fireworks.efkefc"
	EffekseerSystem.spawn_effect_3d(load(path), self, Transform3D(Basis.from_scale(Vector3.ONE * sc), at))


## Serpihan kecil: bulu, kuning telur, daun, kerupuk, percikan api
func burst(at: Vector3, c: Color, n: int, sc := 1.0, nyala := false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var q := CPUParticles3D.new()
	q.amount = n
	q.lifetime = 0.9
	q.one_shot = true
	q.explosiveness = 1.0
	q.direction = Vector3.UP
	q.spread = 70.0
	q.initial_velocity_min = 2.0
	q.initial_velocity_max = 5.0
	q.gravity = Vector3(0, -9.0, 0)
	q.angular_velocity_min = -400.0
	q.angular_velocity_max = 400.0
	q.scale_amount_min = 0.5 * sc
	q.scale_amount_max = 1.2 * sc
	var m := BoxMesh.new()
	m.size = Vector3(0.11, 0.03, 0.08)
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	if nyala:
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mt
	q.mesh = m
	q.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(q)
	q.global_position = at
	q.emitting = true
	q.finished.connect(q.queue_free)


# ======================================================== jaringan: kirim & terima keadaan

const NPS := 13


func _send_snap() -> void:
	var x := truck.global_transform
	var q := x.basis.get_rotation_quaternion()
	var flags := (1 if truck.braking else 0) | (2 if truck.in_hand else 0) | (4 if truck.offroad else 0) | (8 if mogok.aktif else 0) | (16 if truck.terjebak else 0)
	var tr := PackedFloat32Array([x.origin.x, x.origin.y, x.origin.z, q.x, q.y, q.z, q.w, truck.speed, truck.steer, truck.gf.x, truck.gf.y, truck.gf.z, truck.slip, truck.in_gas, flags, time, phase, fines, truck.s, bonus])
	for y in truck.wheel_y:
		tr.push_back(y)
	tr.append_array([muatan.tali[0], muatan.tali[1], muatan.tali[2], jadi.angin, jadi.awan, mogok.kondisi, mogok.dongkrak, mogok.ban, mogok.mesin, mogok.sisi, truck.rem_panas, truck.benam])
	var cg := PackedFloat32Array()
	var inv := x.affine_inverse()
	for c in cargo:
		var t: Transform3D = inv * c.body.global_transform if c.in_bed else c.body.global_transform
		var r := t.basis.get_rotation_quaternion()
		cg.append_array([c.st + (10 if c.in_bed else 0) + (100 if c.safe else 0), c.by if c.st > 0 else (-2 if c.goyah > 0.0 else -1), t.origin.x, t.origin.y, t.origin.z, r.x, r.y, r.z, r.w, c.hp])
	var np := PackedFloat32Array()
	for n in npcs.values():
		if n.local() or n.pos.distance_squared_to(x.origin) < 36000.0:
			np.append_array([n.id, n.kind * 16 + n.st, n.pos.x, n.pos.y, n.pos.z, n.yaw, n.cargo])
	var ps := PackedFloat32Array()
	for i in D.N_PL:
		var p := pl[i]
		if p.on:
			ps.append_array([i, p.mode, p.pos.x, p.pos.y, p.pos.z, p.yaw, p.pitch, 1 if p.grip else 0, p.miring, p.item, p.condong, p.sisi, p.peran])
	_snap.rpc(Time.get_ticks_usec() / 1000000.0, tr, cg, np, ps)


@rpc("authority", "call_remote", "unreliable_ordered")
func _snap(t: float, tr: PackedFloat32Array, cg: PackedFloat32Array, np: PackedFloat32Array, ps: PackedFloat32Array) -> void:
	if not playing or not siap:
		return
	var off := Time.get_ticks_usec() / 1000000.0 - t
	if clock_off == INF:
		clock_off = off
	else:
		jitter = lerpf(jitter, absf(off - clock_off), 0.06)
		delay = clampf(0.058 + jitter * 2.2, 0.065, 0.22)
		clock_off = lerpf(clock_off, off, 0.02 if off > clock_off else 0.2)
	snaps.append([t, tr, cg, np, ps])
	while snaps.size() > 30:
		snaps.pop_front()


func _client_view() -> void:
	if snaps.is_empty():
		return
	# jam putar jalan mulus mengikuti delta frame, dan pelan-pelan disamakan dengan jam tuan rumah
	var dt := get_process_delta_time()
	_jeda = move_toward(_jeda, delay, dt * 0.03)
	var tuju := Time.get_ticks_usec() / 1000000.0 - clock_off - _jeda
	if absf(tuju - rt) > 0.35:
		rt = tuju
	else:
		rt += dt * (1.0 + clampf((tuju - rt) * 2.0, -0.12, 0.12))
	while snaps.size() > 2 and snaps[1][0] < rt:
		snaps.pop_front()
	var a: Array = snaps[0]
	var b: Array = snaps[mini(1, snaps.size() - 1)]
	var k := clampf((rt - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.25)
	var A: PackedFloat32Array = a[1]
	var B: PackedFloat32Array = b[1]
	truck.global_transform = _mix(A, B, 0, k)
	truck.speed = lerpf(A[7], B[7], k)
	truck.steer = lerpf(A[8], B[8], k)
	truck.gf = Vector3(A[9], A[10], A[11]).lerp(Vector3(B[9], B[10], B[11]), k)
	truck.slip = B[12]
	truck.in_gas = B[13]
	truck.braking = int(B[14]) & 1
	truck.in_hand = int(B[14]) & 2
	truck.offroad = int(B[14]) & 4
	mogok.aktif = int(B[14]) & 8
	truck.terjebak = int(B[14]) & 16
	time = lerpf(A[15], B[15], k) if B[15] >= A[15] else B[15]       # halus, supaya kereta dan ombak tidak tersendat
	if phase != D.RESULT:
		phase = int(B[16])
	fines = int(B[17])
	truck.s = B[18]
	bonus = int(B[19])
	truck.lat = D.lateral(truck.global_position, truck.s)
	truck.tanah = D.permukaan(truck.s)
	for i in 4:
		truck.wheel_y[i] = B[20 + i]
	for i in 3:
		muatan.tali[i] = B[24 + i]
	jadi.angin = lerpf(A[27], B[27], k)
	truck.angin = jadi.angin - truck.siram * 8.0
	jadi.awan = lerpf(A[28], B[28], k)
	mogok.kondisi = B[29]
	mogok.dongkrak = lerpf(A[30], B[30], k)
	mogok.ban = B[31]
	mogok.mesin = B[32]
	mogok.sisi = int(B[33])
	truck.rem_panas = B[34]
	truck.benam = lerpf(A[35], B[35], k)
	A = a[2]
	B = b[2]
	if A.size() == B.size() and B.size() == cargo.size() * 10:
		for i in cargo.size():
			var o := i * 10
			var c = cargo[i]
			var f := int(B[o])
			c.st = f % 10
			c.in_bed = (f / 10) % 10 == 1
			c.safe = f >= 100
			c.by = int(B[o + 1])
			c.goyah = 1.0 if c.by == -2 else 0.0
			c.hp = B[o + 9]
			var same: bool = (int(A[o]) / 10) % 10 == (f / 10) % 10
			var x := _mix(A if same else B, B, o + 2, k if same else 1.0)
			c.body.global_transform = truck.global_transform * x if c.in_bed else x
			c.out_t = 0.0 if c.in_bed else c.out_t + dt
	A = a[4]
	B = b[4]
	var alive := {}
	var ada := {}        # yang sudah pulang masih ada di kiriman lama, jangan dihidupkan lagi
	for q in range(D.BOT, D.N_PL):
		ada[q] = true
	for q in Net.players.values():
		ada[q.slot] = true
	for o in range(0, B.size(), NPS):
		var i := int(B[o])
		if not ada.has(i):
			continue
		var p := pl[i]
		alive[i] = true
		p.on = true
		if i >= D.BOT:
			p.name = D.NAMA_BOT[i - D.BOT]
		p.item = int(B[o + 9])
		if i == my:
			continue
		var m := int(B[o + 1])
		var np := Vector3(B[o + 2], B[o + 3], B[o + 4])
		for q in range(0, A.size(), NPS):
			if int(A[q]) == i and int(A[q + 1]) == m:
				np = Vector3(A[q + 2], A[q + 3], A[q + 4]).lerp(np, k)
				p.miring = lerpf(A[q + 8], B[o + 8], k)
				p.condong = lerpf(A[q + 10], B[o + 10], k)
		p.mode = m
		p.pos = np
		p.yaw = lerp_angle(p.yaw, B[o + 5], 0.3)
		p.pitch = lerpf(p.pitch, B[o + 6], 0.3)
		p.grip = int(B[o + 7]) & 1
		p.sisi = B[o + 11]
		p.peran = int(B[o + 12])
	for i in range(D.BOT, D.N_PL):
		if pl[i].on and not alive.has(i):
			pl[i].on = false
			pl[i].avatar.visible = false
	A = a[3]
	B = b[3]
	var prev := {}
	for o in range(0, A.size(), 7):
		prev[int(A[o])] = o
	var seen := {}
	for o in range(0, B.size(), 7):
		var id := int(B[o])
		seen[id] = true
		var n: Npc = npcs.get(id)
		var np := Vector3(B[o + 2], B[o + 3], B[o + 4])
		if n == null:
			n = Npc.new()
			n.id = id
			n.kind = int(B[o + 1]) / 16
			npcs[id] = n
			add_child(n.make())
			n.prev = np
			n.node.position = np
			n.road_s = truck.s
			n.yaw = B[o + 5]
		n.st = int(B[o + 1]) % 16
		if prev.has(id) and int(A[prev[id] + 1]) == int(B[o + 1]):
			var q: int = prev[id]
			np = Vector3(A[q + 2], A[q + 3], A[q + 4]).lerp(np, k)
		n.pos = np
		n.yaw = lerp_angle(n.yaw, B[o + 5], 0.35)
		n.cargo = int(B[o + 6])
	for id in npcs.keys():
		if not seen.has(id):
			jadi.hapus(npcs[id])


static func _mix(A: PackedFloat32Array, B: PackedFloat32Array, o: int, k: float) -> Transform3D:
	var p := Vector3(A[o], A[o + 1], A[o + 2]).lerp(Vector3(B[o], B[o + 1], B[o + 2]), k)
	var q := Quaternion(A[o + 3], A[o + 4], A[o + 5], A[o + 6]).normalized().slerp(Quaternion(B[o + 3], B[o + 4], B[o + 5], B[o + 6]).normalized(), minf(k, 1.0))
	return Transform3D(Basis(q), p)


# ======================================================== gambar tiap frame

## Jam permainan untuk gambar: di tuan rumah ditambah pecahan langkah fisika supaya gerak kereta dan ombak mulus
func waktu_gambar() -> float:
	if srv() and phase == D.DRIVE:
		return time + (Engine.get_physics_interpolation_fraction() - 1.0) / Engine.physics_ticks_per_second
	return time


func _process(dt: float) -> void:
	if not siap:
		return
	if playing and not srv():
		_client_view()
	for i in 3:
		truck.tali[i] = lerpf(truck.tali[i], muatan.tali[i], 1.0 - exp(-dt * 9.0))
	mogok.pasang()
	_lampu_sorot()
	truck.visuals(dt, world.malam)
	truck.parts.jam.text = D.jam(time)
	truck.dari_kabin(playing and pl[my].mode == D.DRIVER and phase != D.RESULT, D.COLORS[my])
	kena_t -= dt
	jarum_t += dt
	for i in D.N_PL:
		_draw_player(i, dt)
	for n in npcs.values():
		_draw_npc(n, dt)
	for c in cargo:
		var goyah: bool = c.goyah > 0.0 and c.st == 0 and c.in_bed
		if goyah:
			var ms := Time.get_ticks_msec() * 0.001
			c.mesh.position = Vector3(sin(ms * 47.0), absf(sin(ms * 31.0)) * 1.3, cos(ms * 41.0)) * 0.045
			c.mesh.rotation = Vector3(sin(ms * 29.0), 0, cos(ms * 33.0)) * 0.22
		elif c.mesh.position != Vector3.ZERO:
			c.mesh.position = Vector3.ZERO
			c.mesh.rotation = Vector3.ZERO
		c.mark.visible = playing and not _buta() and c.st == 0 and (goyah or not c.in_bed) and phase == D.DRIVE and c.body.global_position.distance_to(cam.global_position) < 70.0
		if goyah != (c.mark.text == "!"):
			c.mark.text = "!" if goyah else "▼"
			c.mark.modulate = Color("ff5a3a") if goyah else Color("ffd84a")
		if c.mark.visible:
			c.mark.global_position = c.body.global_position + Vector3(0, 0.9 + 0.12 * sin(Time.get_ticks_msec() * 0.006), 0)
	jadi.gambar(dt)
	_tanda_kerja()
	_camera(dt)
	_music(dt)
	if phase == D.RESULT and _fire_t > -50.0 and playing:
		_fire_t -= dt
		if _fire_t <= 0.0:
			_fire_t = 0.8
			_fx("api", truck.global_position + truck.global_basis * Vector3(randf_range(-8, 8), 2, randf_range(-14, -8)), 1.8)
	world.set_dawn(time / D.t_batas if playing else 0.42)
	world.follow(cam, dt, playing and phase == D.RESULT and result.get("ok", false), _beat)
	if playing and phase == D.DRIVE:
		var zn: Array = D.world.get("zona", [])
		for i in zn.size():
			if i > zona_now and truck.s > zn[i][0] and truck.s < zn[i][0] + 30.0:
				zona_now = i
				hud.zone(zn[i][1])


var _tanda := {}


## Penunjuk di dunia: di mana berdiri untuk mendongkrak, mengganti ban, membetulkan mesin, atau mendorong
func _tanda_kerja() -> void:
	if _tanda.is_empty():
		for k in ["dongkrak", "ban", "mesin", "dorong"]:
			var l := _label(self, 0, 58, Color("ffd84a"))
			l.text = {"dongkrak": "Dongkrak", "ban": "Ganti ban", "mesin": "Mesin", "dorong": "Dorong"}[k] + "\n▼"
			l.line_spacing = -16
			l.visible = false
			_tanda[k] = l
	var ada: bool = playing and phase == D.DRIVE and not menu_open and pl[my].mode in [D.FOOT, D.FALLEN]
	var naik := 1.95 + 0.10 * sin(Time.get_ticks_msec() * 0.006)
	for k in _tanda:
		var l: Label3D = _tanda[k]
		if k == "dorong":
			l.visible = ada and truck.terjebak and not mogok.aktif and not bisa_dorong(pl[my])
			if l.visible:
				l.global_position = truck.tempat_dorong(0) + Vector3(0, naik, 0)
			continue
		l.visible = ada and mogok.aktif and not mogok.selesai(k) and not (k == "ban" and mogok.dongkrak <= 0.68)
		if l.visible:
			l.global_position = mogok.tempat(k) + Vector3(0, naik, 0)


## Lampu sorot dipegang kernet pertama
func _lampu_sorot() -> void:
	var p: Pl = null
	for q in pl:
		if q.on and q.mode == D.KERNET and not q.grip and q.miring < 0.9:
			p = q
			break
	truck.sorot.visible = p != null and playing
	if p:
		truck.sorot.position = Vector3(p.sisi * 1.42, 1.95, -1.55)
		truck.sorot.rotation = Vector3(clampf(p.pitch + 0.06, -0.9, 0.5), p.yaw, 0)


func _draw_player(i: int, dt: float) -> void:
	var p := pl[i]
	var a := p.avatar
	a.visible = p.on and playing
	if not a.visible:
		return
	var naik: bool = p.mode in [D.BED, D.DRIVER, D.KERNET]
	var par: Node = truck if naik else self
	if a.get_parent() != par:
		a.reparent(par, false)
		p.last = p.pos
		for q in a.find_children("*", "GeometryInstance3D", true, false):
			(q as GeometryInstance3D).layers = 2 if naik else 1      # di pikap: tidak silau oleh lampu sorot sendiri
	a.position = p.pos
	var rot := Vector3(0, p.yaw, 0)
	var moved := Vector2(p.pos.x - p.last.x, p.pos.z - p.last.z).length()
	p.last = p.pos
	p.walk += moved * 4.2
	p.aksi_t -= dt
	var aksi := p.aksi if p.aksi_t > 0.0 else ""
	var u := 1.0 - clampf(p.aksi_t / 0.45, 0.0, 1.0)      # 0 -> 1 selama gerakan
	var amp := clampf(moved / maxf(dt, 0.001) * 0.18, 0.0, 0.9)
	var sw := sin(p.walk) * amp
	var al := -sw
	var ar := sw
	var ll := sw
	var lr := -sw
	var zl := 0.0
	var zr := 0.0
	var ms := Time.get_ticks_msec() * 0.001
	var jk := 0.0                  # jongkok
	var g := truck.gf
	match p.mode:
		D.DRIVER:
			rot = Vector3.ZERO
			ll = 1.45
			lr = 1.45
			al = 1.25 + truck.steer * 0.5
			ar = 1.25 - truck.steer * 0.5
		D.BED:
			var lean := (0.35 if p.grip else 1.0) * (0.55 + p.miring * 1.6)
			rot = (Basis.from_euler(Vector3(clampf(g.z, -11, 11) * 0.034 * lean, 0, -clampf(g.x, -11, 11) * 0.036 * lean)) * Basis(Vector3.UP, p.yaw)).get_euler()
			if p.pos.y > D.BED_FLOOR + 0.06:          # melayang
				al = 2.7 + sin(ms * 26.0) * 0.4
				ar = 2.7 - sin(ms * 26.0) * 0.4
				ll = 0.5
				lr = -0.5
			elif p.item >= 0:
				al = 1.35
				ar = 1.35
			elif p.grip:
				al = 1.1
				ar = 1.1
				zl = 0.5
				zr = -0.5
				jk = 0.30
				ll = 0.9
				lr = 0.3
			elif aksi == "tarik":
				al = lerpf(1.9, 0.5, u)
				ar = lerpf(1.7, 0.7, u)
				jk = 0.16 * sin(u * PI)
				rot.x += 0.35 * sin(u * PI)
			elif p.miring > 0.30:
				al = 2.2 + sin(ms * 30.0) * 0.7
				ar = 2.2 - sin(ms * 30.0) * 0.7
		D.KERNET:
			var keluar := clampf(g.x * -p.sisi * -1.0, -10, 10)
			var roll := -p.condong * 0.42 - p.sisi * p.miring * 0.75 + clampf(g.x, -10, 10) * -0.012
			var yb := clampf(wrapf(p.yaw, -PI, PI), -2.3, 2.3) * 0.85
			rot = (Basis.from_euler(Vector3(0, 0, roll)) * Basis(Vector3.UP, yb)).get_euler()
			ll = 0.10
			lr = -0.10
			if p.grip:
				al = 1.5
				ar = 1.5
				jk = 0.18
				zl = 0.3
				zr = -0.3
			else:
				ar = 2.55 if p.sisi < 0.0 else 1.35
				al = 1.35 if p.sisi < 0.0 else 2.55
				if aksi == "jaring":
					al = lerpf(2.9, 0.5, u)
			if keluar > 6.0 and not p.grip:
				ll = 0.5 + sin(ms * 18.0) * 0.2
		D.FALLEN:
			p.spin += dt * 9.0
			rot.x = minf(p.spin, PI * 2.5)
			al = 2.6
			ar = 2.6
			a.position.y += 0.25
		_:
			if p.item >= 0:
				al = 1.35
				ar = 1.35
			elif truck.terjebak and bisa_dorong(p, 0.3) and amp < 0.35:
				var tk := sin(u * PI) if aksi == "dorong" else 0.0
				rot = Vector3(-0.42 - 0.22 * tk, p.yaw, 0)
				al = 1.75 + 0.15 * tk
				ar = al
				ll = -0.35 - 0.5 * tk
				lr = 0.55 + 0.3 * tk
				jk = 0.06
			elif mogok.aktif and amp < 0.1:
				match mogok.dekat(p.pos, 1.0):
					"dongkrak":
						jk = 0.36
						ll = 1.25
						lr = 0.35
						al = 1.0 + (sin(u * PI) * 0.8 if aksi == "pompa" else 0.0)
						ar = al
					"ban":
						jk = 0.38
						ll = 1.3
						lr = 0.4
						al = 1.35
						ar = 1.35
						zr = sin(u * PI) * 0.9 if aksi == "kunci" else 0.0
						zl = -zr * 0.5
					"mesin":
						rot.x = -0.28
						al = 1.2
						ar = (2.8 - sin(u * PI) * 2.0) if aksi == "palu" else 1.5
	if aksi == "tepuk":
		ar = 2.7 - u * 2.6
	p.jongkok = lerpf(p.jongkok, jk, 1.0 - exp(-dt * 12.0))
	a.position.y -= p.jongkok
	a.rotation = rot
	var L := a.get_node("ArmL")
	var R := a.get_node("ArmR")
	L.rotation = Vector3(lerp_angle(L.rotation.x, al, 0.45), 0, lerpf(L.rotation.z, zl, 0.3))
	R.rotation = Vector3(lerp_angle(R.rotation.x, ar, 0.6), 0, lerpf(R.rotation.z, zr, 0.3))
	a.get_node("LegL").rotation.x = ll
	a.get_node("LegR").rotation.x = lr
	p.jaring.visible = p.mode == D.KERNET and aksi == "jaring"
	p.punggung.visible = p.mode == D.KERNET and aksi != "jaring"
	p.tag.text = p.name
	p.tag.visible = i != my and p.bub_t <= 0.0 and p.mode != D.DRIVER
	p.bub_t -= dt
	p.bubble.visible = p.bub_t > 0.0 and i != my
	a.visible = not (i == my and p.mode == D.DRIVER and phase != D.RESULT)


func _draw_npc(n: Npc, dt: float) -> void:
	var w: Vector3 = truck.get_global_transform_interpolated() * n.pos if n.local() else n.pos
	var moved := n.prev.distance_to(n.pos)
	if n.show == Vector3.INF or n.local() or moved > 3.0:
		n.show = w
	else:
		n.show = n.show.lerp(w, 1.0 - exp(-dt * 26.0))
	var gerak := n.node.global_position.distance_to(n.show) if not n.local() else moved
	var before := n.node.global_position
	n.node.global_position = n.show
	if n.kind in [Npc.BATU, Npc.API]:
		n.prev = before
		if gerak > 0.001 and n.st == Npc.RUN:
			var ax := Vector3.UP.cross(n.show - before)
			if ax.length() > 0.0005:
				n.node.global_basis = Basis(ax.normalized(), minf(gerak, 1.0) / 0.72) * n.node.global_basis
		return
	n.prev = n.pos
	n.node.rotation.y = n.yaw + (truck.global_rotation.y if n.local() else 0.0)
	n.animate(dt, minf(gerak, 0.5))


# ======================================================== kamera

func _camera(dt: float) -> void:
	var tx := truck.get_global_transform_interpolated() if truck.sim else truck.global_transform
	shake = move_toward(shake, clampf(absf(truck.gf.y) * 0.007, 0.0, 0.1) if playing else 0.0, dt * 0.9)
	if not playing:
		# pemandangan menu
		var t := Time.get_ticks_msec() * 0.00025
		var c := tx * Vector3(0.0, 1.35, 0.6)
		cam.global_position = tx * Vector3(5.4 + sin(t) * 0.5, 1.9 + sin(t * 0.7) * 0.15, 6.6)
		cam.look_at(c + tx.basis * Vector3(-2.3, 0.75, -1.0))
		cam.fov = 58
		return
	var look := Input.get_vector("lihat_l", "lihat_r", "lihat_u", "lihat_d")
	if look.length() > 0.05 and not menu_open:
		_lihat(-look.x * dt * 2.8, -look.y * dt * 1.8)
	var p := pl[my]
	var tyaw := atan2(tx.basis.z.x, tx.basis.z.z)
	var want: Vector3
	var aim: Vector3
	if phase == D.RESULT:
		var t := Time.get_ticks_msec() * 0.00022
		var b := Basis(Vector3.UP, tyaw + 2.7 + sin(t) * 0.45)
		# pikap di celah antara panel hasil dan bengkel
		aim = tx * Vector3(0, 1.3, 0.2) + b * Vector3(-0.3, 0, 0)
		want = aim + b * Vector3(0, 4.2, 13.5)
	elif p.mode == D.DRIVER:
		_kamera_sopir(tx, look, dt)
		return
	elif p.mode == D.BED:
		var b := Basis.from_euler(Vector3(cam_pitch, tyaw + cam_yaw, 0))
		aim = tx * (p.pos + Vector3(0, 1.5, 0))
		want = aim + b * Vector3(0.45, 0.45, 3.9)
	elif p.mode == D.KERNET:
		var b := tx.basis.orthonormalized() * Basis.from_euler(Vector3(cam_pitch, cam_yaw, 0))
		b = Basis.from_euler(Vector3(b.get_euler().x, b.get_euler().y, 0))
		aim = tx * (p.pos + Vector3(p.sisi * (0.55 + 0.35 * absf(p.condong)), 1.75, 0)) + b * Vector3(0, 0, -6.0)
		want = tx * (p.pos + Vector3(p.sisi * 0.75, 1.95, 0)) + b * Vector3(0.0, 0.25, 2.5)
	else:
		var b := Basis.from_euler(Vector3(cam_pitch, cam_yaw, 0))
		aim = p.pos + Vector3(0, 1.5, 0)
		want = aim + b * Vector3(0.3, 0.4, 4.4)
	want.y = maxf(want.y, D.ground(want) + 0.4)
	var sp := 1.0 - exp(-dt * 22.0)
	if cam.global_position.distance_to(want) > 25.0:
		sp = 1.0
	cam.global_position = want if p.mode in [D.BED, D.KERNET] and phase != D.RESULT else cam.global_position.lerp(want, sp)
	cam.look_at(aim)
	cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.25
	cam.fov = lerpf(cam.fov, 64.0 + clampf(absf(truck.speed), 0, 23) * (0.45 if p.mode == D.KERNET else 0.25), 1.0 - exp(-dt * 3.0))


## Mata sopir: di dalam kabin, kepala ikut terguncang, tidak bisa menengok ke bak
func _kamera_sopir(tx: Transform3D, look: Vector2, dt: float) -> void:
	if look.length() < 0.05 and Input.get_last_mouse_velocity().length() < 5.0:
		cam_yaw = lerp_angle(cam_yaw, 0.0, 1.0 - exp(-dt * 1.2))
		cam_pitch = lerpf(cam_pitch, 0.0, 1.0 - exp(-dt * 1.2))
	var g := truck.gf
	var tuju := Vector3(-g.x * 0.011, -g.y * 0.009, -g.z * 0.012).limit_length(0.16)
	var h := minf(dt, 0.03)
	_kepala_v += ((tuju - _kepala) * 150.0 - _kepala_v * 15.0) * h
	_kepala = (_kepala + _kepala_v * h).limit_length(0.22)
	var at := Vector3(0.45, 1.745, -1.30) + _kepala
	var b := Basis.from_euler(Vector3(cam_pitch - 0.055, cam_yaw + truck.steer * 0.16, -_kepala.x * 0.35))
	cam.global_transform = tx * Transform3D(b, at)
	cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.05
	cam.fov = lerpf(cam.fov, 74.0 + clampf(absf(truck.speed), 0, 23) * 0.35, 1.0 - exp(-dt * 3.0))


func _music(_dt: float) -> void:
	if not playing or phase == D.RESULT:
		return
	var wet := world.cuaca == "hujan"
	Sfx.ambience("hujan", 0.34 if wet else 0.0)
	if fitur("hajatan") and world.party:
		var d := world.party.global_position.distance_to(truck.global_position)
		var near := clampf(1.0 - (d - 12.0) / 58.0, 0.0, 1.0)
		Sfx.ambience("hajatan", near * 0.7)
		Sfx.duck = 1.0 - near * 0.85
		_beat = Sfx.music.hajatan.get_playback_position()
	else:
		Sfx.ambience("hajatan", 0.0)
		Sfx.duck = 1.0
	var sepi: bool = D.peta in ["kota", "lahar", "pantai"] or wet
	if phase == D.LOBBY:
		Sfx.play_music("kebun")
		Sfx.ambience("jangkrik", 0.0 if sepi else 0.3)
		return
	Sfx.ambience("ombak", 0.34 if D.world.get("laut", false) else 0.0)
	Sfx.ambience("angin", clampf(absf(jadi.angin) * 0.11, 0.0, 0.6) + (0.10 if D.world.has("angin") else 0.0))
	if D.world.has("kejar"):
		var dekat := clampf(1.0 - (truck.s - jadi.awan) / 130.0, 0.0, 1.0) if jadi.awan > -900.0 else 0.0
		Sfx.ambience("gemuruh", 0.14 + 0.80 * dekat)
	var u := time / D.t_batas
	Sfx.ambience("jangkrik", 0.0 if sepi else 0.16 * clampf(1.0 - u, 0.0, 1.0))
	if u > 0.75 or jadi.genting():
		Sfx.play_music("ngebut")
	else:
		Sfx.play_music({"pantai": "pantai", "kota": "pantai", "rimba": "rimba", "lahar": "rimba"}.get(D.peta, "jalan"))
		var h := clampf((Vector2(truck.gf.x, truck.gf.z).length() - 2.0) * 0.12, 0.0, 0.5) + clampf((absf(truck.speed) - 12.0) * 0.08, 0.0, 0.5)
		for n in npcs.values():
			if n.kind in [Npc.MONYET, Npc.BATU]:
				h = 1.0
		if mogok.aktif:
			h = 1.0
		Sfx.heat = clampf(h, 0.0, 1.0)
	if u > 0.62 + crowed * 0.19 and crowed < 3:
		crowed += 1
		Sfx.ui("kokok", 0.5)


# ======================================================== tombol dan petunjuk

## Permainan ketepatan yang sedang tersedia: tali di dekat penjaga, atau perbaikan di dekat orang di jalan
func konteks() -> Dictionary:
	var p := pl[my]
	if not playing or menu_open or phase == D.RESULT:
		return {}
	if p.mode == D.BED and p.item < 0 and not p.grip:
		var k := 0
		for i in 3:
			if absf(p.pos.z - D.TALI_Z[i]) < absf(p.pos.z - D.TALI_Z[k]):
				k = i
		if absf(p.pos.z - D.TALI_Z[k]) < 0.8:
			return {"jenis": "tali", "i": k, "nama": "Tarik tali %s" % ["depan", "tengah", "belakang"][k], "isi": muatan.tali[k]}
	elif p.item < 0 and bisa_dorong(p):
		return {"jenis": "kerja", "k": "dorong", "nama": "Dorong bareng", "isi": 1.0 - truck.benam}
	elif p.mode == D.FOOT and mogok.aktif and p.item < 0:
		var k := mogok.dekat(p.pos)
		if k != "":
			return {"jenis": "kerja", "k": k, "nama": {"dongkrak": "Pompa dongkrak", "ban": "Ganti ban", "mesin": "Benerin mesin"}[k], "isi": {"dongkrak": mogok.dongkrak, "ban": mogok.ban, "mesin": mogok.mesin}[k]}
	return {}


func jarum() -> float:
	return pingpong(jarum_t * 1.45, 1.0)


func lebar_hijau() -> float:
	return 0.095


func _tekan_aksi() -> void:
	var k := konteks()
	if k.is_empty() or tarik_cd > 0.0:
		return
	var d := absf(jarum() - hijau)
	var q := 2 if d < lebar_hijau() else 1 if d < lebar_hijau() * 2.3 else 0
	tarik_cd = 0.33
	hijau = randf_range(0.18, 0.85)
	if k.jenis == "tali":
		req_tarik.rpc_id(1, k.i, q)
	else:
		req_kerja.rpc_id(1, k.k, q)


## Petunjuk tombol yang relevan saat ini: [[tombol, tulisan], ...]
func prompts() -> Array:
	var o := []
	if not playing or menu_open or phase == D.RESULT:
		return o
	var p := pl[my]
	match p.mode:
		D.DRIVER:
			if truck.terjebak:
				o.append(["W", "Gas terus sambil didorong"])
				if jumlah(D.FOOT) == 0 and Net.players.size() + jumlah_bot() < 2:
					o.append(["F", "Turun, dorong sendiri"])
			if belum_siap() and phase == D.LOBBY:
				o.append(["...", "Menunggu teman memuat jalan"])
			elif phase == D.LOBBY:
				o.append(["W", "Gas, berangkat!"])
			if phase == D.DRIVE and D.s_market - truck.s < 75.0 and D.s_market - truck.s > -20.0:
				o.append(["S", "Berhenti di garis kotak-kotak"])
			if stuck_t > 0.6 or (phase == D.DRIVE and absf(truck.speed) < 0.5 and absf(truck.lat) > 6.0):
				o.append(["T", "Minta didorong"])
		D.BED:
			if truck.terjebak:
				o.append(["F", "Turun, dorong!"])
			for n in npcs.values():
				if n.kind == Npc.BARA:
					o.append(["Klik", "Tepuk baranya sampai padam!" if Vector2(n.pos.x - p.pos.x, n.pos.z - p.pos.z).length() < 1.8 else "Ada bara di bak, dekati!"])
					break
				if (n.kind == Npc.MONYET and n.st == Npc.STEAL) or (n.kind == Npc.KAMBING and n.st == Npc.EAT):
					var near := Vector2(n.pos.x - p.pos.x, n.pos.z - p.pos.z).length() < 2.0
					o.append(["Klik", ("Tepuk monyetnya!" if n.kind == Npc.MONYET else "Usir kambingnya!") if near else ("Kejar monyetnya!" if n.kind == Npc.MONYET else "Kambingnya makan sayur!")])
					break
			if p.miring > 0.12 and not p.grip:
				o.append(["Spasi", "PEGANGAN!"])
			elif p.item >= 0:
				o.append(["Q", "Taruh lagi"])
		D.KERNET:
			if truck.terjebak:
				o.append(["F", "Turun, dorong!"])
			if p.miring > 0.15 and not p.grip:
				o.append(["Spasi", "PEGANGAN!"])
			for c in cargo:
				if c.st == 0 and not c.in_bed and c.out_t < 1.6:
					o.append(["Klik", "Jaring sayurnya!"])
					break
		D.FOOT:
			if p.item >= 0:
				o.append(["E", "Taruh ke bak" if _near_bed(p.pos) else "Letakkan"])
			elif mogok.aktif:
				o.append(["E", "Tekan saat jarumnya di hijau"] if mogok.dekat(p.pos) != "" else ["!", "Datangi tanda kuning di sekitar pikap"])
				if mogok.t > 12.0:
					o.append(["T", "Panggil montir, %s" % D.rp(Mogok.MONTIR)])
			elif truck.terjebak:
				o.append(["E", "Dorong saat jarumnya di hijau"] if bisa_dorong(p) else ["!", "Ke belakang pikap, bantu dorong"])
			else:
				var k := muatan.dekat(p.pos)
				if k >= 0:
					o.append(["E", "Angkat " + D.CARGO[cargo[k].type].nama.to_lower()])
				var l := truck.global_transform.affine_inverse() * p.pos
				if absf(l.x) < 3.6 and absf(l.z) < 6.0:
					o.append(["F", "Naik jadi %s" % D.PERAN[p.peran].to_lower()])
				elif p.pos.distance_to(truck.global_position) > 22.0 and phase == D.DRIVE:
					o.append(["R", "Naik ojek, %s" % D.rp(D.DENDA.ojek)])
	return o


func _mouse() -> void:
	var cap := playing and not menu_open and phase != D.RESULT and DisplayServer.get_name() != "headless"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if cap else Input.MOUSE_MODE_VISIBLE


func _lihat(x: float, y: float) -> void:
	if pl[my].mode == D.DRIVER:
		cam_yaw = clampf(cam_yaw + x, -1.45, 1.45)
		cam_pitch = clampf(cam_pitch + y, -0.6, 0.35)
	else:
		cam_yaw = wrapf(cam_yaw + x, -PI, PI)
		cam_pitch = clampf(cam_pitch + y, -1.1, 0.45)


func _unhandled_input(e: InputEvent) -> void:
	if not playing or not siap:
		return
	if e.is_action_pressed("menu") and phase != D.RESULT:
		menu_open = not menu_open
		hud.pause(menu_open)
		_mouse()
		return
	if menu_open or phase == D.RESULT:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_lihat(-e.relative.x * 0.0032 * hud.mouse_k, -e.relative.y * 0.0026 * hud.mouse_k)
		return
	var p := pl[my]
	if e.is_action_pressed("tepuk"):
		if p.mode == D.KERNET and not p.grip and p.aksi_t <= 0.0:
			req_jaring.rpc_id(1, cam_yaw, cam_pitch)
		elif p.mode in [D.BED, D.FOOT] and p.aksi_t <= 0.0 and p.item < 0 and not p.grip:
			p.yaw = cam_yaw
			req_tepuk.rpc_id(1)
	elif e.is_action_pressed("aksi"):
		if not konteks().is_empty():
			_tekan_aksi()
		elif p.mode == D.FOOT:
			req_item.rpc_id(1)
	elif e.is_action_pressed("angkat"):
		if p.mode == D.BED:
			req_angkat.rpc_id(1)
		elif p.mode == D.KERNET:
			req_sisi.rpc_id(1)
	elif e.is_action_pressed("naik"):
		if p.mode in [D.BED, D.DRIVER, D.KERNET]:
			req_exit.rpc_id(1)
		elif p.mode == D.FOOT:
			var l := truck.global_transform.affine_inverse() * p.pos
			if absf(l.x) < 3.6 and absf(l.z) < 6.0:
				req_seat.rpc_id(1, p.peran)
			else:
				hud.toast("Dekati pikapnya dulu", Color.WHITE)
	elif e.is_action_pressed("tukar") and p.mode != D.FALLEN:
		_ganti_peran()
	elif e.is_action_pressed("telolet") and p.mode in [D.DRIVER, D.KERNET]:
		req_telolet.rpc_id(1)
	elif e.is_action_pressed("ojek") and p.mode == D.FOOT:
		if p.pos.distance_to(truck.global_position) > 18.0:
			req_ojek.rpc_id(1)
		else:
			hud.toast("Pikapnya dekat, lari saja", Color.WHITE)
	elif e.is_action_pressed("derek") and (p.mode == D.DRIVER or mogok.aktif):
		req_reset.rpc_id(1)
	for k in 5:
		if e.is_action_pressed("t%d" % (k + 1)):
			req_teriak.rpc_id(1, k)


## G: sopir -> penjaga bak -> kernet -> sopir. Kursi sopir yang dipegang orang dilewati.
func _ganti_peran() -> void:
	var p := pl[my]
	var urut := [D.DRIVER, D.BED, D.KERNET]
	var k := urut.find(p.peran)
	for i in 2:
		k = (k + 1) % 3
		var d := _driver()
		if urut[k] == D.DRIVER and d >= 0 and d < D.BOT and d != my:
			continue
		req_seat.rpc_id(1, urut[k])
		return


## Kernet pindah sisi lewat atap kabin
@rpc("any_peer", "call_local", "reliable")
func req_sisi() -> void:
	var i := _sender()
	if i < 0 or pl[i].mode != D.KERNET:
		return
	for k in D.N_PL:
		if k != i and pl[k].on and pl[k].mode == D.KERNET and pl[k].sisi == -pl[i].sisi:
			_bilang(i, "Sisi sebelah sudah ada orangnya")
			return
	pl[i].sisi = -pl[i].sisi
	_srv_seat(i, D.KERNET)
