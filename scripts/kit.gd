class_name Kit
extends RefCounted
## Perakit mesh low-poly: menggabungkan bentuk dasar jadi satu mesh dengan warna per titik.

static var _mat: StandardMaterial3D
static var _glow := {}
static var _cache := {}
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


static func mat() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.95
		_mat.metallic_specular = 0.25
	return _mat


static func glow(c: Color, e := 2.0) -> StandardMaterial3D:
	var k := c.to_html() + str(e)
	if not _glow.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = e
		_glow[k] = m
	return _glow[k]


func add(m: PrimitiveMesh, x: Transform3D, c: Color) -> Kit:
	var a := m.get_mesh_arrays()
	var base := _v.size()
	var nb := x.basis.inverse().transposed()
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for k in vs.size():
		_v.push_back(x * vs[k])
		_n.push_back((nb * ns[k]).normalized())
		_c.push_back(c)
	for k in a[Mesh.ARRAY_INDEX]:
		_i.push_back(base + k)
	return self


static func xf(p: Vector3, r := Vector3.ZERO, s := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(r) * Basis.from_scale(s), p)


func box(p: Vector3, size: Vector3, c: Color, r := Vector3.ZERO) -> Kit:
	var m := BoxMesh.new()
	m.size = size
	return add(m, xf(p, r), c)


func cyl(p: Vector3, rt: float, rb: float, h: float, c: Color, seg := 8, r := Vector3.ZERO) -> Kit:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return add(m, xf(p, r), c)


## Tabung lonjong: badan orang, rok
func oval(p: Vector3, rt: float, rb: float, h: float, tebal: float, c: Color, seg := 12) -> Kit:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return add(m, xf(p, Vector3.ZERO, Vector3(1, 1, tebal)), c)


func ball(p: Vector3, s: Vector3, c: Color, seg := 10) -> Kit:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = seg
	m.rings = maxi(3, seg / 2)
	return add(m, xf(p, Vector3.ZERO, s), c)


## Segitiga dua sisi untuk rumput dan padi; bagian bawah lebih gelap
func blade(a: Vector3, b: Vector3, tip: Vector3, c: Color) -> Kit:
	var n := (Vector3.UP * 0.9 + (tip - a).normalized() * 0.3).normalized()
	for flip in 2:
		var o := _v.size()
		_v.append_array([a, b, tip])
		for i in 3:
			_n.push_back(n)
		_c.append_array([c.darkened(0.35), c.darkened(0.35), c.lightened(0.08)])
		_i.append_array([o, o + 1, o + 2] if flip == 0 else [o, o + 2, o + 1])
	return self


## Pita dua sisi yang melengkung: pelepah kelapa, daun pisang
func strip(pts: Array, w: Array, side: Vector3, c0: Color, c1: Color) -> Kit:
	for flip in 2:
		var o := _v.size()
		for i in pts.size():
			var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var n := side.cross(d).normalized()
			if n.y < 0.0:
				n = -n
			var c := c0.lerp(c1, float(i) / (pts.size() - 1))
			for q in [-1.0, 0.0, 1.0]:
				_v.push_back(pts[i] + side * q * float(w[i]) - n * absf(q) * float(w[i]) * 0.35)
				_n.push_back((n + side * q * 0.35 + Vector3.UP * 0.25).normalized())
				_c.push_back(c.darkened(0.12) if q == 0.0 else c)
			if i > 0:
				var b := o + i * 3
				for q in 2:
					var t := [b - 3 + q, b + q, b - 2 + q, b - 2 + q, b + q, b + 1 + q]
					if flip == 1:
						t.reverse()
					_i.append_array(t)
	return self


func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_INDEX] = _i
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	am.surface_set_material(0, mat())
	return am


func node(parent: Node3D = null, p := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.position = p
	if parent:
		parent.add_child(mi)
	return mi


static func cached(k: String, f: Callable) -> ArrayMesh:
	if not _cache.has(k):
		_cache[k] = f.call()
	return _cache[k]
