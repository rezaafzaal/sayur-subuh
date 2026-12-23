class_name Npc
extends RefCounted
## Semua makhluk dan kendaraan lain. Otaknya di tuan rumah; jalur kaki memakai navigasi Recast.

enum { MONYET, AYAM, WARGA, BEBEK, SAPI, KAMBING, BATU, ANGKOT, MOTOR, BABI, PENYU, KAYU, API, TRUK, BECAK, BARA }
enum { RUN, JUMP, STEAL, FLEE, HIT, IDLE, CROSS, SCARED, EAT, STOP }

const DENDA := {AYAM: "ayam", WARGA: "warga", BEBEK: "bebek", SAPI: "sapi", ANGKOT: "mobil", MOTOR: "mobil", BABI: "babi", PENYU: "penyu", TRUK: "mobil", BECAK: "mobil"}
const NAMA := {AYAM: "Ayam orang ketabrak!", WARGA: "Warga keserempet!", BEBEK: "Bebek ketabrak!", SAPI: "Sapi Pak RT ketabrak!", ANGKOT: "Nabrak angkot!", MOTOR: "Tukang kerupuk ketabrak!", BABI: "Babi hutan ketabrak!", PENYU: "Penyu dilindungi, malah dilindas!", TRUK: "Nabrak truk!", BECAK: "Becak keserempet!"}

var id := 0
var kind := 0
var st := IDLE
var pos := Vector3.ZERO         # koordinat pikap saat di bak, selain itu dunia
var yaw := 0.0
var node: Node3D
var home := Vector3.ZERO
var other := Vector3.ZERO
var road_s := 0.0
var t := 0.0
var cargo := -1
var vel := Vector3.ZERO
var from := Vector3.ZERO
var hop_to := Vector3.ZERO
var path := PackedVector3Array()
var pi := 0
var repath := 0.0
var life := 0.0
# lalu lintas
var dir := 1.0
var lane := 0.0
var spd := 0.0
var base := 0.0
var honked := false
var passed := false
var sabar := 0.0                # sudah berapa lama berhadapan dengan pikap
var body: PhysicsBody3D
var fined := false
var silau := 0.0                # lama kena lampu sorot
# gambar
var prev := Vector3.ZERO
var phase := 0.0
var show := Vector3.INF


func local() -> bool:
	return st == JUMP or st == STEAL or kind == KAMBING or kind == BARA


func hewan_kecil() -> bool:
	return kind == AYAM or kind == BEBEK or kind == WARGA


func kendaraan() -> bool:
	return kind in [ANGKOT, MOTOR, TRUK, BECAK]


func make() -> Node3D:
	match kind:
		MONYET: node = Models.monkey()
		AYAM: node = Models.chicken(id)
		BEBEK: node = Models.duck(id)
		WARGA: node = Models.person([Color("d86aa0"), Color("5a7ad0"), Color("e0a040"), Color("60a878")][id % 4], [2, 7, 1, 6][id % 4])
		SAPI: node = Models.cow()
		KAMBING: node = Models.goat()
		BATU: node = Models.boulder(id)
		ANGKOT: node = Models.angkot(id)
		MOTOR: node = Models.motor(id)
		BABI: node = Models.babi()
		PENYU: node = Models.penyu()
		KAYU: node = Models.kayu_apung()
		API: node = Models.batu_api()
		TRUK: node = Models.truk_besar(id)
		BECAK: node = Models.becak(id)
		BARA: node = Models.bara_api()
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return node


## Jalan menuju titik lewat navmesh. true kalau sampai.
func walk(map: RID, to: Vector3, v: float, dt: float) -> bool:
	repath -= dt
	if repath <= 0.0 or pi >= path.size():
		repath = randf_range(0.35, 0.5)
		path = NavigationServer3D.map_get_path(map, pos, to, true)
		pi = 1
	var flat := Vector2(to.x - pos.x, to.z - pos.z)
	if flat.length() < maxf(0.5, v * dt * 1.5):
		return true
	var tgt := path[pi] if pi < path.size() else to
	var d := Vector2(tgt.x - pos.x, tgt.z - pos.z)
	if d.length() < v * dt * 1.2 + 0.15:
		pi += 1
	else:
		d = d.normalized()
		pos.x += d.x * v * dt
		pos.z += d.y * v * dt
		yaw = lerp_angle(yaw, atan2(-d.x, -d.y), 1.0 - exp(-dt * 12.0))
	pos.y = D.ground(pos)
	return false


func animate(dt: float, moved: float) -> void:
	if kind == BATU:
		if moved > 0.001:
			var d := (pos - prev)
			var ax := Vector3.UP.cross(d)
			if ax.length() > 0.0005:
				node.global_basis = Basis(ax.normalized(), minf(moved, 1.0) / 0.72) * node.global_basis
		return
	if kendaraan():
		road_s = D.nearest(node.global_position, road_s)
		var dd := D.dir_at(road_s)
		var fw := -node.global_basis.z
		node.rotation.x = lerp_angle(node.rotation.x, asin(clampf(dd.y, -0.6, 0.6)) * signf(Vector2(fw.x, fw.z).dot(Vector2(dd.x, dd.z))) if st != HIT or kind not in [MOTOR, BECAK] else node.rotation.x + dt * 8.0, 0.3 if st != HIT or kind not in [MOTOR, BECAK] else 1.0)
		return
	if kind == BARA:
		node.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.02))
	if kind in [KAYU, API, BARA]:
		return
	phase += moved * (5.0 if kind == WARGA else 4.0 if kind == SAPI else 6.0 if kind == BABI else 14.0 if kind == PENYU else 9.0)
	var amp := clampf(moved / maxf(dt, 0.001) * 0.25, 0.0, 0.9)
	var sw := sin(phase) * amp
	for q in [["LegL", 1.0], ["LegR", -1.0], ["LegL2", 1.0], ["LegR2", -1.0]]:
		var l := node.get_node_or_null(q[0])
		if l:
			l.rotation.x = sw * q[1]
	var ms := Time.get_ticks_msec() * 0.001
	if kind == KAMBING:
		var h := node.get_node("Head")
		h.rotation.x = lerpf(h.rotation.x, -0.85 + sin(ms * 16.0) * 0.22 if st == EAT else 0.45 if st == SCARED else sin(ms * 1.4) * 0.12, 0.2)
	if node.has_node("ArmL"):
		var up := 0.0
		if st == JUMP or st == HIT:
			up = 2.8
		elif st == STEAL:
			up = 1.2 + sin(ms * 20.0) * 0.4
		elif st == SCARED and kind == WARGA:
			up = 2.7 + sin(ms * 25.0) * 0.3
		elif cargo >= 0:
			up = 2.7
		node.get_node("ArmL").rotation.x = up if up > 0.0 else -sw
		node.get_node("ArmR").rotation.x = up if up > 0.0 else sw
	if st == HIT and kind != SAPI:
		node.rotation.x += dt * 9.0
	else:
		node.rotation.x = 0.0
