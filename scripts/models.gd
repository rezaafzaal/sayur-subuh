class_name Models
extends RefCounted
## Semua bentuk di game, dirakit dari kode.

const KULIT := Color("c98a5b")
const RAMBUT := Color("2a2230")
const KAYU := Color("9a6a3c")


static func cargo_mesh(t: String) -> ArrayMesh:
	return Kit.cached("c_" + t, func():
		var k := Kit.new()
		match t:
			"karung":
				k.ball(Vector3.ZERO, Vector3(0.36, 0.25, 0.34), Color("d9c08c"), 12)
				k.box(Vector3(0, 0.0, 0), Vector3(0.58, 0.34, 0.54), Color("cfb47c"))
				k.box(Vector3(0, 0.0, 0.275), Vector3(0.36, 0.2, 0.01), Color("b5503a"))
				k.cyl(Vector3(0.36, 0.05, 0), 0.05, 0.09, 0.14, Color("b89a62"), 6, Vector3(0, 0, -PI / 2))
			"tomat":
				for y in [-0.15, 0.0, 0.15]:
					for z in [-0.23, 0.23]:
						k.box(Vector3(0, y, z), Vector3(0.68, 0.1, 0.03), KAYU)
					for x in [-0.33, 0.33]:
						k.box(Vector3(x, y, 0), Vector3(0.03, 0.1, 0.46), KAYU.darkened(0.12))
				k.box(Vector3(0, -0.19, 0), Vector3(0.66, 0.03, 0.46), KAYU.darkened(0.25))
				for ix in 4:
					for iz in 3:
						k.ball(Vector3(-0.24 + ix * 0.16, 0.13 + 0.03 * ((ix + iz) % 2), -0.14 + iz * 0.14), Vector3(0.085, 0.075, 0.085), Color("e23b2e") if (ix * iz) % 3 else Color("f0613a"), 7)
			"telur":
				k.box(Vector3(0, -0.1, 0), Vector3(0.6, 0.1, 0.5), Color("6f9fc4"))
				k.box(Vector3(0, -0.02, 0), Vector3(0.62, 0.06, 0.52), Color("8fb8d8"))
				for ix in 5:
					for iz in 4:
						k.ball(Vector3(-0.23 + ix * 0.115, 0.055, -0.17 + iz * 0.113), Vector3(0.05, 0.066, 0.05), Color("f7ead6") if (ix + iz) % 3 else Color("dfa878"), 7)
			"semangka":
				k.ball(Vector3.ZERO, Vector3(0.28, 0.26, 0.28), Color("2f8a3c"), 14)
				for i in 6:
					var m := SphereMesh.new()
					m.radius = 0.284
					m.height = 0.532
					m.radial_segments = 16
					m.rings = 8
					k.add(m, Kit.xf(Vector3.ZERO, Vector3(0, i * PI / 6, 0), Vector3(0.14, 1.0, 1.0)), Color("175c28"))
				k.cyl(Vector3(0, 0.29, 0), 0.015, 0.03, 0.08, Color("6b7a35"), 5)
			"kol":
				k.ball(Vector3.ZERO, Vector3(0.21, 0.19, 0.21), Color("a9d878"), 10)
				for i in 5:
					var a := i * TAU / 5
					k.ball(Vector3(cos(a) * 0.09, -0.04, sin(a) * 0.09), Vector3(0.15, 0.15, 0.15), Color("7dbb52") if i % 2 else Color("8fca62"), 7)
		return k.mesh())


static func cargo_shape(t: String) -> Shape3D:
	match t:
		"karung":
			var b := BoxShape3D.new(); b.size = Vector3(0.66, 0.42, 0.6); return b
		"tomat":
			var b := BoxShape3D.new(); b.size = Vector3(0.7, 0.42, 0.5); return b
		"telur":
			var b := BoxShape3D.new(); b.size = Vector3(0.62, 0.3, 0.52); return b
		"semangka":
			var s := SphereShape3D.new(); s.radius = 0.275; return s
	var s := SphereShape3D.new(); s.radius = 0.21; return s


## Pikap. Mengembalikan bagian-bagian yang bergerak: roda, kap, setir, jarum, tali, dongkrak, ...
static func truck() -> Dictionary:
	var root := Node3D.new()
	var cat := Color("2f9e8f")
	var krem := Color("f3e3bd")
	var hitam := Color("2b2d33")
	var besi := Color("8d949c")
	var k := Kit.new()
	k.box(Vector3(0, 0.62, 0.05), Vector3(1.5, 0.2, 5.7), hitam)
	# moncong: sisi dan depan; tutupnya terpisah supaya bisa dibuka
	for x in [-1.0, 1.0]:
		k.box(Vector3(x, 0.98, -2.55), Vector3(0.1, 0.62, 1.0), cat)
	k.box(Vector3(0, 0.98, -3.02), Vector3(2.1, 0.62, 0.06), cat)
	k.box(Vector3(0, 0.75, -2.55), Vector3(1.9, 0.12, 0.95), hitam)
	# mesin
	k.box(Vector3(0, 0.98, -2.5), Vector3(0.7, 0.42, 0.66), Color("5b6068"))
	k.box(Vector3(0, 1.2, -2.5), Vector3(0.5, 0.08, 0.5), Color("b5452f"))
	k.cyl(Vector3(-0.55, 1.02, -2.45), 0.13, 0.13, 0.32, Color("3a3d44"), 8)
	k.box(Vector3(0.6, 1.0, -2.4), Vector3(0.34, 0.3, 0.26), Color("2a2a30"))
	k.cyl(Vector3(0, 1.0, -2.88), 0.24, 0.24, 0.06, Color("3a3d44"), 10, Vector3(PI / 2, 0, 0))
	# kabin
	k.box(Vector3(0, 0.98, -1.5), Vector3(2.16, 0.66, 1.2), cat)
	k.box(Vector3(0, 0.86, -1.95), Vector3(2.18, 0.14, 2.2), krem)
	k.box(Vector3(0, 2.14, -1.42), Vector3(2.02, 0.09, 1.32), krem)
	for x in [-0.95, 0.95]:
		k.box(Vector3(x, 1.7, -0.86), Vector3(0.12, 0.84, 0.12), cat)
		k.box(Vector3(x, 1.7, -2.03), Vector3(0.08, 0.9, 0.08), cat, Vector3(0.18, 0, 0))
		k.box(Vector3(x * 1.2, 1.45, -1.98), Vector3(0.22, 0.2, 0.05), hitam)
		k.box(Vector3(x * 0.97, 0.52, -2.05), Vector3(0.34, 0.12, 1.1), hitam)
		k.box(Vector3(x * 1.16, 0.98, -1.3), Vector3(0.03, 0.05, 0.2), besi)
		# pijakan dan gagang kernet
		k.box(Vector3(x * 1.3, 0.56, -1.12), Vector3(0.36, 0.05, 0.95), besi)
		for z in [-1.5, -0.74]:
			k.box(Vector3(x * 1.2, 0.66, z), Vector3(0.12, 0.2, 0.05), hitam)
		k.cyl(Vector3(x * 1.13, 1.72, -0.93), 0.025, 0.025, 0.62, besi, 6)
	k.box(Vector3(0, 0.62, -3.1), Vector3(2.16, 0.24, 0.14), besi)
	k.box(Vector3(0, 0.98, -3.06), Vector3(1.1, 0.26, 0.05), hitam)
	for i in 4:
		k.box(Vector3(0, 0.89 + i * 0.06, -3.095), Vector3(1.02, 0.02, 0.02), besi)
	k.box(Vector3(0, 0.62, -3.18), Vector3(0.5, 0.13, 0.02), Color.WHITE)
	# isi kabin: jok, dasbor, tiang setir
	var jok := Color("6b3f2c")
	k.box(Vector3(0, 1.0, -1.3), Vector3(1.8, 0.24, 0.62), jok)
	k.box(Vector3(0, 1.36, -0.97), Vector3(1.8, 0.62, 0.12), jok, Vector3(-0.1, 0, 0))
	var das := Color("33302f")
	k.box(Vector3(0, 1.30, -1.93), Vector3(1.88, 0.32, 0.30), das)
	k.box(Vector3(0, 1.46, -1.95), Vector3(1.9, 0.04, 0.36), das.lightened(0.10))
	k.box(Vector3(0.45, 1.525, -1.93), Vector3(0.52, 0.13, 0.12), das.lightened(0.05), Vector3(-0.35, 0, 0))
	k.box(Vector3(-0.12, 1.33, -1.77), Vector3(0.42, 0.14, 0.03), Color("4a4644"))
	k.box(Vector3(-0.12, 1.36, -1.752), Vector3(0.24, 0.05, 0.01), Color("8fd06a"))
	for x in [-0.28, 0.04]:
		k.cyl(Vector3(x, 1.30, -1.75), 0.025, 0.025, 0.03, besi, 8, Vector3(PI / 2, 0, 0))
	k.box(Vector3(-0.62, 1.28, -1.77), Vector3(0.46, 0.2, 0.02), das.lightened(0.06))
	k.box(Vector3(-0.62, 1.34, -1.755), Vector3(0.1, 0.02, 0.02), besi)
	k.cyl(Vector3(0.45, 1.36, -1.80), 0.03, 0.03, 0.3, hitam, 6, Vector3(1.05, 0, 0))
	for x in [-0.98, 0.98]:
		k.box(Vector3(x, 1.36, -1.42), Vector3(0.05, 0.12, 1.1), krem.darkened(0.15))
	k.box(Vector3(0.45, 2.04, -1.98), Vector3(0.7, 0.12, 0.03), krem.darkened(0.2), Vector3(0.5, 0, 0))
	k.box(Vector3(-0.02, 1.99, -1.92), Vector3(0.34, 0.1, 0.03), hitam)
	# papan belakang kabin: sopir tidak bisa melihat bak
	for i in 5:
		k.box(Vector3(-0.72 + i * 0.36, 1.74, -0.865), Vector3(0.345, 0.74, 0.05), KAYU.lightened(0.05 * (i % 2)))
	k.box(Vector3(0, 1.74, -0.83), Vector3(1.8, 0.07, 0.03), KAYU.darkened(0.2))
	# bak
	k.box(Vector3(0, 0.86, 1.1), Vector3(2.34, 0.12, 3.86), KAYU.darkened(0.15))
	for i in 7:
		k.box(Vector3(-0.96 + i * 0.32, 0.921, 1.1), Vector3(0.28, 0.01, 3.7), KAYU.lightened(0.04 * (i % 2)))
	for x in [-1.18, 1.18]:
		k.box(Vector3(x, 1.12, 1.1), Vector3(0.07, 0.42, 3.86), cat)
		k.box(Vector3(x, 1.35, 1.1), Vector3(0.12, 0.05, 3.9), krem)
		for z in [-0.7, 0.6, 1.8, 2.95]:
			k.box(Vector3(x * 1.03, 1.12, z), Vector3(0.05, 0.42, 0.09), krem)
		for z in D.TALI_Z:
			k.cyl(Vector3(x * 1.06, 1.3, z), 0.035, 0.035, 0.1, besi, 6, Vector3(0, 0, PI / 2))
	k.box(Vector3(0, 1.12, -0.8), Vector3(2.3, 0.42, 0.07), cat)
	k.box(Vector3(0, 1.12, 3.0), Vector3(2.3, 0.42, 0.07), cat)
	k.box(Vector3(0, 1.12, 3.04), Vector3(1.7, 0.24, 0.01), krem)
	# palang pegangan
	for x in [-1.05, 1.05]:
		k.cyl(Vector3(x, 1.75, -0.74), 0.035, 0.035, 0.85, besi, 6)
	k.cyl(Vector3(0, 2.18, -0.74), 0.035, 0.035, 2.14, besi, 6, Vector3(0, 0, PI / 2))
	k.node(root)
	_teks(root, "DEMI SAYUR", 72, 0.0036, Color("b5342a"), Vector3(0, 1.12, 3.055), 0.0)
	_teks(root, "UTAMAKAN SAYUR", 64, 0.0030, Color("fff0c0"), Vector3(0, 1.84, -0.80), 0.0).outline_size = 10
	_teks(root, "N 0500 YUR", 32, 0.0025, Color.BLACK, Vector3(0, 0.62, -3.195), PI)
	# kap mesin, engsel di dekat kaca
	var kap := Node3D.new()
	kap.position = Vector3(0, 1.31, -2.07)
	Kit.new().box(Vector3(0, 0.0, -0.49), Vector3(2.02, 0.06, 0.98), cat.lightened(0.10)).box(Vector3(0, 0.035, -0.5), Vector3(0.5, 0.03, 0.7), cat).node(kap)
	root.add_child(kap)
	var kaca := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(1.8, 0.72, 0.02)
	kaca.mesh = km
	var kmat := StandardMaterial3D.new()
	kmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	kmat.albedo_color = Color(0.65, 0.85, 0.95, 0.12)
	kmat.roughness = 0.1
	kaca.material_override = kmat
	kaca.position = Vector3(0, 1.7, -2.03)
	kaca.rotation.x = 0.18
	kaca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(kaca)
	# setir
	var setir := Node3D.new()
	setir.position = Vector3(0.45, 1.47, -1.70)
	setir.rotation.x = -0.50
	var putar := Node3D.new()
	setir.add_child(putar)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.175
	tm.outer_radius = 0.205
	tm.rings = 28
	tm.ring_segments = 8
	ring.mesh = tm
	ring.rotation.x = PI / 2
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color("1f1d1e")
	rm.roughness = 0.5
	ring.material_override = rm
	putar.add_child(ring)
	Kit.new().box(Vector3.ZERO, Vector3(0.36, 0.035, 0.02), Color("3a3738")).box(Vector3(0, -0.09, 0), Vector3(0.035, 0.18, 0.02), Color("3a3738")).cyl(Vector3(0, 0, 0.012), 0.055, 0.06, 0.03, Color("b5452f"), 12, Vector3(PI / 2, 0, 0)).node(putar)
	root.add_child(setir)
	# spidometer: lingkaran, angka, jarum; jam digital
	var ins := Node3D.new()
	ins.position = Vector3(0.45, 1.535, -1.862)
	ins.rotation.x = -0.35
	root.add_child(ins)
	var ik := Kit.new()
	ik.cyl(Vector3(-0.085, 0, 0), 0.062, 0.062, 0.01, Color("f4ecd8"), 20, Vector3(PI / 2, 0, 0))
	ik.cyl(Vector3(-0.085, 0, 0.001), 0.056, 0.056, 0.01, Color("1c2230"), 20, Vector3(PI / 2, 0, 0))
	for i in 9:
		var a := deg_to_rad(215.0 - i * 31.0)
		ik.box(Vector3(-0.085 + cos(a) * 0.048, sin(a) * 0.048, 0.007), Vector3(0.012, 0.004, 0.002), Color("ffd98a") if i < 7 else Color("ff5a3a"), Vector3(0, 0, a))
	ik.box(Vector3(0.062, 0, 0.002), Vector3(0.142, 0.058, 0.008), Color("10151f"))
	ik.node(ins)
	var jarum := Node3D.new()
	jarum.position = Vector3(-0.085, 0, 0.010)
	Kit.new().box(Vector3(0.018, 0, 0), Vector3(0.05, 0.005, 0.002), Color("ff4a2a")).node(jarum).material_override = Kit.glow(Color("ff4a2a"), 1.2)
	ins.add_child(jarum)
	var angka := _teks(ins, "0", 44, 0.00085, Color("ffe2a0"), Vector3(-0.085, -0.034, 0.012), 0.0)
	var jam := _teks(ins, "04:00", 64, 0.00078, Color("7dff9a"), Vector3(0.062, 0, 0.010), 0.0)
	for l in [angka, jam]:
		l.shaded = false
	# kol goyang di dasbor
	var goyang := Node3D.new()
	goyang.position = Vector3(-0.08, 1.48, -1.96)
	Kit.new().cyl(Vector3(0, 0.015, 0), 0.05, 0.06, 0.03, Color("b5452f"), 10).cyl(Vector3(0, 0.05, 0), 0.008, 0.008, 0.06, besi, 5).node(goyang)
	var kep := Node3D.new()
	kep.position.y = 0.05
	var kk := Kit.new()
	kk.ball(Vector3(0, 0.075, 0), Vector3(0.062, 0.058, 0.062), Color("a9d878"), 10)
	for i in 5:
		var a := i * TAU / 5
		kk.ball(Vector3(cos(a) * 0.028, 0.062, sin(a) * 0.028), Vector3(0.044, 0.044, 0.044), Color("7dbb52") if i % 2 else Color("8fca62"), 7)
	for x in [-0.022, 0.022]:
		kk.ball(Vector3(x, 0.085, 0.058), Vector3(0.009, 0.012, 0.006), Color("201820"), 6)
	kk.ball(Vector3(0, 0.066, 0.064), Vector3(0.014, 0.006, 0.005), Color("7a3b30"), 6)
	kk.node(kep)
	goyang.add_child(kep)
	root.add_child(goyang)
	# tangan sopir, hanya tampak dari dalam kabin
	var tangan := Node3D.new()
	tangan.visible = false
	setir.add_child(tangan)
	for l in 2:
		var hs := MeshInstance3D.new()
		hs.name = "T%d" % l
		tangan.add_child(hs)
	for x in [-0.78, 0.78]:
		var l := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 0.15; lm.bottom_radius = 0.15; lm.height = 0.05
		l.mesh = lm
		l.material_override = Kit.glow(Color("fff2c4"), 3.0)
		l.rotation.x = PI / 2
		l.position = Vector3(x, 0.98, -3.07)
		root.add_child(l)
	var rem: Array[MeshInstance3D] = []
	for x in [-1.0, 1.0]:
		var l := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.2, 0.14, 0.03)
		l.mesh = lm
		l.material_override = Kit.glow(Color("a01818"), 0.6)
		l.position = Vector3(x, 0.72, 3.02)
		root.add_child(l)
		rem.append(l)
	var wheels: Array[Node3D] = []
	for p in [Vector3(-0.98, 0.42, -2.05), Vector3(0.98, 0.42, -2.05), Vector3(-0.98, 0.42, 1.95), Vector3(0.98, 0.42, 1.95)]:
		var piv := Node3D.new()
		piv.position = p
		var mi := MeshInstance3D.new()
		mi.mesh = roda()
		piv.add_child(mi)
		root.add_child(piv)
		wheels.append(piv)
	# tali pengikat: tiap tali 9 ruas
	var tali := []
	var ruas: ArrayMesh = Kit.cached("ruas_tali", func(): return Kit.new().cyl(Vector3.ZERO, 0.026, 0.026, 1.0, Color.WHITE, 6).mesh())
	for i in 3:
		var arr := []
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("e0b060")
		mt.roughness = 0.9
		for j in 9:
			var r := MeshInstance3D.new()
			r.mesh = ruas
			r.material_override = mt
			r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(r)
			arr.append(r)
		tali.append({"ruas": arr, "mat": mt})
	# dongkrak
	var dk := Node3D.new()
	dk.visible = false
	Kit.new().box(Vector3(0, 0.04, 0), Vector3(0.34, 0.07, 0.26), Color("c03a2c")).cyl(Vector3(0, 0.2, 0), 0.06, 0.08, 0.3, Color("c03a2c"), 8).node(dk)
	var tiang := Node3D.new()
	tiang.name = "Tiang"
	Kit.new().cyl(Vector3(0, 0.18, 0), 0.035, 0.035, 0.36, besi, 8).box(Vector3(0, 0.37, 0), Vector3(0.14, 0.03, 0.14), besi).node(tiang)
	dk.add_child(tiang)
	var gagang := Node3D.new()
	gagang.name = "Gagang"
	gagang.position = Vector3(0, 0.16, 0)
	Kit.new().cyl(Vector3(0, 0, -0.42), 0.02, 0.02, 0.8, besi.darkened(0.2), 6, Vector3(PI / 2, 0, 0)).node(gagang)
	dk.add_child(gagang)
	root.add_child(dk)
	return {"root": root, "wheels": wheels, "rem": rem, "kap": kap, "setir": putar, "jarum": jarum, "angka": angka, "jam": jam, "goyang": kep, "tangan": tangan, "tali": tali, "dongkrak": dk, "kaca": kaca}


static func _teks(p: Node3D, t: String, size: int, px: float, c: Color, pos: Vector3, ry: float) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	l.font_size = size
	l.pixel_size = px
	l.modulate = c
	l.outline_size = 0
	l.position = pos
	l.rotation.y = ry
	p.add_child(l)
	return l


static func roda() -> ArrayMesh:
	return Kit.cached("wheel", func():
		var w := Kit.new()
		w.cyl(Vector3.ZERO, 0.42, 0.42, 0.28, Color("222226"), 14, Vector3(0, 0, PI / 2))
		w.cyl(Vector3.ZERO, 0.22, 0.22, 0.3, Color("d8d2c0"), 8, Vector3(0, 0, PI / 2))
		w.box(Vector3.ZERO, Vector3(0.31, 0.3, 0.06), Color("8d949c"))
		return w.mesh())


## Lengan sopir untuk pandangan orang pertama; dipasang ke setir
static func lengan_sopir(warna: Color, kiri: bool) -> ArrayMesh:
	var k := Kit.new()
	var sx := -1.0 if kiri else 1.0
	k.ball(Vector3(0.185 * sx, 0.05, 0.02), Vector3(0.045, 0.05, 0.04), KULIT, 8)
	k.ball(Vector3(0.17 * sx, 0.075, 0.045), Vector3(0.018, 0.03, 0.02), KULIT.lightened(0.05), 6)
	k.cyl(Vector3(0.235 * sx, -0.075, 0.13), 0.036, 0.045, 0.28, KULIT, 8, Vector3(0.75, 0, 0.32 * sx))
	k.cyl(Vector3(0.30 * sx, -0.21, 0.27), 0.062, 0.07, 0.24, warna, 8, Vector3(0.75, 0, 0.32 * sx))
	return k.mesh()


## Orang. gaya 0 caping + sarung, 1 topi + ransel, 2 handuk, 3 kupluk; 4-7 warga (6 = ibu berkerudung)
static func person(warna: Color, gaya := 0) -> Node3D:
	var root := Node3D.new()
	var b := Kit.new()
	var ibu := gaya == 6
	var celana: Color = [Color("3b4a6b"), Color("4a4038"), Color("3d5a56"), Color("44405e")][gaya % 4]
	b.oval(Vector3(0, 0.97, 0), 0.195, 0.23, 0.48, 0.70, warna)
	b.ball(Vector3(0, 1.2, 0), Vector3(0.225, 0.085, 0.155), warna, 12)
	b.cyl(Vector3(0, 1.27, 0), 0.07, 0.08, 0.1, KULIT, 8)
	# kepala
	b.ball(Vector3(0, 1.47, 0), Vector3(0.215, 0.215, 0.205), KULIT, 14)
	for x in [-1.0, 1.0]:
		b.ball(Vector3(0.21 * x, 1.46, 0.01), Vector3(0.035, 0.05, 0.04), KULIT.darkened(0.06), 6)
		b.ball(Vector3(0.082 * x, 1.49, -0.186), Vector3(0.029, 0.039, 0.022), Color("201820"), 8)
		b.ball(Vector3(0.082 * x - 0.008, 1.503, -0.204), Vector3(0.009, 0.011, 0.007), Color.WHITE, 5)
		b.box(Vector3(0.084 * x, 1.553, -0.178), Vector3(0.07, 0.014, 0.02), RAMBUT, Vector3(0, 0, 0.10 * x))
		b.ball(Vector3(0.125 * x, 1.42, -0.158), Vector3(0.032, 0.02, 0.018), Color("d98a72"), 6)
	b.ball(Vector3(0, 1.44, -0.205), Vector3(0.032, 0.028, 0.03), KULIT.darkened(0.08), 6)
	for q in [[-0.042, 1.391], [-0.022, 1.380], [0.0, 1.376], [0.022, 1.380], [0.042, 1.391]]:      # senyum
		b.ball(Vector3(q[0], q[1], -0.186 + absf(q[0]) * 0.18), Vector3(0.016, 0.0115, 0.014), Color("7a3b30"), 6)
	if ibu:
		var kain := warna.lightened(0.35)
		b.ball(Vector3(0, 1.5, 0.035), Vector3(0.245, 0.245, 0.225), kain, 14)
		b.oval(Vector3(0, 1.21, 0.01), 0.13, 0.29, 0.26, 0.78, kain, 14)
		b.oval(Vector3(0, 0.41, 0), 0.215, 0.30, 0.76, 0.78, celana.lightened(0.12), 14)
		b.oval(Vector3(0, 0.12, 0), 0.292, 0.303, 0.07, 0.78, kain, 14)
	else:
		b.oval(Vector3(0, 0.72, 0), 0.232, 0.222, 0.13, 0.70, celana)
		b.oval(Vector3(0, 0.79, 0), 0.236, 0.236, 0.035, 0.71, Color("2a2320"))
		match gaya % 4:
			0:  # caping dan sarung selempang
				b.cyl(Vector3(0, 1.74, 0), 0.015, 0.46, 0.25, Color("e6c878"), 16)
				b.cyl(Vector3(0, 1.665, 0), 0.232, 0.30, 0.02, Color("b98f42"), 16)
				b.cyl(Vector3(0, 1.612, 0), 0.462, 0.455, 0.016, Color("c9a550"), 16)
				for i in 5:
					var u := (i - 2) * 0.115
					b.box(Vector3(u * 0.72, 1.0 + u, 0), Vector3(0.115, 0.12, 0.345), Color("7a2f3a") if i % 2 else Color("e8d9b0"), Vector3(0, 0, -0.62))
				b.ball(Vector3(0.18, 0.78, 0.09), Vector3(0.09, 0.10, 0.08), Color("7a2f3a"), 8)
			1:  # topi terbalik dan ransel
				b.ball(Vector3(0, 1.585, 0.012), Vector3(0.226, 0.155, 0.222), warna.darkened(0.3), 12)
				b.oval(Vector3(0, 1.57, 0.20), 0.12, 0.13, 0.025, 1.1, warna.darkened(0.4))
				b.ball(Vector3(0, 1.738, 0.012), Vector3(0.025, 0.015, 0.025), Color.WHITE, 6)
				b.oval(Vector3(0, 1.0, 0.0), 0.2085, 0.2185, 0.09, 0.71, Color("f4f1e6"))
				b.box(Vector3(0, 1.0, 0.215), Vector3(0.30, 0.36, 0.15), Color("d98a35"))
				b.box(Vector3(0, 0.93, 0.30), Vector3(0.22, 0.17, 0.05), Color("b56a22"))
				b.box(Vector3(0, 1.17, 0.215), Vector3(0.32, 0.05, 0.17), Color("b56a22"))
				for x in [-0.11, 0.11]:
					b.box(Vector3(x, 1.06, -0.005), Vector3(0.045, 0.32, 0.325), Color("b56a22"))
			2:  # rambut dan handuk leher
				b.ball(Vector3(0, 1.55, 0.03), Vector3(0.228, 0.19, 0.222), RAMBUT, 12)
				for i in 4:
					b.cyl(Vector3(-0.09 + i * 0.06, 1.70, -0.08), 0.0, 0.05, 0.12, RAMBUT, 5, Vector3(-0.7, 0, 0.3 - i * 0.2))
				b.oval(Vector3(0, 1.245, 0), 0.15, 0.185, 0.09, 0.85, Color("f7f3e8"))
				for x in [-0.115, 0.115]:
					b.box(Vector3(x, 1.05, -0.165), Vector3(0.1, 0.34, 0.03), Color("f7f3e8"))
					b.box(Vector3(x, 0.92, -0.17), Vector3(0.102, 0.03, 0.032), Color("3f8fd0"))
				b.box(Vector3(0, 1.12, 0.155), Vector3(0.30, 0.17, 0.03), Color("f7f3e8"), Vector3(0.12, 0, 0))
				b.box(Vector3(0, 1.06, 0.168), Vector3(0.302, 0.03, 0.03), Color("3f8fd0"), Vector3(0.12, 0, 0))
			3:  # kupluk dan jaket bertudung
				var kup := Color("f2f2f2") if gaya < 4 else warna.lightened(0.35)
				b.ball(Vector3(0, 1.595, 0.012), Vector3(0.222, 0.185, 0.216), kup, 12)
				b.oval(Vector3(0, 1.602, 0.008), 0.217, 0.226, 0.07, 0.96, warna.darkened(0.15), 14)
				b.ball(Vector3(0, 1.80, 0.012), Vector3(0.062, 0.06, 0.062), warna, 8)
				b.ball(Vector3(0, 1.23, 0.135), Vector3(0.17, 0.11, 0.10), warna.darkened(0.15), 10)
				b.box(Vector3(0, 0.98, -0.155), Vector3(0.022, 0.44, 0.012), Color("e8e4d8"))
				b.oval(Vector3(0, 0.765, 0), 0.238, 0.24, 0.05, 0.72, warna.darkened(0.25))
	b.node(root)
	for sx in [-1, 1]:
		var a := Node3D.new()
		a.name = "ArmL" if sx < 0 else "ArmR"
		a.position = Vector3(0.265 * sx, 1.18, 0)
		var lengan := Kit.new().ball(Vector3(0, -0.01, 0), Vector3(0.085, 0.08, 0.085), warna.darkened(0.05), 8)
		lengan.cyl(Vector3(0, -0.14, 0), 0.075, 0.078, 0.26, warna.darkened(0.06), 9).cyl(Vector3(0, -0.36, 0), 0.056, 0.05, 0.22, KULIT, 8)
		lengan.ball(Vector3(0, -0.5, 0), Vector3(0.068, 0.075, 0.068), KULIT, 8).node(a)
		root.add_child(a)
		var l := Node3D.new()
		l.name = "LegL" if sx < 0 else "LegR"
		l.position = Vector3(0.108 * sx, 0.68, 0)
		var kaki := Kit.new()
		if not ibu:
			kaki.cyl(Vector3(0, -0.24, 0), 0.105, 0.088, 0.46, celana, 9)
			kaki.cyl(Vector3(0, -0.48, 0), 0.094, 0.094, 0.05, celana.darkened(0.2), 9)
		var sepatu: Color = [Color("e07a2c"), Color("f2efe6"), Color("d8483a"), Color("5a4a3a")][gaya % 4]
		kaki.ball(Vector3(0, -0.585, -0.035), Vector3(0.09, 0.075, 0.145), sepatu, 9).box(Vector3(0, -0.655, -0.035), Vector3(0.16, 0.035, 0.27), Color("2e2a2c"))
		kaki.node(l)
		root.add_child(l)
	return root


static func monkey() -> Node3D:
	var root := Node3D.new()
	var bulu := Color("6b4a33")
	var muka := Color("d9a880")
	var k := Kit.new()
	k.ball(Vector3(0, 0.42, 0), Vector3(0.2, 0.25, 0.18), bulu)
	k.ball(Vector3(0, 0.4, -0.09), Vector3(0.13, 0.17, 0.12), muka)
	k.ball(Vector3(0, 0.78, -0.03), Vector3(0.18, 0.17, 0.17), bulu)
	k.ball(Vector3(0, 0.75, -0.13), Vector3(0.12, 0.11, 0.09), muka)
	for x in [-1, 1]:
		k.ball(Vector3(0.19 * x, 0.79, 0), Vector3(0.07, 0.08, 0.03), muka)
		k.ball(Vector3(0.05 * x, 0.8, -0.2), Vector3(0.028, 0.036, 0.02), Color("151015"), 6)
	for i in 6:
		var a := i * 0.5
		k.ball(Vector3(0, 0.3 + sin(a) * 0.22, 0.2 + (1.0 - cos(a)) * 0.2), Vector3(0.035, 0.035, 0.05), bulu.darkened(0.1), 5)
	k.node(root)
	for sx in [-1, 1]:
		var a := Node3D.new()
		a.name = "ArmL" if sx < 0 else "ArmR"
		a.position = Vector3(0.18 * sx, 0.56, 0)
		Kit.new().box(Vector3(0, -0.18, 0), Vector3(0.07, 0.38, 0.07), bulu).ball(Vector3(0, -0.39, 0), Vector3(0.05, 0.05, 0.05), muka, 6).node(a)
		root.add_child(a)
		var l := Node3D.new()
		l.name = "LegL" if sx < 0 else "LegR"
		l.position = Vector3(0.1 * sx, 0.24, 0)
		Kit.new().box(Vector3(0, -0.11, 0), Vector3(0.08, 0.22, 0.09), bulu).node(l)
		root.add_child(l)
	root.scale = Vector3.ONE * 1.25
	return root


static func chicken(i := 0) -> Node3D:
	var root := Node3D.new()
	var c: Color = [Color("f5efe2"), Color("b4552d"), Color("e0b060")][i % 3]
	var k := Kit.new()
	k.ball(Vector3(0, 0.27, 0.02), Vector3(0.13, 0.13, 0.19), c)
	k.ball(Vector3(0, 0.45, -0.14), Vector3(0.075, 0.09, 0.075), c)
	k.cyl(Vector3(0, 0.36, -0.1), 0.06, 0.09, 0.16, c, 6, Vector3(0.4, 0, 0))
	k.box(Vector3(0, 0.55, -0.14), Vector3(0.025, 0.08, 0.1), Color("d8302a"))
	k.box(Vector3(0, 0.37, -0.21), Vector3(0.03, 0.05, 0.02), Color("d8302a"))
	k.cyl(Vector3(0, 0.45, -0.23), 0.0, 0.03, 0.07, Color("f0a020"), 5, Vector3(-PI / 2, 0, 0))
	k.box(Vector3(0, 0.38, 0.22), Vector3(0.04, 0.2, 0.12), c.darkened(0.2), Vector3(0.5, 0, 0))
	for x in [-0.045, 0.045]:
		k.ball(Vector3(x * 1.5, 0.47, -0.19), Vector3(0.012, 0.016, 0.012), Color.BLACK, 5)
	k.node(root)
	for sx in [-1, 1]:
		var l := Node3D.new()
		l.name = "LegL" if sx < 0 else "LegR"
		l.position = Vector3(0.05 * sx, 0.16, 0.02)
		Kit.new().box(Vector3(0, -0.08, 0), Vector3(0.02, 0.16, 0.02), Color("f0a020")).box(Vector3(0, -0.155, -0.03), Vector3(0.05, 0.01, 0.08), Color("f0a020")).node(l)
		root.add_child(l)
	root.scale = Vector3.ONE * 1.35
	return root


static func veg_mesh(t: String) -> ArrayMesh:
	return Kit.cached("v_" + t, func():
		var k := Kit.new()
		match t:
			"pine":
				k.cyl(Vector3(0, 0.9, 0), 0.13, 0.2, 1.8, Color("80603f"), 5)
				for i in 4:
					k.cyl(Vector3(0, 2.2 + i * 1.25, 0), 0.05 if i == 3 else 0.35 - i * 0.06, 1.7 - i * 0.36, 1.9, Color("3f7f5a").lightened(i * 0.06), 7, Vector3(0, i * 0.6, 0))
			"tree":
				k.cyl(Vector3(0, 1.1, 0), 0.16, 0.26, 2.4, Color("8d6a4c"), 6)
				k.ball(Vector3(0, 3.3, 0), Vector3(1.6, 1.3, 1.6), Color("5a9c4c"), 8)
				k.ball(Vector3(1.0, 2.8, 0.4), Vector3(1.0, 0.85, 1.0), Color("6db054"), 7)
				k.ball(Vector3(-0.8, 2.9, -0.6), Vector3(1.05, 0.9, 1.05), Color("4b8a46"), 7)
			"palm":
				for i in 6:
					k.cyl(Vector3(0.05 * i * i * 0.35, 0.55 + i * 1.05, 0), 0.14, 0.18, 1.12, Color("8a6d4a").darkened(0.05 * (i % 2)), 6)
				for i in 10:
					var a := i * TAU / 10 + 0.2 * (i % 2)
					var o := Vector3(cos(a), 0, sin(a))
					var up := 0.75 if i % 2 else 0.35
					var pts := []
					for j in 6:
						var u := j / 5.0
						pts.append(Vector3(0.44, 6.35, 0) + o * (u * 2.9) + Vector3(0, up * 1.5 * u - 2.5 * u * u, 0))
					k.strip(pts, [0.10, 0.34, 0.42, 0.38, 0.26, 0.03], Vector3(-sin(a), 0, cos(a)), Color("4c9244"), Color("7fbb54") if i % 2 else Color("6aa84a"))
				for i in 3:
					k.ball(Vector3(0.44 + cos(i * 2.1) * 0.25, 6.2, sin(i * 2.1) * 0.25), Vector3(0.16, 0.18, 0.16), Color("7a5a30"), 6)
			"banana":
				k.cyl(Vector3(0, 0.9, 0), 0.12, 0.18, 1.8, Color("8fa35a"), 6)
				for i in 8:
					var a := i * TAU / 8 + 0.25 * (i % 2)
					var o := Vector3(cos(a), 0, sin(a))
					var up := 1.35 if i % 2 else 0.8
					var pts := []
					for j in 6:
						var u := j / 5.0
						pts.append(Vector3(0, 1.75, 0) + o * (u * 1.9) + Vector3(0, up * 1.6 * u - 2.0 * u * u, 0))
					k.strip(pts, [0.05, 0.26, 0.36, 0.36, 0.27, 0.03], Vector3(-sin(a), 0, cos(a)), Color("5da23f"), Color("9ccc5a") if i % 2 else Color("7dba4c"))
			"pine_far":
				k.cyl(Vector3(0, 2.4, 0), 0.3, 1.65, 2.6, Color("43845e"), 5)
				k.cyl(Vector3(0, 4.7, 0), 0.03, 1.0, 3.2, Color("4f9068"), 5)
			"tree_far":
				k.cyl(Vector3(0, 1.1, 0), 0.16, 0.26, 2.4, Color("8d6a4c"), 3)
				k.ball(Vector3(0.1, 3.15, 0), Vector3(1.9, 1.45, 1.8), Color("4f8f43"), 6)
			"tea_far":
				k.ball(Vector3(0, 0.36, 0), Vector3(0.95, 0.48, 1.2), Color("57aa4b"), 5)
			"tea":
				k.ball(Vector3(0, 0.34, 0), Vector3(0.95, 0.42, 1.2), Color("4c9248"), 7)
				k.ball(Vector3(0.1, 0.5, 0.2), Vector3(0.6, 0.32, 0.7), Color("6fb858"), 6)
			"bush":
				k.ball(Vector3(0, 0.3, 0), Vector3(0.6, 0.45, 0.6), Color("4d8a42"), 7)
				k.ball(Vector3(0.4, 0.2, 0.2), Vector3(0.4, 0.32, 0.4), Color("62a04c"), 6)
				k.ball(Vector3(-0.2, 0.62, -0.2), Vector3(0.07, 0.07, 0.07), Color("f2d24a"), 5)
				k.ball(Vector3(0.3, 0.5, 0.3), Vector3(0.07, 0.07, 0.07), Color("f27a9a"), 5)
			"rock":
				k.ball(Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.75), Color("8f9290"), 6)
				k.ball(Vector3(0.6, 0.15, 0.3), Vector3(0.45, 0.35, 0.4), Color("a2a5a2"), 5)
			"rail":
				k.box(Vector3(0, 0.62, 0), Vector3(0.09, 0.24, 2.12), Color("efe9da"))
				k.box(Vector3(0, 0.62, 0), Vector3(0.1, 0.09, 1.0), Color("d8432f"))
				k.box(Vector3(0, 0.3, 0), Vector3(0.14, 0.75, 0.14), Color("b9b4a6"))
			"post":
				k.box(Vector3(0, 0.38, 0), Vector3(0.14, 0.8, 0.14), Color("f4f1e6"))
				k.box(Vector3(0, 0.62, 0), Vector3(0.15, 0.16, 0.15), Color("26262c"))
				k.box(Vector3(0, 0.5, 0.075), Vector3(0.08, 0.07, 0.02), Color("ff5a3a"))
			"fence":
				for i in 5:
					k.box(Vector3(0, 0.42, -0.8 + i * 0.4), Vector3(0.05, 0.84 + 0.08 * (i % 2), 0.13), Color("d9c49a").darkened(0.06 * (i % 3)))
				for y in [0.3, 0.66]:
					k.box(Vector3(0.04, y, 0), Vector3(0.04, 0.07, 2.0), Color("a98a5c"))
			"bamboo":
				for i in 9:
					var a := i * 2.4
					var r := 0.18 + (i % 3) * 0.2
					var lean := 0.10 + 0.03 * (i % 4)
					var hh := 5.6 + (i % 4) * 0.9
					k.cyl(Vector3(cos(a) * (r + lean * hh * 0.5), hh * 0.5, sin(a) * (r + lean * hh * 0.5)), 0.045, 0.065, hh, Color("8fae4e").darkened(0.08 * (i % 3)), 5, Vector3(sin(a) * lean, 0, -cos(a) * lean))
					for j in 4:
						k.ball(Vector3(cos(a) * (r + lean * hh) + sin(j * 2.0 + i) * 0.38, hh + 0.15 - j * 0.72, sin(a) * (r + lean * hh) + cos(j * 2.0 + i) * 0.38), Vector3(0.52 + 0.05 * j, 0.44, 0.52 + 0.05 * j), Color("7fb04a").lightened(0.09 - 0.05 * j) if j < 3 else Color("6c9c42"), 6)
			"grass":
				_bilah(k, 7, 0.42, 0.055, 0.2, [Color("7db554"), Color("5f9a46"), Color("9bcb62")])
			"rice":
				_bilah(k, 13, 0.60, 0.055, 0.52, [Color("9fd45a"), Color("83c44c"), Color("b6e06a")])
			"gold":
				_bilah(k, 13, 0.80, 0.055, 0.46, [Color("e6c452"), Color("f2d870"), Color("cfae42"), Color("b9c05a")])
			"flower":
				_bilah(k, 5, 0.34, 0.05, 0.16, [Color("6aa84c"), Color("5a9444")])
				for i in 5:
					var a := i * 2.5
					k.ball(Vector3(cos(a) * 0.2, 0.36 + 0.05 * (i % 3), sin(a) * 0.2), Vector3(0.07, 0.05, 0.07), [Color("ffd84a"), Color("ff7fa8"), Color("ffffff"), Color("ff9a4a")][i % 4], 6)
			"kubis":
				k.ball(Vector3(0, 0.16, 0), Vector3(0.20, 0.17, 0.20), Color("b4e08a"), 7)
				for i in 5:
					var a := i * TAU / 5
					k.ball(Vector3(cos(a) * 0.16, 0.10, sin(a) * 0.16), Vector3(0.17, 0.11, 0.17), Color("6fae5a") if i % 2 else Color("82bf66"), 5)
			"jagung":
				k.cyl(Vector3(0, 0.75, 0), 0.025, 0.04, 1.5, Color("8fae4e"), 4)
				for i in 6:
					var a := i * 2.4
					var o := Vector3(cos(a), 0, sin(a))
					var y := 0.35 + i * 0.17
					k.strip([Vector3(0, y, 0), Vector3(0, y + 0.24, 0) + o * 0.25, Vector3(0, y + 0.16, 0) + o * 0.52], [0.03, 0.055, 0.008], Vector3(-sin(a), 0, cos(a)), Color("5da23f"), Color("9ccc5a"))
				k.ball(Vector3(0.07, 0.85, 0.02), Vector3(0.06, 0.15, 0.06), Color("f2d24a"), 5)
				for i in 3:
					k.cyl(Vector3(sin(i * 2.1) * 0.05, 1.62, cos(i * 2.1) * 0.05), 0.0, 0.014, 0.28, Color("e6c878"), 3, Vector3(sin(i * 2.1) * 0.4, 0, cos(i * 2.1) * 0.4))
			"menara":
				for y in 7:
					var w := 1.7 - y * 0.2
					for x in [-1, 1]:
						for z in [-1, 1]:
							k.box(Vector3(x * w * 0.5, 1.6 + y * 3.2, z * w * 0.5), Vector3(0.12, 3.25, 0.12), Color("d8483a") if y % 2 else Color("f4efe6"))
					k.box(Vector3(0, y * 3.2 + 3.2, w * 0.5), Vector3(w, 0.07, 0.07), Color("c8ccd0"))
					k.box(Vector3(0, y * 3.2 + 3.2, -w * 0.5), Vector3(w, 0.07, 0.07), Color("c8ccd0"))
					k.box(Vector3(w * 0.5, y * 3.2 + 1.7, 0), Vector3(0.06, 0.06, w * 1.6), Color("c8ccd0"), Vector3(0.9, 0, 0))
					k.box(Vector3(-w * 0.5, y * 3.2 + 1.7, 0), Vector3(0.06, 0.06, w * 1.6), Color("c8ccd0"), Vector3(-0.9, 0, 0))
				for i in 3:
					var a := i * TAU / 3
					k.box(Vector3(cos(a) * 0.5, 21.6, sin(a) * 0.5), Vector3(0.24, 1.6, 0.24), Color("f4efe6"), Vector3(0, -a, 0))
				k.cyl(Vector3(0, 23.4, 0), 0.02, 0.05, 2.4, Color("8d949c"), 4)
			"jungle":
				k.cyl(Vector3(0, 3.6, 0), 0.34, 0.52, 7.4, Color("6f5844"), 7)
				for i in 5:
					var a := i * TAU / 5 + 0.3
					k.box(Vector3(cos(a) * 0.55, 0.55, sin(a) * 0.55), Vector3(1.1, 1.3, 0.13), Color("66503e"), Vector3(0, -a, -0.62))
				k.ball(Vector3(0, 8.3, 0), Vector3(3.4, 1.7, 3.4), Color("2f6e3e"), 9)
				k.ball(Vector3(2.0, 7.4, 0.8), Vector3(2.0, 1.15, 2.0), Color("3f8446"), 8)
				k.ball(Vector3(-1.8, 7.6, -1.2), Vector3(2.1, 1.2, 2.1), Color("27603a"), 8)
				k.ball(Vector3(-0.4, 9.3, 1.0), Vector3(1.9, 1.1, 1.9), Color("4a9450"), 8)
				for i in 5:
					var a := i * 1.3 + 0.5
					var r := 1.2 + (i % 3) * 0.6
					k.cyl(Vector3(cos(a) * r, 5.4 - (i % 2) * 0.8, sin(a) * r), 0.03, 0.03, 4.6 - (i % 3), Color("4f7a3a"), 4)
			"jungle_far":
				k.cyl(Vector3(0, 3.4, 0), 0.34, 0.5, 7.0, Color("6f5844"), 4)
				k.ball(Vector3(0, 8.1, 0), Vector3(3.6, 1.9, 3.5), Color("2f6e3e"), 6)
			"pakis":
				for i in 9:
					var a := i * TAU / 9 + 0.2 * (i % 2)
					var o := Vector3(cos(a), 0, sin(a))
					var up := 0.95 if i % 2 else 0.55
					var pts := []
					for j in 5:
						var u := j / 4.0
						pts.append(Vector3(0, 0.05, 0) + o * (u * 1.0) + Vector3(0, up * 1.5 * u - 1.35 * u * u, 0))
					k.strip(pts, [0.03, 0.14, 0.17, 0.11, 0.01], Vector3(-sin(a), 0, cos(a)), Color("3f7f3a"), Color("6fb84e") if i % 2 else Color("57a046"))
			"jamur":
				for q in [[0.0, 0.0, 0.30, 0.17], [0.22, 0.10, 0.20, 0.12], [-0.14, 0.17, 0.16, 0.10]]:
					k.cyl(Vector3(q[0], q[2] * 0.5, q[1]), 0.03, 0.045, q[2], Color("f0ead8"), 6)
					k.ball(Vector3(q[0], q[2], q[1]), Vector3(q[3], q[3] * 0.62, q[3]), Color("7af0d0"), 8)
			"kayu":
				k.cyl(Vector3(0, 0.36, 0), 0.34, 0.40, 3.0, Color("6f5138"), 9, Vector3(0, 0, PI / 2))
				for x in [-1.51, 1.51]:
					k.cyl(Vector3(x, 0.36, 0), 0.31, 0.31, 0.03, Color("d9b27a"), 9, Vector3(0, 0, PI / 2))
				for i in 5:
					k.ball(Vector3(-1.1 + i * 0.55, 0.68, 0.14 * sin(i * 2.0)), Vector3(0.28, 0.08, 0.22), Color("5f9a48"), 6)
				k.cyl(Vector3(0.6, 0.78, 0.1), 0.06, 0.10, 0.55, Color("60452f"), 6, Vector3(0.3, 0, -0.4))
			"pandan":
				for i in 4:
					k.cyl(Vector3(cos(i * 1.6) * 0.32, 0.45, sin(i * 1.6) * 0.32), 0.07, 0.10, 1.0, Color("8a7a5a"), 5, Vector3(sin(i * 1.6) * 0.45, 0, -cos(i * 1.6) * 0.45))
				for i in 14:
					var a := i * TAU / 14 + 0.12 * (i % 3)
					var o := Vector3(cos(a), 0, sin(a))
					var up: float = [1.15, 0.7, 0.35][i % 3]
					k.strip([Vector3(0, 1.0, 0), Vector3(0, 1.0 + up * 0.8, 0) + o * 0.6, Vector3(0, 1.0 + up * 0.45, 0) + o * 1.25], [0.05, 0.085, 0.01], Vector3(-sin(a), 0, cos(a)), Color("5f9a5a"), Color("a4cc7a") if i % 2 else Color("7fb868"))
				k.ball(Vector3(0.2, 0.95, 0.2), Vector3(0.18, 0.2, 0.18), Color("f08a28"), 7)
			"karang":
				k.ball(Vector3(0, 0.35, 0), Vector3(1.15, 0.75, 0.95), Color("6c6a70"), 7)
				k.ball(Vector3(0.7, 0.2, 0.4), Vector3(0.6, 0.55, 0.55), Color("7f7c80"), 6)
				k.ball(Vector3(-0.6, 0.55, -0.2), Vector3(0.5, 0.6, 0.45), Color("5d5b62"), 6)
				k.ball(Vector3(0.1, 0.06, 0), Vector3(1.35, 0.22, 1.15), Color("4f7a52"), 8)
			"payung":
				k.cyl(Vector3(0, 1.15, 0), 0.03, 0.03, 2.4, Color("f4efe6"), 5)
				for i in 8:
					k.cyl(Vector3(0, 2.25, 0), 0.02, 1.35, 0.5, Color("e8483f"), 8) if i == 0 else k.ball(Vector3(cos(i * PI / 4) * 0.72, 2.16, sin(i * PI / 4) * 0.72), Vector3(0.22, 0.13, 0.22), Color("fdf8f0") if i % 2 else Color("f2b01e"), 5)
				k.box(Vector3(0.9, 0.25, 0.4), Vector3(0.6, 0.08, 1.5), Color("4a90c8"), Vector3(0.12, 0.2, 0))
			"perahu":
				var lb := Color("3f8fc8")
				for i in 7:
					var u := (i - 3) / 3.0
					k.box(Vector3(0, 0.42 + u * u * 0.32, u * 2.6), Vector3(0.95 - u * u * 0.62, 0.5, 0.95), lb if i % 2 else Color("f4efe6"))
				k.box(Vector3(0, 0.72, 0), Vector3(0.7, 0.05, 3.6), Color("8a6238"))
				for x in [-1.5, 1.5]:
					k.cyl(Vector3(x, 0.3, 0), 0.07, 0.07, 4.2, Color("e6c878"), 6, Vector3(PI / 2, 0, 0))
				for z in [-1.1, 1.1]:
					k.cyl(Vector3(0, 0.72, z), 0.04, 0.04, 3.1, Color("b98a55"), 5, Vector3(0, 0, PI / 2))
				k.cyl(Vector3(0, 1.8, -0.4), 0.04, 0.05, 2.4, Color("b98a55"), 5)
			"kincir":
				k.cyl(Vector3(0, 1.4, 0), 0.05, 0.07, 2.8, Color("b98a55"), 5)
				for i in 8:
					var a := i * PI / 4
					k.box(Vector3(cos(a) * 0.38, 2.75 + sin(a) * 0.38, -0.08), Vector3(0.62, 0.20, 0.03), [Color("e8483f"), Color("f2b01e"), Color("2f8fe0"), Color("38a169")][i % 4], Vector3(0.5, 0, a))
			"kabel":
				k.cyl(Vector3(0, 3.6, 0), 0.11, 0.15, 7.2, Color("8d8f94"), 7)
				k.box(Vector3(0, 6.7, 0), Vector3(1.7, 0.12, 0.12), Color("6b6f78"))
				k.box(Vector3(0, 6.1, 0), Vector3(1.3, 0.10, 0.10), Color("6b6f78"))
				for x in [-0.75, 0.0, 0.75]:
					k.cyl(Vector3(x, 6.86, 0), 0.05, 0.07, 0.2, Color("e8e4d8"), 5)
				k.box(Vector3(0.2, 5.2, 0.12), Vector3(0.5, 0.7, 0.3), Color("9aa0a8"))
			"tong":
				k.cyl(Vector3(0, 0.45, 0), 0.32, 0.28, 0.9, Color("3f78b8"), 9)
				k.cyl(Vector3(0, 0.93, 0), 0.35, 0.35, 0.08, Color("2f5a8a"), 9)
				k.ball(Vector3(0.5, 0.2, 0.2), Vector3(0.3, 0.24, 0.28), Color("2b2d33"), 6)
				k.ball(Vector3(0.42, 0.18, -0.25), Vector3(0.24, 0.2, 0.22), Color("3a3d44"), 6)
			"gerobak":
				k.box(Vector3(0, 0.85, 0), Vector3(1.9, 0.9, 0.95), Color("2f8fe0"))
				k.box(Vector3(0, 1.34, 0), Vector3(2.0, 0.08, 1.05), Color("f4efe6"))
				for x in [-0.9, 0.9]:
					k.box(Vector3(x, 1.75, 0), Vector3(0.05, 0.8, 0.05), Color("8d949c"))
				k.box(Vector3(0, 1.62, -0.2), Vector3(1.75, 0.5, 0.45), Color("bfe0ea"))
				for i in 7:
					k.box(Vector3(-1.05 + i * 0.35, 2.2, 0), Vector3(0.35, 0.07, 1.6), Color("e8483f") if i % 2 else Color("fdf8f0"))
				for x in [-0.6, 0.6]:
					k.cyl(Vector3(x, 0.32, 0.5), 0.3, 0.3, 0.08, Color("26262a"), 10, Vector3(PI / 2, 0, 0))
				k.box(Vector3(1.6, 0.38, 0.1), Vector3(0.5, 0.06, 0.5), Color("e8483f"))
				k.box(Vector3(1.6, 0.18, 0.1), Vector3(0.36, 0.36, 0.36), Color("b83a30"))
			"pot":
				k.box(Vector3(0, 0.28, 0), Vector3(1.5, 0.56, 0.6), Color("b5b2aa"))
				k.box(Vector3(0, 0.55, 0), Vector3(1.58, 0.08, 0.68), Color("d8d4c8"))
				for i in 4:
					k.ball(Vector3(-0.52 + i * 0.35, 0.78, 0.05 * (i % 2)), Vector3(0.26, 0.26, 0.26), Color("5a9c4c") if i % 2 else Color("6db054"), 6)
					k.ball(Vector3(-0.5 + i * 0.34, 0.98, 0.1), Vector3(0.07, 0.06, 0.07), Color("ff7fa8"), 5)
			"mati":
				k.cyl(Vector3(0, 1.3, 0), 0.10, 0.24, 2.7, Color("4a3f3c"), 6)
				for q in [[0.9, 1.7, 0.7, 1.3], [2.6, 2.1, 0.8, 1.1], [4.4, 1.4, 0.9, 1.0], [5.6, 2.4, 0.5, 0.9]]:
					var o := Vector3(cos(q[0]), 0, sin(q[0]))
					k.cyl(Vector3(0, q[1], 0) + (o * sin(q[2]) + Vector3(0, cos(q[2]), 0)) * q[3] * 0.5, 0.02, 0.08, q[3], Color("3f3533"), 5, Vector3(sin(q[0]) * q[2], 0, -cos(q[0]) * q[2]))
			"batu_hitam":
				k.ball(Vector3(0, 0.45, 0), Vector3(1.05, 0.85, 0.9), Color("2f2b2d"), 6)
				k.ball(Vector3(0.65, 0.25, 0.35), Vector3(0.6, 0.5, 0.55), Color("3b3537"), 5)
				k.ball(Vector3(-0.5, 0.3, -0.45), Vector3(0.55, 0.45, 0.5), Color("272325"), 5)
			"bara":
				k.ball(Vector3(0, 0.35, 0), Vector3(0.62, 0.52, 0.58), Color.WHITE, 6)
				k.ball(Vector3(0.4, 0.2, 0.2), Vector3(0.36, 0.3, 0.32), Color.WHITE, 5)
			"ilalang":
				_bilah(k, 9, 0.62, 0.045, 0.26, [Color("a89a7a"), Color("8a7d66"), Color("c0b08c")])
			"lamp":
				k.cyl(Vector3(0, 2.4, 0), 0.06, 0.09, 4.8, Color("4a4f58"), 6)
				k.box(Vector3(0, 4.75, -0.6), Vector3(0.07, 0.07, 1.3), Color("4a4f58"))
				k.box(Vector3(0, 4.7, -1.15), Vector3(0.26, 0.1, 0.5), Color("4a4f58"))
		return k.mesh())


## Bilah daun tipis dua sisi
static func _bilah(k: Kit, n: int, h: float, w: float, r: float, cols: Array) -> void:
	for i in n:
		var a := i * 2.399
		var rr := r * sqrt(float(i) / n)
		var base := Vector3(cos(a) * rr, 0, sin(a) * rr)
		var hh := h * (0.75 + 0.35 * fmod(i * 0.618, 1.0))
		var tip := base + Vector3(cos(a) * h * 0.42, hh, sin(a) * h * 0.42)
		var side := Vector3(-sin(a + 0.6), 0, cos(a + 0.6)) * w
		k.blade(base - side, base + side, tip, cols[i % cols.size()])


## Rumah kampung; v 9 = warung
static var _rumah := {}


static func house(v: int) -> Node3D:
	if not _rumah.has(v):
		_rumah[v] = _house(v)
	return (_rumah[v] as Node3D).duplicate()


static func _house(v: int) -> Node3D:
	var root := Node3D.new()
	var dinding: Color = [Color("f2dfb5"), Color("9fd0c4"), Color("f0b59a"), Color("d6d0ea")][v % 4]
	var genteng: Color = [Color("b4502f"), Color("a03f2c"), Color("c46a3a"), Color("8f4030")][(v * 3 + 1) % 4]
	var k := Kit.new()
	var win := Kit.new()
	if v == 9:
		k.box(Vector3(0, 0.1, 0), Vector3(5.2, 0.4, 4.2), Color("9c958a"))
		k.box(Vector3(0, 1.5, -1.8), Vector3(5, 2.6, 0.15), KAYU)
		for x in [-2.45, 2.45]:
			k.box(Vector3(x, 1.5, -0.6), Vector3(0.15, 2.6, 2.5), KAYU.darkened(0.1))
			k.box(Vector3(x, 1.5, 1.9), Vector3(0.12, 2.6, 0.12), KAYU.darkened(0.2))
		k.box(Vector3(0, 0.8, 0.9), Vector3(4.6, 1.1, 0.5), Color("d9503f"))
		k.box(Vector3(0, 1.4, 0.9), Vector3(4.8, 0.08, 0.8), KAYU.lightened(0.15))
		k.box(Vector3(0, 3.0, 0.3), Vector3(5.8, 0.12, 5.2), Color("7f8b94"), Vector3(0.12, 0, 0))
		for i in 7:
			k.cyl(Vector3(-1.8 + i * 0.6, 1.6, 0.9), 0.09, 0.09, 0.32, [Color("e8b020"), Color("d8402c"), Color("48a850")][i % 3], 8)
		k.box(Vector3(0, 0.5, 2.7), Vector3(3.6, 0.08, 0.4), KAYU)
		for x in [-1.6, 1.6]:
			k.box(Vector3(x, 0.25, 2.7), Vector3(0.1, 0.5, 0.3), KAYU)
		win.ball(Vector3(0, 2.55, 0.6), Vector3(0.12, 0.14, 0.12), Color.WHITE)
		_tulis(root, "WARUNG BU TINI", Vector3(0, 2.62, 2.88), 0.0062, Color("ffe08a"))
	else:
		var w := 6.4 + (v % 2) * 0.8
		k.box(Vector3(0, 0.1, 0), Vector3(w + 0.6, 0.5, 6.4), Color("a39c90"))
		k.box(Vector3(0, 1.75, 0), Vector3(w, 2.9, 5.6), dinding)
		k.box(Vector3(0, 0.55, 0), Vector3(w + 0.05, 0.5, 5.65), dinding.darkened(0.3))
		var pr := PrismMesh.new()
		pr.size = Vector3(w + 1.4, 1.9, 7.2)
		k.add(pr, Kit.xf(Vector3(0, 4.1, 0)), genteng)
		for z in [-3.62, 3.62]:
			k.box(Vector3(0, 3.18, z), Vector3(w + 1.4, 0.12, 0.1), Color("f4efe0"))
		k.box(Vector3(0, 2.95, 3.6), Vector3(3.4, 0.12, 1.8), genteng.darkened(0.1), Vector3(0.14, 0, 0))
		for x in [-1.5, 1.5]:
			k.box(Vector3(x, 1.55, 4.25), Vector3(0.14, 2.7, 0.14), Color("f4efe0"))
		k.box(Vector3(0, 1.35, 2.82), Vector3(1.05, 2.1, 0.08), Color("6b4a2e"))
		for x in [-2.1, 2.1]:
			k.box(Vector3(x, 1.8, 2.81), Vector3(1.3, 1.2, 0.08), Color("f4efe0"))
			win.box(Vector3(x, 1.8, 2.86), Vector3(1.05, 0.95, 0.04), Color.WHITE)
			k.box(Vector3(x, 1.8, 2.89), Vector3(0.05, 0.95, 0.04), Color("f4efe0"))
		for i in 3:
			k.cyl(Vector3(-2.6 + i * 0.7, 0.6, 3.3), 0.2, 0.15, 0.4, Color("b5603a"), 7)
			k.ball(Vector3(-2.6 + i * 0.7, 1.0, 3.3), Vector3(0.3, 0.32, 0.3), Color("5aa048"), 6)
	k.node(root)
	var wn := win.node(root)
	wn.material_override = Kit.glow(Color("f0a94a"), 0.75 if v % 3 != 1 else 0.1)
	return root


static func _tulis(p: Node3D, s: String, pos: Vector3, px: float, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	l.font_size = 96
	l.outline_size = 18
	l.outline_modulate = Color("2a1a18")
	l.pixel_size = px
	l.modulate = c
	l.position = pos
	p.add_child(l)
	return l


static func market() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	var cols := [Color("e8483f"), Color("f2b01e"), Color("2f8fe0"), Color("38a169"), Color("e87f2c")]
	# gapura
	for x in [-6.2, 6.2]:
		k.box(Vector3(x, 2.6, 15), Vector3(1.0, 5.2, 1.0), Color("b4502f"))
		k.box(Vector3(x, 0.4, 15), Vector3(1.4, 0.8, 1.4), Color("8d8478"))
		k.cyl(Vector3(x, 5.6, 15), 0.0, 0.85, 1.0, Color("f0c040"), 4, Vector3(0, PI / 4, 0))
	k.box(Vector3(0, 5.0, 15), Vector3(13.4, 1.3, 0.5), Color("2f6e55"))
	k.box(Vector3(0, 5.75, 15), Vector3(14.0, 0.2, 0.8), Color("f0c040"))
	_tulis(root, "PASAR SUBUH", Vector3(0, 5.0, 15.3), 0.0105, Color("ffe08a"))
	# lapak kiri-kanan
	for side in [-1, 1]:
		for i in 4:
			var p := Vector3(side * 10.5, 0, 9.0 - i * 6.0)
			var c: Color = cols[(i + (2 if side > 0 else 0)) % 5]
			for dx in [-1.4, 1.4]:
				for dz in [-2.1, 2.1]:
					k.cyl(p + Vector3(dx, 1.4, dz), 0.05, 0.05, 2.8, Color("8a6a48"), 5)
			for j in 6:
				k.box(p + Vector3(0, 2.85, -2.2 + j * 0.88), Vector3(3.6, 0.07, 0.88), c if j % 2 else Color("f8f2e2"), Vector3(0, 0, 0.16 * side))
			k.box(p + Vector3(0, 0.7, 0), Vector3(1.9, 0.12, 4.0), KAYU)
			k.box(p + Vector3(0, 0.35, 0), Vector3(1.7, 0.6, 3.8), KAYU.darkened(0.25))
			for a in 5:
				for b in 3:
					k.ball(p + Vector3(-0.5 + b * 0.5, 0.88, -1.6 + a * 0.8), Vector3(0.2, 0.17, 0.24), [Color("e23b2e"), Color("8fca62"), Color("f08a28"), Color("7a4aa0"), Color("f2d24a")][(a + i) % 5], 6)
	for q in [[-7.6, 11.6], [7.7, 6.0], [-7.7, -1.0], [7.6, -7.0], [-14.0, -8.0], [13.6, 10.5]]:
		for i in 3:
			var o := Vector3(q[0] + (i % 2) * 0.8, 0.25 + 0.5 * float(i == 2), q[1] + (0.7 if i == 1 else 0.2 * float(i == 2)))
			k.box(o, Vector3(0.72, 0.46, 0.56), KAYU.lightened(0.05 * i), Vector3(0, i * 0.3, 0))
			for j in 5:
				k.ball(o + Vector3(-0.24 + j * 0.12, 0.25, 0.1 * (j % 2)), Vector3(0.11, 0.1, 0.11), cols[(i + int(absf(q[1]))) % 5], 6)
	for x in [-9.0, 9.0]:
		for z in [13.0, 3.0, -7.0, -15.0]:
			k.cyl(Vector3(x, 2.4, z), 0.05, 0.07, 4.8, Color("8a6a48"), 5)
	k.node(root)
	var bl := Kit.new()
	for z in [13.0, 3.0, -7.0, -15.0]:
		for i in 13:
			var t := i / 12.0
			bl.ball(Vector3(lerpf(-9.0, 9.0, t), 4.7 - 0.9 * sin(t * PI), z), Vector3(0.09, 0.11, 0.09), Color.WHITE, 6)
	bl.node(root).material_override = Kit.glow(Color("ffd884"), 3.0)
	# garis finis
	var f := Kit.new()
	for i in 10:
		for j in 2:
			f.box(Vector3(-4.5 + i, 0.06, 6.0 + j), Vector3(1, 0.02, 1), Color("f8f8f8") if (i + j) % 2 else Color("303030"))
	f.node(root)
	for side in [-1, 1]:
		for z in [8.0, -4.0]:
			var o := OmniLight3D.new()
			o.position = Vector3(side * 8.5, 3.4, z)
			o.light_color = Color("ffc477")
			o.light_energy = 2.4
			o.omni_range = 13
			root.add_child(o)
			var g := Kit.new().ball(Vector3.ZERO, Vector3(0.14, 0.16, 0.14), Color.WHITE).node(root, o.position)
			g.material_override = Kit.glow(Color("ffd890"), 3.0)
	return root


static func farm() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	# saung
	for x in [-2.4, 2.4]:
		for z in [-1.8, 1.8]:
			k.cyl(Vector3(x, 1.5, z), 0.09, 0.11, 3.0, KAYU.darkened(0.2), 6)
	k.box(Vector3(0, 0.6, 0), Vector3(5.2, 0.15, 4.0), KAYU)
	k.cyl(Vector3(0, 3.7, 0), 0.2, 4.0, 1.7, Color("b99a5a"), 4, Vector3(0, PI / 4, 0))
	for i in 5:
		k.box(Vector3(-1.8 + i * 0.85, 0.9, 0.9 - (i % 2) * 1.2), Vector3(0.7, 0.42, 0.5), KAYU.lightened(0.1))
		for j in 4:
			k.ball(Vector3(-2.0 + i * 0.85 + j * 0.14, 1.14, 0.9 - (i % 2) * 1.2), Vector3(0.1, 0.09, 0.1), Color("e23b2e") if i % 2 else Color("8fca62"), 6)
	# bedengan sayur
	for r in 5:
		k.box(Vector3(-12.0 + r * 1.7, 0.05, 0), Vector3(0.95, 0.3, 11.0), Color("6d4a30"))
		for i in 11:
			var c: Color = [Color("8fca62"), Color("5aa048"), Color("a9d878")][r % 3]
			k.ball(Vector3(-12.0 + r * 1.7, 0.36, -5.0 + i), Vector3(0.3, 0.24, 0.3), c, 6)
	k.node(root)
	_tulis(root, "KEBUN PAK DARMO", Vector3(0, 2.6, 2.0), 0.005, Color("ffe08a"))
	var o := OmniLight3D.new()
	o.position = Vector3(0, 2.5, 0)
	o.light_color = Color("ffc070")
	o.light_energy = 3.0
	o.omni_range = 14
	root.add_child(o)
	var g := Kit.new().ball(Vector3.ZERO, Vector3(0.13, 0.17, 0.13), Color.WHITE).node(root, Vector3(0, 2.6, 0))
	g.material_override = Kit.glow(Color("ffcf80"), 3.0)
	return root


# =============================================================== dunia

static func bridge(length: float) -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	var kayu := Color("a87b4c")
	var n := int(length / 0.62)
	for i in n:
		var z := -length * 0.5 + (i + 0.5) * length / n
		k.box(Vector3(0.05 * sin(i * 3.7), -0.05 + 0.012 * sin(i * 5.1), z), Vector3(7.0 + 0.25 * sin(i * 2.3), 0.12, 0.54), kayu.darkened(0.05 + 0.13 * fmod(i * 0.618, 1.0)))
	for x in [-2.6, 0.0, 2.6]:
		k.box(Vector3(x, -0.35, 0), Vector3(0.35, 0.45, length + 2.0), Color("6b4a30"))
	for sx in [-1, 1]:
		for i in 10:
			var z := -length * 0.5 + i * length / 9.0
			k.box(Vector3(3.45 * sx, 0.45, z), Vector3(0.2, 1.3, 0.2), Color("7a5636"))
			k.box(Vector3(3.45 * sx, 1.12, z), Vector3(0.26, 0.08, 0.26), Color("c9503a"))
		for y in [0.45, 0.9]:
			k.box(Vector3(3.45 * sx, y, 0), Vector3(0.1, 0.13, length), Color("93693f"))
		for z in [-length * 0.5 - 0.4, length * 0.5 + 0.4]:
			k.box(Vector3(3.55 * sx, 1.1, z), Vector3(0.5, 3.0, 0.5), Color("e9e1cc"))
			k.cyl(Vector3(3.55 * sx, 2.85, z), 0.0, 0.46, 0.6, Color("c9503a"), 4, Vector3(0, PI / 4, 0))
	for z in [-9.0, 9.0]:
		for x in [-2.6, 2.6]:
			k.cyl(Vector3(x, -7.5, z), 0.28, 0.4, 14.5, Color("6b4a30"), 7)
		k.box(Vector3(0, -3.0, z), Vector3(6.0, 0.3, 0.3), Color("6b4a30"), Vector3(0, 0, 0.35))
		k.box(Vector3(0, -3.0, z), Vector3(6.0, 0.3, 0.3), Color("6b4a30"), Vector3(0, 0, -0.35))
	k.node(root)
	return root


static func mosque() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	var putih := Color("f7f3e6")
	var hijau := Color("2f9a78")
	var emas := Color("f0c24a")
	k.box(Vector3(0, 0.3, 0), Vector3(15, 0.8, 13), Color("cfc8b8"))
	k.box(Vector3(0, 3.0, -0.6), Vector3(12, 4.8, 10), putih)
	k.box(Vector3(0, 5.5, -0.6), Vector3(12.8, 0.4, 10.8), hijau)
	for i in 5:
		k.box(Vector3(-4.8 + i * 2.4, 2.3, 5.4), Vector3(0.45, 3.8, 0.45), putih.darkened(0.04))
	k.box(Vector3(0, 4.4, 5.3), Vector3(11.4, 0.5, 1.6), hijau)
	k.cyl(Vector3(0, 6.3, -0.6), 3.3, 3.5, 1.4, putih, 16)
	k.ball(Vector3(0, 7.0, -0.6), Vector3(3.3, 3.2, 3.3), hijau, 20)
	k.cyl(Vector3(0, 10.7, -0.6), 0.05, 0.16, 1.5, emas, 6)
	k.ball(Vector3(0, 10.6, -0.6), Vector3(0.25, 0.25, 0.25), emas, 8)
	k.box(Vector3(9.4, 4.5, 3.2), Vector3(2.0, 9.6, 2.0), putih)
	k.box(Vector3(9.4, 9.4, 3.2), Vector3(2.8, 0.35, 2.8), hijau)
	k.cyl(Vector3(9.4, 11.0, 3.2), 0.8, 0.9, 3.0, putih, 10)
	k.ball(Vector3(9.4, 12.6, 3.2), Vector3(1.0, 1.3, 1.0), hijau, 12)
	k.cyl(Vector3(9.4, 14.2, 3.2), 0.03, 0.09, 0.9, emas, 5)
	k.node(root)
	var w := Kit.new()
	for i in 4:
		w.box(Vector3(-3.6 + i * 2.4, 2.4, 4.43), Vector3(1.0, 2.3, 0.05), Color.WHITE)
	w.box(Vector3(9.4, 10.6, 4.1), Vector3(0.7, 1.2, 0.05), Color.WHITE)
	for i in 10:
		var a := i * TAU / 10
		w.box(Vector3(cos(a) * 3.42, 6.4, -0.6 + sin(a) * 3.42), Vector3(0.3, 0.6, 0.3), Color.WHITE)
	w.node(root).material_override = Kit.glow(Color("ffe0a0"), 2.0)
	return root


static func pos_ronda() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	k.box(Vector3(0, 0.5, 0), Vector3(3.0, 0.16, 2.6), KAYU)
	for x in [-1.35, 1.35]:
		for z in [-1.15, 1.15]:
			k.box(Vector3(x, 1.4, z), Vector3(0.14, 2.8, 0.14), KAYU.darkened(0.2))
	k.box(Vector3(0, 1.0, -1.15), Vector3(2.7, 1.0, 0.08), Color("6fb0a0"))
	for x in [-1.35, 1.35]:
		k.box(Vector3(x, 0.85, 0), Vector3(0.08, 0.7, 2.3), Color("6fb0a0"))
	var pr := PrismMesh.new()
	pr.size = Vector3(4.0, 1.2, 3.6)
	k.add(pr, Kit.xf(Vector3(0, 3.35, 0)), Color("b4502f"))
	k.cyl(Vector3(1.0, 2.1, 1.0), 0.13, 0.13, 0.7, Color("7a5230"), 8)
	k.node(root)
	_tulis(root, "POS RONDA", Vector3(0, 2.62, 1.32), 0.0042, Color("ffe08a"))
	Kit.new().ball(Vector3(-0.4, 2.45, 0), Vector3(0.1, 0.13, 0.1), Color.WHITE).node(root).material_override = Kit.glow(Color("ffd890"), 3.0)
	return root


## Tenda hajatan menutup separuh jalan. Sumbu Z sejajar jalan, lebar 4.6 m.
static func party() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	for z in [-7.0, -2.4, 2.4, 7.0]:
		for x in [-2.2, 2.2]:
			k.cyl(Vector3(x, 1.6, z), 0.06, 0.06, 3.2, Color("e8e4da"), 6)
	for i in 12:
		var c: Color = [Color("e84a78"), Color("fff4e0"), Color("f7b52c")][i % 3]
		k.box(Vector3(0, 3.35 + 0.18 * sin(i * PI / 2.0), -6.6 + i * 1.2), Vector3(5.0, 0.07, 1.22), c, Vector3(0, 0, 0.0))
		for x in [-2.5, 2.5]:
			k.cyl(Vector3(x, 3.12, -6.6 + i * 1.2), 0.0, 0.55, 0.5, c, 3, Vector3(PI, 0, 0))
	k.box(Vector3(0.6, 0.35, -5.2), Vector3(3.0, 0.7, 3.2), Color("8a4a8a"))
	k.box(Vector3(1.9, 1.7, -5.2), Vector3(0.15, 2.4, 3.2), Color("f3c6da"))
	for z in [-6.2, -4.2]:
		k.box(Vector3(1.3, 1.15, z), Vector3(0.8, 0.9, 0.7), Color("d8a840"))
	for z in [-3.0, 6.4]:
		k.box(Vector3(1.6, 1.1, z), Vector3(0.9, 2.2, 0.9), Color("2a2a30"))
		for y in [0.6, 1.5]:
			k.cyl(Vector3(1.13, y, z), 0.32, 0.32, 0.05, Color("55555e"), 12, Vector3(0, 0, PI / 2))
	for i in 3:
		k.box(Vector3(0.2, 0.75, 0.2 + i * 2.0), Vector3(1.6, 0.08, 1.0), Color("fff4e0"))
		k.cyl(Vector3(0.2, 0.37, 0.2 + i * 2.0), 0.07, 0.07, 0.75, Color("9a9a9a"), 5)
		for x in [-0.8, 1.2]:
			k.box(Vector3(x, 0.45, 0.2 + i * 2.0), Vector3(0.42, 0.06, 0.42), Color("e0483a"))
			k.box(Vector3(x + (0.2 if x > 0 else -0.2), 0.75, 0.2 + i * 2.0), Vector3(0.05, 0.6, 0.42), Color("e0483a"))
	k.node(root)
	var g := Kit.new()
	for i in 15:
		g.ball(Vector3(-2.3, 3.0 - 0.16 * absf(sin(i * 0.9)), -7.0 + i), Vector3(0.08, 0.1, 0.08), Color.WHITE)
	g.node(root).material_override = Kit.glow(Color("ffd070"), 3.0)
	_tulis(root, "SELAMAT MENEMPUH\nHIDUP BARU", Vector3(-0.2, 2.72, 7.3), 0.0042, Color("ffe08a"))
	var o := OmniLight3D.new()
	o.position = Vector3(-0.5, 2.6, 1.0)
	o.light_color = Color("ff9ac0")
	o.light_energy = 3.0
	o.omni_range = 11.0
	root.add_child(o)
	return root


# =============================================================== kendaraan & hewan

static func angkot(i: int) -> Node3D:
	var root := Node3D.new()
	var c: Color = [Color("2f7fd0"), Color("3aa860"), Color("e8a52c")][i % 3]
	var k := Kit.new()
	k.box(Vector3(0, 0.95, 0.1), Vector3(1.8, 1.1, 4.2), c)
	k.box(Vector3(0, 0.62, 0.1), Vector3(1.84, 0.26, 4.24), Color("f6f0e0"))
	k.box(Vector3(0, 1.85, 0.35), Vector3(1.66, 0.8, 3.5), c.lightened(0.06))
	k.box(Vector3(0, 2.28, 0.35), Vector3(1.72, 0.1, 3.6), Color("f6f0e0"))
	k.box(Vector3(0, 1.84, -1.42), Vector3(1.5, 0.62, 0.08), Color("20303c"), Vector3(-0.22, 0, 0))
	for x in [-0.84, 0.84]:
		for z in [-0.7, 0.4, 1.4]:
			k.box(Vector3(x, 1.88, z), Vector3(0.04, 0.52, 0.86), Color("20303c"))
	k.box(Vector3(0, 0.45, -2.05), Vector3(1.86, 0.22, 0.14), Color("3a3c44"))
	k.box(Vector3(0, 0.45, 2.24), Vector3(1.86, 0.22, 0.14), Color("3a3c44"))
	for x in [-0.8, 0.8]:
		for z in [-1.3, 1.45]:
			k.cyl(Vector3(x, 0.34, z), 0.34, 0.34, 0.24, Color("222226"), 12, Vector3(0, 0, PI / 2))
			k.cyl(Vector3(x * 1.1, 0.34, z), 0.16, 0.16, 0.12, Color("d8d8d8"), 8, Vector3(0, 0, PI / 2))
	k.node(root)
	_tulis(root, "GUNUNG - PASAR", Vector3(0, 2.1, -1.62), 0.0026, Color("ffe08a")).rotation.y = PI
	var g := Kit.new()
	for x in [-0.62, 0.62]:
		g.cyl(Vector3(x, 0.92, -2.02), 0.13, 0.13, 0.05, Color.WHITE, 10, Vector3(PI / 2, 0, 0))
	g.node(root).material_override = Kit.glow(Color("fff2c4"), 3.0)
	_lampu(root, Vector3(0, 0.95, -2.15))
	return root


static func _lampu(root: Node3D, p: Vector3) -> void:
	var l := SpotLight3D.new()
	l.position = p
	l.rotation.x = -0.12
	l.light_color = Color("fff0c8")
	l.light_energy = 5.0
	l.spot_range = 20.0
	l.spot_angle = 32.0
	root.add_child(l)


static func motor(i: int) -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	var c: Color = [Color("d83a30"), Color("2f62c0"), Color("30a070")][i % 3]
	for z in [-0.62, 0.62]:
		k.cyl(Vector3(0, 0.3, z), 0.3, 0.3, 0.12, Color("222226"), 12, Vector3(0, 0, PI / 2))
	k.box(Vector3(0, 0.55, 0.0), Vector3(0.26, 0.3, 1.0), c)
	k.box(Vector3(0, 0.8, 0.25), Vector3(0.28, 0.1, 0.75), Color("26262c"))
	k.box(Vector3(0, 0.85, -0.5), Vector3(0.24, 0.6, 0.14), c, Vector3(0.3, 0, 0))
	k.box(Vector3(0, 1.12, -0.42), Vector3(0.66, 0.05, 0.06), Color("3a3c44"))
	# kaleng kerupuk raksasa
	for x in [-0.56, 0.56]:
		k.box(Vector3(x, 0.95, 0.42), Vector3(0.58, 1.15, 0.72), Color("c9d2d8"))
		k.box(Vector3(x * 1.02, 0.95, 0.42), Vector3(0.6, 0.5, 0.52), Color("f0b83a"))
		k.box(Vector3(x, 1.55, 0.42), Vector3(0.6, 0.08, 0.74), Color("d83a30"))
	k.node(root)
	var p := person(Color("e8742c"), 1)
	p.position = Vector3(0, 0.2, 0.05)
	p.get_node("LegL").rotation.x = 1.2
	p.get_node("LegR").rotation.x = 1.2
	p.get_node("ArmL").rotation.x = 1.15
	p.get_node("ArmR").rotation.x = 1.15
	root.add_child(p)
	Kit.new().cyl(Vector3(0, 0.98, -0.6), 0.1, 0.1, 0.05, Color.WHITE, 8, Vector3(PI / 2, 0, 0)).node(root).material_override = Kit.glow(Color("fff2c4"), 3.0)
	_lampu(root, Vector3(0, 1.0, -0.7))
	return root


static func cow() -> Node3D:
	var root := Node3D.new()
	var c := Color("c88a55")
	var k := Kit.new()
	k.box(Vector3(0, 1.05, 0.1), Vector3(0.72, 0.72, 1.6), c)
	k.ball(Vector3(0, 1.38, -0.45), Vector3(0.32, 0.26, 0.36), c.darkened(0.05), 8)
	k.box(Vector3(0, 0.78, 0.15), Vector3(0.6, 0.18, 1.3), Color("f0e2cc"))
	k.box(Vector3(0, 1.32, -0.88), Vector3(0.38, 0.42, 0.5), c)
	k.box(Vector3(0, 1.22, -1.16), Vector3(0.34, 0.26, 0.2), Color("f0dcc8"))
	for x in [-1, 1]:
		k.box(Vector3(0.09 * x, 1.23, -1.265), Vector3(0.05, 0.05, 0.02), Color("5a3a30"))
		k.ball(Vector3(0.2 * x, 1.42, -1.0), Vector3(0.035, 0.05, 0.045), Color("151015"), 6)
		k.box(Vector3(0.29 * x, 1.42, -0.8), Vector3(0.22, 0.1, 0.06), c.darkened(0.1), Vector3(0, 0, -0.3 * x))
		k.cyl(Vector3(0.16 * x, 1.62, -0.8), 0.0, 0.05, 0.22, Color("f4ead2"), 6, Vector3(0, 0, -0.35 * x))
	k.box(Vector3(0, 0.95, 0.94), Vector3(0.06, 0.6, 0.06), c.darkened(0.25), Vector3(-0.2, 0, 0))
	k.cyl(Vector3(0, 1.02, -0.72), 0.1, 0.13, 0.16, Color("e8b83a"), 7)
	k.node(root)
	for sx in [-1, 1]:
		for z in [-0.5, 0.7]:
			var l := Node3D.new()
			l.name = ("LegL" if (sx < 0) == (z < 0) else "LegR") + ("" if z < 0 else "2")
			l.position = Vector3(0.24 * sx, 0.72, z)
			Kit.new().box(Vector3(0, -0.32, 0), Vector3(0.17, 0.66, 0.18), c.darkened(0.08)).box(Vector3(0, -0.68, 0), Vector3(0.19, 0.1, 0.2), Color("3a2a26")).node(l)
			root.add_child(l)
	return root


static func goat() -> Node3D:
	var root := Node3D.new()
	var c := Color("f4efe4")
	var k := Kit.new()
	k.ball(Vector3(0, 0.56, 0.05), Vector3(0.24, 0.23, 0.38), c, 10)
	k.ball(Vector3(0, 0.6, 0.28), Vector3(0.2, 0.2, 0.18), Color("8a5a3a"), 8)
	k.cyl(Vector3(0, 0.76, -0.3), 0.09, 0.13, 0.34, c, 7, Vector3(-0.5, 0, 0))
	k.node(root)
	var h := Node3D.new()
	h.name = "Head"
	h.position = Vector3(0, 0.88, -0.36)
	var hk := Kit.new()
	hk.box(Vector3(0, 0.02, -0.08), Vector3(0.19, 0.2, 0.26), c)
	hk.box(Vector3(0, -0.04, -0.25), Vector3(0.14, 0.12, 0.12), Color("f0d0bc"))
	hk.box(Vector3(0, -0.17, -0.2), Vector3(0.05, 0.14, 0.05), Color("d8cfc0"))
	for x in [-1, 1]:
		hk.ball(Vector3(0.1 * x, 0.06, -0.13), Vector3(0.02, 0.035, 0.03), Color("f0b030"), 6)
		hk.ball(Vector3(0.112 * x, 0.06, -0.135), Vector3(0.012, 0.012, 0.022), Color("101010"), 5)
		hk.box(Vector3(0.16 * x, 0.05, 0.0), Vector3(0.14, 0.05, 0.07), Color("8a5a3a"), Vector3(0, 0, -0.5 * x))
		hk.cyl(Vector3(0.06 * x, 0.2, 0.03), 0.0, 0.035, 0.2, Color("6a5a4a"), 5, Vector3(0.6, 0, 0))
	hk.node(h)
	root.add_child(h)
	for sx in [-1, 1]:
		for z in [-0.18, 0.26]:
			var l := Node3D.new()
			l.name = ("LegL" if (sx < 0) == (z < 0) else "LegR") + ("" if z < 0 else "2")
			l.position = Vector3(0.12 * sx, 0.42, z)
			Kit.new().box(Vector3(0, -0.2, 0), Vector3(0.08, 0.42, 0.08), c.darkened(0.06)).box(Vector3(0, -0.4, 0), Vector3(0.09, 0.05, 0.1), Color("3a2a26")).node(l)
			root.add_child(l)
	root.scale = Vector3.ONE * 1.2
	return root


static func duck(i := 0) -> Node3D:
	var root := Node3D.new()
	var c: Color = Color("fffaf0") if i % 3 else Color("8a6a4a")
	var k := Kit.new()
	k.ball(Vector3(0, 0.24, 0.02), Vector3(0.12, 0.11, 0.2), c, 8)
	k.cyl(Vector3(0, 0.4, -0.13), 0.045, 0.06, 0.26, c, 6)
	k.ball(Vector3(0, 0.55, -0.15), Vector3(0.075, 0.07, 0.085), c, 8)
	k.box(Vector3(0, 0.53, -0.26), Vector3(0.08, 0.03, 0.12), Color("f5a020"))
	k.box(Vector3(0, 0.3, 0.22), Vector3(0.1, 0.04, 0.12), c, Vector3(-0.5, 0, 0))
	for x in [-1, 1]:
		k.ball(Vector3(0.06 * x, 0.57, -0.19), Vector3(0.012, 0.016, 0.014), Color.BLACK, 5)
	k.node(root)
	for sx in [-1, 1]:
		var l := Node3D.new()
		l.name = "LegL" if sx < 0 else "LegR"
		l.position = Vector3(0.05 * sx, 0.14, 0.02)
		Kit.new().box(Vector3(0, -0.07, 0), Vector3(0.025, 0.14, 0.025), Color("f5a020")).box(Vector3(0, -0.135, -0.03), Vector3(0.09, 0.012, 0.1), Color("f5a020")).node(l)
		root.add_child(l)
	root.scale = Vector3.ONE * 1.35
	return root


static func boulder(i: int) -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	k.ball(Vector3.ZERO, Vector3(0.75, 0.7, 0.72), Color("8a8486"), 7)
	k.ball(Vector3(0.25, 0.2, 0.15), Vector3(0.5, 0.52, 0.5), Color("9a9496"), 6)
	k.ball(Vector3(-0.25, -0.15, -0.2), Vector3(0.5, 0.48, 0.5), Color("767074"), 6)
	k.ball(Vector3(0.1, 0.5, -0.2), Vector3(0.36, 0.2, 0.34), Color("6a8a4c"), 6)
	k.node(root)
	return root


static func scarecrow() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	k.cyl(Vector3(0, 0.55, 0), 0.03, 0.03, 1.1, KAYU, 5)
	k.cyl(Vector3(0, 0.72, 0), 0.03, 0.03, 1.1, KAYU, 5, Vector3(0, 0, PI / 2))
	k.box(Vector3(0, 0.6, 0), Vector3(0.4, 0.42, 0.16), Color("d8503a"))
	for x in [-0.36, 0.36]:
		k.box(Vector3(x, 0.72, 0), Vector3(0.34, 0.14, 0.14), Color("d8503a").darkened(0.1))
		k.box(Vector3(x * 1.55, 0.72, 0), Vector3(0.12, 0.1, 0.1), Color("e0c070"))
	k.ball(Vector3(0, 1.0, 0), Vector3(0.15, 0.16, 0.15), Color("e6cf98"), 8)
	k.cyl(Vector3(0, 1.17, 0), 0.02, 0.32, 0.2, Color("c9a550"), 10)
	for x in [-0.05, 0.05]:
		k.box(Vector3(x, 1.02, -0.145), Vector3(0.03, 0.05, 0.02), Color("201820"))
	k.node(root)
	return root


# =============================================================== versi 2: alat, makhluk, dan kendaraan baru

## Jaring bergagang panjang milik kernet, dipasang di tangan atau di punggung
static func jaring() -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(0, -0.5, 0)
	root.rotation.x = 1.45
	Kit.new().cyl(Vector3(0, 0, -0.55), 0.020, 0.024, 1.6, Color("c9a05a"), 6, Vector3(PI / 2, 0, 0)).cyl(Vector3(0, 0, 0.12), 0.030, 0.030, 0.3, Color("3f6fa8"), 6, Vector3(PI / 2, 0, 0)).node(root)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.285
	tm.outer_radius = 0.325
	tm.rings = 20
	tm.ring_segments = 6
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color("3f8fd8")
	ring.material_override = rm
	ring.position = Vector3(0, 0, -1.64)
	ring.rotation.x = PI / 2 - 0.35
	root.add_child(ring)
	var kantong := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09
	cm.bottom_radius = 0.30
	cm.height = 0.42
	cm.radial_segments = 14
	cm.rings = 4
	cm.cap_bottom = false
	kantong.mesh = cm
	var km := StandardMaterial3D.new()
	km.albedo_color = Color(1.0, 0.98, 0.90, 0.42)
	km.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	km.cull_mode = BaseMaterial3D.CULL_DISABLED
	km.roughness = 1.0
	kantong.material_override = km
	kantong.position = Vector3(0, 0, 0)
	ring.add_child(kantong)
	kantong.position.y = 0.21
	return root


static func jembatan_beton(L: float) -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	k.box(Vector3(0, -0.30, 0), Vector3(7.6, 0.55, L + 1.8), Color("9a9ca0"))
	k.box(Vector3(0, -0.015, 0), Vector3(7.0, 0.06, L + 1.6), Color("5a5c66"))
	for i in int(L / 7.0):
		k.box(Vector3(0, 0.02, -L * 0.5 + 3.0 + i * 7.0), Vector3(0.14, 0.012, 3.0), Color("e8dfc4"))
	for sx in [-1, 1]:
		k.box(Vector3(3.55 * sx, 0.42, 0), Vector3(0.22, 0.95, L + 1.2), Color("b4b6b8"))
		k.box(Vector3(3.55 * sx, 0.94, 0), Vector3(0.34, 0.10, L + 1.2), Color("e9e4d6"))
		for i in int(L / 4.0) + 1:
			k.box(Vector3(3.44 * sx, 0.50, -L * 0.5 + i * 4.0), Vector3(0.06, 0.5, 0.7), Color("f2b01e") if i % 2 else Color("2b2d33"))
	var n := maxi(1, int(L / 16.0))
	for i in n:
		var z := -L * 0.5 + (i + 0.5) * L / n
		k.box(Vector3(0, -0.85, z), Vector3(7.0, 0.6, 1.4), Color("85878c"))
		for x in [-2.4, 2.4]:
			k.cyl(Vector3(x, -9.0, z), 0.55, 0.65, 16.0, Color("8d8f94"), 9)
	k.node(root)
	return root


static func ukuran_gedung(v: int) -> Vector3:
	return {10: Vector3(8.4, 9.0, 8.0), 11: Vector3(8.4, 9.0, 8.0), 12: Vector3(8.4, 9.0, 8.0), 13: Vector3(11.0, 6.0, 9.0), 14: Vector3(9.0, 16.0, 9.0), 15: Vector3(10.0, 5.0, 7.0)}.get(v, Vector3(8, 6, 8))


static func babi() -> Node3D:
	var root := Node3D.new()
	var c := Color("4a3a32")
	var k := Kit.new()
	k.ball(Vector3(0, 0.62, 0.05), Vector3(0.33, 0.36, 0.60), c, 10)
	k.ball(Vector3(0, 0.74, -0.30), Vector3(0.31, 0.36, 0.36), c.darkened(0.06), 9)
	k.ball(Vector3(0, 0.60, -0.72), Vector3(0.22, 0.23, 0.30), c.lightened(0.05), 9)
	k.cyl(Vector3(0, 0.52, -1.02), 0.10, 0.13, 0.22, Color("8a6458"), 8, Vector3(PI / 2, 0, 0))
	for x in [-1.0, 1.0]:
		k.ball(Vector3(0.045 * x, 0.52, -1.135), Vector3(0.022, 0.03, 0.012), Color("2a1a18"), 5)
		k.cyl(Vector3(0.13 * x, 0.52, -0.98), 0.0, 0.03, 0.20, Color("f4efe0"), 5, Vector3(-0.5, 0, -0.5 * x))
		k.ball(Vector3(0.12 * x, 0.70, -0.90), Vector3(0.028, 0.034, 0.02), Color("f8d23a"), 6)
		k.cyl(Vector3(0.17 * x, 0.88, -0.58), 0.0, 0.09, 0.2, c.darkened(0.2), 5, Vector3(0.3, 0, -0.35 * x))
	for i in 7:
		k.cyl(Vector3(0, 1.06 - 0.02 * i * i * 0.4, -0.42 + i * 0.14), 0.0, 0.06, 0.20, Color("2c211c"), 4, Vector3(0.5, 0, 0))
	k.cyl(Vector3(0, 0.72, 0.68), 0.015, 0.02, 0.26, c, 5, Vector3(0.9, 0, 0))
	k.node(root)
	for q in [["LegL", -1, -0.34], ["LegR", 1, -0.34], ["LegL2", 1, 0.38], ["LegR2", -1, 0.38]]:
		var l := Node3D.new()
		l.name = q[0]
		l.position = Vector3(0.17 * q[1], 0.40, q[2])
		Kit.new().cyl(Vector3(0, -0.18, 0), 0.075, 0.05, 0.38, c.darkened(0.12), 6).box(Vector3(0, -0.38, -0.02), Vector3(0.10, 0.05, 0.12), Color("1f1814")).node(l)
		root.add_child(l)
	root.scale = Vector3.ONE * 1.15
	return root


static func penyu() -> Node3D:
	var root := Node3D.new()
	var hijau := Color("6fa06a")
	var k := Kit.new()
	k.ball(Vector3(0, 0.26, 0), Vector3(0.50, 0.27, 0.62), Color("5a6b3a"), 14)
	k.ball(Vector3(0, 0.17, 0), Vector3(0.56, 0.12, 0.68), Color("c9b98a"), 14)
	for q in [[0, 0, 0.17], [0, -0.32, 0.14], [0, 0.32, 0.14], [0.26, -0.16, 0.13], [-0.26, -0.16, 0.13], [0.26, 0.17, 0.13], [-0.26, 0.17, 0.13]]:
		var y: float = 0.26 + 0.27 * sqrt(maxf(0.0, 1.0 - pow(q[0] / 0.50, 2) - pow(q[1] / 0.62, 2)))
		k.cyl(Vector3(q[0], y - 0.012, q[1]), q[2] * 0.8, q[2], 0.035, Color("8f9a4e"), 6, Vector3(q[1] * 0.9, 0, -q[0] * 1.1))
	k.ball(Vector3(0, 0.27, -0.78), Vector3(0.15, 0.13, 0.19), hijau, 10)
	for x in [-1.0, 1.0]:
		k.ball(Vector3(0.10 * x, 0.32, -0.88), Vector3(0.026, 0.034, 0.024), Color("1c1a18"), 6)
	k.node(root)
	for q in [["LegL", -1, -0.36, 0.62], ["LegR", 1, -0.36, 0.62], ["LegL2", 1, 0.46, 0.34], ["LegR2", -1, 0.46, 0.34]]:
		var l := Node3D.new()
		l.name = q[0]
		l.position = Vector3(0.36 * q[1], 0.15, q[2])
		Kit.new().ball(Vector3(q[3] * 0.45 * q[1], -0.04, 0.10), Vector3(q[3] * 0.55, 0.045, 0.14), hijau, 8).node(l)
		root.add_child(l)
	return root


static func kayu_apung() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	k.cyl(Vector3(0, 0.35, 0), 0.34, 0.38, 3.2, Color("7a5636"), 9, Vector3(0, 0, PI / 2))
	for x in [-1.61, 1.61]:
		k.cyl(Vector3(x, 0.35, 0), 0.30, 0.30, 0.03, Color("d9b27a"), 9, Vector3(0, 0, PI / 2))
	k.cyl(Vector3(0.5, 0.72, 0.1), 0.07, 0.11, 0.5, Color("6b4a2e"), 6, Vector3(0.4, 0, 0.3))
	for i in 4:
		k.ball(Vector3(-1.0 + i * 0.6, 0.66, 0.12 * (i % 2)), Vector3(0.26, 0.07, 0.2), Color("6a9a48"), 6)
	k.node(root)
	return root


static func batu_api() -> Node3D:
	var root := Node3D.new()
	Kit.new().ball(Vector3.ZERO, Vector3(0.66, 0.60, 0.66), Color("2c2426"), 7).ball(Vector3(0.22, 0.2, 0.1), Vector3(0.46, 0.42, 0.5), Color("3a2c2c"), 6).node(root)
	var g := Kit.new()
	for i in 9:
		var a := i * 2.4
		var y := -0.5 + i * 0.12
		var r := sqrt(maxf(0.0, 0.40 - y * y))
		g.ball(Vector3(cos(a) * r, y, sin(a) * r), Vector3(0.14, 0.10, 0.14), Color.WHITE, 5)
	g.node(root).material_override = Kit.glow(Color("ff6a1e"), 3.0)
	return root


## Truk muatan besar yang jalannya pelan
static func truk_besar(i: int) -> Node3D:
	var root := Node3D.new()
	var c: Color = [Color("d8a02c"), Color("3f78b8"), Color("b8463a")][i % 3]
	var hitam := Color("2b2d33")
	var k := Kit.new()
	k.box(Vector3(0, 0.75, 0.2), Vector3(1.7, 0.25, 6.6), hitam)
	k.box(Vector3(0, 1.55, -2.65), Vector3(2.3, 1.5, 1.5), c)
	k.box(Vector3(0, 2.55, -2.55), Vector3(2.2, 0.75, 1.25), c.lightened(0.08))
	k.box(Vector3(0, 2.52, -3.20), Vector3(1.95, 0.62, 0.05), Color("26303c"))
	k.box(Vector3(0, 2.98, -2.55), Vector3(2.3, 0.10, 1.4), Color("f4efe0"))
	k.box(Vector3(0, 1.05, -3.43), Vector3(2.3, 0.35, 0.1), Color("f4efe0"))
	for x in [-1.0, 1.0]:
		k.box(Vector3(x * 1.13, 2.5, -2.55), Vector3(0.04, 0.55, 0.95), Color("26303c"))
	# bak tinggi dengan terpal
	k.box(Vector3(0, 1.05, 1.0), Vector3(2.4, 0.16, 5.0), Color("7a5636"))
	for x in [-1.16, 1.16]:
		k.box(Vector3(x, 1.85, 1.0), Vector3(0.1, 1.5, 5.0), c.darkened(0.15))
		for j in 5:
			k.box(Vector3(x * 1.04, 1.85, -1.3 + j * 1.15), Vector3(0.08, 1.5, 0.14), Color("f4efe0"))
	k.box(Vector3(0, 1.85, 3.46), Vector3(2.4, 1.5, 0.1), c.darkened(0.15))
	k.oval(Vector3(0, 2.7, 1.0), 0.9, 1.2, 0.5, 2.15, Color("c8762c"), 10)
	k.box(Vector3(0, 1.0, 3.53), Vector3(0.7, 0.2, 0.02), Color.WHITE)
	k.node(root)
	_teks(root, ["SABAR BRO", "PULANG MALU", "DOA IBU"][i % 3], 72, 0.0048, Color("fff0c0"), Vector3(0, 1.9, 3.53), 0.0).outline_size = 12
	for p in [Vector3(-1.0, 0.5, -2.4), Vector3(1.0, 0.5, -2.4), Vector3(-1.0, 0.5, 1.7), Vector3(1.0, 0.5, 1.7), Vector3(-1.0, 0.5, 2.8), Vector3(1.0, 0.5, 2.8)]:
		var w := MeshInstance3D.new()
		w.mesh = roda()
		w.position = p
		w.scale = Vector3(1.1, 1.18, 1.18)
		root.add_child(w)
	for x in [-0.9, 0.9]:
		var r := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.28, 0.16, 0.04)
		r.mesh = bm
		r.material_override = Kit.glow(Color("d82a1e"), 2.2)
		r.position = Vector3(x, 1.0, 3.55)
		root.add_child(r)
		_lampu(root, Vector3(x * 0.95, 1.35, -3.44))
	return root


static func becak(i: int) -> Node3D:
	var root := Node3D.new()
	var c: Color = [Color("d8483a"), Color("2f8fe0"), Color("38a169")][i % 3]
	var k := Kit.new()
	k.box(Vector3(0, 0.62, -0.55), Vector3(1.0, 0.18, 0.8), c)
	k.box(Vector3(0, 0.95, -0.18), Vector3(1.0, 0.7, 0.1), c.darkened(0.1))
	for x in [-0.5, 0.5]:
		k.box(Vector3(x, 0.85, -0.55), Vector3(0.07, 0.45, 0.8), Color("f2c83a"))
		k.box(Vector3(x, 1.45, -0.2), Vector3(0.05, 0.9, 0.05), Color("8d949c"))
	k.oval(Vector3(0, 1.85, -0.5), 0.45, 0.62, 0.22, 1.0, Color("f2c83a"), 10)
	k.box(Vector3(0, 0.62, 0.55), Vector3(0.07, 0.07, 1.5), Color("8d949c"), Vector3(0.12, 0, 0))
	k.box(Vector3(0, 1.0, 0.75), Vector3(0.16, 0.08, 0.3), Color("2b2d33"))
	k.node(root)
	for p in [Vector3(-0.58, 0.36, -0.5), Vector3(0.58, 0.36, -0.5), Vector3(0, 0.36, 1.15)]:
		var w := MeshInstance3D.new()
		w.mesh = Kit.cached("roda_becak", func():
			var q := Kit.new()
			for a in 12:
				var t := a * TAU / 12
				q.box(Vector3(0, cos(t) * 0.34, sin(t) * 0.34), Vector3(0.05, 0.05, 0.19), Color("26262a"), Vector3(-t, 0, 0))
			for a in 3:
				q.box(Vector3.ZERO, Vector3(0.02, 0.66, 0.02), Color("c8ccd0"), Vector3(a * PI / 3, 0, 0))
			return q.mesh())
		w.position = p
		root.add_child(w)
	var o := person([Color("7a5ab0"), Color("c8703a"), Color("4a8a8a")][i % 3], 0)
	o.position = Vector3(0, 0.36, 0.72)
	o.get_node("LegL").rotation.x = 0.9
	o.get_node("LegR").rotation.x = 0.4
	o.get_node("ArmL").rotation.x = 1.0
	o.get_node("ArmR").rotation.x = 1.0
	root.add_child(o)
	return root


## Sisa jembatan di bibir celah: papan patah dan palang. Sumbu Z menjauhi celah.
static func bibir_jembatan() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	var kayu := Color("a87b4c")
	for i in 9:
		var x := -3.2 + i * 0.8
		var L := 1.0 + 0.55 * absf(sin(i * 2.7))
		k.box(Vector3(x, -0.05, 0.8 - L * 0.5), Vector3(0.72, 0.11, L + 1.4), kayu.darkened(0.05 + 0.12 * fmod(i * 0.618, 1.0)), Vector3(0.03 * sin(i * 1.7), 0.03 * sin(i * 3.1), 0))
	for sx in [-1, 1]:
		k.box(Vector3(3.55 * sx, 0.9, 0.4), Vector3(0.42, 2.7, 0.42), Color("e9e1cc"))
		k.cyl(Vector3(3.55 * sx, 2.45, 0.4), 0.0, 0.40, 0.5, Color("c9503a"), 4, Vector3(0, PI / 4, 0))
		k.box(Vector3(2.9 * sx, -0.4, -0.3), Vector3(0.3, 0.3, 2.6), Color("6b4a30"), Vector3(0.25, 0, 0))
		k.box(Vector3(3.5 * sx, 0.9, 2.4), Vector3(0.12, 0.14, 3.6), Color("93693f"), Vector3(0.05, 0, 0))
		k.box(Vector3(3.5 * sx, 0.45, 2.4), Vector3(0.12, 0.14, 3.6), Color("93693f"))
	k.node(root)
	return root


## Pohon tumbang melintang di jalan. Batang sepanjang sumbu X, akar di +X, tajuk di -X.
static func pohon_tumbang() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	var kulit := Color("4a3222")
	k.cyl(Vector3(0.9, 0.52, 0), 0.40, 0.50, 5.0, kulit, 10, Vector3(0, 0, -PI / 2 - 0.03))
	k.cyl(Vector3(-1.62, 0.60, 0), 0.36, 0.36, 0.05, Color("a07c50"), 10, Vector3(0, 0, -PI / 2 - 0.03))
	for i in 7:       # akar tercabut
		var a := i * TAU / 7.0
		k.cyl(Vector3(3.55, 0.62 + sin(a) * 0.55, cos(a) * 0.6), 0.05, 0.16, 1.1, Color("3c2a1e"), 6, Vector3(cos(a) * 0.9 - PI / 2 * 0.0, 0, -PI / 2 + sin(a) * 0.8))
	k.ball(Vector3(3.35, 0.55, 0), Vector3(0.45, 0.85, 0.85), Color("3a2a20"), 8)
	for q in [[-0.6, 1.0, 0.3, 0.9, 0.5], [0.4, 1.05, -0.25, 0.8, -0.5], [1.5, 1.0, 0.2, 0.6, 0.35]]:      # cabang patah
		k.cyl(Vector3(q[0], q[1], q[2]), 0.05, 0.11, q[3], kulit.darkened(0.1), 6, Vector3(q[4], 0, 0.35))
	for i in 9:       # lumut dan daun
		k.ball(Vector3(-1.2 + i * 0.52, 0.95 - i * 0.012, 0.16 * sin(i * 2.1)), Vector3(0.36, 0.10, 0.28), Color("4c7434") if i % 2 else Color("3e6530"), 6)
	for i in 5:
		k.ball(Vector3(-1.5 + 0.35 * sin(i * 2.4), 0.45 + 0.3 * (i % 3), 0.55 * cos(i * 1.9)), Vector3(0.42, 0.34, 0.42), Color("35592a") if i % 2 else Color("456f34"), 7)
	k.node(root)
	return root


# ---------------------------------------------------------------- kota

const NYALA := 0.0       # warna dengan alpha 0 = menyala (jendela, papan toko), lihat GEDUNG di world.gd


static func _ny(c: Color) -> Color:
	return Color(c.r, c.g, c.b, NYALA)


## Gedung kota, muka menghadap +Z. 0-2 ruko, 3 warung modern, 4 kantor tinggi, 5 kos dengan toren
static func gedung(v: int) -> ArrayMesh:
	var k := Kit.new()
	var hangat := Color("ffc873")
	var dingin := Color("bfe4f2")
	var gelap := Color("33404c")
	match v:
		0, 1, 2:
			var lt: int = [2, 3, 2][v]
			var c: Color = [Color("e8a08c"), Color("7fc4bc"), Color("f0cf78")][v]
			var tr := c.lightened(0.45)
			var h := 0.6 + lt * 3.2
			k.box(Vector3(0, h * 0.5, -0.3), Vector3(8.4, h, 7.4), c)
			k.box(Vector3(0, h + 0.25, -0.3), Vector3(8.6, 0.6, 7.6), tr)
			k.box(Vector3(0, h + 0.62, 3.2), Vector3(8.6, 0.35, 0.3), c.darkened(0.12))
			for x in [-4.12, 0.0, 4.12]:
				k.box(Vector3(x, h * 0.5, 3.45), Vector3(0.28, h, 0.22), tr)
			for x in [-2.06, 2.06]:       # lantai dasar: rolling door atau toko terang
				if (v == 0 and x < 0.0) or v == 2:
					k.box(Vector3(x, 1.55, 3.42), Vector3(3.5, 2.7, 0.06), _ny(hangat))
					for i in 4:
						k.box(Vector3(x - 1.25 + i * 0.82, 0.75, 3.58), Vector3(0.62, 0.9, 0.3), [Color("d8503f"), Color("4a90c8"), Color("e8b84a"), Color("6aa84f")][i])
				else:
					k.box(Vector3(x, 1.55, 3.42), Vector3(3.5, 2.7, 0.06), Color("8f98a2"))
					for i in 7:
						k.box(Vector3(x, 0.42 + i * 0.38, 3.46), Vector3(3.5, 0.05, 0.05), Color("6f7882"))
				k.box(Vector3(x, 3.12, 4.05), Vector3(3.75, 0.10, 1.5), [Color("c8453c"), Color("2f7f78"), Color("3f6fb0")][v], Vector3(0.22, 0, 0))
			k.box(Vector3(0, 3.62, 3.62), Vector3(7.4, 0.72, 0.16), [Color("fff2d8"), Color("20506a"), Color("fff2d8")][v])
			for f in range(1, lt):
				var y := 0.6 + f * 3.2 + 1.55
				for i in 4:
					var x := -3.1 + i * 2.07
					var on := (i * 7 + f * 5 + v * 3) % 4 == 0
					k.box(Vector3(x, y, 3.42), Vector3(1.32, 1.5, 0.05), tr)
					k.box(Vector3(x, y, 3.45), Vector3(1.1, 1.28, 0.05), _ny(hangat * 0.85) if on else gelap)
					k.box(Vector3(x, y, 3.49), Vector3(0.06, 1.28, 0.04), tr)
				if v == 1:
					k.box(Vector3(0, y - 1.05, 3.95), Vector3(8.0, 0.12, 0.95), tr)
					for i in 9:
						k.box(Vector3(-3.9 + i * 0.975, y - 0.62, 4.36), Vector3(0.05, 0.8, 0.05), Color("4a5560"))
					k.box(Vector3(0, y - 0.22, 4.36), Vector3(8.0, 0.06, 0.07), Color("4a5560"))
				else:
					for x in [-1.05, 3.1]:
						k.box(Vector3(x, y - 1.05, 3.62), Vector3(0.8, 0.5, 0.36), Color("e8ecef"))
			if v == 2:
				k.cyl(Vector3(2.4, h + 1.7, -1.6), 0.75, 0.75, 1.7, Color("e8762c"), 12)
				k.cyl(Vector3(2.4, h + 0.7, -1.6), 0.6, 0.6, 0.5, Color("8d949c"), 6)
		3:
			k.box(Vector3(0, 2.1, -0.4), Vector3(11.0, 4.2, 7.6), Color("f2efe6"))
			k.box(Vector3(0, 1.7, 3.42), Vector3(10.2, 2.6, 0.08), _ny(Color("e8f6ee")))
			for i in 6:
				k.box(Vector3(-5.0 + i * 2.0, 1.7, 3.48), Vector3(0.10, 2.6, 0.08), Color("4a5560"))
			for i in 5:
				k.box(Vector3(-4.0 + i * 2.0, 0.95, 3.46), Vector3(1.5, 0.9, 0.06), [Color("d8503f"), Color("e8b84a"), Color("4a90c8"), Color("6aa84f"), Color("b06ab8")][i])
			k.box(Vector3(0, 3.65, 3.62), Vector3(11.0, 1.0, 0.36), _ny(Color("2faa6a")))
			k.box(Vector3(0, 3.06, 3.64), Vector3(11.0, 0.18, 0.40), _ny(Color("ffc42e")))
			k.box(Vector3(0, 3.05, 4.2), Vector3(11.0, 0.10, 1.4), Color("e8ecef"))
		4:
			k.box(Vector3(0, 8.0, 0), Vector3(9.0, 16.0, 8.6), Color("8fa0b4"))
			k.box(Vector3(0, 16.3, 0), Vector3(9.4, 0.7, 9.0), Color("6f8094"))
			k.box(Vector3(0, 1.7, 4.32), Vector3(8.2, 2.8, 0.06), _ny(dingin))
			k.box(Vector3(0, 3.4, 4.9), Vector3(8.6, 0.22, 1.6), Color("56677c"))
			for sisi in 3:
				for f in range(1, 5):
					for i in 5:
						var on := (i * 5 + f * 7 + sisi * 3) % 5 == 0
						var u := -3.4 + i * 1.7
						var p := Vector3(u, 2.0 + f * 3.0, 4.32) if sisi == 0 else Vector3((4.52 if sisi == 1 else -4.52), 2.0 + f * 3.0, u)
						k.box(p, Vector3(1.25, 1.7, 0.06) if sisi == 0 else Vector3(0.06, 1.7, 1.25), _ny((hangat if i % 2 else dingin) * 0.8) if on else gelap)
			k.box(Vector3(-2.0, 17.6, -1.0), Vector3(2.4, 2.2, 2.4), Color("7a8b9f"))
			k.cyl(Vector3(2.6, 18.6, 1.0), 0.05, 0.08, 4.2, Color("c8ccd2"), 5)
			k.ball(Vector3(2.6, 20.7, 1.0), Vector3(0.14, 0.14, 0.14), _ny(Color("ff4a3a")), 6)
		_:
			var c := Color("d8b8d0")
			k.box(Vector3(0, 3.4, -0.4), Vector3(8.2, 6.8, 7.2), c)
			var pr := PrismMesh.new()
			pr.size = Vector3(9.4, 1.9, 8.4)
			k.add(pr, Kit.xf(Vector3(0, 7.75, -0.4)), Color("a8482f"))
			k.box(Vector3(0, 3.42, 3.75), Vector3(8.2, 0.14, 1.3), c.lightened(0.4))
			for f in 2:
				for i in 4:
					var x := -3.05 + i * 2.03
					var on := (i + f * 2) % 3 == 0
					k.box(Vector3(x - 0.36, 1.35 + f * 3.4, 3.24), Vector3(0.85, 2.1, 0.06), Color("6b4a2e"))
					k.box(Vector3(x + 0.55, 1.75 + f * 3.4, 3.24), Vector3(0.72, 1.0, 0.06), _ny(hangat * 0.85) if on else gelap)
			for i in 9:
				k.box(Vector3(-4.0 + i * 1.0, 3.95, 4.36), Vector3(0.05, 0.95, 0.05), Color("f4efe6"))
			k.box(Vector3(0, 4.42, 4.36), Vector3(8.2, 0.07, 0.07), Color("f4efe6"))
			for i in 5:       # jemuran
				k.box(Vector3(-3.4 + i * 0.62, 3.98, 4.44), Vector3(0.46, 0.7, 0.03), [Color("e8564a"), Color("f4efe6"), Color("4a90c8"), Color("f0c040"), Color("6aa84f")][i])
	return k.mesh()


const UKURAN := [Vector3(8.4, 7.0, 7.6), Vector3(8.4, 10.2, 7.6), Vector3(8.4, 7.0, 7.6), Vector3(11.0, 4.6, 7.8), Vector3(9.0, 16.0, 8.6), Vector3(8.2, 7.0, 7.4)]


static func _bulat() -> ArrayMesh:
	return Kit.cached("bulat_lampu", func(): return Kit.new().cyl(Vector3.ZERO, 0.195, 0.195, 0.06, Color.WHITE, 16, Vector3(PI / 2, 0, 0)).mesh())


## Tiang lampu lalu lintas; lampunya dinyalakan dari Khusus. Menghadap arah datangnya pikap (+Z)
static func lampu_lalin() -> Dictionary:
	var root := Node3D.new()
	var k := Kit.new()
	k.cyl(Vector3(0, 2.9, 0), 0.10, 0.14, 5.8, Color("3f4650"), 8)
	k.cyl(Vector3(1.9, 5.7, 0), 0.07, 0.07, 3.9, Color("3f4650"), 8, Vector3(0, 0, PI / 2))
	for p in [Vector3(3.3, 5.1, 0.0), Vector3(0, 3.0, 0.16)]:
		k.box(p, Vector3(0.50, 1.36, 0.30), Color("23272e"))
		k.box(p + Vector3(0, 0, -0.17), Vector3(0.74, 1.6, 0.03), Color("14171b"))
	for i in 5:
		k.box(Vector3(0, 0.25 + i * 0.34, 0), Vector3(0.30, 0.17, 0.30), Color("f0c22e") if i % 2 == 0 else Color("23272e"))
	k.node(root)
	var l := []
	for w in 3:
		var a := []
		for p in [Vector3(3.3, 5.1, 0.16), Vector3(0, 3.0, 0.32)]:
			var mi := MeshInstance3D.new()
			mi.mesh = _bulat()
			mi.position = p + Vector3(0, 0.42 - w * 0.42, 0)
			mi.layers = 2
			root.add_child(mi)
			a.append(mi)
		l.append(a)
	return {"root": root, "lampu": l}      # 0 merah, 1 kuning, 2 hijau


## Palang pintu kereta: tiang di pinggir, lengan menutup separuh jalan ke arah -X
static func palang() -> Dictionary:
	var root := Node3D.new()
	var k := Kit.new()
	k.cyl(Vector3(0, 1.7, 0), 0.10, 0.13, 3.4, Color("f4f4f4"), 8)
	k.box(Vector3(0, 0.55, 0), Vector3(0.62, 1.1, 0.62), Color("d8dce0"))
	for a in [PI / 4, -PI / 4]:
		k.box(Vector3(0, 3.35, 0.10), Vector3(1.5, 0.20, 0.05), Color("f4f4f4"), Vector3(0, 0, a))
		k.box(Vector3(0, 3.35, 0.13), Vector3(0.7, 0.21, 0.03), Color("d83a2e"), Vector3(0, 0, a))
	k.box(Vector3(0, 2.45, 0.08), Vector3(1.05, 0.42, 0.10), Color("23272e"))
	k.node(root)
	var lengan := Node3D.new()
	lengan.position = Vector3(0, 1.05, 0.20)
	root.add_child(lengan)
	var q := Kit.new()
	for i in 8:
		q.box(Vector3(-0.28 - i * 0.54, 0, 0), Vector3(0.54, 0.16, 0.07), Color("e23b2e") if i % 2 == 0 else Color("fdf8f0"))
	q.box(Vector3(0.55, 0, 0), Vector3(0.7, 0.34, 0.22), Color("4a5058"))
	q.node(lengan)
	var kedip := []
	for x in [-0.32, 0.32]:
		var mi := MeshInstance3D.new()
		mi.mesh = _bulat()
		mi.position = Vector3(x, 2.45, 0.16)
		mi.layers = 2
		root.add_child(mi)
		kedip.append(mi)
	return {"root": root, "lengan": lengan, "kedip": kedip}


## Satu gerbong menghadap -Z. i = 0 lokomotif
static func gerbong(i: int) -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	var w := Kit.new()
	if i == 0:
		k.box(Vector3(0, 2.0, 0), Vector3(2.7, 2.3, 12.4), Color("e8eef2"))
		k.box(Vector3(0, 1.35, 0), Vector3(2.76, 0.75, 12.44), Color("2f63b0"))
		k.box(Vector3(0, 2.2, 0), Vector3(2.77, 0.28, 12.45), Color("ee7a2a"))
		k.box(Vector3(0, 3.2, 3.4), Vector3(2.3, 0.35, 4.6), Color("9aa4ae"))
		k.box(Vector3(0, 2.75, -6.24), Vector3(2.3, 0.85, 0.08), Color("1c2a36"))
		k.box(Vector3(0, 0.7, -6.35), Vector3(2.5, 0.5, 0.5), Color("d83a2e"))
		for x in [-0.85, 0.85]:
			w.cyl(Vector3(x, 1.5, -6.30), 0.22, 0.22, 0.10, Color.WHITE, 12, Vector3(PI / 2, 0, 0))
		w.cyl(Vector3(0, 3.35, -6.1), 0.2, 0.2, 0.14, Color.WHITE, 12, Vector3(PI / 2, 0, 0))
	else:
		k.box(Vector3(0, 2.1, 0), Vector3(2.7, 2.5, 12.4), Color("f4f1e6") if i % 2 else Color("e8eef2"))
		k.box(Vector3(0, 1.15, 0), Vector3(2.76, 0.55, 12.44), Color("2f63b0") if i % 2 == 0 else Color("c8453c"))
		k.box(Vector3(0, 3.42, 0), Vector3(2.4, 0.25, 12.0), Color("8f99a3"))
		for x in [-1.37, 1.37]:
			for j in 7:
				w.box(Vector3(x, 2.35, -4.95 + j * 1.65), Vector3(0.05, 0.9, 1.15), Color.WHITE)
	for z in [-4.3, 4.3]:
		k.box(Vector3(0, 0.55, z), Vector3(2.1, 0.5, 2.8), Color("2b2f36"))
		for x in [-0.95, 0.95]:
			for dz in [-0.85, 0.85]:
				k.cyl(Vector3(x, 0.42, z + dz), 0.42, 0.42, 0.14, Color("4a4f58"), 12, Vector3(0, 0, PI / 2))
	k.node(root)
	w.node(root).material_override = Kit.glow(Color("fff2c4") if i == 0 else Color("ffd68a"), 3.5 if i == 0 else 1.1)
	if i == 0:
		var l := SpotLight3D.new()
		l.position = Vector3(0, 2.4, -6.5)
		l.rotation.x = -0.10
		l.light_color = Color("fff0c8")
		l.light_energy = 9.0
		l.spot_range = 55.0
		l.spot_angle = 24.0
		root.add_child(l)
	return root


## Proyek galian: barikade dan kerucut menutup separuh jalan. Tengahnya di titik asal, +X ke luar jalan
static func proyek() -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	for z in [-1.5, 1.5]:
		k.box(Vector3(0, 0.95, z), Vector3(3.2, 0.34, 0.08), Color("fdf8f0"))
		for i in 5:
			k.box(Vector3(-1.3 + i * 0.65, 0.95, z + 0.01 * signf(z)), Vector3(0.30, 0.35, 0.10), Color("e8662a"), Vector3(0, 0, 0.0))
		k.box(Vector3(0, 0.45, z), Vector3(3.2, 0.16, 0.06), Color("fdf8f0"))
		for x in [-1.4, 1.4]:
			k.box(Vector3(x, 0.5, z), Vector3(0.10, 1.0, 0.10), Color("6b6f78"))
	k.box(Vector3(0, 0.03, 0), Vector3(2.9, 0.06, 2.6), Color("4a382c"))
	k.ball(Vector3(0.5, 0.15, 0.2), Vector3(0.95, 0.55, 0.8), Color("6b4f3a"), 7)
	k.ball(Vector3(1.1, 0.12, -0.4), Vector3(0.6, 0.35, 0.6), Color("7a5c44"), 6)
	k.box(Vector3(-0.5, 0.55, -0.2), Vector3(0.07, 1.2, 0.07), Color("b98a55"), Vector3(0.25, 0, 0.3))
	for q in [Vector3(-1.7, 0, -2.6), Vector3(-1.0, 0, -4.2), Vector3(0.2, 0, -5.6), Vector3(-1.7, 0, 2.4)]:
		k.box(q + Vector3(0, 0.03, 0), Vector3(0.46, 0.06, 0.46), Color("2b2d33"))
		k.cyl(q + Vector3(0, 0.38, 0), 0.05, 0.19, 0.68, Color("f0702a"), 10)
		k.cyl(q + Vector3(0, 0.42, 0), 0.115, 0.145, 0.16, Color("fdf8f0"), 10)
	var n := k.node(root)
	var w := Kit.new()
	for x in [-1.4, 1.4]:
		w.ball(Vector3(x, 1.24, -1.5), Vector3(0.13, 0.13, 0.13), Color.WHITE, 8)
	w.node(root).material_override = Kit.glow(Color("ffa52e"), 3.0)
	n.name = "Badan"
	return root


## Gapura masuk kota
static func gapura(tulisan: String) -> Node3D:
	var root := Node3D.new()
	var k := Kit.new()
	for sx in [-1.0, 1.0]:
		var x: float = sx * 5.3
		k.box(Vector3(x, 0.4, 0), Vector3(2.0, 0.8, 2.0), Color("8d7a68"))
		k.box(Vector3(x, 2.8, 0), Vector3(1.4, 4.2, 1.4), Color("c8603c"))
		for i in 4:
			k.box(Vector3(x, 5.0 + i * 0.42, 0), Vector3(1.9 - i * 0.38, 0.30, 1.9 - i * 0.38), Color("e8d8b8") if i % 2 == 0 else Color("a84a30"))
		k.ball(Vector3(x, 6.8, 0), Vector3(0.22, 0.34, 0.22), Color("f0c040"), 8)
	k.box(Vector3(0, 5.2, 0), Vector3(9.4, 0.9, 0.5), Color("2f6f5a"))
	k.box(Vector3(0, 5.72, 0), Vector3(9.8, 0.16, 0.7), Color("e8d8b8"))
	k.box(Vector3(0, 4.68, 0), Vector3(9.8, 0.14, 0.7), Color("e8d8b8"))
	k.node(root).layers = 2
	var l := _tulis(root, tulisan, Vector3(0, 5.18, 0.28), 0.0068, Color("ffe9a8"))
	l.outline_size = 0
	return root


## Bara yang jatuh ke bak
static func bara_api() -> Node3D:
	var root := Node3D.new()
	Kit.new().ball(Vector3.ZERO, Vector3(0.20, 0.17, 0.20), Color("2c2426"), 7).node(root)
	var g := Kit.new()
	for i in 7:
		var a := i * 2.4
		var y := -0.10 + i * 0.045
		g.ball(Vector3(cos(a) * 0.15, y, sin(a) * 0.15), Vector3(0.09, 0.08, 0.09), Color.WHITE, 5)
	for i in 3:
		g.cyl(Vector3(0.07 * cos(i * 2.1), 0.27, 0.07 * sin(i * 2.1)), 0.0, 0.08, 0.34, Color.WHITE, 5, Vector3(0.25 * sin(i * 2.1), 0, -0.25 * cos(i * 2.1)))
	g.node(root).material_override = Kit.glow(Color("ff7a24"), 2.2)
	var l := OmniLight3D.new()
	l.light_color = Color("ff7a30")
	l.light_energy = 2.5
	l.omni_range = 3.5
	l.position.y = 0.4
	root.add_child(l)
	return root
