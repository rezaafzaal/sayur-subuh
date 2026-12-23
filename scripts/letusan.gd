class_name Letusan
extends RefCounted
## Gunung meletus: awan panas mengejar di sepanjang jalan, batu api berjatuhan, dan bara masuk ke bak.
## Dihitung di tuan rumah; gambarnya ada di awan_panas.gd.

const JATUH := 1.8              # lama batu api melayang sejak tandanya muncul

var g: Node3D
var j: RefCounted               # Kejadian
var _batu_t := 5.0
var _bara_t := 9.0
var _hangus_t := 0.0
var _dentum_t := 12.0
var _kena := false


func _init(game: Node3D, kejadian: RefCounted) -> void:
	g = game
	j = kejadian


func langkah(dt: float) -> void:
	_awan(dt)
	_dentum_t -= dt
	if _dentum_t <= 0.0:
		_dentum_t = randf_range(15.0, 26.0)
		g._ev.rpc("dentum", [])
	_batu(dt)
	_bara_masuk(dt)


# ---------------------------------------------------------------- awan panas

func _awan(dt: float) -> void:
	var t: Truck = g.truck
	var q: Dictionary = D.world.kejar
	if j.awan < -900.0:
		if t.s > float(q.s0):
			j.awan = float(q.s0) - 125.0
			_kena = false
			g._ev.rpc("awan_mulai", [])
		return
	var jarak: float = t.s - j.awan
	# makin jauh tertinggal makin kencang mengejar; saat pikap mogok awannya ikut melambat
	var v := lerpf(8.2, 18.0, clampf((jarak - 30.0) / 165.0, 0.0, 1.0)) * float([0.84, 1.0, 1.09][D.sulit])
	if g.mogok.aktif or t.terjebak:
		v *= 0.24
	if jarak < -14.0:
		v = 2.0
	j.awan = minf(j.awan + v * dt, float(q.akhir))
	if j.awan >= float(q.akhir):
		return
	if jarak < 7.0:
		if not _kena:
			_kena = true
			g._ev.rpc("awan_kena", [])
		_hangus_t -= dt
		if _hangus_t <= 0.0:
			_hangus_t = randf_range(1.0, 1.6)
			_hanguskan(0.26)
	elif jarak > 24.0:
		_kena = false


func _hanguskan(n: float, dekat := Vector3.INF, r := 99.0) -> void:
	var calon := []
	for c in g.cargo:
		if c.st == 0 and c.in_bed:
			var lp: Vector3 = g.muatan.lokal(c)
			if dekat == Vector3.INF or Vector2(lp.x - dekat.x, lp.z - dekat.z).length() < r:
				calon.append(c)
	if calon.is_empty():
		return
	var c = calon[randi() % calon.size()]
	c.hp -= n
	var habis: bool = c.hp < 0.12
	g._ev.rpc("hangus", [c.type, c.body.global_position, habis])
	if habis:
		g.muatan.jatuh += 1
		g.muatan.hilang(c)


# ---------------------------------------------------------------- batu api

func _batu(dt: float) -> void:
	var t: Truck = g.truck
	_batu_t -= dt
	if _batu_t > 0.0:
		return
	for q in D.world.get("api", []):
		if t.s > q[0] and t.s < q[1]:
			_batu_t = float(q[2]) * randf_range(0.6, 1.4) * [1.5, 1.0, 0.72][D.sulit]
			var tepat: bool = randf() < [0.0, 0.08, 0.18][D.sulit]
			var s: float = t.s + maxf(t.speed, 0.0) * JATUH + (0.0 if tepat else randf_range(9.0, 40.0))
			var o: float = t.lat if tepat else randf_range(-3.0, 3.0)
			if s > q[1] + 20.0 or D.permukaan(s) != "":
				return
			var p := D.side_pos(s, o)
			p.y = D.ground(p)
			var n: Npc = j.tambah(Npc.API, p + Vector3(-9.0, 52.0, 0), s)
			n.other = p
			n.st = Npc.RUN
			g._ev.rpc("api", [p])
			return


func api(n: Npc, dt: float) -> void:
	if n.st == Npc.RUN:
		var u := clampf(n.t / JATUH, 0.0, 1.0)
		n.pos = n.other + Vector3(-9.0 * (1.0 - u), 52.0 * (1.0 - u * u) + 0.45, 0)
		if u >= 1.0:
			n.st = Npc.STOP
			n.t = 0.0
			_mendarat(n)
	elif n.t > 8.0 or g.truck.s - n.road_s > 40.0:
		j.hapus(n)


func _mendarat(n: Npc) -> void:
	var t: Truck = g.truck
	g._ev.rpc("api_jatuh", [n.pos])
	var l := t.global_transform.affine_inverse() * n.pos
	if absf(l.x) < 1.9 and l.z > -3.9 and l.z < 3.7:
		g.mogok.hantam(5.2, Vector3(signf(-l.x), 0, 0.2))
		g.muatan._lontar(12.5, 1.2)
		t.apply_central_impulse(Vector3(0, -t.mass * 1.5, 0))
		for i in 2:
			_bara(Vector3(randf_range(-0.7, 0.7), D.BED_FLOOR, randf_range(0.0, 2.4)))
		j.hapus(n)
		return
	for i in D.N_PL:
		var p = g.pl[i]
		if p.on and p.mode == D.FOOT and p.pos.distance_to(n.pos) < 2.4:
			g._lempar.rpc(i, p.pos + Vector3(0, 0.4, 0), (p.pos - n.pos).normalized() * 5.0 + Vector3(0, 6.5, 0))
	j.padat(n, Vector3(1.35, 1.2, 1.35))
	n.body.global_position = n.pos - Vector3(0, 0.45, 0)


# ---------------------------------------------------------------- bara di dalam bak

func _bara_masuk(dt: float) -> void:
	_bara_t -= dt
	if _bara_t > 0.0 or j.awan < -900.0 or g.truck.s > float(D.world.kejar.akhir):
		return
	_bara_t = randf_range(6.0, 10.5) * [1.5, 1.0, 0.75][D.sulit]
	var ada := 0
	for n in g.npcs.values():
		ada += 1 if n.kind == Npc.BARA else 0
	if ada < 3:
		_bara(Vector3(randf_range(-0.8, 0.8), D.BED_FLOOR, randf_range(-0.3, 2.5)))


func _bara(p: Vector3) -> void:
	var n: Npc = j.tambah(Npc.BARA, p + Vector3(0, 5.0, 0), 0.0)
	n.other = p
	n.st = Npc.JUMP
	g._ev.rpc("bara", [g.truck.global_transform * p])


func bara(n: Npc, dt: float) -> void:
	if n.st == Npc.JUMP:
		n.pos.y = maxf(n.other.y + 0.55, n.pos.y - dt * 9.0)
		if n.pos.y <= n.other.y + 0.56:
			n.st = Npc.EAT
			n.t = 0.0
	elif n.t > 1.5:
		n.t = 0.0
		_hanguskan(0.22, n.pos, 1.0)
	if n.life > 16.0:
		j.hapus(n)
