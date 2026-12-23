class_name Truck
extends RigidBody3D
## Pikap. Di tuan rumah: fisika Jolt penuh. Di pemain lain: hanya gambar yang digerakkan.
## Semua angka rasa menyetir ada di sini.

signal nabrak(body: Node)
signal mendarat(lama: float)
signal hantam(dv: float, arah: Vector3)     # benturan keras: perubahan kecepatan mendatar, arah dalam koordinat pikap

const TENAGA := 9800.0          # dorongan mesin (N)
const REM := 15500.0
const KEC_MAKS := 23.0          # m/s, sekitar 83 km/jam
const MUNDUR_MAKS := 6.0
const CENGKERAM := 1.12         # cengkeraman ban
const CENGKERAM_REM_TANGAN := 0.40
const BELOK_PELAN := 0.62       # radian
const BELOK_NGEBUT := 0.15
const PEGAS := 19500.0
const REDAM := 2300.0
const PANJANG_PEGAS := 1.125
const LENGKET := 11.0           # pikap ditarik ke aspal saat melewati puncak (m/s2). Muatan dan orang tidak ikut ditarik.
const WHEELS := [Vector3(-0.98, 0.9, -2.05), Vector3(0.98, 0.9, -2.05), Vector3(-0.98, 0.9, 1.95), Vector3(0.98, 0.9, 1.95)]

var in_gas := 0.0
var in_steer := 0.0
var in_hand := false
var horn := false
var sim := true
var steer := 0.0
var speed := 0.0                # maju positif
var gf := Vector3.ZERO          # percepatan dalam koordinat pikap, dihaluskan
var slip := 0.0
var s := 0.0                    # posisi di sepanjang jalan
var lat := 0.0                  # posisi samping dari tengah jalan
var offroad := false
var braking := false
var upg: Array = []
var licin := 1.0                # 1 kering, kurang dari 1 basah
var air := 0.0
var mogok := false              # rusak: tidak bisa jalan
var condong := 0.0              # badan kernet, -1 kiri sampai 1 kanan
var angin := 0.0                # dorongan samping (m/s2), kanan positif
var siram := 0.0                # tersiram ombak, lihat Khusus.siram
var tanah := ""                 # permukaan di bawah: lumpur, pasir, air
var benam := 0.0                # 0..1 seberapa dalam roda terperosok lumpur
var terjebak := false           # harus didorong orang
var _lolos := 0.0               # baru lepas dari lumpur, sebentar tidak bisa terperosok lagi
var tali := [1.0, 1.0, 1.0]     # kencangnya tiga tali, untuk gambar
var dongkrak := 0.0             # 0..1 terangkat
var ban_lepas := 0.0
var sisi_rusak := 0             # roda yang rusak
var kap := 0.0                  # kap mesin terbuka
var asap := 0.0
var rem_panas := 0.0           # 0 dingin, 1 blong (jalan turunan)
var abai_puncak := "--tancap" in OS.get_cmdline_user_args()      # uji: sopir yang tidak ngerem di puncak
var parts: Dictionary
var wheel_y := [0.42, 0.42, 0.42, 0.42]
var lane := -1.5
var _spin := 0.0
var _pv := Vector3.ZERO
var _dust: Array[CPUParticles3D] = []
var _smoke: Array[CPUParticles3D] = []
var _eng: AudioStreamPlayer3D
var _squeal: AudioStreamPlayer3D
var _spots: Array[SpotLight3D] = []
var _extra := {}
var _walls: Array[CollisionShape3D] = []
var _gear := 0
var _macet := 0.0
var _mundur := 0.0
var _phv := Vector3.ZERO
var _imp := 0.0
var _imp_arah := Vector3.ZERO
var _imp_cd := 0.0
var _asap: CPUParticles3D
var _cipratan: CPUParticles3D
var sorot: SpotLight3D          # lampu kernet
var _sorot_cone: MeshInstance3D


func _init() -> void:
	mass = 1500.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.55, -0.1)
	collision_layer = 4
	collision_mask = 1 | 2 | 16
	can_sleep = false
	angular_damp = 0.6
	contact_monitor = true
	max_contacts_reported = 6
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6
	pm.bounce = 0.0
	physics_material_override = pm


func setup(simulate: bool) -> void:
	sim = simulate
	parts = Models.truck()
	add_child(parts.root)
	for b in [
		[Vector3(0, 0.83, 1.1), Vector3(2.34, 0.18, 3.9)],                    # lantai bak
		[Vector3(-1.2, 1.12, 1.1), Vector3(0.14, 0.5, 3.9)], [Vector3(1.2, 1.12, 1.1), Vector3(0.14, 0.5, 3.9)],
		[Vector3(0, 1.12, 3.02), Vector3(2.4, 0.5, 0.14)], [Vector3(0, 1.5, -0.92), Vector3(2.2, 1.3, 0.2)],
		[Vector3(0, 1.05, -2.05), Vector3(2.1, 0.8, 2.1)], [Vector3(0, 1.8, -1.45), Vector3(2.0, 0.75, 1.2)],
	]:
		_shape(b[0], b[1])
	for b in [[Vector3(-1.2, 1.55, 1.1), Vector3(0.12, 0.4, 3.9)], [Vector3(1.2, 1.55, 1.1), Vector3(0.12, 0.4, 3.9)], [Vector3(0, 1.55, 3.02), Vector3(2.4, 0.4, 0.12)]]:
		var c := _shape(b[0], b[1])
		c.disabled = true
		_walls.append(c)
	if not sim:
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		freeze = true
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	else:
		body_entered.connect(func(b): nabrak.emit(b))
	for x in [-0.72, 0.72]:
		var l := SpotLight3D.new()          # dipasang tinggi supaya aspal ikut terang
		l.position = Vector3(x, 2.5, -3.4)
		l.rotation = Vector3(-0.17, x * -0.10, 0)
		l.light_color = Color("ffe9b8")
		l.spot_attenuation = 0.55
		l.spot_angle_attenuation = 0.8
		l.light_specular = 0.3
		l.light_cull_mask = 1
		add_child(l)
		_spots.append(l)
		var c := MeshInstance3D.new()       # berkas cahaya
		var cm := CylinderMesh.new()
		cm.top_radius = 0.13
		cm.bottom_radius = 1.9
		cm.height = 9.0
		cm.radial_segments = 14
		cm.rings = 1
		cm.cap_top = false
		cm.cap_bottom = false
		c.mesh = cm
		c.material_override = _beam_mat()
		c.rotation = Vector3(PI / 2 - 0.07, x * -0.08, 0)
		c.position = Vector3(x * 1.05, 0.98, -3.1) + Basis.from_euler(Vector3(-0.07, x * -0.08, 0)) * Vector3(0, 0, -4.5)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
	for i in [2, 3]:
		_dust.append(_puff(Vector3(WHEELS[i].x, 0.15, WHEELS[i].z + 0.3), Color(1, 1, 1, 0.5), 26, 1.1))
		_smoke.append(_puff(Vector3(WHEELS[i].x, 0.12, WHEELS[i].z), Color(1, 1, 1, 0.62), 30, 0.9))
	_asap = _puff(Vector3(0, 1.35, -2.6), Color(1, 1, 1, 0.6), 34, 1.6)
	_asap.direction = Vector3(0, 1, 0.2)
	_asap.gravity = Vector3(0, 1.6, 0)
	_cipratan = _puff(Vector3(0, 0.25, -2.3), Color(1, 1, 1, 0.6), 46, 0.8)
	_cipratan.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_cipratan.emission_box_extents = Vector3(1.1, 0.1, 0.2)
	_cipratan.direction = Vector3(0, 1, -0.3)
	_cipratan.gravity = Vector3(0, -9, 0)
	_cipratan.initial_velocity_min = 2.0
	_cipratan.initial_velocity_max = 5.0
	sorot = SpotLight3D.new()           # lampu sorot kernet, arahnya diatur dari game
	sorot.light_color = Color("fff6dc")
	sorot.spot_angle = 17.0
	sorot.spot_attenuation = 0.25
	sorot.spot_angle_attenuation = 0.7
	sorot.light_specular = 0.2
	sorot.visible = false
	sorot.light_cull_mask = 1
	add_child(sorot)
	_sorot_cone = MeshInstance3D.new()
	var scm := CylinderMesh.new()
	scm.top_radius = 0.07
	scm.bottom_radius = 2.4
	scm.height = 11.0
	scm.radial_segments = 14
	scm.rings = 1
	scm.cap_top = false
	scm.cap_bottom = false
	_sorot_cone.mesh = scm
	_sorot_cone.material_override = _beam_mat()
	_sorot_cone.rotation.x = PI / 2
	_sorot_cone.position = Vector3(0, 0, -5.6)
	_sorot_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sorot.add_child(_sorot_cone)
	_eng = _loop("mesin", 0.3)
	_squeal = _loop("decit", 0.0)
	# perlengkapan dari toko
	var w := Node3D.new()
	var k := Kit.new()
	for y in [1.47, 1.66]:
		for x in [-1.18, 1.18]:
			k.box(Vector3(x, y, 1.1), Vector3(0.06, 0.14, 3.86), Color("b98a55"))
		k.box(Vector3(0, y, 3.0), Vector3(2.36, 0.14, 0.06), Color("b98a55"))
	for x in [-1.21, 1.21]:
		for z in [-0.7, 0.6, 1.8, 2.95]:
			k.box(Vector3(x, 1.5, z), Vector3(0.05, 0.56, 0.1), Color("8a6238"))
	k.node(w)
	_extra["bak"] = w
	var lb := Node3D.new()
	Kit.new().box(Vector3(0, 2.26, -1.95), Vector3(1.5, 0.08, 0.1), Color("2b2d33")).node(lb)
	var g := Kit.new()
	for i in 4:
		g.cyl(Vector3(-0.57 + i * 0.38, 2.38, -2.0), 0.12, 0.12, 0.09, Color.WHITE, 10, Vector3(PI / 2, 0, 0))
	g.node(lb).material_override = Kit.glow(Color("fff4d0"), 4.0)
	_extra["lampu"] = lb
	var bm := Node3D.new()              # bemper besi
	Kit.new().box(Vector3(0, 0.72, -3.32), Vector3(2.3, 0.34, 0.1), Color("6d737b")).box(Vector3(0, 1.02, -3.32), Vector3(1.7, 0.08, 0.08), Color("8d949c")).box(Vector3(-0.7, 0.88, -3.32), Vector3(0.08, 0.3, 0.08), Color("8d949c")).box(Vector3(0.7, 0.88, -3.32), Vector3(0.08, 0.3, 0.08), Color("8d949c")).node(bm)
	_extra["bemper"] = bm
	for n in [parts.root] + _extra.values():
		for q in (n as Node).find_children("*", "GeometryInstance3D", true, false):
			(q as GeometryInstance3D).layers = 2
	for n in _extra.values():
		n.visible = false
		parts.root.add_child(n)


static var _bm: ShaderMaterial


static func _beam_mat() -> ShaderMaterial:
	if _bm == null:
		_bm = ShaderMaterial.new()
		_bm.shader = Shader.new()
		_bm.shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float kuat = 1.0;
void fragment() {
	float along = pow(clamp(1.0 - UV.y * 2.0, 0.0, 1.0), 1.7);
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	ALBEDO = vec3(1.0, 0.88, 0.62);
	ALPHA = along * rim * 0.30 * kuat;
}
"""
	return _bm


func _shape(p: Vector3, size: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	c.shape = sh
	c.position = p
	add_child(c)
	return c


func apply_upgrades(u: Array) -> void:
	upg = u
	for k in _extra:
		_extra[k].visible = k in u
	for c in _walls:
		c.disabled = "bak" not in u
	D.bump_k = 0.6 if "per" in u else 1.0
	for l in _spots:
		l.spot_range = 52.0 if "lampu" in u else 34.0
		l.spot_angle = 38.0 if "lampu" in u else 33.0
	sorot.spot_range = 95.0 if "lampu" in u else 66.0


func _loop(n: String, v: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.streams[n]
	p.bus = "Efek"
	p.unit_size = 7.0
	p.volume_linear = v
	add_child(p)
	if not Sfx.senyap:
		p.play()
	return p


func _puff(p: Vector3, c: Color, n: int, life: float) -> CPUParticles3D:
	var q := CPUParticles3D.new()
	q.position = p
	q.amount = n
	q.lifetime = life
	q.emitting = false
	q.local_coords = false
	q.direction = Vector3(0, 0.6, 1)
	q.spread = 35.0
	q.gravity = Vector3(0, 0.7, 0)
	q.initial_velocity_min = 0.5
	q.initial_velocity_max = 2.0
	q.scale_amount_min = 0.5
	q.scale_amount_max = 1.2
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(1, 1.7))
	q.scale_amount_curve = cv
	var g := Gradient.new()
	g.set_color(0, c)
	g.set_color(1, Color(c, 0.0))
	q.color_ramp = g
	q.mesh = puff_mesh()
	add_child(q)
	return q


static var _pm: QuadMesh


static func puff_mesh() -> QuadMesh:
	if _pm:
		return _pm
	_pm = QuadMesh.new()
	_pm.size = Vector2(0.8, 0.8)
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.gradient = Gradient.new()
	gt.gradient.set_color(0, Color.WHITE)
	gt.gradient.set_color(1, Color(1, 1, 1, 0))
	mat.albedo_texture = gt
	_pm.material = mat
	return _pm


func place(x: Transform3D) -> void:
	global_transform = x
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_pv = Vector3.ZERO
	_phv = Vector3.ZERO
	_imp = 0.0
	gf = Vector3.ZERO
	steer = 0.0
	speed = 0.0
	air = 0.0
	lane = -1.2
	rem_panas = 0.0
	benam = 0.0
	terjebak = false
	_lolos = 0.0
	s = D.nearest(x.origin)
	reset_physics_interpolation()


func _physics_process(dt: float) -> void:
	if not sim:
		return
	var b := global_basis
	var up := b.y
	var fwd := -b.z
	s = D.nearest(global_position, s)
	lat = D.lateral(global_position, s)
	speed = linear_velocity.dot(fwd)
	var acc := b.inverse() * ((linear_velocity - _pv) / dt)
	_pv = linear_velocity
	gf = gf.lerp(acc, 1.0 - exp(-dt * 7.0))
	var k := clampf(absf(speed) / 20.0, 0.0, 1.0)
	var target := -in_steer * lerpf(BELOK_PELAN, BELOK_NGEBUT, sqrt(k))
	steer = move_toward(steer, target, dt * lerpf(2.8, 1.6, k))
	offroad = absf(lat) > 4.7 and not D.on_deck(s)
	tanah = D.permukaan(s)
	var total := mass + 230.0
	var vmax := KEC_MAKS * (1.12 if "mesin" in upg else 1.0)
	var tenaga := TENAGA * (1.24 if "mesin" in upg else 1.0)
	var grip := CENGKERAM * (1.2 if "ban" in upg else 1.0) * licin
	# kernet yang condong ke dalam tikungan menambah cengkeraman
	if absf(steer) > 0.03 and absf(speed) > 5.0:
		grip *= 1.0 + 0.10 * clampf(condong * -signf(steer), -0.5, 1.0)
	var hambat := 0.0
	match tanah:
		"lumpur":
			grip *= 0.62
			hambat = 2600.0 + 9000.0 * benam
			tenaga *= 0.0 if terjebak else 1.0 if _lolos > 0.0 else 0.80 - 0.45 * benam
			if _lolos > 0.0:
				hambat = 900.0
		"pasir":
			grip *= 0.72
			hambat = 1300.0
		"air":
			grip *= 0.66
			hambat = 1500.0 + 260.0 * absf(speed)
	_terperosok(dt)
	var seret := 0.0 if mogok else D.arus(s) * (1.0 if absf(lat) < 6.0 else 0.4)
	braking = false
	var drive := 0.0
	var brake := 0.0
	if in_gas > 0.0:
		if speed < -0.5:
			brake = REM
		else:
			drive = in_gas * tenaga * clampf(1.0 - speed / vmax, 0.0, 1.0) * (0.72 if offroad else 1.0)
	elif in_gas < 0.0:
		if speed > 0.8:
			brake = REM * -in_gas
			braking = true
		else:
			drive = in_gas * tenaga * 0.55 * clampf(1.0 + speed / MUNDUR_MAKS, 0.0, 1.0)
	else:
		brake = 700.0
	if in_hand and absf(speed) < 0.6 and in_gas == 0.0:
		brake = REM
	if mogok:
		drive = 0.0
		brake = REM
	if D.world.get("rem", false):       # menahan rem terus di turunan membuatnya panas
		rem_panas = clampf(rem_panas + (dt * 0.17 * absf(speed) / 13.0 if braking else -dt * 0.11), 0.0, 1.0)
		if braking:
			brake *= lerpf(1.0, 0.25, smoothstep(0.72, 1.0, rem_panas))
	slip = 0.0
	var grounded := 0
	var beban := 0.0
	for i in 4:
		var at: Vector3 = global_transform * WHEELS[i]
		var gy := D.wheel_ground(at, s)
		if offroad:
			gy += 0.05 * sin(at.x * 2.3) * sin(at.z * 2.9)
		if tanah == "lumpur" and absf(speed) > 0.5:
			gy += 0.045 * sin(at.x * 3.1 + s) * sin(at.z * 1.7)
		if benam > 0.0:
			gy -= benam * (0.26 if i > 1 else 0.10)
		if mogok and i == sisi_rusak:
			gy += dongkrak * 0.36
		var d := (at.y - gy) / maxf(up.y, 0.3)
		wheel_y[i] = clampf(0.9 - d + 0.42, 0.2, 0.75)
		if d > PANJANG_PEGAS or d < -0.8 or up.y < 0.3:
			continue
		grounded += 1
		var r := at - global_position
		var v := linear_velocity + angular_velocity.cross(r - b * center_of_mass)
		var comp := minf(PANJANG_PEGAS - d, 0.62)
		var n := maxf(0.0, comp * PEGAS - v.dot(up) * REDAM + (46000.0 * (comp - 0.40) if comp > 0.40 else 0.0))
		n = minf(n, 42000.0)
		beban += n
		apply_force(up * n, r)
		var wf := fwd.rotated(up, steer) if i < 2 else fwd
		var wr := wf.cross(up)
		var mu := (CENGKERAM_REM_TANGAN * licin if in_hand and i > 1 else grip) * (0.8 if offroad else 1.0)
		var vl := v.dot(wr) - (angin + seret) * 0.32       # angin, ombak, dan arus menyeret ban ke samping
		var f_lat := -vl * total * 0.25 / dt * 0.22
		var lon := v.dot(wf)
		var f_lon := drive * 0.25
		var bk := brake * 0.25 + (REM * 0.22 if in_hand and i > 1 else 0.0) + (420.0 if offroad else 0.0) + hambat * 0.25
		f_lon -= clampf(lon * total * 0.25 / dt * 0.5, -bk, bk)
		var f := Vector2(f_lat, f_lon)
		var cap := mu * maxf(n, 1500.0)
		if f.length() > cap:
			slip = maxf(slip, clampf((f.length() - cap) / cap, 0.0, 1.0) * clampf(absf(speed) / 6.0, 0.0, 1.0))
			f = f.normalized() * cap
		# gaya ban dipasang agak tinggi supaya pikap miring tapi tidak gampang terguling
		var rr := r - up * (r.dot(up) - 0.24)
		apply_force(wr * f.x + wf * f.y, rr)
	apply_central_force(-linear_velocity * absf(speed) * 0.9)
	if angin != 0.0:
		apply_central_force(b.x * angin * mass * 0.12)
	if siram != 0.0:
		apply_central_force(-linear_velocity * mass * 0.35 * absf(siram))
	# melewati puncak: pikap tetap menempel, isinya yang terlempar
	if air < 0.16 and not _bebas():
		var ringan := clampf(1.02 - beban / (mass * 9.8), 0.0, 1.0)
		apply_central_force(Vector3.DOWN * mass * LENGKET * ringan * clampf(absf(speed) / 9.0, 0.0, 1.0))
	_cek_hantam(dt)
	if grounded == 0:
		air += dt
	else:
		if air > 0.42:
			mendarat.emit(air)
		air = 0.0
	if grounded < 2:
		angular_velocity = angular_velocity.lerp(Vector3.ZERO, dt * 1.6)
	# bantu tetap tegak
	if up.y < 0.92:
		apply_torque(up.cross(Vector3.UP) * 30000.0)


## Seberapa kasar goyangan jalan sekarang: 0 halus, sekitar 5 di hutan. Mengendurkan tali dan menghentak orang.
func guncangan() -> float:
	return clampf((absf(speed) - 4.0) / 9.0, 0.0, 1.6) * D.kasar(s) * (1.8 if offroad else 1.0) * (0.6 if "per" in upg else 1.0) * float(D.world.get("guncang", 1.0))


## Lumpur: selama melaju aman, begitu pelan roda makin dalam sampai harus didorong
func _terperosok(dt: float) -> void:
	if terjebak:
		if benam <= 0.02:
			terjebak = false
			_lolos = 5.0
			benam = 0.0
		return
	if _lolos > 0.0:       # jatah lolos baru berjalan setelah sopirnya gas
		if in_gas > 0.1 or tanah != "lumpur":
			_lolos -= dt
		benam = 0.0
		return
	var v := absf(speed)
	if tanah == "lumpur" and not mogok and v < 4.4:
		benam += dt * (0.12 + 0.50 * absf(in_gas)) * (1.0 - v / 4.4)
		if benam >= 1.0:
			benam = 1.0
			terjebak = true
	else:
		benam = maxf(0.0, benam - dt * 0.8)


## Sekali dorong dari belakang. q = 0..2 seberapa pas iramanya
func didorong(q: int) -> void:
	if not terjebak:
		return
	benam = maxf(0.0, benam - [0.03, 0.085, 0.15][q])
	apply_central_impulse(-global_basis.z * mass * [0.15, 0.4, 0.8][q])
	if benam <= 0.02:
		apply_central_impulse(-global_basis.z * mass * 2.2)


## Tempat berdiri orang ke-n saat mendorong
func tempat_dorong(n: int) -> Vector3:
	var w := global_transform * Vector3([0.0, -0.75, 0.75, -0.35, 0.35, 0.0][n % 6], 0, 3.75)
	w.y = D.pijak(w, s)
	return w


## Di zona loncatan pikap boleh terbang
func _bebas() -> bool:
	for q in D.world.get("loncatan", []):
		if s > q[0] and s < q[1]:
			return true
	return false


func _cek_hantam(dt: float) -> void:
	var hv := Vector3(linear_velocity.x, 0, linear_velocity.z)
	var d := hv - _phv
	_phv = hv
	_imp_cd -= dt
	if d.length() > 0.55 and get_contact_count() > 0:
		_imp += d.length() - 0.3
		_imp_arah += d
	elif _imp > 0.0:
		if _imp > 2.2 and _imp_cd <= 0.0:
			_imp_cd = 0.8
			hantam.emit(_imp, global_basis.inverse() * _imp_arah.normalized())
		_imp = 0.0
		_imp_arah = Vector3.ZERO


## Gambar: roda, debu, suara. Dipanggil setiap frame di semua komputer.
func visuals(dt: float, malam: float) -> void:
	_bm.set_shader_parameter("kuat", malam * (1.6 if "lampu" in upg else 1.0))
	for l in _spots:
		l.light_energy = (52.0 if "lampu" in upg else 30.0) * lerpf(0.10, 1.0, malam)
	var pc := Color(0.80, 0.70, 0.56).lerp(Color(0.40, 0.41, 0.50), malam)
	var sc := Color(0.95, 0.95, 0.97).lerp(Color(0.52, 0.56, 0.68), malam)
	for q in _dust:
		q.color = Color(pc, 0.75)
	for q in _smoke:
		q.color = Color(sc, 0.8)
	_spin += speed * dt / 0.42
	for i in 4:
		var w: Node3D = parts.wheels[i]
		w.position.y = lerpf(w.position.y, wheel_y[i], 1.0 - exp(-dt * 25.0))
		w.rotation = Vector3(0, steer if i < 2 else 0.0, 0)
		w.get_child(0).rotation.x = -_spin
	_gambar_rusak(dt)
	_gambar_kabin(dt)
	_gambar_tali()
	sorot.light_energy = 24.0 * lerpf(0.0, 1.0, clampf(malam * 1.6, 0.0, 1.0))
	_sorot_cone.visible = malam > 0.25
	_asap.color = Color(0.32, 0.32, 0.36, 0.8).lerp(Color(0.8, 0.8, 0.82, 0.8), 1.0 - asap)
	_asap.emitting = asap > 0.02
	_cipratan.color = Color(0.42, 0.30, 0.20, 0.9) if tanah == "lumpur" else Color(0.75, 0.86, 0.92, 0.8)
	_cipratan.position.z = 2.5 if terjebak else -2.3
	_cipratan.direction = Vector3(0, 1, 1.2) if terjebak else Vector3(0, 1, -0.3)
	_cipratan.emitting = (terjebak and in_gas > 0.1) or (tanah in ["lumpur", "air"] or absf(siram) > 0.2) and absf(speed) > 3.0
	var v := absf(speed)
	for i in 2:
		_dust[i].emitting = v > 5.0 and licin == 1.0 and tanah != "air" and (offroad or tanah == "pasir" or D.world.get("debu", false))
		_smoke[i].emitting = (slip > 0.12 and v > 5.0) or (licin < 1.0 and v > 7.0) or rem_panas > 0.72
	for r in parts.rem:
		r.material_override = Kit.glow(Color("ff3020"), 4.0) if braking or in_hand else Kit.glow(Color("a01818"), 0.6)
	# mesin dengan perpindahan gigi
	var top := [6.0, 11.0, 16.5, 27.0]
	if v > top[_gear] and _gear < 3:
		_gear += 1
	elif _gear > 0 and v < top[_gear - 1] * 0.78:
		_gear -= 1
	var lo: float = 0.0 if _gear == 0 else top[_gear - 1] * 0.7
	var rpm := clampf((v - lo) / (top[_gear] - lo), 0.0, 1.0)
	if terjebak:
		rpm = absf(in_gas)
		_spin += absf(in_gas) * dt * 26.0
	_eng.pitch_scale = lerpf(_eng.pitch_scale, 0.72 + rpm * 0.95 + absf(in_gas) * 0.12, 1.0 - exp(-dt * 7.0))
	_eng.volume_linear = lerpf(_eng.volume_linear, 0.0 if mogok else 0.2 + absf(in_gas) * 0.16 + rpm * 0.05, 1.0 - exp(-dt * 6.0))
	_squeal.volume_linear = lerpf(_squeal.volume_linear, clampf(slip * 1.2, 0.0, 0.38) * licin * licin if v > 5.0 else 0.0, 1.0 - exp(-dt * 12.0))


var _gy := Vector2.ZERO
var _gyv := Vector2.ZERO


func _gambar_kabin(dt: float) -> void:
	parts.setir.rotation.z = steer * 4.6
	var kmh := absf(speed) * 3.6
	parts.jarum.rotation.z = deg_to_rad(215.0 - clampf(kmh / 100.0, 0.0, 1.0) * 248.0)
	parts.angka.text = "%d" % int(kmh)
	# kol goyang ikut gaya di kabin
	var tuju := Vector2(-gf.z, gf.x) * 0.055
	_gyv += ((tuju - _gy) * 130.0 - _gyv * 5.0) * minf(dt, 0.03)
	_gy = (_gy + _gyv * minf(dt, 0.03)).limit_length(0.8)
	parts.goyang.rotation = Vector3(_gy.x, 0, _gy.y)


func _gambar_rusak(dt: float) -> void:
	parts.kap.rotation.x = lerpf(parts.kap.rotation.x, kap * 1.05, 1.0 - exp(-dt * 7.0))
	var kiri := -1.0 if sisi_rusak % 2 == 0 else 1.0
	var depan := sisi_rusak < 2
	var dk: Node3D = parts.dongkrak
	dk.visible = mogok
	if mogok:
		var w := global_transform * Vector3(0.80 * kiri, 0.0, WHEELS[sisi_rusak].z + (0.92 if depan else -0.92))
		w.y = D.pijak(w, s) + 0.02
		dk.global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y - PI / 2 * kiri), w)
		dk.get_node("Tiang").position.y = dongkrak * 0.24
		wheel_y[sisi_rusak] = maxf(wheel_y[sisi_rusak] - 0.36 * dongkrak, 0.20)
	for i in 4:
		var m: Node3D = parts.wheels[i].get_child(0)
		if i == sisi_rusak and mogok:
			# 0..0.45 mur dibuka, lalu ban diganti, 0.6..1 mur dikencangkan
			m.visible = true
			if ban_lepas > 0.45 and ban_lepas < 0.62:
				m.position = Vector3(kiri * 1.0, -0.40, 0.4)
				m.rotation = Vector3(0, 0, PI / 2)
			else:
				m.position = Vector3(kiri * 0.10 * (1.0 - absf(ban_lepas - 0.5) * 2.0), 0, 0)
				m.rotation = Vector3(ban_lepas * 9.0, 0, 0.16 * (1.0 - ban_lepas) * kiri)
		elif m.position != Vector3.ZERO or m.rotation.z != 0.0:
			m.position = Vector3.ZERO
			m.rotation = Vector3(m.rotation.x, 0, 0)


## Tali melengkung di atas muatan; kendur = naik turun dan memerah
func _gambar_tali() -> void:
	var ms := Time.get_ticks_msec() * 0.001
	for i in 3:
		var t: float = clampf(tali[i], 0.0, 1.0)
		var kendur := 1.0 - t
		var tl: Dictionary = parts.tali[i]
		tl.mat.albedo_color = Color("d8402c").lerp(Color("e8bc6a"), clampf(t * 1.6, 0.0, 1.0))
		var prev := Vector3.ZERO
		for j in 10:
			var x := -1.22 + j * 2.44 / 9.0
			var u := x / 1.22
			var y := 1.33 + (0.60 - 0.10 * i) * pow(maxf(0.0, 1.0 - u * u), 0.42)
			y += kendur * (0.20 * sin(ms * (5.0 + i) + x * 3.2) * (1.0 - u * u) + 0.05 * (1.0 - u * u))
			var z: float = D.TALI_Z[i] + kendur * 0.16 * sin(ms * 3.3 + x * 2.0 + i) * (1.0 - u * u)
			var p := Vector3(x, y, z)
			if j > 0:
				var d := p - prev
				var l := d.length()
				var up := d / l
				var side := up.cross(Vector3.BACK).normalized()
				(tl.ruas[j - 1] as MeshInstance3D).transform = Transform3D(Basis(side, d, side.cross(up)), (p + prev) * 0.5)
			prev = p


## Supir otomatis (Asep). obs: daftar [s, samping, kecepatan searah, setengah lebar]
func autopilot(skill: float, obs: Array) -> Vector2:
	var v := maxf(speed, 0.0)
	var base := D.jalur(s)
	var best := base
	var bc := INF
	var block := INF
	var block_v := 0.0
	var lubang := INF
	for c in [base, base - 0.8, base + 0.8, 0.0, 1.5, 2.3, -2.4]:
		var cost := absf(c - base) * 0.35 + absf(c - lane) * 0.15
		var cb := INF
		var cv := 0.0
		var cl := INF
		for o in obs:
			var ds: float = o[0] - s
			var rel: float = v - float(o[2])
			var reach := 12.0 + rel * (3.6 if o[2] < -1.0 else 2.4)
			if ds < -4.5 or ds > maxf(reach, 14.0):
				continue
			if absf(c - o[1]) < 1.45 + float(o[3]):
				if o[3] < 0.0:       # lubang: hindari kalau bisa, kalau tidak lewati pelan
					cost += 2.0 + 14.0 / maxf(ds, 2.0)
					cl = minf(cl, ds)
					continue
				cost += 6.0 + 60.0 / maxf(ds, 2.0)
				if ds < cb:
					cb = ds
					cv = o[2]
		if cost < bc:
			bc = cost
			best = c
			block = cb
			block_v = cv
			lubang = cl
	lane = move_toward(lane, best, get_physics_process_delta_time() * (1.6 + v * 0.12))
	var look := 6.0 + v * 0.55
	var l := global_transform.affine_inverse() * D.side_pos(s + look, lane)
	var st := clampf(atan2(l.x, -l.z) * 2.6, -1.0, 1.0)
	var vm := 20.0 * skill
	var alat := 5.4 * skill * skill * licin * licin
	var i0 := int(s / D.step)
	for k in 30:
		var i := mini(i0 + k, D.curv.size() - 1)
		var cu := absf(D.curv[i])
		if cu > 0.004:
			var vk := sqrt(alat / cu)
			vm = minf(vm, sqrt(vk * vk + 2.0 * 4.2 * licin * maxf(0.0, k * D.step - 4.0)))
		var cr := D.cres[i]
		if cr > 0.012 and not abai_puncak:          # pelan di puncak supaya muatan tidak terbang
			var vk := sqrt(7.4 * skill * skill / cr)
			vm = minf(vm, sqrt(vk * vk + 2.0 * 4.2 * licin * maxf(0.0, k * D.step - 3.0)))
	for b in D.world.bumps:
		var ds: float = b - s
		if ds > -3.0 and ds < 40.0:
			vm = minf(vm, sqrt(30.0 + 2.0 * 4.0 * maxf(0.0, ds - 3.0)))
	for q in D.decks:
		if s > q[0] - 30.0 and s < q[1] and (q.size() < 3 or q[2] == "kayu"):
			vm = minf(vm, 11.0)
	for q in D.world.get("lompat", []):     # celah: harus kencang
		if s > q[0] and s < q[1]:
			vm = maxf(vm, q[2])
	if lubang < INF:
		vm = minf(vm, sqrt(64.0 + 2.0 * 4.0 * maxf(0.0, lubang - 3.0)))
	if block < INF:
		var gap := maxf(0.0, block - 8.0)
		vm = minf(vm, maxf(block_v, 0.0) + sqrt(2.0 * 4.5 * licin * gap))
	var remain := D.s_market - s
	vm = minf(vm, sqrt(maxf(remain, 0.0) * 5.0 * licin))
	if remain < 1.5:
		_macet = 0.0
		return Vector2(-1.0 if v > 0.6 else 0.0, st)
	# tersangkut: mundur sebentar dengan setir berlawanan
	var dt := get_physics_process_delta_time()
	if terjebak or _lolos > 0.0:
		_macet = 0.0
		return Vector2(1.0, st)
	if _mundur > 0.0:
		_mundur -= dt
		return Vector2(-1.0, -signf(st) if absf(st) > 0.15 else 0.0)
	_macet = _macet + dt if absf(speed) < 0.7 and vm > 2.0 else 0.0
	if _macet > 1.3:
		_macet = 0.0
		_mundur = 2.3
	return Vector2(clampf((vm - v) * 0.8, -1.0, 1.0), st)


## Tangan sopir hanya digambar untuk pemain yang sedang menyetir
func dari_kabin(on: bool, warna: Color) -> void:
	parts.tangan.visible = on
	if on and parts.tangan.get_meta("w", Color.BLACK) != warna:
		parts.tangan.set_meta("w", warna)
		for i in 2:
			(parts.tangan.get_node("T%d" % i) as MeshInstance3D).mesh = Models.lengan_sopir(warna, i == 0)
