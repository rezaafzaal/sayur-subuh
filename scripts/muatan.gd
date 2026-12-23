class_name Muatan
extends RefCounted
## Sayur di bak: tiga tali pengikat, kelembaman, jatuh, dan rusak. Hanya dihitung di tuan rumah.
## Pikap menempel ke jalan saat melewati puncak; muatan tidak. Tali yang kendur = sayur beterbangan.

class Barang:
	var type := ""
	var body: RigidBody3D
	var mesh: MeshInstance3D
	var st := 0            # 0 bebas, 1 digendong, 2 dicuri monyet, 3 hilang
	var by := -1
	var hp := 1.0
	var safe := false      # terikat kencang
	var pv := Vector3.ZERO
	var out_t := 0.0
	var told := false
	var mark: Label3D
	var in_bed := true
	var hit_t := 0.0
	var coba := false      # bot sudah mencoba menjaring
	var goyah := 0.0       # sisa detik sebelum terlempar; > 0 berarti sedang goyang
	var tembus := 0.0      # sesaat setelah terlempar tidak menyenggol barang lain
	var bebas := 0.0       # baru terlempar: tali tidak menahannya
	var ikat0 := 0.0       # kencangnya tali saat mulai goyang
	var atas := 0.0        # 0 di lantai bak, 1 di puncak tumpukan
	var longgar := 0.0

# Rasa: ubah di sini kalau sayur terlalu gampang atau terlalu susah jatuh
static var TEKAN := 14.0         # tali kencang menekan muatan (m/s2)
static var KENDUR_DIAM := 0.010  # tali kendur sendiri tiap detik
static var KENDUR_BELOK := 0.03 # per m/s2 di atas 3,5
static var KENDUR_REM := 0.018   # per m/s2 di atas 5
static var KENDUR_LONCAT := 0.085 # per m/s2 di atas 4,5
static var KENDUR_GETAR := 0.012  # jalan rusak
# tali harus sekencang ini supaya barang terikat penuh; tumpukan atas lebih rewel daripada yang di lantai
static var IKAT_BAWAH := 0.62
static var IKAT_ATAS := 1.35
static var LANDAI := 0.85        # makin besar makin pelan peralihan dari terikat ke longgar
static var JEDA := 0.8           # jarak paling cepat antara dua barang yang goyah (detik)
static var LEBAY := 0.1         # kelembaman tambahan untuk barang yang longgar
static var PANJAT := 0.2         # barang longgar memanjat dinding saat belok kencang
static var PANJAT0 := 3.5        # mulai dari dorongan samping sebesar ini (m/s2)
static var PUNCAK := 0.8         # terlempar ke atas saat melewati puncak
static var GETAR := 0.8          # lompatan kecil karena jalan kasar
static var LONTAR := 6.2         # mulai dari sini puncak tanjakan melontarkan muatan (m/s2)
static var LONTAR_K := 0.075      # peluang tiap barang longgar per m/s2 di atasnya
static var RAWAN := 0.16         # seberapa sering ada barang yang mulai goyah
static var TANDA := 1.6          # lama goyang sebelum terlempar (detik), waktu untuk menyelamatkan

var g: Node3D
var tali := [1.0, 1.0, 1.0]
var jatuh := 0                 # jumlah barang yang pernah keluar dari bak
var hitung := {"goyah": 0, "selamat": 0, "lempar": 0, "t": 0.0, "ganggu": 0.0, "tali": 0.0, "longgar": 0.0}      # untuk uji
var _acak := [1.0, 1.0, 1.0]
var _acak_t := 0.0
var _jeda := 0.0
var _puncak := 0.0             # > 0 sedang naik ke puncak, < 0 sudah melontar
var _angkat := 0.0


func _init(game: Node3D) -> void:
	g = game
	for q in OS.get_cmdline_user_args():       # --p=LEBAY:0.9,GETAR:2  (uji rasa)
		if q.begins_with("--p="):
			for w in q.substr(4).split(","):
				(get_script() as GDScript).set(w.get_slice(":", 0), float(w.get_slice(":", 1)))


func mulai() -> void:
	tali = [1.0, 1.0, 1.0]
	jatuh = 0


static func zona(z: float) -> int:
	return 0 if z < 0.45 else 1 if z < 1.62 else 2


## q: 0 meleset, 1 lumayan, 2 pas. Menarik tali yang sudah kencang bisa memencet tomat.
func tarik(i: int, q: int) -> void:
	var tambah: float = [0.09, 0.22, 0.42][q]
	if tali[i] + tambah > 1.22:
		for c in g.cargo:
			if c.st == 0 and c.in_bed and c.type in ["tomat", "telur"] and zona(lokal(c).z) == i:
				c.hp = maxf(0.2, c.hp - 0.10)
				g._ev.rpc("rusak", [c.type, c.body.global_position])
				break
	tali[i] = minf(1.0, tali[i] + tambah)


func lokal(c: Barang) -> Vector3:
	return g.truck.global_transform.affine_inverse() * c.body.global_position


func langkah(dt: float) -> void:
	var t: Truck = g.truck
	var x := t.global_transform
	var inv := x.affine_inverse()
	var b := x.basis
	var gf := t.gf
	var su: Dictionary = D.SULIT[D.sulit]
	var main: bool = g.phase == D.DRIVE and not g.mogok.aktif
	var guncang := t.guncangan()
	# tali mengendur karena goyangan
	if main:
		_acak_t -= dt
		if _acak_t <= 0.0:
			_acak_t = 2.5
			for i in 3:
				_acak[i] = randf_range(0.6, 1.4)
		var laju := KENDUR_DIAM + maxf(0.0, absf(gf.x) - 3.5) * KENDUR_BELOK + maxf(0.0, absf(gf.z) - 5.0) * KENDUR_REM + maxf(0.0, absf(gf.y) - 4.5) * KENDUR_LONCAT + maxf(0.0, guncang - 1.6) * KENDUR_GETAR
		laju *= float(su.kendur) * (0.62 if "tali" in t.upg else 1.0) * (1.45 if g.jumlah(D.BED) > 1 else 1.0)
		for i in 3:
			tali[i] = maxf(0.0, tali[i] - laju * _acak[i] * lerpf(0.35, 1.0, tali[i]) * dt)
	var pusat := x * t.center_of_mass
	var datar := Vector2(gf.x, gf.z).length()
	var kasar: float = su.guncang
	_jeda -= dt
	var ganggu: float = maxf(0.0, datar - 2.8) + maxf(0.0, -gf.y - 3.5) * 1.2 + maxf(0.0, gf.y - 6.0) * 0.8 + guncang * 0.35 + absf(t.siram) * 3.0 + absf(t.angin) * 0.35
	var bobot := 0.0
	var isi := 0
	for k in g.cargo.size():
		var c: Barang = g.cargo[k]
		var r := c.body
		c.hit_t -= dt
		if c.st == 1:
			var w: Transform3D = g.titik_gendong(c.by)
			r.global_transform = w
			c.pv = Vector3.ZERO
			c.in_bed = false
			c.safe = true
			c.out_t = 0.0
			continue
		c.safe = false
		if c.st == 2:
			var n: Npc = g.npcs.get(c.by)
			if n:
				r.global_position = (x * n.pos if n.local() else n.pos) + Vector3(0, 1.5, 0)
			c.in_bed = false
			continue
		if c.st == 3:
			c.in_bed = false
			continue
		if c.tembus > 0.0:
			c.tembus -= dt
			if c.tembus <= 0.0:
				r.collision_layer = 8
				r.collision_mask = 1 | 2 | 4 | 8 | 16
		var lp := inv * r.global_position
		c.in_bed = D.BAK.has_point(lp)
		if c.in_bed:
			var atas := clampf((lp.y - 1.12) / 0.85, 0.0, 1.0)
			c.atas = atas
			var penuh := lerpf(IKAT_BAWAH, IKAT_ATAS, atas)
			var h := smoothstep(penuh - LANDAI, penuh, tali[zona(lp.z)])
			c.bebas -= dt
			if c.bebas > 0.0:
				h = 0.0
			if not main:
				h = maxf(h, 0.6)
			c.safe = h > 0.75
			var lepas := (1.0 - h) * kasar
			c.longgar = (1.0 - h) * lerpf(0.25, 1.0, atas)
			bobot += c.longgar
			isi += 1
			var tv := t.linear_velocity + t.angular_velocity.cross(r.global_position - pusat)
			var f := -b.y * TEKAN * h
			if lepas > 0.05 and main:
				f -= (b.x * gf.x + b.z * gf.z) * LEBAY * lepas
				if datar > PANJAT0:
					f += b.y * (datar - PANJAT0) * PANJAT * lepas
				if gf.y < -3.0:
					f += b.y * (-gf.y - 3.0) * PUNCAK * lepas
				elif gf.y > 6.0:
					f += b.y * (gf.y - 6.0) * PUNCAK * lepas
				# jalan kasar melompatkan barang yang longgar
				if randf() < dt * GETAR * guncang * lepas:
					r.linear_velocity += b.y * randf_range(0.6, 1.7) + b.x * randf_range(-0.5, 0.5) + b.z * randf_range(-0.3, 0.5)
			r.apply_central_force(f * r.mass)
			r.linear_velocity -= (r.linear_velocity - tv) * h * 0.11
			r.angular_velocity = r.angular_velocity.lerp(t.angular_velocity, h * 0.14)
			c.out_t = 0.0
			c.coba = false
			if c.goyah > 0.0 and main:
				_goyang(c, lp, dt)
		else:
			c.goyah = 0.0
			c.out_t += dt
			if c.out_t > 0.25 and not c.told and g.phase == D.DRIVE:
				c.told = true
				jatuh += 1
				g._ev.rpc("sayur_jatuh", [c.type, r.global_position])
			var gy := D.ground(r.global_position)
			if r.global_position.y < gy - 2.0:
				r.global_position.y = gy + 0.6
				r.linear_velocity = Vector3.ZERO
			if c.out_t > 1.5:
				r.linear_velocity *= 1.0 - dt * 1.2
		var dv := (r.linear_velocity - c.pv).length()
		c.pv = r.linear_velocity
		if g.phase != D.DRIVE or c.hit_t > 0.0:
			continue
		var frag: float = {"telur": 1.8, "tomat": 2.6}.get(c.type, 99.0)
		if dv > frag and c.hp > 0.25:
			c.hit_t = 0.35
			c.hp = maxf(0.25, c.hp - ((dv - frag) * 0.05 + 0.04) * (0.45 if c.safe else 1.0))
			g._ev.rpc("rusak", [c.type, r.global_position])
		elif dv > 3.0:
			c.hit_t = 0.2
			g._ev.rpc("bunyi", ["peti" if c.type in ["tomat", "telur"] else "buk", r.global_position, clampf(dv * 0.07, 0.15, 0.7)])


	if main:
		hitung.t += dt
		hitung.ganggu += ganggu * dt
		hitung.tali += (tali[0] + tali[1] + tali[2]) / 3.0 * dt
		hitung.longgar += bobot * dt
	# lewat puncak kekencangan: yang longgar langsung beterbangan
	if main:
		var angkat := -gf.y
		if _puncak == 0.0 and angkat > LONTAR:
			_puncak = 0.14
			_angkat = angkat
		elif _puncak > 0.0:
			_angkat = maxf(_angkat, angkat)
			_puncak -= dt
			if _puncak <= 0.0:
				_puncak = -1.0
				_lontar(_angkat, kasar)
		elif _puncak < 0.0 and angkat < 3.5:
			_puncak = 0.0
	var kendor: float = 1.0 - (tali[0] + tali[1] + tali[2]) / 3.0
	if main and _jeda <= 0.0 and randf() < dt * RAWAN * ganggu * kasar * (0.01 + pow(kendor, 1.75)) * minf(isi / 24.0, 1.2):
		_mulai_goyah()


func _lontar(angkat: float, kasar: float) -> void:
	for c in g.cargo:
		if c.st == 0 and c.in_bed and c.goyah <= 0.0 and not _tertindih(c):
			if randf() < clampf((angkat - LONTAR) * LONTAR_K * kasar, 0.0, 0.9) * (0.05 + 0.5 * (1.0 - tali[zona(lokal(c).z)]) + pow(clampf(c.longgar, 0.0, 1.0), 0.7) * 0.5):
				c.goyah = randf_range(0.02, 0.30)
				c.ikat0 = 1.0
				hitung.goyah += 1


## Pilih satu barang yang longgar dan tidak tertindih, lalu beri tanda goyang
func _mulai_goyah() -> void:
	var calon := []
	var sum := 0.0
	for c in g.cargo:
		if c.st == 0 and c.in_bed and c.goyah <= 0.0 and not _tertindih(c):
			sum += pow(maxf(c.longgar, 0.07), 1.5)
			calon.append(c)
	var r := randf() * sum
	for c in calon:
		r -= pow(maxf(c.longgar, 0.07), 1.5)
		if r <= 0.0:
			_jeda = JEDA
			hitung.goyah += 1
			c.goyah = TANDA * [1.5, 1.0, 0.75][D.sulit]
			c.ikat0 = tali[zona(lokal(c).z)]
			return


func _tertindih(c: Barang) -> bool:
	var p := lokal(c)
	for o in g.cargo:
		if o != c and o.st == 0 and o.in_bed:
			var q := lokal(o)
			if q.y > p.y + 0.22 and Vector2(q.x - p.x, q.z - p.z).length() < 0.42:
				return true
	return false


## Barang goyah: selamat kalau talinya keburu dikencangkan, kalau tidak terlempar ke luar
func _goyang(c: Barang, lp: Vector3, dt: float) -> void:
	if tali[zona(lp.z)] > c.ikat0 + 0.12:
		c.goyah = 0.0
		hitung.selamat += 1
		g._ev.rpc("selamat", [c.body.global_position])
		return
	c.goyah -= dt
	if c.goyah > 0.0:
		return
	hitung.lempar += 1
	var t: Truck = g.truck
	if "bak" in t.upg and randf() < 0.45:       # tertahan dinding tinggi
		c.body.linear_velocity += t.global_basis.y * 2.0
		return
	var b := t.global_basis
	var sx := -signf(t.gf.x) if absf(t.gf.x) > 2.0 else (signf(lp.x) if absf(lp.x) > 0.15 else (1.0 if randf() > 0.5 else -1.0))
	var vx := (1.45 - lp.x * sx) / 0.62 + 0.9       # cukup untuk melewati dinding
	c.body.linear_velocity = t.linear_velocity + b * Vector3(sx * vx * randf_range(0.9, 1.15), randf_range(3.4, 4.3), randf_range(0.2, 1.8))
	c.body.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5))
	c.pv = c.body.linear_velocity
	c.hit_t = 0.5
	c.bebas = 1.0
	c.tembus = 0.42
	c.body.collision_layer = 0
	c.body.collision_mask = 1 | 2
	g._ev.rpc("bunyi", ["hop", c.body.global_position, 0.8])


## Barang di luar bak yang paling dekat dengan titik p
func dekat(p: Vector3, r := 2.4) -> int:
	var best := -1
	for k in g.cargo.size():
		var c: Barang = g.cargo[k]
		if c.st == 0 and not c.in_bed:
			var d := c.body.global_position.distance_to(p)
			if d < r:
				r = d
				best = k
	return best


## Barang di dalam bak yang paling dekat dengan p (koordinat pikap)
func dekat_bak(p: Vector3, r := 1.15) -> int:
	var best := -1
	for k in g.cargo.size():
		var c: Barang = g.cargo[k]
		if c.st == 0 and c.in_bed:
			var lp := lokal(c)
			var d := Vector2(lp.x - p.x, lp.z - p.z).length() - lp.y * 0.12
			if d < r:
				r = d
				best = k
	return best


func ambil(k: int, i: int) -> void:
	var c: Barang = g.cargo[k]
	c.goyah = 0.0
	c.st = 1
	c.by = i
	c.body.freeze = true
	c.tembus = 0.0
	c.body.collision_layer = 0
	c.body.collision_mask = 0


func lepas(c: Barang, at: Vector3, v: Vector3) -> void:
	c.st = 0
	c.by = -1
	c.told = false
	c.body.freeze = false
	c.body.collision_layer = 8
	c.body.collision_mask = 1 | 2 | 4 | 8 | 16
	c.body.global_position = at
	c.body.linear_velocity = v
	c.body.angular_velocity = Vector3.ZERO
	c.pv = v
	c.hit_t = 0.4
	c.body.reset_physics_interpolation()


## Taruh ke tempat yang paling lowong di bak
func ke_bak(c: Barang) -> void:
	var best := Vector3(0, 1.7, 1.9)
	var bs := -INF
	for z in [0.3, 1.0, 1.6, 2.2, 2.6]:
		for x in [-0.6, 0.0, 0.6]:
			var top := D.BED_FLOOR
			for o in g.cargo:
				if o != c and o.st == 0 and o.in_bed:
					var lp := lokal(o)
					if Vector2(lp.x - x, lp.z - z).length() < 0.5:
						top = maxf(top, lp.y + 0.2)
			var sc := -top - absf(x) * 0.05
			if sc > bs:
				bs = sc
				best = Vector3(x, top + 0.32, z)
	lepas(c, g.truck.global_transform * best, g.truck.linear_velocity)


func hilang(c: Barang) -> void:
	c.st = 3
	c.body.freeze = true
	c.body.collision_layer = 0
	c.body.collision_mask = 0
	c.body.global_position = Vector3(0, -300, 0)
