class_name AwanPanas
extends Node3D
## Gambar gunung meletus: gulungan awan panas, aliran lava, dan tanda jatuhnya batu api.

const LAVA := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float laju = 1.0;
void fragment() {
	vec2 a = vec2(UV.x * 0.10, UV.y * 0.040);
	float n = texture(noise_tex, a + vec2(0.0, -laju * 0.012) * TIME).g;
	float n2 = texture(noise_tex, a * 2.6 + vec2(0.004, -laju * 0.022) * TIME).r;
	float k = n * 0.62 + n2 * 0.38;
	float tepi = smoothstep(2.0, 3.2, abs(UV.x) + (n2 - 0.5) * 1.4);
	float kerak = clamp(smoothstep(0.50, 0.62, k) + tepi, 0.0, 1.0);
	vec3 panas = mix(vec3(1.0, 0.72, 0.20), vec3(0.98, 0.26, 0.04), smoothstep(0.32, 0.52, k));
	vec3 c = mix(panas, vec3(0.16, 0.07, 0.06), kerak);
	if (!OUTPUT_IS_SRGB) c = pow(c, vec3(2.2));
	ALBEDO = vec3(0.02);
	EMISSION = c * mix(1.35, 0.7, kerak);
	ROUGHNESS = 0.9;
}
"""

const GULUNG := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 vn;
varying float tg;
void vertex() {
	float n = texture(noise_tex, vec2(atan(NORMAL.x, NORMAL.z) * 0.32 + float(INSTANCE_ID) * 0.13, NORMAL.y * 0.42 - TIME * 0.055)).g;
	VERTEX += NORMAL * (n - 0.42) * 0.85;
	vn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	tg = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - INSTANCE_CUSTOM.x;
}
void fragment() {
	float n = texture(noise_tex, vec2(atan(vn.x, vn.z) * 0.62, vn.y * 0.8 - TIME * 0.09)).g;
	float n2 = texture(noise_tex, vec2(atan(vn.x, vn.z) * 1.7, vn.y * 2.1 - TIME * 0.16)).r;
	float bayang = 0.5 + 0.5 * vn.y;
	vec3 c = mix(vec3(0.13, 0.10, 0.11), vec3(0.42, 0.35, 0.34), bayang * 0.75 + (n - 0.5) * 0.9);
	float bara = smoothstep(0.52, 0.72, n2 * 0.55 + n * 0.45 + (0.35 - bayang) * 0.35) * smoothstep(17.0, 1.0, tg);
	c = mix(c, vec3(1.0, 0.36, 0.08), clamp(bara, 0.0, 1.0));
	c += vec3(0.36, 0.11, 0.03) * smoothstep(12.0, 0.0, tg);
	if (!OUTPUT_IS_SRGB) c = pow(c, vec3(2.2));
	ALBEDO = c;
}
"""

const N := 64

var w: World
var gulung: MultiMeshInstance3D
var cahaya: OmniLight3D
var debu: CPUParticles3D
var _acak: Array = []


func bangun(world: World) -> void:
	w = world
	for q in D.world.get("lava", []):
		_lava(q[0], q[1])
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 2.0
	sp.radial_segments = 14
	sp.rings = 8
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = sp
	mm.instance_count = N
	gulung = MultiMeshInstance3D.new()
	gulung.multimesh = mm
	gulung.material_override = _bahan(GULUNG)
	gulung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gulung.custom_aabb = AABB(Vector3(-600, -100, -600), Vector3(1200, 500, 1200))
	gulung.visible = false
	gulung.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(gulung)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in N:
		var baris := i / 13            # baris depan rendah, belakang menjulang
		_acak.append([baris * 7.0 + rng.randf_range(-2.5, 2.5), (i % 13 - 6) * 7.0 + rng.randf_range(-2.5, 2.5), baris * 6.5 + rng.randf_range(0.0, 3.0), 5.4 + baris * 1.9 + rng.randf_range(0.0, 2.4), rng.randf() * TAU])
	cahaya = OmniLight3D.new()
	cahaya.light_color = Color("ff6a2a")
	cahaya.light_energy = 7.0
	cahaya.omni_range = 46.0
	cahaya.visible = false
	add_child(cahaya)


func _bahan(kode: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = kode
	m.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png"))
	return m


func _lava(titik: Array, laju: float) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var sejak := 99.0
	for i in titik.size():
		var p := Vector3(titik[i][0], titik[i][1], titik[i][2])
		var a: Array = titik[maxi(i - 1, 0)]
		var b: Array = titik[mini(i + 1, titik.size() - 1)]
		var d := Vector3(b[0] - a[0], 0, b[2] - a[2]).normalized()
		var r := Vector3(-d.z, 0, d.x)
		for k in 5:
			v.push_back(p + r * (k - 2) * 3.6)
			n.push_back(Vector3.UP)
			uv.push_back(Vector2((k - 2) * 1.65, i * 2.0))
		if i > 0:
			var q := i * 5
			for k in 4:
				idx.append_array([q - 5 + k, q + k, q - 4 + k, q - 4 + k, q + k, q + 1 + k])
		sejak += 2.0
		var jarak := INF
		if sejak > 30.0:
			for z in range(0, D.pts.size(), 5):
				jarak = minf(jarak, Vector2(p.x - D.pts[z].x, p.z - D.pts[z].z).length())
		if sejak > 30.0 and jarak < 85.0:
			sejak = 0.0
			var o := OmniLight3D.new()
			o.position = p + Vector3(0, 5.0, 0)
			o.light_color = Color("ff5a1e")
			o.light_energy = 7.0
			o.omni_range = 34.0
			o.omni_attenuation = 0.9
			o.distance_fade_enabled = true
			o.distance_fade_begin = 95.0
			o.distance_fade_length = 30.0
			add_child(o)
	var m := _bahan(LAVA)
	m.set_shader_parameter("laju", laju)
	w._surf(v, n, uv, idx, m)


## Lingkaran merah di tempat batu api akan jatuh
func tanda(p: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Kit.cached("tanda_api", func(): return _cincin())
	mi.material_override = _merah()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)
	var s := D.nearest(p)
	mi.global_transform = Transform3D(Basis.looking_at(D.dir_at(s), Vector3.UP).scaled(Vector3.ONE * 2.6), p + Vector3(0, 0.12, 0))
	var tw := create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * 1.0, Letusan.JATUH)
	tw.tween_callback(mi.queue_free)


static var _mr: StandardMaterial3D


static func _merah() -> StandardMaterial3D:
	if _mr == null:
		_mr = StandardMaterial3D.new()
		_mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mr.albedo_color = Color("ff3a1e")
		_mr.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mr


static func _cincin() -> ArrayMesh:
	var k := Kit.new()
	for i in 24:
		var a := i * TAU / 24.0
		k.box(Vector3(cos(a), 0, sin(a)) * 1.25, Vector3(0.36, 0.02, 0.16), Color.WHITE, Vector3(0, -a + PI / 2, 0))
	for a in [PI / 4, -PI / 4]:
		k.box(Vector3.ZERO, Vector3(1.1, 0.02, 0.16), Color.WHITE, Vector3(0, a, 0))
	return k.mesh()


func gambar(g: Node3D, _dt: float) -> void:
	var a: float = g.jadi.awan
	var ada := a > -900.0
	gulung.visible = ada
	cahaya.visible = ada
	var k := 0.0
	if ada:
		var mm := gulung.multimesh
		var ms: float = g.waktu_gambar()
		for i in N:
			var q: Array = _acak[i]
			var s: float = a - q[0] - 3.0 + 1.6 * sin(ms * 0.9 + q[4])
			var p: Vector3
			if s < 0.0:
				p = D.side_pos(0.0, q[1]) + D.flat_dir(0.0) * s
			else:
				p = D.side_pos(s, q[1] * (1.0 if absf(q[1]) < 20.0 else 0.9))
			var tn := D.ground(p)
			p.y = maxf(tn, p.y - 9.0) + float(q[2]) + 1.4 + 1.3 * sin(ms * 1.3 + q[4] * 2.0)
			mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(ms * 0.35 + q[4], q[4], 0)).scaled(Vector3.ONE * float(q[3])), p))
			mm.set_instance_custom_data(i, Color(tn, 0, 0, 0))
		var ds := maxf(a - 1.0, 0.0)
		cahaya.global_position = D.side_pos(ds, 0.0) + D.flat_dir(ds) * 5.0 + Vector3(0, 5.0, 0)
		cahaya.light_energy = 6.0 + 1.6 * sin(ms * 7.0) * sin(ms * 3.1)
		var jarak: float = g.truck.s - a
		k = clampf((10.0 - jarak) / 14.0, 0.0, 1.0)
		if jarak < 55.0 and g.phase == D.DRIVE and g.playing:       # tanah bergetar saat awannya dekat
			g.shake = maxf(g.shake, lerpf(0.16, 0.0, clampf(jarak / 55.0, 0.0, 1.0)))
	# di dalam awan hampir tidak ada yang kelihatan
	w.env.fog_density = lerpf(w.kabut_dasar, 0.085, k * k)
	w.env.fog_light_color = w.kabut_warna.lerp(Color("5a3a30"), k)
