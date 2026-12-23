class_name World
extends Node3D
## Gunung, jalan, properti, cuaca, dan langit yang berubah dari gelap ke fajar.

var terrain: Terrain3D
var env: Environment
var sky_mat: ShaderMaterial
var road_mat: ShaderMaterial
var water_mats: Array[ShaderMaterial] = []
var sun: DirectionalLight3D
var nav: NavigationRegion3D
var hole_nodes: Array[Node3D] = []
var party: Node3D
var party_body: StaticBody3D
var crowd: Array[Node3D] = []
var rain: CPUParticles3D
var flies: CPUParticles3D
var abu: CPUParticles3D
var khusus: Khusus
var cuaca := "cerah"
var lampu := false
var _dawn := -1.0
var malam := 1.0
var kabut_dasar := 0.003
var kabut_warna := Color.BLACK
var _veg := {}
var _lod: Array = []          # [node, jarak dasar]

const SKY := """
shader_type sky;
uniform float dawn = 0.0;
uniform float cloudy = 0.0;
uniform vec3 sun_dir = vec3(0.6, 0.1, 0.5);
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float gunung = 1.0;      // gunung dan bukit jauh
uniform float letus = 0.0;       // gunung meletus
uniform float laut = 0.0;        // cakrawala datar
uniform vec3 pijar = vec3(0.0);  // cahaya kota atau lava di cakrawala
float h31(vec3 p){ return fract(sin(dot(p, vec3(12.98, 78.23, 37.7))) * 43758.5); }
float volcano(float az, float c, float w, float h, float top) {
	float x = abs(az - c) / w;
	float r = h * pow(max(0.0, 1.0 - x), 1.75) + 0.006 * sin(az * 90.0) * step(x, 0.9);
	return min(r, top + 0.010 * abs(az - c) / w * 6.0 + 0.004 * sin(az * 70.0));
}
void sky() {
	vec3 d = EYEDIR;
	float hz = max(length(d.xz), 1e-3);
	float el = d.y / hz;
	float az = atan(d.x, d.z);
	float a = smoothstep(0.12, 0.85, dawn);
	float b = smoothstep(0.85, 1.5, dawn);
	vec3 sd = normalize(sun_dir);
	float toward = pow(clamp(dot(normalize(d.xz + 1e-4), normalize(sd.xz)) * 0.5 + 0.5, 0.0, 1.0), 2.0);
	vec3 n_top = vec3(0.045, 0.075, 0.20); vec3 n_hor = vec3(0.17, 0.27, 0.47);
	vec3 f_top = vec3(0.27, 0.37, 0.66); vec3 f_hor = mix(vec3(0.68, 0.55, 0.68), vec3(1.0, 0.56, 0.30), toward);
	vec3 p_top = vec3(0.33, 0.58, 0.88); vec3 p_hor = mix(vec3(0.75, 0.82, 0.88), vec3(1.0, 0.84, 0.62), toward);
	vec3 hor = mix(mix(n_hor, f_hor, a), p_hor, b);
	vec3 top = mix(mix(n_top, f_top, a), p_top, b);
	vec3 c = mix(hor, top, pow(clamp(d.y, 0.0, 1.0), 0.5));
	// bintang
	vec2 su = vec2(az * 26.0, asin(clamp(d.y, -1.0, 1.0)) * 26.0);
	vec2 sc = floor(su);
	float r = h31(vec3(sc, 1.0));
	vec2 so = fract(su) - vec2(0.25 + 0.5 * h31(vec3(sc, 2.0)), 0.25 + 0.5 * h31(vec3(sc, 3.0)));
	so.x *= max(cos(asin(clamp(d.y, -1.0, 1.0))), 0.15);
	float sz = 0.018 + 0.040 * pow(h31(vec3(sc, 4.0)), 3.0);
	c += step(0.45, r) * smoothstep(sz, sz * 0.3, length(so)) * (1.0 - smoothstep(0.05, 0.65, dawn)) * smoothstep(0.02, 0.25, d.y) * (1.0 - cloudy) * vec3(0.92, 0.96, 1.0);
	// bulan sabit
	vec3 md = normalize(vec3(-0.30, 0.42, -0.85));
	vec3 mr = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
	float m1 = smoothstep(0.0268, 0.0250, length(d - md));
	float m2 = smoothstep(0.0268, 0.0250, length(d - md + mr * 0.013 - vec3(0.0, 0.005, 0.0)));
	c = mix(c, vec3(1.0, 0.97, 0.84), clamp(m1 - m2, 0.0, 1.0) * (1.0 - b * 0.6) * (1.0 - cloudy));
	c += vec3(0.8, 0.88, 1.0) * pow(max(dot(d, md), 0.0), 160.0) * 0.16 * (1.0 - a) * (1.0 - cloudy * 0.6);
	// matahari
	float s = dot(d, sd);
	c += vec3(1.0, 0.45, 0.16) * pow(max(s, 0.0), 7.0) * 0.42 * a * (1.0 - cloudy * 0.7);
	c += vec3(1.0, 0.72, 0.40) * pow(max(s, 0.0), 60.0) * 0.55 * a * (1.0 - cloudy * 0.7);
	c = mix(c, mix(vec3(2.4, 1.75, 1.0), vec3(2.6, 2.4, 1.9), b), smoothstep(0.9974, 0.9980, s) * a * (1.0 - cloudy));
	// awan
	vec2 uv = d.xz / (max(d.y, 0.0) + 0.16);
	float n = texture(noise_tex, uv * 0.055 + dawn * 0.03).b * 0.62 + texture(noise_tex, uv * 0.16 - dawn * 0.02).g * 0.38;
	float cl = smoothstep(0.53 - cloudy * 0.30, 0.78 - cloudy * 0.2, n) * smoothstep(0.02, 0.16, d.y);
	vec3 cc = mix(vec3(0.15, 0.19, 0.31), mix(mix(vec3(0.42, 0.34, 0.50), vec3(1.0, 0.60, 0.42), toward), vec3(1.0, 0.96, 0.92), b), a);
	c = mix(c, mix(cc, cc * vec3(0.72, 0.76, 0.84), cloudy), cl * mix(0.72, 0.95, cloudy));
	// gunung berapi dan perbukitan jauh
	float v = max(volcano(az, 1.93, 0.72, 0.40, 0.305), volcano(az, 1.12, 0.46, 0.215, 0.3)) * gunung;
	v = max(v, volcano(az, -1.57, 1.15, 0.62, 0.50) * step(az, 0.0) * step(0.001, letus));
	float hills = (0.055 + 0.022 * sin(az * 5.0 + 1.0) + 0.013 * sin(az * 13.0) + 0.006 * sin(az * 37.0)) * (1.0 - laut);
	c += pijar * exp(-max(el, 0.0) * 7.0) * (1.0 - b);
	vec3 far_c = mix(mix(vec3(0.075, 0.115, 0.255), mix(vec3(0.27, 0.23, 0.42), vec3(0.62, 0.36, 0.40), toward * 0.7), a), vec3(0.40, 0.54, 0.72), b);
	if (letus > 0.0) {
		// kolom abu di atas kawah yang menyala
		float ka = az + 1.57 + (el - 0.5) * 0.12;
		float kw = 0.10 + max(el - 0.48, 0.0) * 0.42;
		float nz = texture(noise_tex, vec2(az * 0.9, el * 0.8 - dawn * 1.6)).g * 0.6 + texture(noise_tex, vec2(az * 2.3, el * 2.0 - dawn * 3.4)).r * 0.4;
		float kl = smoothstep(1.0, 0.45, abs(ka) / kw + (nz - 0.5) * 0.9) * smoothstep(0.44, 0.52, el);
		float nyala = exp(-max(el - 0.48, 0.0) * 4.2) * (0.75 + 0.25 * sin(dawn * 260.0));
		vec3 kc = mix(vec3(0.10, 0.09, 0.10), vec3(0.34, 0.29, 0.29), nz) + vec3(1.3, 0.42, 0.10) * nyala * (0.35 + nz * 0.8);
		c = mix(c, kc, kl * 0.96);
		c += vec3(1.0, 0.30, 0.07) * exp(-ka * ka * 2.2) * exp(-abs(el - 0.44) * 3.6) * 0.55 * letus;
	}
	if (el < v && az < 0.0) {
		float kx = az + 1.57;
		vec3 vc = mix(vec3(0.085, 0.075, 0.095), vec3(0.24, 0.19, 0.20), a) * (0.8 + 0.5 * texture(noise_tex, vec2(az * 1.6, el * 1.1)).g);
		float al = 0.0;
		for (int i = 0; i < 4; i++) {
			float fi = float(i);
			float jl = (0.50 - el) * (0.34 * (fi - 1.5)) + 0.022 * sin(el * 40.0 + fi * 2.0) + 0.006 * sin(el * 130.0);
			al += smoothstep(0.012 + 0.010 * (0.5 - el), 0.0, abs(kx - jl)) * smoothstep(0.08 + 0.07 * fi, 0.20 + 0.07 * fi, el);
		}
		float bara = smoothstep(0.44, 0.50, el) * smoothstep(0.22, 0.05, abs(kx));
		vc += vec3(1.7, 0.50, 0.08) * clamp(al + bara * 0.8, 0.0, 1.2) * letus * (0.8 + 0.2 * sin(dawn * 300.0 + el * 30.0));
		c = mix(mix(vc, hor, 0.45), vc, smoothstep(0.0, 0.16, el));
	}
	if (el < v && az > 0.0) {
		float side = clamp((1.93 - az) * 2.0 + 0.5, 0.0, 1.0);
		vec3 vc = far_c * (0.86 + 0.32 * side * a) + vec3(0.05, 0.04, 0.05) * sin(az * 58.0 + el * 26.0) * a * 0.5;
		c = mix(mix(vc, hor, 0.62), vc, smoothstep(0.0, 0.20, el));
	}
	// asap kawah
	float pa = az - 1.93 + (el - 0.30) * 1.15;
	float pw = 0.022 + max(el - 0.30, 0.0) * 0.50;
	float pl = exp(-pa * pa / (pw * pw)) * smoothstep(0.295, 0.315, el) * (1.0 - smoothstep(0.36, 0.62, el)) * gunung;
	pl *= 0.55 + 0.45 * texture(noise_tex, vec2(az * 1.4 + el, el * 1.6 - dawn * 0.4)).g;
	c = mix(c, mix(vec3(0.26, 0.30, 0.42), vec3(1.0, 0.82, 0.74), a), pl * 0.62);
	if (el < hills) {
		vec3 hc = far_c * 0.80;
		c = mix(mix(hc, hor, 0.5), hc, smoothstep(0.0, 0.07, el));
	}
	COLOR = mix(c, mix(vec3(0.17, 0.21, 0.31), vec3(0.66, 0.66, 0.70), a), cloudy * 0.42);
}
"""

const ROAD := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float wet = 0.0;
uniform vec3 tanah_c = vec3(0.50, 0.38, 0.28);
uniform float debu = 0.0;     // abu atau pasir tipis di aspal
uniform vec3 debu_c = vec3(0.62, 0.60, 0.58);
varying vec3 wp;
varying vec3 lapis;           // r lumpur, g pasir, b basah
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lapis = COLOR.rgb; }
void fragment() {
	vec2 p = UV;              // x: meter dari tengah, y: meter sepanjang jalan
	float kind = min(UV2.x, 2.0);       // 0 aspal, 1 aspal rusak, 2 paving, 3 jalan tanah
	float tnh = clamp(UV2.x - 2.0, 0.0, 1.0);
	vec3 n = texture(noise_tex, wp.xz * 0.043).rgb;
	vec3 n2 = texture(noise_tex, wp.xz * 0.21).rgb;
	float grain = texture(noise_tex, wp.xz * 0.9).r;
	vec3 asp = mix(vec3(0.335, 0.340, 0.375), vec3(0.450, 0.445, 0.460), n.b * 0.7 + n2.g * 0.3) * (0.93 + 0.14 * grain);
	float patchy = smoothstep(0.60, 0.63, texture(noise_tex, wp.xz * 0.027 + 0.3).g);
	asp = mix(asp, vec3(0.275, 0.280, 0.315), patchy * 0.7);
	float worn = step(0.30 + kind * 0.24, n2.g);
	float dash = step(fract(p.y / 7.0), 0.5) * (1.0 - smoothstep(0.065, 0.085, abs(p.x)));
	float edge = 1.0 - smoothstep(0.05, 0.07, abs(abs(p.x) - 3.25));
	asp = mix(asp, vec3(0.90, 0.87, 0.78), max(dash, edge * 0.85) * worn * step(kind, 1.5));
	float ck = texture(noise_tex, wp.xz * 0.12 + 0.6).r + (grain - 0.5) * 0.16;
	float crack = smoothstep(0.014, 0.004, abs(ck - 0.5)) * smoothstep(0.50, 0.62, n.b) * kind;
	asp = mix(asp, vec3(0.19, 0.18, 0.20), crack * 0.8);
	asp = mix(asp, vec3(0.60, 0.46, 0.34), kind * smoothstep(0.56, 0.66, n.g + (n2.g - 0.5) * 0.25) * 0.8);
	vec2 q = vec2(p.x, p.y) * 2.4; q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 f = abs(fract(q) - 0.5); float gap = smoothstep(0.44, 0.48, max(f.x, f.y));
	float tone = fract(sin(dot(floor(q), vec2(12.98, 78.2))) * 4375.5);
	vec3 pav = mix(vec3(0.66, 0.47, 0.39), vec3(0.60, 0.56, 0.54), step(0.55, tone)) * (0.86 + 0.22 * tone) * (0.93 + 0.14 * grain);
	pav = mix(pav, vec3(0.32, 0.28, 0.26), gap * 0.7);
	vec3 c = mix(asp, pav, smoothstep(1.4, 1.6, kind));
	float rim = abs(p.x) + (n2.g - 0.5) * 0.36 + (n.b - 0.5) * 0.30;
	if (rim > 3.62) discard;
	c = mix(c, tanah_c, smoothstep(3.25, 3.58, rim) * 0.8 * step(kind, 1.5));
	// jalan tanah dengan bekas roda
	float bk = min(abs(abs(p.x + 0.1 * sin(p.y * 0.11)) - 1.0), abs(abs(p.x + 0.1 * sin(p.y * 0.11)) - 2.75));
	vec3 tc = tanah_c * mix(0.92, 1.28, n2.g * 0.6 + n.b * 0.4) * (0.90 + 0.20 * grain);
	tc = mix(tc, tanah_c * 0.62, smoothstep(0.42, 0.10, bk + (n2.g - 0.5) * 0.3) * 0.75);
	c = mix(c, tc, tnh);
	c = mix(c, debu_c * (0.88 + 0.24 * n2.g), debu * smoothstep(0.35, 0.75, n.g * 0.6 + n2.r * 0.4 + smoothstep(1.6, 3.4, abs(p.x)) * 0.35));
	float lm = smoothstep(0.36, 0.56, lapis.r * (0.62 + 0.55 * n2.g) + (n.g - 0.5) * 0.35 * step(0.02, lapis.r));
	c = mix(c, mix(vec3(0.33, 0.225, 0.145), vec3(0.52, 0.375, 0.245), smoothstep(0.35, 0.7, n2.r)), lm);
	float ps = smoothstep(0.34, 0.60, lapis.g * (0.60 + 0.60 * n2.g) + (n.b - 0.5) * 0.4 * step(0.02, lapis.g));
	c = mix(c, vec3(0.87, 0.77, 0.57) * (0.90 + 0.18 * n2.r), ps);
	float bs = clamp(lapis.b, 0.0, 1.0);
	if (!OUTPUT_IS_SRGB) c = pow(c, vec3(2.2));
	float bw = max(wet, bs) * (1.0 - lm * 0.6);
	float pud = bw * smoothstep(0.52, 0.60, n.b);
	ALBEDO = c * mix(1.0, 0.62, bw) * mix(1.0, 0.7, pud);
	ROUGHNESS = mix(mix(0.88, mix(0.38, 0.06, pud), bw), 0.22 + 0.4 * n2.g, lm);
	SPECULAR = mix(mix(0.3, 0.6, bw), 0.55, lm);
}
"""

const WATER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 deep = vec3(0.10, 0.36, 0.40);
uniform vec3 hor_c = vec3(0.3, 0.4, 0.6);
uniform vec3 hor_w = vec3(0.3, 0.4, 0.6);
uniform vec3 top_c = vec3(0.1, 0.15, 0.3);
uniform vec3 sun_d = vec3(0.6, 0.1, 0.5);
uniform float kilau = 0.0;   // pantulan matahari
uniform float flow = 1.0;    // meter per detik di sungai, 0 di sawah
uniform float foam = 0.0;
uniform float cermin = 0.35;  // pantulan dasar
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 a = foam > 0.0 ? vec2(UV.x * 0.11, UV.y * 0.030) : wp.xz * 0.045;
	vec2 mv = foam > 0.0 ? vec2(0.004, -flow * 0.030) : vec2(0.006, 0.004);
	float n1 = texture(noise_tex, a + mv * TIME).g;
	float n2 = texture(noise_tex, a * 2.3 + mv.yx * vec2(1.0, 1.7) * TIME + 0.37).g;
	float k = foam > 0.0 ? 0.42 : 0.07;
	vec3 vn = normalize(vec3((n1 - 0.5) * k, 1.0, (n2 - 0.5) * k));
	NORMAL = normalize((VIEW_MATRIX * vec4(vn, 0.0)).xyz);
	vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	float tw = pow(clamp(dot(normalize(r.xz + 1e-4), normalize(sun_d.xz)) * 0.5 + 0.5, 0.0, 1.0), 2.0);
	vec3 sky = mix(mix(hor_c, hor_w, tw), top_c, pow(clamp(r.y, 0.0, 1.0), 0.5));
	float sg = max(dot(r, sun_d), 0.0);
	sky += (vec3(1.0, 0.45, 0.16) * pow(sg, 7.0) * 0.40 + vec3(1.0, 0.78, 0.48) * pow(sg, 70.0) * 0.9) * kilau;
	float fr = cermin + (1.0 - cermin) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float edge = smoothstep(2.1, 3.3, abs(UV.x) + (n2 - 0.5) * 1.6);
	float streak = smoothstep(0.60, 0.74, n1 * 0.55 + texture(noise_tex, vec2(a.x * 3.2, a.y * 1.4) + mv * 1.6 * TIME).r * 0.5);
	float fo = clamp(foam * (edge * 0.8 + streak * 0.75), 0.0, 1.0);
	vec3 bright = mix(hor_c, vec3(dot(hor_c, vec3(0.4, 0.4, 0.3))) * 1.35 + 0.10, 0.6);
	ALBEDO = mix(deep * (1.0 - cermin * 0.8), bright * 0.85, fo);
	EMISSION = mix(sky * fr, bright * 0.22, fo);
	ROUGHNESS = mix(0.10, 0.8, fo);
	SPECULAR = 0.55 * (1.0 - fo);
	if (!OUTPUT_IS_SRGB) { ALBEDO = pow(ALBEDO, vec3(2.2)); EMISSION = pow(EMISSION, vec3(2.2)); }
}
"""

const VEG := """
shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap;
uniform float sway = 0.02;
uniform float wind = 1.0;
varying vec3 vc;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = min(VERTEX.y * VERTEX.y, VERTEX.y * 3.0) * sway * wind;
	VERTEX.x += sin(TIME * 1.7 + w.x * 0.25 + w.z * 0.17) * k;
	VERTEX.z += cos(TIME * 1.3 + w.z * 0.22) * k * 0.6;
	vc = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
}
void fragment() { ALBEDO = vc; ROUGHNESS = 0.95; SPECULAR = 0.15; }
"""


## Suasana tiap jalan: kabut malam/fajar, kepekatan, cahaya sekitar
const SUASANA := {
	"pantai": {"fc": [Color("3a5c84"), Color("d39a90"), Color("cfe3ea")], "fd": 0.8},
	"rimba": {"fc": [Color("2c4a4e"), Color("8f9a80"), Color("b9cdb4")], "fd": 2.1, "amb": Color("8fb8a4")},
	"kota": {"fc": [Color("4b4a6e"), Color("cf9880"), Color("dcdad6")], "fd": 1.5},
	"lahar": {"fc": [Color("4a3238"), Color("8a5648"), Color("a08a80")], "fd": 1.7, "amb": Color("c08a78")},
	"tanjakan": {"fc": [Color("40548c"), Color("d2a0a8"), Color("dbe4ee")], "fd": 1.2},
}


func build() -> void:
	_light()
	_terrain()
	_road()
	_water()
	_props()
	_nav()
	_fx()
	khusus = Khusus.new(self)
	add_child(khusus)
	khusus.bangun()


func _tex(n: String, uv: float) -> Terrain3DTextureAsset:
	var t := Terrain3DTextureAsset.new()
	t.name = n
	t.albedo_texture = load("res://assets/tex/%s_a.png" % n)
	t.normal_texture = load("res://assets/tex/%s_n.png" % n)
	t.uv_scale = uv
	t.normal_depth = 0.6
	return t


func _terrain() -> void:
	terrain = Terrain3D.new()
	terrain.name = "Terrain3D"
	terrain.free_editor_textures = false
	terrain.region_size = Terrain3D.SIZE_256
	terrain.collision_mode = Terrain3DCollision.FULL_GAME   # muatan bisa jatuh jauh dari kamera
	add_child(terrain)
	var i := 0
	for n in D.world.get("tex", ["grass", "dirt", "rock", "lush"]):
		terrain.assets.set_texture_asset(i, _tex(n, 0.2 if n != "rock" else 0.13))
		i += 1
	terrain.material.world_background = Terrain3DMaterial.NONE
	terrain.material.auto_shader_enabled = false
	terrain.material.shader_override = load("res://scripts/tanah.gdshader")
	terrain.material.shader_override_enabled = true
	terrain.material.set_shader_param("splat_tex", load("res://assets/peta/%s_splat.png" % D.peta))
	terrain.material.set_shader_param("tint_tex", load("res://assets/peta/%s_tint.png" % D.peta))
	terrain.data.load_directory("res://data/%s/terrain" % D.peta)
	D.terrain = terrain


func _road() -> void:
	road_mat = ShaderMaterial.new()
	road_mat.shader = Shader.new()
	road_mat.shader.code = ROAD
	road_mat.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png"))
	if D.world.has("tanah_c"):
		road_mat.set_shader_parameter("tanah_c", Color(D.world.tanah_c))
	if D.world.has("debu_jalan"):
		road_mat.set_shader_parameter("debu", float(D.world.debu_jalan[0]))
		road_mat.set_shader_parameter("debu_c", Color(D.world.debu_jalan[1]))
	var cols := [-3.95, -2.0, 0.0, 2.0, 3.95]
	var putus := []             # bagian tanpa aspal: jembatan dan celah
	for q in D.decks:
		putus.append([q[0] + 0.5, q[1] - 0.5])
	for q in D.world.get("celah", []):
		putus.append([q[0], q[1]])
	putus.sort_custom(func(p, q): return p[0] < q[0])
	var bagian := []
	var awal := 0.0
	for q in putus:
		bagian.append([awal, q[0]])
		awal = q[1]
	bagian.append([awal, D.length])
	var jenis: Array = D.world.get("aspal", [[0.0, 0.0]])
	for part in bagian:
		var cl := PackedColorArray()
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var idx := PackedInt32Array()
		var row := 0
		var s: float = part[0]
		while s <= part[1]:
			var d := (D.pos_at(s + 1.5) - D.pos_at(s - 1.5)).normalized()
			var r := Vector3(-d.z, 0, d.x).normalized()
			var mid := D.pos_at(s)
			var kind: float = jenis[-1][1]
			for q in range(jenis.size() - 1):
				if s < jenis[q + 1][0]:
					kind = lerpf(jenis[q][1], jenis[q + 1][1], clampf((s - jenis[q][0]) / maxf(jenis[q + 1][0] - jenis[q][0], 0.01), 0.0, 1.0))
					break
			var lp := Color(0, 0, 0)
			for q in D.tanah:
				var k := smoothstep(q[0] - 3.0, q[0] + 2.0, s) * (1.0 - smoothstep(q[1] - 2.0, q[1] + 3.0, s))
				match q[2]:
					"lumpur": lp.r = maxf(lp.r, k)
					"pasir": lp.g = maxf(lp.g, k)
					"air": lp.b = maxf(lp.b, k)
			for c in cols:
				var p: Vector3 = mid + r * c
				p.y = maxf(D.ground(p), mid.y - 0.1) + 0.05
				v.push_back(p)
				n.push_back(r.cross(d).normalized() * signf(r.cross(d).y))
				uv.push_back(Vector2(c, s))
				uv2.push_back(Vector2(kind, 0))
				cl.push_back(lp)
			if row > 0:
				var b := row * 5
				for k in 4:
					idx.append_array([b - 5 + k, b + k, b - 4 + k, b - 4 + k, b + k, b + 1 + k])
			row += 1
			s += 1.0
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_COLOR] = cl
		a[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(0, road_mat)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	# lubang jalan
	for o in D.world.holes:
		var k := Kit.new()
		var r: float = o[2]
		var tn := Color(D.world.get("tanah_c", "7a6450")) if D.kasar(o[4]) > 2.0 else Color("7a6450")
		k.cyl(Vector3.ZERO, r * 1.02, r * 1.1, 0.014, tn.darkened(0.18) if D.kasar(o[4]) > 2.0 else tn, 9)
		k.cyl(Vector3(0.04, 0.009, 0.03), r * 0.84, r * 0.84, 0.012, tn.darkened(0.55), 9)
		k.cyl(Vector3(-0.06, 0.015, 0.05), r * 0.55, r * 0.6, 0.01, Color("5f86a8") if int(o[4]) % 3 == 0 else Color("251f1c"), 8)
		var p := D.side_pos(o[4], o[5])
		p.y = D.ground(p) + 0.062
		var h := k.node(self, p)
		h.basis = Basis.looking_at(D.dir_at(o[4]), Vector3.UP).rotated(D.dir_at(o[4]).cross(D.right_at(o[4])).normalized(), o[4])
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hole_nodes.append(h)
	for b in D.world.bumps:
		var k := Kit.new()
		for j in 10:
			k.box(Vector3(-3.15 + j * 0.7, 0.02, 0), Vector3(0.7, 0.3, 0.75), Color("f7c62c") if j % 2 else Color("26262a"))
			k.box(Vector3(-3.15 + j * 0.7, -0.03, 0), Vector3(0.7, 0.26, 1.15), Color("f7c62c").darkened(0.1) if j % 2 else Color("26262a"))
		var h := k.node(self, D.pos_at(b))
		h.basis = Basis.looking_at(D.flat_dir(b), Vector3.UP)
		_sign(b - 13.0, "POLISI TIDUR", Color("e0a820"), 6.1)
	for q in D.world.get("rambu", []):
		_sign(q[0], q[1], Color(q[2]), q[3] if q.size() > 3 else 5.7)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for q in D.decks:
		var L: float = q[1] - q[0]
		var mid: float = (q[0] + q[1]) * 0.5
		var br := Models.bridge(L) if q.size() < 3 or q[2] == "kayu" else Models.jembatan_beton(L)
		br.transform = Transform3D(Basis.looking_at((D.pos_at(q[1]) - D.pos_at(q[0])).normalized(), Vector3.UP), D.pos_at(mid))
		add_child(br)
		for w in [[Vector3(0, -0.25, 0), Vector3(7.0, 0.5, L + 1.6)], [Vector3(-3.5, 0.6, 0), Vector3(0.25, 1.4, L)], [Vector3(3.5, 0.6, 0), Vector3(0.25, 1.4, L)]]:
			var sh := BoxShape3D.new()
			sh.size = w[1]
			_col(body, sh, br.transform * Transform3D(Basis(), w[0]))


	for q in D.world.get("celah", []):
		if q.size() > 2 and q[2] == "lava":
			continue
		for u in [[q[0], 1.0], [q[1], -1.0]]:
			var bb := Models.bibir_jembatan()
			var d: Vector3 = D.dir_at(u[0] - u[1] * 3.0) * u[1]
			bb.transform = Transform3D(Basis.looking_at(d, Vector3.UP), D.pos_at(u[0]))
			add_child(bb)


func _sign(s: float, txt: String, c: Color, off := 5.7) -> void:
	if s < 5.0:
		return
	var p := D.side_pos(s, -off)
	p.y = D.ground(p)
	var k := Kit.new()
	k.cyl(Vector3(0, 1.1, -0.06), 0.05, 0.05, 2.2, Color("6b6f78"), 6)
	var lebar := 2.0
	for b in txt.split("\n"):
		lebar = maxf(lebar, b.length() * 0.19 + 0.3)
	k.box(Vector3(0, 2.3, -0.02), Vector3(lebar + 0.12, 1.07, 0.05), Color("fff7e6"))
	k.box(Vector3(0, 2.3, 0.0), Vector3(lebar, 0.95, 0.05), c)
	var n := k.node(self, p)
	n.material_override = _papan()
	n.layers = 2          # tidak silau kena lampu pikap, tetap terbaca di gelap
	n.basis = Basis.looking_at(D.flat_dir(s), Vector3.UP).rotated(Vector3.UP, -0.12)
	var l := Models._tulis(n, txt, Vector3(0, 2.3, 0.04), 0.0036, Color("2a1f1a") if c.get_luminance() > 0.5 else Color.WHITE)
	l.outline_size = 0
	l.line_spacing = -14


static var _pp: ShaderMaterial


static func _papan() -> ShaderMaterial:
	if _pp == null:
		_pp = ShaderMaterial.new()
		_pp.shader = Shader.new()
		_pp.shader.code = "shader_type spatial;\nvoid fragment() {\n	vec3 c = COLOR.rgb;\n	if (!OUTPUT_IS_SRGB) c = pow(c, vec3(2.2));\n	ALBEDO = c * 0.55;\n	EMISSION = c * 0.34;\n	ROUGHNESS = 0.8;\n}\n"
	return _pp


func _wmat(deep: Vector3, flow: float, foam: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = WATER
	m.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png"))
	m.set_shader_parameter("deep", deep)
	m.set_shader_parameter("flow", flow)
	m.set_shader_parameter("foam", foam)
	water_mats.append(m)
	return m


func _water() -> void:
	if D.world.get("river", []).size() > 0:
		_sungai(D.world.river, 0.45, true)
	var tj: Array = D.world.get("terjun", [])
	for i in D.world.get("rivers", []).size():
		_sungai(D.world.rivers[i], 0.0, i < tj.size() and tj[i])
	for q in D.world.get("danau", []):
		_danau(q)
	if D.world.get("paddy", []).size() > 0:
		_sawah()


func _sungai(data: Array, turun: float, air_terjun: bool) -> void:
	var R: Array = []
	for q in data:
		R.append(Vector3(q[0], q[1] - turun, q[2]))
	# cari bibir tebing di hulu untuk air terjun
	var hulu: Vector3 = R[0]
	var dir := Vector3(R[4].x - hulu.x, 0, R[4].z - hulu.z).normalized()
	var k0 := 6.0
	while k0 < 44.0 and D.ground(hulu - dir * k0) < hulu.y + 7.0:
		k0 += 1.0
	var lip := hulu - dir * (k0 + 1.5)
	lip.y = maxf(D.ground(lip), hulu.y + 7.0) + 0.25
	air_terjun = air_terjun and k0 < 44.0
	if not air_terjun:
		k0 = 9.0
	var foot := hulu - dir * (k0 - 3.0)
	var i0 := int((k0 - 3.0) / 2.0)
	for i in i0:
		var q := hulu - dir * (i + 1) * 2.0
		R.push_front(q)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in R.size():
		var d: Vector3 = R[mini(i + 1, R.size() - 1)] - R[maxi(i - 1, 0)]
		d = Vector3(d.x, 0, d.z).normalized()
		var r := Vector3(-d.z, 0, d.x)
		for k in 5:
			var o := (k - 2) * 3.5
			v.push_back(R[i] + r * o)
			n.push_back(Vector3.UP)
			uv.push_back(Vector2(o * 0.48, i * 2.0))
		if i > 0:
			var q := i * 5
			for k in 4:
				idx.append_array([q - 5 + k, q + k, q - 4 + k, q - 4 + k, q + k, q + 1 + k])
	_surf(v, n, uv, idx, _wmat(Vector3(0.10, 0.40, 0.42), 4.0, 0.8))
	if not air_terjun:
		return
	# air terjun
	var side := Vector3(-dir.z, 0, dir.x)
	v = PackedVector3Array()
	n = PackedVector3Array()
	uv = PackedVector2Array()
	idx = PackedInt32Array()
	for i in 11:
		var k := i / 10.0
		var c := lip.lerp(foot, pow(k, 0.55))
		c.y = lerpf(lip.y, hulu.y - 0.4, pow(k, 1.7))
		for q in 5:
			v.push_back(c + side * (q - 2) * (1.7 + k * 0.7) + dir * 0.25 * sin(q * 2.0))
			n.push_back((dir + Vector3.UP * 0.5).normalized())
			uv.push_back(Vector2((q - 2) * 1.0, i * 5.0))
		if i > 0:
			var o := i * 5
			for q in 4:
				idx.append_array([o - 5 + q, o - 4 + q, o + q, o - 4 + q, o + 1 + q, o + q])
	_surf(v, n, uv, idx, _wmat(Vector3(0.45, 0.70, 0.76), 16.0, 1.5))
	var rk := Kit.new()
	for q in [[-6.2, 0.0, 1.9], [6.4, -0.3, 2.1], [-4.8, 1.0, 1.1], [5.2, 0.8, 1.2], [-9.0, -1.0, 1.6]]:
		rk.ball(lip + side * q[0] + dir * q[1], Vector3(q[2], q[2] * 0.75, q[2]), Color("9aa09c"), 7)
	for q in [[-5.5, 2.5, 1.4], [5.0, 3.0, 1.7], [-1.0, 6.5, 1.0], [2.6, 9.5, 0.8], [-3.4, 12.0, 1.1]]:
		rk.ball(foot + side * q[0] + dir * q[1], Vector3(q[2], q[2] * 0.7, q[2]), Color("8b928f"), 7)
	rk.node(self)
	var mist := CPUParticles3D.new()
	mist.amount = 16
	mist.lifetime = 2.6
	mist.preprocess = 2.0
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(4, 0.3, 2)
	mist.direction = Vector3.UP
	mist.gravity = Vector3(0, 0.2, 0)
	mist.initial_velocity_min = 0.6
	mist.initial_velocity_max = 1.6
	mist.scale_amount_min = 4.0
	mist.scale_amount_max = 7.0
	mist.color = Color(0.85, 0.92, 1.0, 0.16)
	mist.mesh = Truck.puff_mesh()
	add_child(mist)
	mist.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), Vector3(foot.x, hulu.y + 0.4, foot.z))


## Telaga: [x, z, jari-jari, tinggi air]
func _danau(q: Array) -> void:
	var v := PackedVector3Array([Vector3(q[0], q[3], q[1])])
	var n := PackedVector3Array([Vector3.UP])
	var uv := PackedVector2Array([Vector2.ZERO])
	var idx := PackedInt32Array()
	for ring in 2:
		for i in 28:
			var a := i * TAU / 28.0
			var r: float = q[2] * (0.6 if ring == 0 else 1.0)
			v.push_back(Vector3(q[0] + cos(a) * r, q[3], q[1] + sin(a) * r))
			n.push_back(Vector3.UP)
			uv.push_back(Vector2(cos(a), sin(a)) * r * 0.5)
	for i in 28:
		var j := (i + 1) % 28
		idx.append_array([0, 1 + i, 1 + j, 1 + i, 29 + i, 1 + j, 1 + j, 29 + i, 29 + j])
	_surf(v, n, uv, idx, _wmat(Vector3(0.07, 0.32, 0.30), 0.7, 0.25))


func _sawah() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for w in D.world.paddy:
		var o := v.size()
		var y: float = w[3] + 0.11
		v.append_array([Vector3(w[0], y, w[1]), Vector3(w[2], y, w[1]), Vector3(w[2], y, w[1] + 0.5), Vector3(w[0], y, w[1] + 0.5)])
		for i in 4:
			n.push_back(Vector3.UP)
			uv.push_back(Vector2.ZERO)
		idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	_surf(v, n, uv, idx, _wmat(Vector3(0.30, 0.36, 0.30), 0.0, 0.0)).material_override.set_shader_parameter("cermin", 0.86)


func _surf(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array, m: Material) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## jarak pandang, ragam warna, goyangan, bayangan, jari-jari tabrakan (0 = tembus)
const PROP := {
	"pine": [460.0, 0.14, 0.004, true, 0.24], "tree": [420.0, 0.16, 0.012, true, 0.24], "palm": [420.0, 0.1, 0.007, true, 0.24], "banana": [220.0, 0.12, 0.03, true, 0.24],
	"bamboo": [260.0, 0.1, 0.012, true, 0.5], "bush": [130.0, 0.15, 0.0, false, 0.0], "rock": [260.0, 0.12, 0.0, false, 0.75], "tea": [190.0, 0.12, 0.0, false, 0.0],
	"rail": [230.0, 0.0, 0.0, true, 0.0], "lamp": [300.0, 0.0, 0.0, true, 0.0], "post": [120.0, 0.0, 0.0, false, 0.0], "grass": [72.0, 0.16, 0.35, false, 0.0],
	"rice": [110.0, 0.14, 0.2, false, 0.0], "gold": [110.0, 0.10, 0.16, false, 0.0], "flower": [80.0, 0.0, 0.3, false, 0.0], "fence": [160.0, 0.08, 0.0, true, 0.0],
	"jungle": [380.0, 0.14, 0.006, true, 0.55], "pakis": [90.0, 0.16, 0.12, false, 0.0], "jamur": [90.0, 0.0, 0.0, false, 0.0], "kayu": [150.0, 0.1, 0.0, true, 0.5],
	"pandan": [170.0, 0.12, 0.05, true, 0.35], "karang": [240.0, 0.12, 0.0, true, 0.9], "payung": [200.0, 0.0, 0.0, true, 0.12], "perahu": [320.0, 0.05, 0.0, true, 0.9], "kincir": [220.0, 0.0, 0.0, true, 0.12],
	"jagung": [130.0, 0.12, 0.06, false, 0.0], "kubis": [120.0, 0.10, 0.0, false, 0.0], "kabel": [320.0, 0.0, 0.0, true, 0.16], "tong": [140.0, 0.0, 0.0, true, 0.35], "gerobak": [180.0, 0.1, 0.0, true, 0.8],
	"pot": [120.0, 0.1, 0.0, true, 0.4], "mati": [260.0, 0.1, 0.004, true, 0.24], "batu_hitam": [320.0, 0.14, 0.0, true, 0.85], "bara": [260.0, 0.0, 0.0, false, 0.85], "ilalang": [90.0, 0.14, 0.3, false, 0.0],
	"menara": [500.0, 0.0, 0.0, true, 0.5],
}


func _vmat(kind: String) -> Material:
	if kind == "bara":
		return Kit.glow(Color("ff5a1e"), 1.5)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = VEG
	m.set_shader_parameter("sway", PROP[kind][2])
	_veg[kind] = m
	return m


func _mm(kind: String, list: Array, vis: float, tint := 0.12) -> void:
	# Dipecah per petak supaya yang jauh tidak digambar
	var size := 64.0
	var cells := {}
	for q in list:
		var key := Vector2i(int(floor(q[0] / size)), int(floor(q[2] / size)))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(q)
	var mat: Material = _vmat(kind)
	var lods := [[Models.veg_mesh(kind), 0.0, vis]]
	if kind in ["pine", "tree", "tea", "jungle"]:
		var split := 62.0 if kind == "tea" else 105.0
		lods = [[Models.veg_mesh(kind), 0.0, split], [Models.veg_mesh(kind + "_far"), split, vis]]
	for key in cells:
		var arr: Array = cells[key]
		var c := Vector3((key.x + 0.5) * size, 0, (key.y + 0.5) * size)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = lods[0][0]
		mm.instance_count = arr.size()
		for i in arr.size():
			var q: Array = arr[i]
			var sc: float = q[4] if q.size() > 4 else 1.0
			var y: float = q[3] + (PI if kind == "lamp" else 0.0)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, y).scaled(Vector3.ONE * sc), Vector3(q[0], q[1], q[2]) - c))
			var t := 1.0 + (fmod(absf(q[0] * 7.3 + q[2] * 3.1), 1.0) - 0.5) * tint * 2.0
			mm.set_instance_color(i, Color(t, t, t * 0.96))
		for lv in lods:
			var use := mm
			if lv[0] != mm.mesh:
				use = MultiMesh.new()
				use.transform_format = MultiMesh.TRANSFORM_3D
				use.use_colors = true
				use.mesh = lv[0]
				use.instance_count = mm.instance_count
				for i in mm.instance_count:
					use.set_instance_transform(i, mm.get_instance_transform(i))
					use.set_instance_color(i, mm.get_instance_color(i))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = use
			mi.position = c
			mi.material_override = mat
			mi.visibility_range_begin = lv[1]
			mi.visibility_range_end = lv[2]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if PROP[kind][3] and lv[1] == 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			if lv[2] == vis:
				_lod.append([mi, vis])


func _props() -> void:
	var P: Dictionary = D.world.props
	for kind in PROP:
		if P.get(kind, []).size() > 0:
			_mm(kind, P[kind], PROP[kind][0], PROP[kind][1])
	# tabrakan: hanya benda dekat jalan
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	add_child(body)
	for kind in PROP:
		var jari: float = PROP[kind][4]
		if jari <= 0.0:
			continue
		for q in P.get(kind, []):
			var pos := Vector3(q[0], q[1], q[2])
			var near := INF
			for i in range(0, D.pts.size(), 6):
				near = minf(near, Vector2(pos.x - D.pts[i].x, pos.z - D.pts[i].z).length_squared())
			if near < 520.0:
				var sh := CylinderShape3D.new()
				sh.radius = jari * (float(q[4]) if q.size() > 4 else 1.0)
				sh.height = 1.0 if kind in ["rock", "tong", "pot", "kayu"] else 1.6 if kind in ["karang", "batu_hitam", "bara", "gerobak", "perahu"] else 5.0
				_col(body, sh, Transform3D(Basis(), pos + Vector3(0, sh.height * 0.5 - 0.2, 0)))
	for kind in ["rail", "fence"]:
		for q in P.get(kind, []):
			var sh := BoxShape3D.new()
			sh.size = Vector3(0.26, 1.7, 2.2)
			_col(body, sh, Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[0], q[1] + 0.6, q[2])))
	for q in P.get("lamp", []):
		var sh := CylinderShape3D.new()
		sh.radius = 0.12
		sh.height = 4.0
		_col(body, sh, Transform3D(Basis(), Vector3(q[0], q[1] + 2.0, q[2])))
		var b := Basis(Vector3.UP, q[3] + PI)
		var o := OmniLight3D.new()
		o.position = Vector3(q[0], q[1] + 4.4, q[2]) + b * Vector3(0, 0, -1.2)
		o.light_color = Color("ffb45e")
		o.light_energy = 9.0
		o.omni_range = 13.0
		o.omni_attenuation = 0.8
		o.distance_fade_enabled = true
		o.distance_fade_begin = 60.0
		o.distance_fade_length = 20.0
		add_child(o)
		var gi := MeshInstance3D.new()
		gi.mesh = Kit.cached("lampglow", func(): return Kit.new().box(Vector3.ZERO, Vector3(0.22, 0.06, 0.44), Color.WHITE).mesh())
		gi.material_override = Kit.glow(Color("ffd08a"), 3.0)
		gi.position = o.position + Vector3(0, 0.23, 0) + b * Vector3(0, 0, 0.05)
		gi.rotation.y = q[3]
		add_child(gi)
	for q in P.get("house", []):
		var h := Models.house(int(q[4]))
		h.position = Vector3(q[0], q[1] - 0.1, q[2])
		h.rotation.y = q[3]
		add_child(h)
		_far(h, 240.0)
		var sh := BoxShape3D.new()
		sh.size = Vector3(6.6, 5.0, 5.8) if int(q[4]) < 9 else Vector3(5, 3, 3.6) if int(q[4]) == 9 else Models.ukuran_gedung(int(q[4]))
		_col(body, sh, Transform3D(Basis(Vector3.UP, h.rotation.y), h.position + Vector3(0, 2.0, 0)))
	_flags(P.get("flag", []))
	# pasar
	var mk := Vector3(D.world.market[0], D.world.market[1] + 0.03, D.world.market[2])
	var mx := Transform3D(Basis.looking_at(D.flat_dir(D.s_market), Vector3.UP), mk)
	var m := Models.market()
	m.transform = mx
	add_child(m)
	for side in [-1, 1]:
		var sh := BoxShape3D.new()
		sh.size = Vector3(2.6, 3, 24)
		_col(body, sh, mx * Transform3D(Basis(), Vector3(side * 10.5, 1.5, 0)))
		var s2 := BoxShape3D.new()
		s2.size = Vector3(1.4, 6, 1.4)
		_col(body, s2, mx * Transform3D(Basis(), Vector3(side * 6.2, 3, 15)))
	for q in [[-15.5, 7.0, 0.4, 0], [15.8, 3.0, -0.5, 1], [16.4, -4.5, 2.7, 2]]:
		var ak := Models.angkot(q[3])
		var ap := mx * Vector3(q[0], 0, q[1])
		ap.y = D.ground(ap)
		ak.transform = Transform3D(mx.basis * Basis(Vector3.UP, q[2]), ap)
		for l in ak.find_children("*", "SpotLight3D", true, false):
			l.queue_free()
		add_child(ak)
		_far(ak, 200.0)
	var ms := Models.mosque()
	var mp := mx * Vector3(-2.0, 0, -33.0)
	mp.y = D.ground(mp) - 0.2
	ms.transform = Transform3D(mx.basis, mp)
	add_child(ms)
	for i in 14:
		var p := Models.person([Color("d86aa0"), Color("5a7ad0"), Color("e0a040"), Color("60a878"), Color("c8584a")][i % 5], [2, 7, 1, 6, 0][i % 5])
		var sx := -1.0 if i % 2 else 1.0
		var lp := Vector3(sx * (7.2 + 0.5 * sin(i * 2.0)), 0, 11.0 - i * 1.9)
		p.transform = mx * Transform3D(Basis(Vector3.UP, sx * PI / 2 + sin(i * 5.0) * 0.4), lp)
		p.position.y = D.ground(p.position)
		add_child(p)
		_far(p, 130.0)
		p.set_meta("y", p.position.y)
		crowd.append(p)
	# kebun
	var f := Models.farm()
	var r := D.right_at(D.s_start)
	f.transform = Transform3D(Basis.looking_at(r, Vector3.UP), D.pos_at(D.s_start) + r * 11.0)
	add_child(f)
	if D.world.has("ronda"):
		var pr := Models.pos_ronda()
		var rs: float = D.world.ronda
		var ps := D.side_pos(rs, -8.2)
		ps.y = D.ground(ps)
		pr.transform = Transform3D(Basis.looking_at(-D.right_at(rs), Vector3.UP), ps)
		add_child(pr)
	if D.world.has("hajatan"):
		_hajatan(D.world.hajatan)


## Tenda hajatan (hari tertentu)
func _hajatan(hj: Array) -> void:
	party = Models.party()
	party.transform = Transform3D(Basis.looking_at(D.flat_dir(hj[4]), Vector3.UP), Vector3(hj[0], hj[1] + 0.05, hj[2]))
	add_child(party)
	for i in 6:
		var p := Models.person([Color("e84a78"), Color("f7b52c"), Color("5a7ad0"), Color("60a878")][i % 4], [2, 6, 7, 1][i % 4])
		p.position = Vector3(-0.8 + 0.7 * (i % 2), 0, -2.6 + i * 1.3)
		p.rotation.y = i * 1.3
		p.name = "Joget%d" % i
		party.add_child(p)
	party_body = StaticBody3D.new()
	party_body.collision_layer = 2
	party_body.collision_mask = 0
	add_child(party_body)
	var ph := BoxShape3D.new()
	ph.size = Vector3(4.4, 3.0, 14.4)
	_col(party_body, ph, party.transform * Transform3D(Basis(), Vector3(0.25, 1.5, 0)))


func _far(n: Node, d: float) -> void:
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).visibility_range_end = d


func _flags(list: Array) -> void:
	var k := Kit.new()
	var ropes := 0
	for q in list:
		var b := Basis(Vector3.UP, q[3])
		var a := Vector3(q[0], q[1], q[2])
		for sx in [-1, 1]:
			var foot := a + b * Vector3(5.9 * sx, 0, 0)
			k.cyl(Vector3(foot.x, D.ground(foot) + 2.7, foot.z), 0.04, 0.06, 5.4, Color("d8c79a"), 5)
		for i in 15:
			var t := i / 14.0
			var p := a + b * Vector3(lerpf(-5.8, 5.8, t), 5.1 - 0.75 * sin(t * PI), 0)
			var w := b * Vector3(0.32, 0, 0)
			var c := Color("e23b3b") if i % 2 == 0 else Color("fdf8f0")
			k.blade(p - w, p + w, p + Vector3(0, -0.62, 0), c)
		ropes += 1
	if ropes > 0:
		k.node(self)


func _col(b: StaticBody3D, sh: Shape3D, x: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = sh
	c.transform = x
	b.add_child(c)


func _nav() -> void:
	nav = NavigationRegion3D.new()
	add_child(nav)
	NavigationServer3D.region_set_use_async_iterations(nav.get_rid(), false)
	nav.navigation_mesh = load("res://data/%s/navmesh.res" % D.peta)


func _fx() -> void:
	rain = CPUParticles3D.new()
	rain.amount = 700
	rain.lifetime = 0.55
	rain.emitting = false
	rain.visible = false
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(15, 0.5, 15)
	rain.direction = Vector3(0.12, -1, 0.05)
	rain.spread = 2.0
	rain.gravity = Vector3.ZERO
	rain.initial_velocity_min = 22.0
	rain.initial_velocity_max = 27.0
	rain.particle_flag_align_y = true
	var rm := BoxMesh.new()
	rm.size = Vector3(0.014, 0.62, 0.014)
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(0.75, 0.85, 1.0, 0.34)
	mt.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA    # tetes di depan lensa tidak digambar
	mt.distance_fade_min_distance = 2.0
	mt.distance_fade_max_distance = 6.0
	rm.material = mt
	rain.mesh = rm
	rain.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(rain)
	# hujan abu dan bunga api
	abu = CPUParticles3D.new()
	abu.amount = 320
	abu.lifetime = 4.0
	abu.preprocess = 3.0
	abu.emitting = false
	abu.visible = false
	abu.local_coords = false
	abu.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	abu.emission_box_extents = Vector3(20, 6, 20)
	abu.direction = Vector3(0.3, -1, 0.1)
	abu.spread = 25.0
	abu.gravity = Vector3.ZERO
	abu.initial_velocity_min = 1.2
	abu.initial_velocity_max = 2.6
	abu.angular_velocity_min = -90.0
	abu.angular_velocity_max = 90.0
	abu.scale_amount_min = 0.5
	abu.scale_amount_max = 1.5
	var ag := Gradient.new()
	ag.set_color(0, Color(0.72, 0.69, 0.68))
	ag.add_point(0.88, Color(0.46, 0.43, 0.43))
	ag.add_point(0.89, Color(1.0, 0.45, 0.12))
	ag.set_color(ag.get_point_count() - 1, Color(1.0, 0.62, 0.2))
	abu.color_initial_ramp = ag
	var am := QuadMesh.new()
	am.size = Vector2(0.055, 0.055)
	var amt := StandardMaterial3D.new()
	amt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amt.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	amt.vertex_color_use_as_albedo = true
	am.material = amt
	abu.mesh = am
	abu.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(abu)
	flies = CPUParticles3D.new()
	flies.amount = 46
	flies.lifetime = 5.0
	flies.preprocess = 4.0
	flies.local_coords = false
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(26, 2.0, 26)
	flies.gravity = Vector3.ZERO
	flies.initial_velocity_min = 0.2
	flies.initial_velocity_max = 0.7
	flies.spread = 180.0
	var cv := Curve.new()
	for q in [[0, 0], [0.2, 1], [0.35, 0.2], [0.5, 1], [0.7, 0.3], [0.85, 1], [1, 0]]:
		cv.add_point(Vector2(q[0], q[1]))
	flies.scale_amount_curve = cv
	var fm := SphereMesh.new()
	fm.radius = 0.035
	fm.height = 0.07
	fm.radial_segments = 6
	fm.rings = 3
	fm.material = Kit.glow(Color("d8ff7a"), 4.0)
	flies.mesh = fm
	flies.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(flies)


func _light() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 75.0
	sun.directional_shadow_split_1 = 0.22
	sun.shadow_opacity = 0.82
	sun.shadow_blur = 1.4
	add_child(sun)
	env = Environment.new()
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = Shader.new()
	sky_mat.shader.code = SKY
	sky_mat.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png"))
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.0
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)


## Atur cuaca, lubang, dan hajatan untuk satu hari. Benih sama = hasil sama di semua komputer.
func apply_day(h: Dictionary, benih: int) -> void:
	cuaca = h.cuaca
	var rng := RandomNumberGenerator.new()
	rng.seed = benih
	D.holes = []
	for i in D.world.holes.size():
		var on := rng.randf() < 0.68
		hole_nodes[i].visible = on
		if on:
			D.holes.append(D.world.holes[i])
	var hj: bool = "hajatan" in h.fitur
	if party:
		party.visible = hj
		party_body.collision_layer = 2 if hj else 0
	var wet := cuaca == "hujan"
	rain.emitting = wet
	rain.visible = wet
	road_mat.set_shader_parameter("wet", 1.0 if wet else 0.0)
	terrain.material.set_shader_param("wet", 1.0 if wet else 0.0)
	for k in _veg:
		_veg[k].set_shader_parameter("wind", 1.9 if wet else 1.0)
	sky_mat.set_shader_parameter("cloudy", {"cerah": 0.0, "kabut": 0.55, "hujan": 1.0, "abu": 0.55}[cuaca])
	var lg: Array = D.world.get("langit", [1.0, 0.0, 0.0, 0.0, 0.0, 0.0])      # gunung, letus, laut, pijar rgb
	sky_mat.set_shader_parameter("gunung", lg[0])
	sky_mat.set_shader_parameter("letus", lg[1])
	sky_mat.set_shader_parameter("laut", lg[2])
	sky_mat.set_shader_parameter("pijar", Vector3(lg[3], lg[4], lg[5]))
	flies.visible = not wet and D.peta not in ["kota", "lahar", "pantai"]
	abu.visible = cuaca == "abu"
	abu.emitting = cuaca == "abu"
	_dawn = -1.0


## 0 = jam 4 pagi, 1 = jam 5, 1.5 = jam 5.30
func set_dawn(t: float) -> void:
	if absf(t - _dawn) < 0.0015:
		return
	_dawn = t
	var a := smoothstep(0.12, 0.9, t)
	var b := smoothstep(0.85, 1.5, t)
	var sd := (Vector3(0.75, 0, 0.55) + Vector3(0, lerpf(-0.06, 0.40, clampf(t / 1.5, 0, 1)), 0)).normalized()
	sky_mat.set_shader_parameter("dawn", t)
	sky_mat.set_shader_parameter("sun_dir", sd)
	var ld := Vector3(-0.42, 0.72, -0.55).normalized().slerp((sd + Vector3(0, 0.42, 0)).normalized(), a)
	sun.basis = Basis.looking_at(-ld, Vector3.UP)
	sun.light_color = Color("a9c0f5").lerp(Color("ffb878"), a).lerp(Color("fff0d8"), b)
	var e := lerpf(lerpf(0.42, 1.05, a), 1.35, b)
	var amb := Color("9fb2dc").lerp(Color("a9a4cc"), a).lerp(Color("cfdff5"), b)
	var ae := lerpf(lerpf(0.47, 0.74, a), 0.86, b)
	var fc := Color("3a5080").lerp(Color("c99a98"), a).lerp(Color("d9dfe6"), b)
	var fd := lerpf(0.0026, 0.0015, a)
	var su: Dictionary = SUASANA.get(D.peta, {})
	if su.has("fc"):
		fc = (su.fc[0] as Color).lerp(su.fc[1], a).lerp(su.fc[2], b)
	fd *= su.get("fd", 1.0)
	if su.has("amb"):
		amb = amb.lerp(su.amb, 0.45)
	match cuaca:
		"kabut":
			# dekat jernih, jauh hilang; lampu tembak menambah jarak pandang
			fd = 0.97
			env.fog_depth_end = lerpf(78.0, 125.0, a) * (1.4 if lampu else 1.0)
			e *= 0.55
			fc = Color("4f6190").lerp(Color("cdb4b2"), a).lerp(Color("e8e4e0"), b)
		"hujan":
			fd = 0.0078
			e *= 0.45
			ae *= 1.02
			amb = amb.lerp(Color("8fa0c0"), 0.5)
			fc = fc.lerp(Color("35456a").lerp(Color("8f94a8"), a).lerp(Color("b8bec8"), b), 0.7)
		"abu":
			fd = 0.0095
			e *= 0.5
	sun.light_energy = e
	env.ambient_light_color = amb
	env.ambient_light_energy = ae
	env.fog_light_color = fc
	env.fog_light_energy = 1.0
	env.fog_mode = Environment.FOG_MODE_DEPTH if cuaca == "kabut" else Environment.FOG_MODE_EXPONENTIAL
	env.fog_depth_begin = 9.0
	env.fog_depth_curve = 0.85
	env.fog_sky_affect = 0.82 if cuaca == "kabut" else 0.0
	env.fog_density = fd
	kabut_dasar = fd
	kabut_warna = fc
	malam = 1.0 - a
	# air memantulkan langit yang sama
	var hc := Vector3(0.18, 0.28, 0.48).lerp(Vector3(0.68, 0.55, 0.68), a).lerp(Vector3(0.75, 0.82, 0.88), b)
	var hw := Vector3(0.18, 0.28, 0.48).lerp(Vector3(1.0, 0.58, 0.32), a).lerp(Vector3(1.0, 0.84, 0.62), b)
	var tc := Vector3(0.06, 0.10, 0.24).lerp(Vector3(0.36, 0.44, 0.72), a).lerp(Vector3(0.40, 0.63, 0.90), b)
	if cuaca != "cerah":
		var f := Vector3(fc.r, fc.g, fc.b)
		hc = hc.lerp(f, 0.7)
		hw = hw.lerp(f, 0.7)
		tc = tc.lerp(f * 0.8, 0.7)
	for m in water_mats:
		m.set_shader_parameter("hor_c", hc)
		m.set_shader_parameter("hor_w", hw)
		m.set_shader_parameter("top_c", tc)
		m.set_shader_parameter("sun_d", sd)
		m.set_shader_parameter("kilau", a * (1.0 if cuaca == "cerah" else 0.25))


func follow(cam: Camera3D, dt: float, cheer: bool, music_t: float) -> void:
	if rain.visible:
		rain.global_position = cam.global_position + Vector3(0, 8, 0) - cam.global_basis.z * 7.0
	if abu.visible:
		abu.global_position = cam.global_position - cam.global_basis.z * 12.0 + Vector3(0, 3, 0)
	if flies.visible:
		flies.global_position = cam.global_position - cam.global_basis.z * 18.0
		flies.position.y = D.ground(flies.position) + 1.6
		flies.emitting = _dawn < 0.75
	var t := Time.get_ticks_msec() * 0.001
	if crowd.size() > 0 and crowd[0].global_position.distance_squared_to(cam.global_position) < 22000.0:
		for i in crowd.size():
			var p := crowd[i]
			var j := absf(sin(t * (7.0 if cheer else 1.6) + i * 1.7))
			p.position.y = float(p.get_meta("y")) + j * (0.32 if cheer else 0.0)
			var up := 2.6 + sin(t * 11.0 + i) * 0.35 if cheer else 0.25 * sin(t * 1.3 + i)
			p.get_node("ArmL").rotation.x = lerpf(p.get_node("ArmL").rotation.x, up, minf(1.0, dt * 8.0))
			p.get_node("ArmR").rotation.x = lerpf(p.get_node("ArmR").rotation.x, up if cheer or i % 3 == 0 else 0.0, minf(1.0, dt * 8.0))
	if party and party.visible and party.global_position.distance_squared_to(cam.global_position) < 12000.0:
		for i in 6:
			var p := party.get_node("Joget%d" % i)
			p.position.y = absf(sin(music_t * TAU * 1.165 + i)) * 0.14
			p.rotation.y += sin(t * 2.3 + i * 2.0) * dt * 1.4
			p.get_node("ArmL").rotation.x = 1.6 + sin(t * 7.0 + i) * 0.9
			p.get_node("ArmR").rotation.x = 1.6 - sin(t * 7.0 + i) * 0.9


## Kilat saat hujan
func flash() -> void:
	var tw := create_tween()
	var e := sun.light_energy
	for v in [3.2, 0.8, 2.4, e]:
		tw.tween_property(sun, "light_energy", v, 0.06)


## 0 rendah, 1 sedang, 2 tinggi
func quality(q: int) -> void:
	sun.shadow_enabled = q > 0
	env.glow_enabled = q > 0
	for l in _lod:
		if is_instance_valid(l[0]):
			l[0].visibility_range_end = l[1] * [0.5, 0.8, 1.0][q]
	rain.amount = [260, 480, 700][q]
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X][q]
	vp.scaling_3d_scale = [0.7, 0.9, 1.0][q]
