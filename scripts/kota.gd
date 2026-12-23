class_name Kota
extends Node3D
## Isi khas kota: ruko, trotoar, lampu merah dengan kendaraan melintang, dan kereta dengan palangnya.
## Lampu dan kereta dihitung dari jam permainan, jadi sama di semua komputer tanpa dikirim lewat jaringan.

const SIKLUS := 15.0
const HIJAU := 8.0
const KUNING := 1.6
const GARIS := 7.0              # garis berhenti, meter sebelum tengah persimpangan atau rel
const KERETA_T := 29.0          # satu kereta tiap sekian detik, bergantian arah
const KERETA_V := 24.0
const GERBONG := 5
const GERBONG_L := 13.0
const TANDA := 4.6              # palang turun sekian detik sebelum kereta sampai
const LINTAS_V := 11.0

const GEDUNG := """
shader_type spatial;
render_mode cull_back;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	vec3 c = OUTPUT_IS_SRGB ? vc.rgb : pow(vc.rgb, vec3(2.2));
	float g = step(vc.a, 0.5);
	ALBEDO = c * (1.0 - g * 0.75);
	EMISSION = c * g * 1.25;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
"""

const TOKO := ["TOKO MAJU MUNDUR", "WARKOP MELEK", "BENGKEL SEMBUH", "CUCI MOTOR KINCLONG", "NASI UDUK SUBUH", "FOTOKOPI BURAM", "SALON BOTAK", "TAMBAL BAN 24 JAM", "PULSA SEKARAT", "TOKO EMAS KW", "WARTEG BAHAGIA", "MARTABAK JAUH", "LAUNDRY WANGI", "GEPREK TETANGGA", "PECEL LELE NYEMPLUNG", "SERVIS KIPAS ANGIN"]

var lampu: Array = []           # [data, [lampu merah, kuning, hijau], kendaraan]
var palang: Array = []          # {s, c, lengan, kedip, buka}
var kereta: Array = []
var _warna := {}
var _bel := {}
var _klakson := -1
var _padam: StandardMaterial3D


static func warna(q: Array, t: float) -> int:       # 0 hijau, 1 kuning, 2 merah
	var u := fposmod(t + float(q[1]), SIKLUS)
	return 0 if u < HIJAU else 1 if u < HIJAU + KUNING else 2


## [jarak kepala kereta dari ujung rel A, arah]
static func kepala(t: float) -> Array:
	var n := int(floorf(t / KERETA_T))
	var u := t - n * KERETA_T
	var L: float = D.world.rel.l
	return [u * KERETA_V - 10.0, 1.0] if posmod(n, 2) == 0 else [L + 10.0 - u * KERETA_V, -1.0]


static func rel(c: float, t: float) -> int:         # 0 buka, 1 palang turun, 2 kereta lewat
	var k := kepala(t)
	var d: float = (c - k[0]) * k[1]                 # sisa jarak kepala kereta ke perlintasan
	if d < 4.0 and d > -(GERBONG * GERBONG_L + 3.0):
		return 2
	return 1 if d >= 4.0 and d < KERETA_V * TANDA else 0


## Jalan tertutup pada detik t? Untuk lampu (kuning ikut dihitung) dan rel
static func tertutup(jenis: int, q, t: float) -> bool:
	return warna(q, t) > 0 if jenis == 0 else rel(q, t) > 0


## Semua titik berhenti: [s tengah, jenis 0 lampu 1 rel, data]
static func titik() -> Array:
	var o := []
	for q in D.world.get("lampu_merah", []):
		o.append([float(q[0]), 0, q])
	var r: Dictionary = D.world.get("rel", {})
	for i in r.get("s", []).size():
		o.append([float(r.s[i]), 1, float(r.c[i])])
	return o


func bangun(w: World) -> void:
	_padam = StandardMaterial3D.new()
	_padam.albedo_color = Color("2a1f1e")
	_gedung(w)
	_trotoar()
	for q in D.world.get("zebra", []):
		_zebra(q)
	for q in D.world.get("lampu_merah", []):
		_gang(q[0], q[2], w)
		_lampu(q)
	if D.world.has("rel"):
		_rel()
	for q in D.world.get("gapura", []):
		var g := Models.gapura(q[1])
		var p := D.pos_at(q[0])
		g.transform = Transform3D(Basis.looking_at(D.flat_dir(q[0]), Vector3.UP), p)
		add_child(g)


# ---------------------------------------------------------------- bangunan

func _gedung(w: World) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = GEDUNG
	var petak := {}
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	add_child(body)
	var no := 0
	for q in D.world.props.get("gedung", []):
		var v := int(q[4])
		var key := [v, int(floor(q[0] / 80.0)), int(floor(q[2] / 80.0))]
		if not petak.has(key):
			petak[key] = []
		petak[key].append(q)
		var p := Vector3(q[0], q[1], q[2])
		if absf(D.lateral(p, D.nearest(p))) < 22.0:
			var sh := BoxShape3D.new()
			sh.size = Models.UKURAN[v]
			w._col(body, sh, Transform3D(Basis(Vector3.UP, q[3]), p + Vector3(0, sh.size.y * 0.5, 0)))
			no += 1
			if v < 3 and no % 2 == 0:
				var a := Node3D.new()
				a.transform = Transform3D(Basis(Vector3.UP, q[3]), p)
				add_child(a)
				var tx: String = TOKO[(no / 2 * 7) % TOKO.size()]
				var l := Models._tulis(a, tx, Vector3(0, 3.62, 3.74), minf(0.0072, 0.115 / tx.length()), Color("b8322a") if v != 1 else Color("ffe08a"))
				l.outline_size = 0
				l.visibility_range_end = 75.0
	for key in petak:
		var arr: Array = petak[key]
		var c := Vector3((key[1] + 0.5) * 80.0, 0, (key[2] + 0.5) * 80.0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Kit.cached("gedung%d" % key[0], func(): return Models.gedung(key[0]))
		mm.instance_count = arr.size()
		for i in arr.size():
			var q: Array = arr[i]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[0], q[1] - 0.15, q[2]) - c))
			var h := fposmod(q[0] * 0.713 + q[2] * 0.417, 1.0)
			mm.set_instance_color(i, Color.from_hsv(h, 0.13, 1.0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = c
		mi.material_override = mat
		mi.visibility_range_end = 330.0 if key[0] != 4 else 480.0
		add_child(mi)


## Permukaan jalan samping di persimpangan
func _gang(s0: float, pj: float, w: World) -> void:
	for sisi in [-1.0, 1.0]:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var cl := PackedColorArray()
		var idx := PackedInt32Array()
		var j := 0
		var o := 3.3
		while o <= pj:
			for k in 5:
				var p := D.side_pos(s0, o * sisi) + D.flat_dir(s0) * (k - 2) * 1.75
				p.y = D.ground(p) + 0.045
				v.push_back(p)
				n.push_back(Vector3.UP)
				uv.push_back(Vector2((k - 2) * 1.75, o))
				uv2.push_back(Vector2.ZERO)
				cl.push_back(Color(0, 0, 0))
			if j > 0:
				var b := j * 5
				for k in 4:
					idx.append_array([b - 5 + k, b + k, b - 4 + k, b - 4 + k, b + k, b + 1 + k] if sisi < 0.0 else [b - 5 + k, b - 4 + k, b + k, b - 4 + k, b + 1 + k, b + k])
			j += 1
			o += 3.0
		_mesh(v, n, uv, uv2, cl, idx, w.road_mat)


func _mesh(v, n, uv, uv2, cl, idx, m: Material) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	if uv != null:
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_COLOR] = cl
	a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Kanstin hitam putih di tepi jalan, terputus di persimpangan dan rel
func _trotoar() -> void:
	var kosong := []
	for q in titik():
		kosong.append([q[0] - (4.6 if q[1] == 0 else 3.4), q[0] + (4.6 if q[1] == 0 else 3.4)])
	for r in D.world.get("trotoar", []):
		var s: float = r[0]
		while s < r[1]:
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var cl := PackedColorArray()
			var idx := PackedInt32Array()
			for m in 90:
				var a := s + m
				if a >= r[1]:
					break
				var ada := true
				for k in kosong:
					if a > k[0] and a < k[1]:
						ada = false
				if not ada:
					continue
				var c := Color("f2efe6") if int(a) % 2 == 0 else Color("2b2d33")
				for sisi in [-1.0, 1.0]:
					var b := v.size()
					var up := Vector3(0, 0.17, 0)
					var p0 := D.side_pos(a, 3.74 * sisi)
					var p1 := D.side_pos(a + 1.0, 3.74 * sisi)
					var q0 := D.side_pos(a, 4.02 * sisi)
					var q1 := D.side_pos(a + 1.0, 4.02 * sisi)
					var dl: Vector3 = D.right_at(a) * -sisi
					v.append_array([p0, p1, p0 + up, p1 + up, p0 + up, p1 + up, q0 + up, q1 + up])
					n.append_array([dl, dl, dl, dl, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
					for i in 8:
						cl.push_back(c if i < 4 else c.lightened(0.08))
					for t in [[0, 1, 2], [2, 1, 3], [4, 5, 6], [6, 5, 7]]:
						idx.append_array([b + t[0], b + t[1], b + t[2]] if sisi < 0.0 else [b + t[0], b + t[2], b + t[1]])
			s += 90.0
			if idx.size() > 0:
				_mesh(v, n, null, null, cl, idx, _dua_sisi())


static var _nyl := {}


## Warna lampu apa adanya, tidak memutih karena terlalu terang
static func _nyala(c: Color) -> StandardMaterial3D:
	if not _nyl.has(c):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		m.disable_fog = true
		_nyl[c] = m
	return _nyl[c]


static var _ds: StandardMaterial3D


static func _dua_sisi() -> StandardMaterial3D:
	if _ds == null:
		_ds = Kit.mat().duplicate()
		_ds.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _ds


## Garis putih di aspal: persegi di sekitar (s, samping) berukuran panjang x lebar
func _cat(k: Array, s: float, o: float, pj: float, lb: float) -> void:
	var r := D.right_at(s)
	var d := D.flat_dir(s)
	var c := D.side_pos(s, o) + Vector3(0, 0.055, 0)
	var b: int = k[0].size()
	for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		k[0].push_back(c + r * q[0] * lb * 0.5 + d * q[1] * pj * 0.5)
		k[1].push_back(Vector3.UP)
		k[2].push_back(Color("d9d5c8"))
	k[3].append_array([b, b + 1, b + 2, b + 2, b + 1, b + 3])


func _zebra(s: float) -> void:
	var k := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
	for i in 7:
		_cat(k, s, -3.0 + i * 1.0, 2.6, 0.5)
	_mesh(k[0], k[1], null, null, k[2], k[3], _dua_sisi())


# ---------------------------------------------------------------- lampu merah

func _lampu(q: Array) -> void:
	var s0: float = q[0]
	var k := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
	_cat(k, s0 - GARIS, -1.65, 0.45, 3.1)
	_cat(k, s0 + GARIS, 1.65, 0.45, 3.1)
	_mesh(k[0], k[1], null, null, k[2], k[3], _dua_sisi())
	var l := []
	for sisi in [-1.0, 1.0]:       # -1 untuk arah kita: di seberang persimpangan, supaya kelihatan dari balik kaca
		var t := Models.lampu_lalin()
		var p := D.side_pos(s0 - sisi * 5.4, sisi * 4.6)
		p.y = D.ground(p)
		var d: Vector3 = D.flat_dir(s0) * -sisi
		t.root.transform = Transform3D(Basis.looking_at(d, Vector3.UP), p)
		add_child(t.root)
		l.append(t.lampu)
	var kd := []
	for i in 3:
		var jenis: int = [Npc.ANGKOT, Npc.MOTOR, Npc.TRUK][(i + int(s0)) % 3]
		var n: Node3D = {Npc.ANGKOT: Models.angkot, Npc.MOTOR: Models.motor, Npc.TRUK: Models.truk_besar}[jenis].call(int(s0) + i)
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(n)
		n.visible = false
		var b := AnimatableBody3D.new()
		b.sync_to_physics = false
		b.collision_layer = 16
		b.collision_mask = 0
		var c := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = {Npc.ANGKOT: Vector3(1.8, 2.0, 4.2), Npc.TRUK: Vector3(2.4, 3.0, 7.0)}.get(jenis, Vector3(0.9, 1.6, 1.9))
		c.shape = sh
		c.position.y = sh.size.y * 0.5 + 0.1
		b.add_child(c)
		b.set_meta("silang", jenis)
		add_child(b)
		b.global_position = Vector3(0, -80, 0)
		kd.append({"node": n, "body": b, "jenis": jenis})
	lampu.append([q, l, kd])


## Kendaraan melintang saat lampu kita merah
func _silang(e: Array, t: float) -> void:
	var q: Array = e[0]
	var u := fposmod(t + float(q[1]), SIKLUS)
	for i in 3:
		var kd: Dictionary = e[2][i]
		var tc := HIJAU + KUNING + 1.0 + i * 1.55
		var x := fposmod(u - tc + SIKLUS * 0.5, SIKLUS) - SIKLUS * 0.5
		var arah := 1.0 if i % 2 == 0 else -1.0
		var o := x * LINTAS_V * arah
		var ada := absf(o) < float(q[2]) - 1.0
		kd.node.visible = ada
		if not ada:
			kd.body.global_position = Vector3(0, -80, 0)
			continue
		var d := D.right_at(q[0]) * arah
		var p := D.side_pos(q[0], o) + d.cross(Vector3.UP) * -1.8       # lajur kiri menurut arahnya
		p.y = D.ground(p) + 0.05
		var b := Basis.looking_at(d, Vector3.UP)
		kd.node.global_transform = Transform3D(b, p)
		kd.body.global_transform = Transform3D(b, p)


# ---------------------------------------------------------------- kereta

func _titik_rel(j: float) -> Vector3:
	var r: Dictionary = D.world.rel
	var p := Vector3(r.a[0], 0, r.a[1]).lerp(Vector3(r.b[0], 0, r.b[1]), j / float(r.l))
	p.y = D.ground(p)
	return p


func _rel() -> void:
	var r: Dictionary = D.world.rel
	var arah := (Vector3(r.b[0], 0, r.b[1]) - Vector3(r.a[0], 0, r.a[1])).normalized()
	var sm := arah.cross(Vector3.UP)
	# balas batu, bantalan, dan dua batang rel
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var cl := PackedColorArray()
	var idx := PackedInt32Array()
	var j := 0.0
	var pita := [[-1.9, 0.03, Color("6d6860")], [-1.3, 0.13, Color("857f76")], [1.3, 0.13, Color("857f76")], [1.9, 0.03, Color("6d6860")]]
	while j <= r.l:
		var p := _titik_rel(j)
		var di_jalan := false
		for c in r.c:
			di_jalan = di_jalan or absf(j - c) < 4.2
		for q in pita:
			v.push_back(p + sm * q[0] + Vector3(0, 0.035 if di_jalan else q[1], 0))
			n.push_back(Vector3.UP)
			cl.push_back(Color("4a4a50") if di_jalan else q[2])
		var b := v.size() - 4
		if b > 0:
			for k in 3:
				idx.append_array([b - 4 + k, b + k, b - 3 + k, b - 3 + k, b + k, b + 1 + k])
		j += 2.0
	_mesh(v, n, null, null, cl, idx, _dua_sisi())
	var bt := Kit.new()
	bt.box(Vector3(0, 0.15, 0), Vector3(2.2, 0.08, 0.26), Color("5a4a3c"))
	var mb := MultiMesh.new()
	mb.transform_format = MultiMesh.TRANSFORM_3D
	mb.mesh = bt.mesh()
	var tb := []
	j = 0.5
	while j < r.l:
		var lewat := false
		for c in r.c:
			lewat = lewat or absf(j - c) < 4.4
		if not lewat:
			tb.append(Transform3D(Basis.looking_at(arah, Vector3.UP), _titik_rel(j)))
		j += 1.1
	mb.instance_count = tb.size()
	for i in tb.size():
		mb.set_instance_transform(i, tb[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mb
	add_child(mi)
	for x in [-0.72, 0.72]:
		var k := Kit.new()
		j = 0.0
		while j < r.l - 4.0:
			var a: Vector3 = _titik_rel(j) + sm * x + Vector3(0, 0.22, 0)
			var b: Vector3 = _titik_rel(j + 4.0) + sm * x + Vector3(0, 0.22, 0)
			for c in r.c:
				if absf(j + 2.0 - c) < 6.0:
					a.y -= 0.10
					b.y -= 0.10
			var m := BoxMesh.new()
			m.size = Vector3(0.10, 0.12, a.distance_to(b) + 0.05)
			k.add(m, Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP), (a + b) * 0.5), Color("6f7680"))
			j += 4.0
		k.node(self).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in r.s.size():
		var s0: float = r.s[i]
		var pl := {"s": s0, "c": float(r.c[i]), "lengan": [], "kedip": [], "buka": 1.0}
		var kc := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
		_cat(kc, s0 - GARIS, -1.65, 0.45, 3.1)
		_cat(kc, s0 + GARIS, 1.65, 0.45, 3.1)
		_mesh(kc[0], kc[1], null, null, kc[2], kc[3], _dua_sisi())
		for ujung in [-1.0, 1.0]:
			for sisi in [-1.0, 1.0]:
				var t := Models.palang()
				var p := D.side_pos(s0 + ujung * 4.6, sisi * 4.3)
				p.y = D.ground(p)
				var d: Vector3 = D.flat_dir(s0) * sisi          # tiang kanan menghadap mundur, tiang kiri menghadap maju
				t.root.transform = Transform3D(Basis.looking_at(d, Vector3.UP), p)
				add_child(t.root)
				_terang_sendiri(t.root)
				pl.lengan.append(t.lengan)
				pl.kedip.append(t.kedip)
		palang.append(pl)
	for i in GERBONG:
		var g := Models.gerbong(i)
		g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(g)
		_terang_sendiri(g)
		kereta.append(g)


## Tidak silau kena lampu pikap, tapi tetap terbaca di gelap
static func _terang_sendiri(n: Node3D) -> void:
	for q in n.find_children("*", "MeshInstance3D", true, false):
		q.layers = 2
		if q.material_override == null:
			q.material_override = World._papan()


## Jarak titik p dari badan kereta: [sepanjang rel di dalam badan?, jarak samping, arah kereta]
static func dekat_kereta(p: Vector3, t: float) -> Array:
	var r: Dictionary = D.world.rel
	var a := Vector3(r.a[0], 0, r.a[1])
	var d := (Vector3(r.b[0], 0, r.b[1]) - a).normalized()
	var k := kepala(t)
	var q := Vector3(p.x, 0, p.z) - a
	var x: float = (k[0] - q.dot(d)) * k[1]          # 0 di hidung kereta, naik ke belakang
	return [x > -1.2 and x < GERBONG * GERBONG_L + 0.5, q.dot(d.cross(Vector3.UP)), d * float(k[1])]


# ---------------------------------------------------------------- tiap frame

func gambar(g: Node3D, dt: float) -> void:
	var t: Truck = g.truck
	var wk: float = g.waktu_gambar()
	for i in lampu.size():
		var e: Array = lampu[i]
		if absf(float(e[0][0]) - t.s) > 170.0:
			if e[2][0].node.visible or e[2][1].node.visible or e[2][2].node.visible:
				for kd in e[2]:
					kd.node.visible = false
					kd.body.global_position = Vector3(0, -80, 0)
			continue
		var w := warna(e[0], g.time)
		if _warna.get(i, -1) != w:
			_warna[i] = w
			for tiang in e[1]:
				for k in 3:
					for m in tiang[k]:
						m.material_override = _nyala([Color("ff2a1a"), Color("ffb81e"), Color("28f070")][k]) if k == 2 - w else _padam
		_silang(e, wk)
	if kereta.is_empty():
		return
	var r: Dictionary = D.world.rel
	var h := kepala(wk)
	var arah := (Vector3(r.b[0], 0, r.b[1]) - Vector3(r.a[0], 0, r.a[1])).normalized() * float(h[1])
	for i in GERBONG:
		var j: float = h[0] - h[1] * (GERBONG_L * 0.5 + i * GERBONG_L)
		kereta[i].visible = j > 0.0 and j < r.l
		if kereta[i].visible:
			kereta[i].global_transform = Transform3D(Basis.looking_at(arah, Vector3.UP), _titik_rel(j) + Vector3(0, 0.26, 0))
	var ms := Time.get_ticks_msec() * 0.001
	for i in palang.size():
		var q: Dictionary = palang[i]
		var st := rel(q.c, g.time)
		q.buka = move_toward(q.buka, 0.0 if st > 0 else 1.0, dt * (0.75 if st > 0 else 0.6))
		for l in q.lengan:
			l.rotation.z = -q.buka * 1.40
		for a in q.kedip:
			for z in 2:
				a[z].material_override = _nyala(Color("ff2a1a")) if st > 0 and (fmod(ms, 0.8) < 0.4) == (z == 0) else _padam
		if st > 0 and absf(q.s - t.s) < 120.0 and g.playing:
			if ms > _bel.get(i, 0.0):
				_bel[i] = ms + 0.46
				Sfx.at("palang", D.side_pos(q.s, 4.0) + Vector3(0, 2, 0), 0.8, 1.0)
			var n := int(floorf(g.time / KERETA_T)) * 10 + i
			if st == 1 and _klakson != n and rel(q.c, g.time + 2.6) == 2:
				_klakson = n
				Sfx.at("kereta", D.side_pos(q.s, 0.0) - arah * 45.0 + Vector3(0, 3, 0), 1.6, 1.0)
