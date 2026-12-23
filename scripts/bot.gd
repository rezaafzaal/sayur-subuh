class_name Bot
extends RefCounted
## Asep dan Ujang mengisi peran yang kosong. Sengaja tidak sempurna: telat pegangan, tarikan kadang meleset.

class Otak:
	var bahaya := 0.0      # sudah berapa lama guncangan berbahaya
	var telat := 0.35      # reaksi sebelum pegangan
	var kerja := 1.0       # jeda ke tarikan / pukulan berikutnya
	var aba := 0.0
	var omel := 6.0
	var tunggu := 0.0
	var cari := -1         # barang yang sedang dikejar
	var lama := 0.0
	var cd := 0.0
	var dorong := 0.0
	var kaget := 0.0

var g: Node3D
var otak := {}
var mati := false          # --noasep: bot duduk diam (uji)
var tak_pegang := "--takpegang" in OS.get_cmdline_user_args()      # uji: seberapa sering orang jatuh kalau tidak pegangan


func _init(game: Node3D) -> void:
	g = game


func mulai() -> void:
	otak.clear()
	for i in range(D.BOT, D.N_PL):
		otak[i] = Otak.new()


func mahir() -> float:
	return [0.9, 1.0, 1.0][D.sulit]


func langkah(dt: float) -> void:
	for i in range(D.BOT, D.N_PL):
		var p = g.pl[i]
		if not p.on:
			continue
		var o: Otak = otak[i]
		o.kerja -= dt
		o.aba -= dt
		o.omel -= dt
		o.cd -= dt
		match p.mode:
			D.DRIVER: _sopir(i, p, o, dt)
			D.BED: _penjaga(i, p, o, dt)
			D.KERNET: _kernet(i, p, o, dt)
			D.FALLEN: g.fisika_jatuh(i, dt)
			D.FOOT:
				if g.phase != D.RESULT:
					_kaki(i, p, o, dt)


# ---------------------------------------------------------------- sopir

func _sopir(i: int, _p, o: Otak, dt: float) -> void:
	var tunggu := false
	for k in D.MAX_PLAYERS:
		if g.pl[k].on and g.pl[k].mode in [D.FOOT, D.FALLEN]:
			tunggu = true
	if g.truck.terjebak or g.truck._lolos > 4.0:        # digas sambil didorong
		o.dorong = 6.0
		var a0: Vector2 = g.truck.autopilot(0.9, [])
		g.setir(1.0, a0.y, false)
		return
	if o.dorong > 0.0:       # keluar dulu dari lumpur, lalu tunggu yang tadi mendorong
		o.dorong -= dt
		if g.truck.tanah != "lumpur":
			for k in range(D.BOT, D.N_PL):
				if g.pl[k].on and g.pl[k].mode == D.FOOT and g.pl[k].pos.distance_to(g.truck.global_position) < 40.0:
					tunggu = true
		else:
			tunggu = false
	if g.phase == D.LOBBY:
		if tunggu or g.menu_open or g.belum_siap():
			o.tunggu = 0.0
		elif o.tunggu == 0.0:
			g._ev.rpc("omong", [i, "Pegangan, kita berangkat!", "hei"])
		o.tunggu += dt
		tunggu = tunggu or o.tunggu < 3.6
	var a: Vector2 = g.truck.autopilot([0.86, 0.95, 1.03][D.sulit], g.jadi.rintangan())
	if tunggu:
		g.setir(-1.0 if g.truck.speed > 0.8 else 0.0, a.y, g.truck.speed < 0.8)
		return
	g.setir(a.x, a.y, false)


# ---------------------------------------------------------------- pegangan: telat sesuai kemampuan

func _pegang(p, o: Otak, beban: float, awas: float, dt: float) -> void:
	# habis terhentak jalan rusak: cepat-cepat berpegangan sebentar
	o.kaget -= dt
	if p.miring > 0.24 and o.kaget < -1.2 and randf() < 0.75:
		o.kaget = 0.7
	if o.kaget > 0.0 and p.napas > 4.0 and not tak_pegang:
		p.grip = true
		return
	if beban > awas:
		o.bahaya += dt
		if o.bahaya > o.telat and p.napas > 4.0 and not tak_pegang:
			p.grip = true
	else:
		if beban < awas * 0.7 and p.grip:
			p.grip = false
			o.telat = randf_range(1.1, 2.4) if randf() < [0.03, 0.07, 0.11][D.sulit] else randf_range(0.10, 0.62)      # kadang melamun
		o.bahaya = maxf(0.0, o.bahaya - dt * 2.0)
	if p.napas <= 0.0:
		p.grip = false


# ---------------------------------------------------------------- penjaga bak

func _penjaga(i: int, p, o: Otak, dt: float) -> void:
	var t: Truck = g.truck
	if mati or g.phase == D.RESULT:
		p.pos.y = D.BED_FLOOR
		p.miring = 0.0
		return
	var a := Awak.semu(t)
	_pegang(p, o, maxf(Vector2(a.x, a.z).length(), a.y + 11.0), 4.6, dt)
	var tuju := Vector3(p.pos.x, 0, p.pos.z)
	var gerak := false
	if t.terjebak and g.phase == D.DRIVE and p.item < 0:
		_turun_dorong(i, p, o)
		return
	# pikap berhenti dan ada sayur tercecer: turun memungut
	if absf(t.speed) < 1.0 and g.phase == D.DRIVE and g.finish_t == 0.0 and p.item < 0:
		o.tunggu += dt
		var k: int = g.muatan.dekat(t.global_position, 26.0) if o.cd <= 0.0 else -1
		if k >= 0 and o.tunggu > 0.7 and not _dikejar(k):
			o.cari = k
			o.tunggu = 0.0
			o.lama = 0.0
			var w := t.global_transform * Vector3(0, 0.6, 3.9)
			w.y = D.pijak(w, t.s) + 0.05
			g._seat.rpc(i, D.FOOT, w, p.sisi)
			g._ev.rpc("omong", [i, "Aku ambil dulu!", "hei"])
			return
	else:
		o.tunggu = 0.0
	if not p.grip:
		var musuh: Npc = null
		for n in g.npcs.values():
			if (n.kind == Npc.BARA and n.st == Npc.EAT) or (n.kind == Npc.MONYET and n.st == Npc.STEAL) or (n.kind == Npc.KAMBING and n.st == Npc.EAT and n.t > 1.6 and musuh == null):
				musuh = n
		if musuh:
			tuju = musuh.pos
			gerak = true
			if Vector2(p.pos.x - tuju.x, p.pos.z - tuju.z).length() < 1.4 and o.kerja <= 0.0:
				o.kerja = 1.1
				g.tepuk(i)
		else:
			var k := 0
			for q in 3:
				if g.muatan.tali[q] < g.muatan.tali[k]:
					k = q
			if g.muatan.tali[k] < 0.80 and g.phase == D.DRIVE:
				tuju = Vector3(clampf(p.pos.x, -0.7, 0.7), 0, D.TALI_Z[k])
				gerak = true
				if absf(p.pos.z - tuju.z) < 0.5 and o.kerja <= 0.0:
					o.kerja = randf_range(0.80, 1.35) / mahir()
					var r := randf()
					g.tarik(i, k, 2 if r < 0.38 * mahir() else 1 if r < 0.80 else 0)
			elif absf(p.pos.x) > 0.5:
				tuju.x = 0.0          # jangan berdiri mepet dinding
				gerak = true
		if g.muatan.jatuh > 0 and o.omel <= 0.0 and _baru_jatuh():
			o.omel = randf_range(9.0, 15.0)
			g._ev.rpc("teriak", [i, 3 if randf() < 0.6 else 0])
	var jalan := Vector2.ZERO
	if gerak:
		var d := Vector2(tuju.x - p.pos.x, tuju.z - p.pos.z)
		if d.length() > 0.25:
			jalan = d.normalized() * 2.1
			p.yaw = lerp_angle(p.yaw, atan2(-d.x, -d.y), 1.0 - exp(-dt * 8.0))
	if Awak.bak(t, p, jalan, dt):
		g.jatuhkan(i)


func _turun_dorong(i: int, p, o: Otak) -> void:
	if o.kerja > 0.0:
		return
	var w: Vector3 = g.truck.global_transform * Vector3(signf(p.pos.x + 0.01) * 1.9, 0, 3.4)
	w.y = D.pijak(w, g.truck.s) + 0.05
	o.lama = 0.0
	o.cari = -1
	g._seat.rpc(i, D.FOOT, w, p.sisi)
	g._ev.rpc("omong", [i, "Ayo dorong!", "hei"])


func _baru_jatuh() -> bool:
	for c in g.cargo:
		if c.st == 0 and not c.in_bed and c.out_t > 0.3 and c.out_t < 2.0:
			return true
	return false


func _dikejar(k: int) -> bool:
	for q in otak.values():
		if q.cari == k:
			return true
	return false


# ---------------------------------------------------------------- kernet

func _kernet(i: int, p, o: Otak, dt: float) -> void:
	var t: Truck = g.truck
	if mati or g.phase == D.RESULT:
		p.pos = Vector3(D.KERNET_X * p.sisi, 0.585, D.KERNET_Z)
		p.miring = 0.0
		return
	if t.terjebak and g.phase == D.DRIVE:
		_turun_dorong(i, p, o)
		return
	var a := Awak.semu(t)
	_pegang(p, o, maxf(a.x * p.sisi, a.y + 10.0), 3.9, dt)
	# menyorot jalan di depan
	var l := t.global_transform.affine_inverse() * (D.side_pos(t.s + 30.0, -0.8) + Vector3(0, 0.6, 0))
	var ty := atan2(-l.x, -l.z)
	var tp := atan2(l.y - 1.9, Vector2(l.x, l.z).length())
	if o.kerja <= 0.0:
		p.yaw = lerp_angle(p.yaw, ty, 1.0 - exp(-dt * 5.0))
		p.pitch = lerpf(p.pitch, tp, 1.0 - exp(-dt * 5.0))
	if g.phase == D.DRIVE:
		_aba(i, p, o)
		if not p.grip:
			for c in g.cargo:
				if c.st == 0 and not c.in_bed and not c.coba and c.out_t > 0.03 and c.out_t < 0.8:
					var lp: Vector3 = g.muatan.lokal(c)
					if Vector2(lp.x - p.pos.x, lp.z - p.pos.z).length() < 4.3:
						c.coba = true
						if randf() < 0.36 * mahir() and o.kerja <= 0.0:
							o.kerja = 0.9
							p.yaw = atan2(-(lp.x - p.pos.x), -(lp.z - p.pos.z))
							p.pitch = 0.0
							g.jaring(i)
							break
	if Awak.kernet(t, p, 0.0, dt):
		g.jatuhkan(i)


func _aba(i: int, _p, o: Otak) -> void:
	if o.aba > 0.0 or g.ada_kernet_orang():
		return
	var t: Truck = g.truck
	var v := maxf(t.speed, 0.0)
	var jauh := clampf(v * 2.5, 20.0, 58.0)
	for k in D.fitur.size():
		var f: Dictionary = D.fitur[k]
		var ds: float = f.s - t.s
		if ds < 4.0:
			continue
		if ds > jauh:
			break
		if g.sudah_aba.has(k):
			continue
		o.aba = 0.75
		var kata := ["kiri", "kanan", "loncat", "rem", "gas"].find(f.t)
		if f.t in ["kiri", "kanan"] and randf() < [0.0, 0.03, 0.06][D.sulit]:
			kata = 1 - kata
		g.aba(i, kata)
		g.sudah_aba[k] = true
		return
	# kelewat kencang mendekati puncak atau tikungan tajam
	for f in D.fitur:
		var ds: float = f.s - t.s
		if ds > 6.0 and ds < 40.0 and f.k >= 2 and v > (13.0 if f.t == "loncat" else 12.0) and randf() < 0.02:
			o.aba = 2.2
			g.aba(i, 3)
			return


# ---------------------------------------------------------------- jalan kaki: memperbaiki, memungut, naik lagi

func _kaki(i: int, p, o: Otak, dt: float) -> void:
	var t: Truck = g.truck
	var ke := Vector3.ZERO
	if g.mogok.aktif:
		var k := _pilih_kerja(i, p)
		if k == "":
			ke = t.global_transform * Vector3(-2.6 if i % 2 else 2.6, 0, 1.5)
		else:
			ke = g.mogok.tempat(k)
			if Vector2(p.pos.x - ke.x, p.pos.z - ke.z).length() < 0.35:
				var w: Vector3 = g.mogok.sasaran(k)
				p.yaw = lerp_angle(p.yaw, atan2(-(w.x - p.pos.x), -(w.z - p.pos.z)), 1.0 - exp(-dt * 10.0))
				if o.kerja <= 0.0 and g.mogok.t > 1.2:
					o.kerja = randf_range(0.62, 1.05) / mahir()
					var r := randf()
					g.bekerja(i, k, 2 if r < 0.34 else 1 if r < 0.82 else 0)
				return
	elif t.terjebak and p.item < 0:
		ke = t.tempat_dorong(1 if i % 2 else 2)
		o.lama = 0.0
		if Vector2(p.pos.x - ke.x, p.pos.z - ke.z).length() < 0.4:
			p.yaw = lerp_angle(p.yaw, t.global_rotation.y, 1.0 - exp(-dt * 10.0))
			p.pos.y = D.pijak(p.pos, t.s)
			if o.kerja <= 0.0:
				o.kerja = randf_range(0.70, 1.15) / mahir()
				var r := randf()
				g.bekerja(i, "dorong", 2 if r < 0.30 else 1 if r < 0.8 else 0)
			return
	elif p.item >= 0:
		ke = t.global_transform * Vector3(0, 0, 4.0)
		if p.pos.distance_to(ke) < 1.9:
			g.turunkan(i, true)
	elif o.cari >= 0 and g.cargo[o.cari].st == 0 and not g.cargo[o.cari].in_bed:
		ke = g.cargo[o.cari].body.global_position
		if Vector2(p.pos.x - ke.x, p.pos.z - ke.z).length() < 1.3:
			g.angkat(i, o.cari)
			o.cari = -1
	else:
		o.cari = g.muatan.dekat(t.global_position, 24.0) if absf(t.speed) < 2.0 and o.lama < 12.0 and o.cd <= 0.0 and p.peran != D.DRIVER else -1
		if o.cari < 0:
			ke = t.global_transform * (Vector3(2.0, 0, -1.4) if p.peran == D.DRIVER else Vector3(D.KERNET_X * p.sisi * 1.4, 0, D.KERNET_Z) if p.peran == D.KERNET else Vector3(0, 0, 4.0))
			if p.pos.distance_to(ke) < 2.1:
				o.lama = 0.0
				g._srv_seat(i, p.peran)
				return
	o.lama += dt
	if not g.mogok.aktif and (p.pos.distance_to(t.global_position) > 42.0 or o.lama > 22.0):
		o.cd = 12.0
		o.lama = 0.0
		o.cari = -1
		g.ojek(i)
		return
	var d := Vector3(ke.x - p.pos.x, 0, ke.z - p.pos.z)
	# memutari pikap, tidak menembusnya
	var lp: Vector3 = t.global_transform.affine_inverse() * p.pos
	var lk := t.global_transform.affine_inverse() * ke
	if absf(lp.x) < 1.75 and lp.z > -3.7 and lp.z < 3.7 and absf(t.speed) < 3.0 and p.pos.y < t.global_position.y + 1.2:
		var sx := signf(lp.x) if absf(lp.x) > 0.1 else 1.0
		p.pos += t.global_basis.x * sx * 5.0 * dt
	elif signf(lk.x) != signf(lp.x) and absf(lk.x) > 0.5 and lp.z > -3.6 and lp.z < 3.6 and absf(lp.x) < 3.2:
		var ujung := -1.0 if lp.z + lk.z < 0.0 else 1.0
		d = t.global_basis * Vector3(0, 0, ujung)
		d.y = 0.0
	var v := 4.0 if p.item >= 0 and g.cargo[p.item].type == "karung" else 6.4
	if d.length() > 0.05:
		p.pos += d.normalized() * minf(v * dt, maxf(d.length(), 0.01))
		p.yaw = lerp_angle(p.yaw, atan2(-d.x, -d.z), 1.0 - exp(-dt * 10.0))
	p.pos.y = lerpf(p.pos.y, D.pijak(p.pos, D.nearest(p.pos, t.s)), 0.4)


func _pilih_kerja(i: int, p) -> String:
	var m: Mogok = g.mogok
	var isi := {}
	for k in D.N_PL:
		if k != i and g.pl[k].on and g.pl[k].mode == D.FOOT:
			var w := m.dekat(g.pl[k].pos, 1.5)
			if w != "":
				isi[w] = isi.get(w, 0) + 1
	var urut := ["dongkrak", "mesin", "ban"] if m.dongkrak < 0.78 else ["ban", "mesin", "dongkrak"]
	if i % 2 == 0:
		urut = ["mesin", "ban", "dongkrak"] if m.mesin < 1.0 and m.dongkrak < 0.78 and isi.get("dongkrak", 0) > 0 else urut
	for k in urut:
		if not m.selesai(k) and isi.get(k, 0) == 0 and not (k == "ban" and m.dongkrak <= 0.68):
			return k
	for k in urut:
		if not m.selesai(k) and not (k == "ban" and m.dongkrak <= 0.68):
			return k
	return ""
