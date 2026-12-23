class_name Mogok
extends RefCounted
## Pikap rusak setelah nabrak: semua turun, dongkrak, ganti ban, dan palu mesin sampai beres.

const BATAS := 8.0             # kehilangan kecepatan sekali hantam yang langsung merusak (m/s)
const MONTIR := 60000

var g: Node3D
var aktif := false
var kondisi := 100.0
var dongkrak := 0.0
var ban := 0.0
var mesin := 0.0
var sisi := 0                  # roda 0 kiri depan, 1 kanan depan
var t := 0.0
var total := 0                 # berapa kali mogok hari ini
var _tenang := 0.0
var _rapi := false
var _turun := -1.0
var jejak := "--jejak" in OS.get_cmdline_user_args()      # uji: catat tiap benturan


func _init(game: Node3D) -> void:
	g = game


func mulai() -> void:
	aktif = false
	kondisi = 100.0
	dongkrak = 0.0
	ban = 0.0
	mesin = 0.0
	total = 0
	t = 0.0
	_turun = -1.0


## Dipanggil tiap frame di semua komputer: keadaan ke gambar pikap
func pasang() -> void:
	var p: Truck = g.truck
	p.mogok = aktif
	p.dongkrak = dongkrak
	p.ban_lepas = ban
	p.sisi_rusak = sisi
	p.kap = 1.0 if aktif and mesin < 1.0 else 0.0
	p.asap = clampf(1.15 - mesin, 0.0, 1.0) if aktif else clampf((45.0 - kondisi) / 45.0, 0.0, 0.8)


func kiri() -> float:
	return -1.0 if sisi % 2 == 0 else 1.0


## Tempat berdiri untuk tiap pekerjaan, koordinat dunia
func tempat(k: String) -> Vector3:
	var z: float = Truck.WHEELS[sisi].z
	var l := Vector3.ZERO
	match k:
		"dongkrak": l = Vector3(kiri() * 1.90, 0, z + 1.20)
		"ban": l = Vector3(kiri() * 1.90, 0, z - 0.20)
		"mesin": l = Vector3(0, 0, -3.95)
	var w: Vector3 = g.truck.global_transform * l
	w.y = D.pijak(w, g.truck.s)
	return w


## Titik yang dikerjakan (untuk arah hadap)
func sasaran(k: String) -> Vector3:
	var z: float = Truck.WHEELS[sisi].z
	return g.truck.global_transform * (Vector3(kiri() * 0.9, 0.3, z + 0.95) if k == "dongkrak" else Vector3(kiri() * 0.98, 0.4, z) if k == "ban" else Vector3(0, 1.1, -2.6))


func selesai(k: String) -> bool:
	match k:
		"dongkrak": return ban >= 1.0 or dongkrak >= 0.98
		"ban": return ban >= 1.0
		_: return mesin >= 1.0


## Pekerjaan terdekat yang belum beres, "" kalau tidak ada
func dekat(p: Vector3, r := 1.7) -> String:
	if not aktif:
		return ""
	var best := ""
	for k in ["dongkrak", "ban", "mesin"]:
		if selesai(k):
			continue
		var w := tempat(k)
		var d := Vector2(w.x - p.x, w.z - p.z).length()
		if d < r:
			r = d
			best = k
	return best


func hantam(dv: float, arah: Vector3) -> void:
	if g.phase != D.DRIVE or aktif:
		return
	var kuat := 0.6 if "bemper" in g.truck.upg else 1.0
	var d := dv * kuat
	g._ev.rpc("benturan", [g.truck.global_position, clampf(dv / 9.0, 0.3, 1.0)])
	kondisi -= maxf(0.0, d - 2.2) * 9.5
	if jejak:
		print("[hantam] t=%d s=%d v=%.1f dv=%.1f kond=%d lat=%.1f" % [g.time, g.truck.s, g.truck.speed, dv, kondisi, g.truck.lat])
	if d >= BATAS or kondisi <= 0.0:
		rusak(dv, arah)
	elif kondisi < 45.0:
		g._ev.rpc("ngebul", [])


func rusak(dv: float, arah: Vector3) -> void:
	aktif = true
	total += 1
	kondisi = 0.0
	dongkrak = 0.0
	ban = 0.0
	mesin = 0.0
	t = 0.0
	_rapi = false
	_tenang = 0.0
	_turun = -1.0
	sisi = 1 if arah.x < 0.0 else 0        # benturan dari kanan mendorong pikap ke kiri
	var x: Transform3D = g.truck.global_transform
	g._ev.rpc("mogok", [g.truck.global_position])
	for i in D.N_PL:
		var p = g.pl[i]
		if not p.on or p.mode in [D.FOOT, D.FALLEN]:
			continue
		var at: Vector3 = x * (p.pos + Vector3(0, 0.6, 0))
		if p.mode == D.DRIVER:
			at = x * Vector3(1.9, 0.5, -1.4)
			g._lempar.rpc(i, at, x.basis * Vector3(2.6, 0, 0) + Vector3(0, 3.0, 0))
		else:
			var maju: Vector3 = -arah * dv * (0.35 if p.grip else 0.75)
			g._lempar.rpc(i, at, x.basis * (maju + Vector3(signf(p.pos.x) * 2.0, 0, 0)) + Vector3(0, 4.2, 0))


func kerja(k: String, q: int) -> void:
	if not aktif or selesai(k):
		return
	var cepat := 1.6 if "kunci" in g.truck.upg else 1.0
	match k:
		"dongkrak": dongkrak = minf(1.0, dongkrak + [0.05, 0.14, 0.24][q] * cepat)
		"ban":
			if dongkrak > 0.68:
				ban = minf(1.0, ban + [0.0, 0.07, 0.125][q] * cepat)
		"mesin": mesin = minf(1.0, mesin + [0.015, 0.06, 0.11][q] * cepat)


func langkah(dt: float) -> void:
	if not aktif:
		return
	t += dt
	var p: Truck = g.truck
	# tunggu pikap berhenti, lalu rapikan kalau terguling atau keluar jalan
	if not _rapi:
		_tenang = _tenang + dt if absf(p.speed) < 0.6 and p.linear_velocity.length() < 1.0 else 0.0
		if _tenang > 0.5 or t > 5.0:
			_rapi = true
			if p.global_basis.y.y < 0.9 or absf(p.lat) > 5.2 or p.global_position.y < D.pos_at(p.s).y - 1.2:
				g.rapikan(clampf(p.lat, -2.6, 2.6))
		return
	if ban < 1.0:
		dongkrak = maxf(0.0, dongkrak - dt * 0.020)
	if ban >= 1.0 and mesin >= 1.0:
		if _turun < 0.0:
			_turun = 0.7
		_turun -= dt
		dongkrak = maxf(0.0, dongkrak - dt * 1.6)
		if _turun <= 0.0 and dongkrak <= 0.0:
			beres()


func beres() -> void:
	aktif = false
	kondisi = 100.0
	dongkrak = 0.0
	p_rem()
	g._ev.rpc("beres", [t])


func p_rem() -> void:
	g.truck.in_gas = 0.0
	g.truck.in_hand = true


## Montir panggilan: bayar, langsung beres
func montir() -> void:
	g.fines += MONTIR
	ban = 1.0
	mesin = 1.0
	g._ev.rpc("montir", [])
