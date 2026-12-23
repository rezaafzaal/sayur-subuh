class_name Khusus
extends Node3D
## Pemandangan dan bahaya khas tiap jalan: laut, ombak, angin, genangan, kereta, lampu merah, lava, awan panas.
## Semua yang bergerak dihitung dari jam permainan, jadi sama di semua komputer tanpa dikirim lewat jaringan.

const LAUT := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D dalam_tex : repeat_disable, filter_linear;
uniform vec3 deep = vec3(0.04, 0.20, 0.32);
uniform vec3 dangkal = vec3(0.16, 0.58, 0.60);
uniform vec3 hor_c = vec3(0.3, 0.4, 0.6);
uniform vec3 hor_w = vec3(0.3, 0.4, 0.6);
uniform vec3 top_c = vec3(0.1, 0.15, 0.3);
uniform vec3 sun_d = vec3(0.6, 0.1, 0.5);
uniform float kilau = 0.0;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(wp.x * 0.11 + TIME * 0.9) * 0.10 + sin(wp.z * 0.17 - TIME * 1.1 + wp.x * 0.05) * 0.09;
	VERTEX.y += w; wp.y += w;
}
void fragment() {
	vec2 a = wp.xz * 0.020;
	float n1 = texture(noise_tex, a + vec2(0.010, 0.007) * TIME).g;
	float n2 = texture(noise_tex, a * 2.7 - vec2(0.012, 0.016) * TIME + 0.37).g;
	float n3 = texture(noise_tex, a * 7.0 + vec2(-0.03, 0.02) * TIME).r;
	vec3 vn = normalize(vec3((n1 - 0.5) * 0.30 + (n3 - 0.5) * 0.10, 1.0, (n2 - 0.5) * 0.30));
	NORMAL = normalize((VIEW_MATRIX * vec4(vn, 0.0)).xyz);
	vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float tw = pow(clamp(dot(normalize(r.xz + 1e-4), normalize(sun_d.xz)) * 0.5 + 0.5, 0.0, 1.0), 2.0);
	vec3 sky = mix(mix(hor_c, hor_w, tw), top_c, pow(clamp(r.y, 0.0, 1.0), 0.5));
	float sg = max(dot(r, sun_d), 0.0);
	sky += (vec3(1.0, 0.45, 0.16) * pow(sg, 7.0) * 0.45 + vec3(1.0, 0.78, 0.48) * pow(sg, 90.0) * 1.3) * kilau;
	vec2 uv = (wp.xz + 512.5) / 1024.0;
	float luar = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float tanah = mix(-6.0, texture(dalam_tex, uv).r * 8.0 - 6.0, luar);
	float dgk = smoothstep(-4.6, -0.2, tanah);
	float terang = dot(hor_c, vec3(0.4, 0.4, 0.3));
	vec3 base = mix(deep, dangkal, dgk) * (0.35 + terang * 1.1);
	float fr = 0.20 + 0.80 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// buih di bibir pantai, datang dan pergi
	float gel = tanah + 0.30 * sin(TIME * 0.75 + n1 * 5.0) + (n2 - 0.5) * 0.9;
	float buih = smoothstep(-0.95, -0.25, gel) * (0.55 + 0.45 * smoothstep(0.42, 0.58, n3));
	buih = max(buih, smoothstep(0.10, 0.0, abs(fract(tanah * 0.42 - TIME * 0.11 + (n1 - 0.5) * 0.5) - 0.5)) * dgk * 0.55 * smoothstep(0.40, 0.55, n3));
	buih = max(buih, smoothstep(0.665, 0.72, n1 * 0.5 + n2 * 0.5) * 0.35);
	vec3 bright = mix(hor_c, vec3(terang) * 1.35 + 0.14, 0.6);
	ALBEDO = mix(base * (1.0 - fr * 0.7), bright, buih);
	EMISSION = mix(sky * fr * 0.9, bright * 0.25, buih);
	ROUGHNESS = mix(0.12, 0.8, buih);
	SPECULAR = 0.5 * (1.0 - buih);
	if (!OUTPUT_IS_SRGB) { ALBEDO = pow(ALBEDO, vec3(2.2)); EMISSION = pow(EMISSION, vec3(2.2)); }
}
"""

const OMBAK := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float depan = 15.0;
uniform float tinggi = 0.0;
uniform vec3 hor_c = vec3(0.3, 0.4, 0.6);
uniform vec3 hor_w; uniform vec3 top_c; uniform vec3 sun_d; uniform float kilau;
varying float d;
varying vec2 q;
void vertex() {
	q = UV;
	d = UV.y - depan + 0.7 * sin(UV.x * 0.21 + depan * 0.12) + 0.35 * sin(UV.x * 0.67);
	float k = UV2.x;
	VERTEX.y += (tinggi * exp(-pow((d - 1.5) / 1.25, 2.0)) + 0.05 + 0.10 * smoothstep(0.0, 4.0, d)) * k - (1.0 - k) * 0.4;
	if (d < -0.8) VERTEX.y -= 3.0;
}
void fragment() {
	float n = texture(noise_tex, vec2(q.x * 0.05, q.y * 0.07 - depan * 0.03)).g;
	float n2 = texture(noise_tex, q * 0.19 + vec2(0.0, -depan * 0.05)).r;
	float e = d + (n - 0.5) * 2.2;
	if (e < 0.0) discard;
	float terang = dot(hor_c, vec3(0.4, 0.4, 0.3));
	float buih = clamp(smoothstep(2.6, 0.2, e) + smoothstep(0.50, 0.62, n2 * 0.6 + n * 0.4) * 0.75, 0.0, 1.0);
	vec3 air = vec3(0.16, 0.50, 0.56) * (0.45 + terang * 1.1);
	vec3 putih = vec3(terang) * 1.3 + vec3(0.22, 0.24, 0.26);
	ALBEDO = mix(air, putih, buih);
	EMISSION = mix(hor_c * 0.18, putih * 0.22, buih);
	ALPHA = mix(0.62, 0.95, buih) * smoothstep(0.0, 0.35, e) * smoothstep(21.0, 15.0, q.y);
	ROUGHNESS = mix(0.15, 0.8, buih);
	if (!OUTPUT_IS_SRGB) { ALBEDO = pow(ALBEDO, vec3(2.2)); EMISSION = pow(EMISSION, vec3(2.2)); }
}
"""

const OMBAK_T := 9.0

var w: World
var ombak: Array = []          # [data, bahan]
var angin_p: CPUParticles3D
var _byur := {}
var _halang: Array[Node3D] = []
var kota: Kota
var letus: AwanPanas


func _init(world: World) -> void:
	w = world


func bangun() -> void:
	if D.world.get("laut", false):
		_laut()
	for q in D.world.get("ombak", []):
		_ombak(q)
	if D.world.has("angin"):
		_angin()
	if D.world.has("trotoar"):
		kota = Kota.new()
		add_child(kota)
		kota.bangun(w)
	for q in D.world.get("genangan", []):
		_genangan(q)
	if D.world.has("kejar"):
		letus = AwanPanas.new()
		add_child(letus)
		letus.bangun(w)


## Air tergenang menutup jalan: [awal, akhir, tinggi air]
func _genangan(q: Array) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var s: float = q[0]
	var row := 0
	while s <= q[1]:
		for i in 9:
			var p := D.side_pos(s, -16.0 + i * 4.0)
			p.y = q[2]
			v.push_back(p)
			n.push_back(Vector3.UP)
			uv.push_back(Vector2(0.0, s))
		if row > 0:
			for k in 8:
				var b := row * 9
				idx.append_array([b - 9 + k, b + k, b - 8 + k, b - 8 + k, b + k, b + 1 + k])
		row += 1
		s += 4.0
	w._surf(v, n, uv, idx, w._wmat(Vector3(0.20, 0.27, 0.26), 1.4, 0.55))


func _bahan(kode: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = kode
	m.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png"))
	w.water_mats.append(m)
	return m


func _laut() -> void:
	var m := _bahan(LAUT)
	m.set_shader_parameter("dalam_tex", load("res://assets/peta/%s_dalam.png" % D.peta))
	for q in [[1100.0, 109, 0.0], [5200.0, 3, -0.5]]:
		var pm := PlaneMesh.new()
		pm.size = Vector2(q[0], q[0])
		pm.subdivide_width = q[1]
		pm.subdivide_depth = q[1]
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = m
		mi.position.y = q[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Penghalang tetap hari ini (pohon tumbang), sama di semua komputer karena diundi dari benih ronde
func halang(list: Array) -> void:
	for n in _halang:
		n.queue_free()
	_halang.clear()
	for q in list:
		var ke := signf(q[1])
		var b := StaticBody3D.new()
		b.collision_layer = 2
		b.collision_mask = 0
		b.set_meta("halang", q[4])
		var c := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		b.add_child(c)
		c.shape = sh
		add_child(b)
		if q[4] == "proyek":
			sh.size = Vector3(3.2, 1.1, 3.2)
			c.position = Vector3(0, 0.5, 0)
			b.add_child(Models.proyek())
			var pp := D.side_pos(q[0], q[1])
			pp.y = D.ground(pp) + 0.03
			b.global_transform = Transform3D(Basis.looking_at(D.flat_dir(q[0]), Vector3.UP), pp)
			_halang.append(b)
			continue
		sh.size = Vector3(5.2, 1.0, 0.95)
		c.position = Vector3(1.0, 0.5, 0)
		b.add_child(Models.pohon_tumbang())
		# ujung batang yang patah berhenti di tengah jalan, akarnya di luar
		var p := D.side_pos(q[0], ke * (absf(q[1]) - float(q[2]) + 1.6))
		p.y = D.ground(p) - 0.05
		var luar := D.side_pos(q[0], ke * 5.6)
		luar.y = maxf(D.ground(luar), p.y - 0.4)
		var x := (luar - p).normalized()
		var z := x.cross(Vector3.UP).normalized()
		b.global_transform = Transform3D(Basis(x, z.cross(x).normalized(), z), p)
		_halang.append(b)


## Lembar air yang menyapu jalan dari kanan (laut) ke kiri
func _ombak(q: Array) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var cols := 27
	var s: float = q[0] - 8.0
	var row := 0
	while s <= q[1] + 8.0:
		var tepi := smoothstep(q[0] - 8.0, q[0] + 4.0, s) * (1.0 - smoothstep(q[1] - 4.0, q[1] + 8.0, s))
		for i in cols:
			var o := -6.5 + i * 1.0
			var p := D.side_pos(s, o)
			p.y = maxf(D.ground(p), 0.0 if o > 6.0 else D.pos_at(s).y - 0.1) + 0.04
			v.push_back(p)
			n.push_back(Vector3.UP)
			uv.push_back(Vector2(s - q[0], o))
			uv2.push_back(Vector2(tepi, 0))
		if row > 0:
			var b := row * cols
			for k in cols - 1:
				idx.append_array([b - cols + k, b + k, b - cols + k + 1, b - cols + k + 1, b + k, b + k + 1])
		row += 1
		s += 1.5
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	var m := _bahan(OMBAK)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = am.get_aabb().grow(3.0)
	add_child(mi)
	ombak.append([q, m])


## Garis depan ombak dalam meter dari tengah jalan (kanan positif) pada detik t. Ombak besar dan kecil bergantian.
static func ombak_depan(q: Array, t: float) -> float:
	var x := t + float(q[2])
	var u := fposmod(x, OMBAK_T)
	var jauh := -5.4 if int(floorf(x / OMBAK_T)) % 2 == 0 else 0.9
	if u < 1.4:
		return lerpf(15.0, jauh, sin(u / 1.4 * PI * 0.5))
	if u < 2.0:
		return jauh
	if u < 4.6:
		return lerpf(jauh, 15.0, smoothstep(0.0, 1.0, (u - 2.0) / 2.6))
	return 15.0


static func ombak_maju(q: Array, t: float) -> bool:
	return fposmod(t + float(q[2]), OMBAK_T) < 1.9


## Seberapa kuat pikap tersiram ombak sekarang: -1..1, positif = didorong ke darat, negatif = ditarik ke laut
static func siram(t: Truck, waktu: float) -> float:
	for q in D.world.get("ombak", []):
		if t.s > q[0] - 2.0 and t.s < q[1] + 2.0:
			var d := t.lat - ombak_depan(q, waktu)
			if d > -1.0:
				return clampf(d + 1.0, 0.0, 1.0) * (1.0 if ombak_maju(q, waktu) else -0.45)
	return 0.0


func _angin() -> void:
	angin_p = CPUParticles3D.new()
	angin_p.amount = 90
	angin_p.lifetime = 1.1
	angin_p.emitting = false
	angin_p.local_coords = false
	angin_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	angin_p.emission_box_extents = Vector3(12, 3.0, 16)
	angin_p.gravity = Vector3.ZERO
	angin_p.spread = 4.0
	angin_p.initial_velocity_min = 16.0
	angin_p.initial_velocity_max = 24.0
	angin_p.particle_flag_align_y = true
	var bm := BoxMesh.new()
	bm.size = Vector3(0.022, 0.9, 0.022)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(1, 0.98, 0.9, 0.42)
	bm.material = mt
	angin_p.mesh = bm
	angin_p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(angin_p)


## Dipanggil tiap frame di semua komputer
func gambar(g: Node3D, dt: float) -> void:
	var t: Truck = g.truck
	if kota:
		kota.gambar(g, dt)
	if letus:
		letus.gambar(g, dt)
	for i in ombak.size():
		var q: Array = ombak[i][0]
		var f := ombak_depan(q, g.waktu_gambar())
		var m: ShaderMaterial = ombak[i][1]
		m.set_shader_parameter("depan", f)
		m.set_shader_parameter("tinggi", 1.05 if ombak_maju(q, g.time) else 0.22)
		# bunyi debur saat ombak mulai maju di dekat kita
		var ke := int(floorf((g.time + float(q[2])) / OMBAK_T))
		if _byur.get(i, -1) != ke and g.playing and g.phase == D.DRIVE:
			_byur[i] = ke
			if absf((q[0] + q[1]) * 0.5 - t.s) < 130.0:
				Sfx.at("byur", D.side_pos(clampf(t.s + 8.0, q[0], q[1]), 7.0), 1.3)
	if angin_p:
		var k: float = absf(g.jadi.angin)
		angin_p.emitting = k > 0.6
		if angin_p.emitting:
			var arah: Vector3 = t.global_basis.x * signf(g.jadi.angin)
			angin_p.global_position = g.cam.global_position - g.cam.global_basis.z * 9.0 - arah * 8.0
			angin_p.global_basis = Basis.looking_at(-t.global_basis.z, Vector3.UP)
			angin_p.direction = Vector3(signf(g.jadi.angin), 0, 0)
		for n in ["palm", "pandan", "kincir"]:
			if w._veg.has(n):
				w._veg[n].set_shader_parameter("wind", 1.0 + k * 0.75)
