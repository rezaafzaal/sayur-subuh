class_name Awak
extends RefCounted
## Badan orang di atas pikap: terdorong, oleng, dan terlempar. Dipakai pemain dan bot.
## Pemain menghitung badannya sendiri di komputernya, bot dihitung tuan rumah.

const GESEK := 0.34             # pijakan di lantai bak
const OLENG_BAK := 0.34         # makin besar makin cepat jatuh saat menempel di dinding
const OLENG_KERNET := 0.36
const HENTAK := 0.09            # seberapa sering jalan rusak menghentak orang
const TAHAN_KERNET := 4.2       # dorongan keluar yang masih kuat ditahan satu tangan (m/s2)


## Percepatan semu di dalam pikap, dalam koordinat pikap. Diam di jalan datar = (0, -9.8, 0)
static func semu(t: Truck) -> Vector3:
	return t.global_basis.inverse() * Vector3(0, -9.8, 0) - t.gf + Vector3(t.angin * 0.55, 0, 0)


## Jalan rusak menghentak badan sewaktu-waktu. 0 = tidak ada hentakan di langkah ini.
static func _hentak(t: Truck, dt: float) -> float:
	var k := t.guncangan()
	if k > 2.0 and randf() < (k - 2.0) * HENTAK * dt:
		return randf_range(0.5, 1.0) * clampf(k / 5.0, 0.55, 1.2)
	return 0.0


static func _napas(p, beban: float, dt: float) -> bool:
	p.lelah = maxf(0.0, p.lelah - dt)
	if p.grip and p.napas > 0.0 and p.lelah <= 0.0:
		p.napas = maxf(0.0, p.napas - (2.5 + 2.2 * maxf(0.0, beban - 1.5)) * dt)
		if p.napas <= 0.0:
			p.lelah = 1.3
		return true
	p.napas = minf(100.0, p.napas + 25.0 * dt)
	return false


## Penjaga bak. jalan = kecepatan melangkah yang diinginkan (x, z). true = jatuh.
static func bak(t: Truck, p, jalan: Vector2, dt: float) -> bool:
	var a := semu(t)
	var h := Vector2(a.x, a.z)
	var tekan := -a.y
	var kuat := _napas(p, Vector2(h.length(), maxf(0.0, a.y + 4.0)).length(), dt)
	var tinggi := "bak" in t.upg
	var dinding := 0.85 if tinggi else D.DINDING
	var lantai := D.BED_FLOOR
	if p.pos.y > lantai + 0.01 or (tekan < -0.8 and not kuat):
		# melayang: pikap turun duluan, badan belum
		if p.pos.y <= lantai + 0.01:
			p.vel = Vector3(p.vel.x + jalan.x * 0.5, 0.5, p.vel.z + jalan.y * 0.5)
		p.vel += Vector3(a.x * 0.55, a.y, a.z * 0.55) * dt
		p.pos += p.vel * dt
		if p.pos.y <= lantai and p.vel.y < 0.0:
			p.miring += clampf(-p.vel.y * 0.07, 0.0, 0.35)
			p.vel = Vector3(p.vel.x * 0.5, 0, p.vel.z * 0.5)
			p.pos.y = lantai
	else:
		p.pos.y = lantai
		var v := Vector2(p.vel.x, p.vel.z)
		var mu := GESEK * maxf(tekan, 0.0)
		if kuat:
			v = v.move_toward(Vector2.ZERO, 30.0 * dt)
			jalan = Vector2.ZERO
		elif h.length() > mu:
			v += h.normalized() * (h.length() - mu) * dt
		else:
			v = v.move_toward(Vector2.ZERO, (mu - h.length() + 1.0) * 1.6 * dt)
		p.vel = Vector3(v.x, 0, v.y)
		p.pos += Vector3(v.x + jalan.x, 0, v.y + jalan.y) * dt
		var hk := _hentak(t, dt)
		if hk > 0.0:
			p.miring += hk * (0.10 if kuat else 0.38)
			if not kuat:          # terpental; dekat dinding bisa kebablasan
				p.vel = Vector3(p.vel.x + randf_range(-1.9, 1.9) * hk, 2.8 * hk, p.vel.z + randf_range(-1.0, 1.4) * hk)
				p.pos.y = lantai + 0.02
	# dinding bak
	var luar := 0.0
	if p.pos.z < -0.5:                       # punggung kabin, aman
		p.pos.z = -0.5
		p.vel.z = maxf(p.vel.z, 0.0)
	if p.pos.y <= lantai + dinding:
		if absf(p.pos.x) > 0.92:
			var q := signf(p.pos.x)
			p.pos.x = 0.92 * q
			p.miring += maxf(0.0, p.vel.x * q) * 0.10
			p.vel.x = 0.0
			luar = a.x * q
		if p.pos.z > 2.72:
			p.pos.z = 2.72
			p.miring += maxf(0.0, p.vel.z) * 0.10
			p.vel.z = 0.0
			luar = maxf(luar, a.z)
	elif absf(p.pos.x) > 1.3 or p.pos.z > 3.15:
		return true
	var batas := 5.2 if tinggi else 3.0
	if kuat:
		p.miring -= 2.4 * dt
	elif luar > batas:
		p.miring += (luar - batas) * OLENG_BAK * dt
	else:
		p.miring -= 1.1 * dt
	p.miring = clampf(p.miring, 0.0, 1.0)
	return p.miring >= 1.0


## Kernet bergelantung di samping. condong -1 kiri sampai 1 kanan. true = jatuh.
static func kernet(t: Truck, p, arah: float, dt: float) -> bool:
	var a := semu(t)
	var keluar: float = a.x * p.sisi
	var kuat := _napas(p, Vector2(maxf(keluar, 0.0), maxf(0.0, a.y + 4.0)).length(), dt)
	p.pos = Vector3(D.KERNET_X * p.sisi, 0.585, D.KERNET_Z)
	p.condong = move_toward(p.condong, 0.0 if kuat else arah, dt * 3.6)
	var tahan := TAHAN_KERNET - maxf(0.0, p.condong * p.sisi) * 1.5 + (8.0 if kuat else 0.0)
	var b := maxf(0.0, keluar - tahan) * OLENG_KERNET + maxf(0.0, a.y + 1.0) * (0.02 if kuat else 0.13)
	if t.siram > 0.0 and p.sisi > 0.0:       # disambar ombak dari laut
		b += t.siram * (0.25 if kuat else 1.7)
	if b > 0.0:
		p.miring += b * dt
	else:
		p.miring -= (2.2 if kuat else 0.9) * dt
	p.miring += _hentak(t, dt) * (0.12 if kuat else 0.52)
	p.miring = clampf(p.miring, 0.0, 1.0)
	return p.miring >= 1.0


## Badan kernet menyenggol tiang, pohon, atau angkot
static func kesenggol(g: Node3D, p) -> bool:
	var t: Truck = g.truck
	if absf(t.speed) < 5.0:
		return false
	var luar: float = 0.10 + 0.34 * maxf(0.0, p.condong * p.sisi)
	if p.grip:
		luar = -0.12
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _bola
	q.transform = Transform3D(Basis(), t.global_transform * Vector3((D.KERNET_X + luar) * p.sisi, 1.55, D.KERNET_Z))
	q.collision_mask = 2 | 16 | 32
	return g.get_world_3d().direct_space_state.intersect_shape(q, 1).size() > 0


static var _bola := _mk_bola()


static func _mk_bola() -> SphereShape3D:
	var s := SphereShape3D.new()
	s.radius = 0.24
	return s


## Kecepatan awal saat terlempar dari pikap
static func lempar(t: Truck, lp: Vector3) -> Vector3:
	var a := semu(t)
	var luar := Vector3(signf(lp.x + 0.001), 0, 0) if absf(lp.x) > 0.6 else Vector3(0, 0, 1)
	return t.linear_velocity * 0.55 + t.global_basis * (Vector3(a.x, 0, a.z).limit_length(4.0) + luar * 2.2) + Vector3(0, 4.0, 0)
