extends Node
## Data bersama: peta, jalan, muatan, hari, toko, tombol. Hampir semua angka permainan ada di sini.

const PORT := 4410
const MAX_PLAYERS := 4
const N_PL := 6                     # 4 orang + 2 bot
const BOT := 4                      # slot bot pertama
const NAMA_BOT := ["Asep", "Ujang"]
const NYAWA := 3

const DENDA := {"warga": 50000, "ayam": 20000, "bebek": 15000, "mobil": 75000, "sapi": 60000, "babi": 0, "penyu": 100000, "ojek": 10000, "lampu": 40000, "palang": 50000}
const BONUS_TERBANG := 5000
const BONUS_NYARIS := 5000
const BONUS_ABA := 3000             # aba-aba kernet yang tepat
const BONUS_JARING := 5000
const TITIP_KAMBING := 80000

enum { FOOT, DRIVER, BED, FALLEN, KERNET }
enum { LOBBY, DRIVE, RESULT }
const PERAN := {DRIVER: "Sopir", BED: "Penjaga bak", KERNET: "Kernet"}

const SULIT := [
	{"nama": "Santai", "waktu": 1.25, "guncang": 0.7, "kendur": 0.6, "target": 0.75, "monyet": -1},
	{"nama": "Normal", "waktu": 1.0, "guncang": 1.0, "kendur": 1.0, "target": 1.0, "monyet": 0},
	{"nama": "Edan", "waktu": 0.88, "guncang": 1.3, "kendur": 1.4, "target": 1.15, "monyet": 1},
]

# Bak dalam koordinat pikap (depan = -Z)
const BED_FLOOR := 0.92
const DINDING := 0.45               # tinggi dinding bak dari lantai
const BAK := AABB(Vector3(-1.16, 0.75, -0.86), Vector3(2.32, 2.9, 3.9))
const TALI_Z := [-0.15, 1.05, 2.2]  # letak tiga tali pengikat
const KURSI_SOPIR := Vector3(0.45, 0.62, -1.42)   # setir kanan
const KERNET_X := 1.36
const KERNET_Z := -1.12

const CARGO := {
	"karung": {"nama": "Karung kentang", "nilai": 80000, "massa": 34.0},
	"tomat": {"nama": "Peti tomat", "nilai": 50000, "massa": 14.0},
	"telur": {"nama": "Peti telur", "nilai": 110000, "massa": 9.0},
	"semangka": {"nama": "Semangka", "nilai": 35000, "massa": 8.0},
	"kol": {"nama": "Kol", "nilai": 15000, "massa": 3.5},
}
const LOAD := [
	["karung", Vector3(-0.72, 1.15, -0.42)], ["karung", Vector3(0.0, 1.15, -0.42)], ["karung", Vector3(0.72, 1.15, -0.42)],
	["tomat", Vector3(-0.74, 1.15, 0.2)], ["tomat", Vector3(0.0, 1.15, 0.2)], ["tomat", Vector3(0.74, 1.15, 0.2)],
	["telur", Vector3(-0.74, 1.09, 0.78)], ["telur", Vector3(0.74, 1.09, 0.78)], ["semangka", Vector3(0.0, 1.21, 0.8)],
	["semangka", Vector3(-0.72, 1.21, 1.35)], ["semangka", Vector3(0.0, 1.21, 1.4)], ["semangka", Vector3(0.72, 1.21, 1.35)],
	["kol", Vector3(-0.42, 1.14, 1.87)], ["kol", Vector3(0.42, 1.14, 1.87)], ["kol", Vector3(0.0, 1.14, 1.92)],
	["kol", Vector3(-0.72, 1.58, -0.42)], ["kol", Vector3(0.0, 1.58, -0.42)], ["kol", Vector3(0.72, 1.58, -0.42)],
	["tomat", Vector3(-0.74, 1.58, 0.2)], ["tomat", Vector3(0.0, 1.58, 0.2)], ["tomat", Vector3(0.74, 1.58, 0.2)],
	["semangka", Vector3(-0.74, 1.54, 0.8)], ["semangka", Vector3(0.74, 1.54, 0.8)],
	["telur", Vector3(0.0, 1.96, 0.2)], ["kol", Vector3(-0.66, 2.01, 0.2)], ["kol", Vector3(0.66, 2.01, 0.2)],
]
# Tumpukan tambahan, dipakai berurutan sesuai "ekstra" tiap hari
const EKSTRA := [
	["kol", Vector3(-0.36, 1.97, -0.42)], ["kol", Vector3(0.36, 1.97, -0.42)], ["semangka", Vector3(0.0, 1.66, 1.1)], ["kol", Vector3(-0.42, 1.56, 1.62)],
	["telur", Vector3(0.0, 2.22, 0.2)], ["kol", Vector3(0.42, 1.56, 1.62)], ["semangka", Vector3(0.0, 1.58, 1.98)], ["tomat", Vector3(0.0, 1.74, 0.72)],
]

# Jalan. t = detik sampai 05:00 pada kesulitan Normal.
const PETA := {
	"kelok": {"nama": "Kelok Kebun Teh", "t": 245.0, "aturan": "Tikungan berputar dan hutan monyet"},
	"tanjakan": {"nama": "Tanjakan Jantungan", "t": 195.0, "aturan": "Lewat puncak terlalu kencang, semua terbang"},
	"pantai": {"nama": "Pesisir Angin", "t": 215.0, "aturan": "Angin laut mendorong dari samping, ombak naik ke jalan"},
	"rimba": {"nama": "Rimba Lumpur", "t": 215.0, "aturan": "Jangan berhenti di lumpur, dan awas sungai"},
	"kota": {"nama": "Kota Subuh", "t": 235.0, "aturan": "Kereta, lampu merah, dan jalanan ramai"},
	"lahar": {"nama": "Lereng Merapi", "t": 205.0, "aturan": "Awan panas mengejar dari belakang"},
}
const PETA_URUT := ["kelok", "tanjakan", "pantai", "rimba", "kota", "lahar"]

const HARI := [
	{"nama": "Senin", "peta": "kelok", "cuaca": "cerah", "target": 550000, "ekstra": 0, "monyet": 3, "mobil": 0.0, "fitur": [], "harga": 1, "info": "Hari pertama. Kenalan dulu dengan pikap dan jalannya."},
	{"nama": "Selasa", "peta": "tanjakan", "cuaca": "cerah", "target": 650000, "ekstra": 0, "monyet": 2, "mobil": 22.0, "fitur": [], "harga": 1, "info": "Naik turun terus. Pelankan pikap sebelum puncak, atau muatan terbang."},
	{"nama": "Rabu", "peta": "pantai", "cuaca": "cerah", "target": 700000, "ekstra": 2, "monyet": 2, "mobil": 20.0, "fitur": ["kambing"], "harga": 1, "info": "Angin laut kencang, dan ada titipan kambing yang suka makan sayur."},
	{"nama": "Kamis", "peta": "rimba", "cuaca": "hujan", "target": 750000, "ekstra": 3, "monyet": 5, "mobil": 0.0, "fitur": [], "harga": 1, "info": "Hujan di hutan. Lumpur bikin pikap macet kalau jalannya pelan."},
	{"nama": "Jumat", "peta": "kota", "cuaca": "cerah", "target": 650000, "ekstra": 4, "monyet": 0, "mobil": 7.0, "fitur": [], "harga": 1, "info": "Lewat kota. Awas kereta, lampu merah, dan angkot ngetem."},
	{"nama": "Sabtu", "peta": "kelok", "cuaca": "hujan", "waktu": 1.16, "target": 950000, "ekstra": 6, "monyet": 5, "mobil": 14.0, "fitur": ["longsor", "sapi", "hajatan", "kambing"], "harga": 1, "info": "Balik ke kebun teh, tapi hujan, longsor, dan ada hajatan di kampung."},
	{"nama": "Minggu", "peta": "lahar", "cuaca": "abu", "target": 1200000, "ekstra": 6, "monyet": 0, "mobil": 0.0, "fitur": [], "harga": 2, "info": "Gunungnya meletus! Harga sayur dua kali lipat. Jangan sampai terkejar awan panas."},
]

const TOKO := {
	"ban": {"nama": "Ban baru", "harga": 200000, "info": "Cengkeraman naik, lebih aman saat licin"},
	"bak": {"nama": "Dinding bak tinggi", "harga": 300000, "info": "Sayur dan orang lebih susah terlempar"},
	"per": {"nama": "Per empuk", "harga": 220000, "info": "Lubang dan polisi tidur lebih lembut"},
	"mesin": {"nama": "Mesin bore-up", "harga": 220000, "info": "Tarikan dan kecepatan puncak naik"},
	"tali": {"nama": "Tali tambang tebal", "harga": 250000, "info": "Ikatan muatan lebih lama kendur"},
	"bemper": {"nama": "Bemper besi", "harga": 200000, "info": "Pikap tidak gampang rusak kalau nabrak"},
	"kunci": {"nama": "Kunci inggris bagus", "harga": 120000, "info": "Perbaikan di jalan jauh lebih cepat"},
	"lampu": {"nama": "Lampu tembak", "harga": 100000, "info": "Sorot lampu lebih jauh saat gelap dan kabut"},
}

const COLORS := [Color("e8483f"), Color("2f8fe0"), Color("f2b01e"), Color("8f55d6"), Color("38a169"), Color("e07a3a")]
# Teriakan tombol 1-5. Kernet memberi aba-aba, yang lain mengomel.
const ABA := ["KIRI!", "KANAN!", "LONCAT!", "REM!", "GAS!"]
const OMEL := ["PELAN WOI!", "GAS POL!", "MONYET!!", "SAYURNYA JATUH!", "TUNGGU!"]

var peta := ""
var sulit := 1
var t_batas := 245.0                # detik nyata sampai 05:00
var world: Dictionary
var marks: Dictionary
var pts := PackedVector3Array()
var length := 0.0
var step := 2.0
var s_start := 18.0
var s_market := 0.0
var terrain: Terrain3D
var holes: Array = []               # lubang yang aktif hari ini
var rintang: Array = []             # penghalang tetap di jalan hari ini: [s, samping, setengah lebar, peluang, jenis]
var bump_k := 1.0
var decks: Array = []               # [awal, akhir] bagian jalan di atas jembatan
var curv := PackedFloat32Array()    # lengkung jalan, kanan positif
var cres := PackedFloat32Array()    # lengkung puncak tanjakan, puncak positif
var fitur: Array = []               # yang akan datang di jalan: {s, t, k, x}
var tanah: Array = []               # permukaan khusus: [awal, akhir, "lumpur"|"pasir"|"air"]


func _enter_tree() -> void:
	_keys()
	muat_peta("kelok")


func ada_peta(id: String) -> bool:
	return FileAccess.file_exists("res://data/%s/world.json" % id)


func muat_peta(id: String) -> void:
	if not ada_peta(id):
		id = "kelok"
	if id == peta:
		return
	peta = id
	world = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s/world.json" % id))
	marks = world.marks
	pts = PackedVector3Array()
	for p in world.pts:
		pts.push_back(Vector3(p[0], p[1], p[2]))
	step = world.step
	length = world.length
	s_market = world.market[3]
	decks = world.get("decks", [])
	tanah = world.get("tanah", [])
	holes = world.holes
	rintang = []
	curv = PackedFloat32Array()
	cres = PackedFloat32Array()
	for i in pts.size():
		var a := pts[maxi(i - 2, 0)]
		var b := pts[i]
		var c := pts[mini(i + 2, pts.size() - 1)]
		var u := Vector2(b.x - a.x, b.z - a.z)
		var v := Vector2(c.x - b.x, c.z - b.z)
		curv.push_back(u.angle_to(v) / maxf(v.length(), 0.5) if u.length() > 0.5 else 0.0)
		cres.push_back(-(a.y - 2.0 * b.y + c.y) / pow(2.0 * step, 2.0))
	baca_jalan()


## Daftar yang perlu diteriakkan kernet: tikungan, puncak, lubang, polisi tidur
func baca_jalan() -> void:
	fitur = []
	var i := 4
	while i < pts.size() - 4:
		if absf(curv[i]) > 0.014:
			var sg := signf(curv[i])
			var j := i
			var sudut := 0.0
			var top := 0.0
			while j < pts.size() - 3 and (curv[j] * sg > 0.010 or curv[j + 1] * sg > 0.010):
				sudut += absf(curv[j]) * step
				top = maxf(top, absf(curv[j]))
				j += 1
			if sudut > 0.42:
				fitur.append({"s": i * step, "e": j * step, "t": "kanan" if sg > 0.0 else "kiri", "k": 3 if top > 0.052 else 2 if top > 0.026 else 1, "x": 0.0})
			i = maxi(j, i + 1)
		else:
			i += 1
	i = 6
	while i < pts.size() - 6:
		if cres[i] > 0.018 and cres[i] >= cres[i - 1] and cres[i] >= cres[i + 1]:
			fitur.append({"s": i * step, "e": i * step + 4.0, "t": "loncat", "k": 3 if cres[i] > 0.04 else 2 if cres[i] > 0.028 else 1, "x": 0.0})
			i += 6
		else:
			i += 1
	for b in world.bumps:
		fitur.append({"s": float(b), "e": float(b) + 1.0, "t": "loncat", "k": 1, "x": 0.0})
	for q in world.get("bahaya", []):
		fitur.append({"s": float(q[0]), "e": float(q[0]) + 4.0, "t": "rem", "k": 3, "x": 0.0, "n": q[1]})
	for q in world.get("gas", []):
		fitur.append({"s": float(q[0]), "e": float(q[0]) + 4.0, "t": "gas", "k": 3, "x": 0.0, "n": q[1]})
	for q in rintang:
		fitur.append({"s": float(q[0]) - 1.0, "e": float(q[0]) + 2.0, "t": "rem", "k": 3, "x": float(q[1]), "n": ("GALIAN " if q[4] == "proyek" else "POHON TUMBANG ") + ("DI KIRI" if q[1] < 0.0 else "DI KANAN")})
	# lekukan di sekitar celah bukan puncak biasa
	for q in world.get("celah", []):
		fitur = fitur.filter(func(f): return f.t == "gas" or f.t != "loncat" or absf(f.s - q[0]) > 34.0)
	fitur.sort_custom(func(a, b): return a.s < b.s)


func hari_ke(i: int) -> Dictionary:
	return HARI[clampi(i, 0, HARI.size() - 1)]


func muatan(h: Dictionary) -> Array:
	return LOAD + EKSTRA.slice(0, h.ekstra)


func total_value(h: Dictionary) -> int:
	var v := 0
	for l in muatan(h):
		v += int(CARGO[l[0]].nilai)
	return v


func _keys() -> void:
	var map := {
		"maju": [KEY_W, KEY_UP], "mundur": [KEY_S, KEY_DOWN], "kiri": [KEY_A, KEY_LEFT], "kanan": [KEY_D, KEY_RIGHT],
		"spasi": [KEY_SPACE], "aksi": [KEY_E], "naik": [KEY_F], "tukar": [KEY_G], "telolet": [KEY_H], "angkat": [KEY_Q],
		"ojek": [KEY_R], "derek": [KEY_T], "lari": [KEY_SHIFT], "menu": [KEY_ESCAPE],
		"t1": [KEY_1], "t2": [KEY_2], "t3": [KEY_3], "t4": [KEY_4], "t5": [KEY_5], "tepuk": [], "lihat_l": [], "lihat_r": [], "lihat_u": [], "lihat_d": [],
	}
	for a in map:
		InputMap.add_action(a, 0.18)
		for k in map[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	for q in [["tepuk", MOUSE_BUTTON_LEFT], ["angkat", MOUSE_BUTTON_RIGHT]]:
		var mb := InputEventMouseButton.new()
		mb.button_index = q[1]
		InputMap.action_add_event(q[0], mb)
	# gamepad
	for q in [["spasi", JOY_BUTTON_A], ["aksi", JOY_BUTTON_X], ["tepuk", JOY_BUTTON_B], ["naik", JOY_BUTTON_Y], ["telolet", JOY_BUTTON_LEFT_SHOULDER], ["lari", JOY_BUTTON_LEFT_STICK], ["angkat", JOY_BUTTON_RIGHT_STICK], ["menu", JOY_BUTTON_START], ["tukar", JOY_BUTTON_BACK], ["t1", JOY_BUTTON_DPAD_LEFT], ["t2", JOY_BUTTON_DPAD_RIGHT], ["t3", JOY_BUTTON_DPAD_UP], ["t4", JOY_BUTTON_DPAD_DOWN], ["ojek", JOY_BUTTON_RIGHT_SHOULDER], ["derek", JOY_BUTTON_RIGHT_SHOULDER]]:
		var e := InputEventJoypadButton.new()
		e.button_index = q[1]
		InputMap.action_add_event(q[0], e)
	for q in [["kiri", JOY_AXIS_LEFT_X, -1], ["kanan", JOY_AXIS_LEFT_X, 1], ["maju", JOY_AXIS_LEFT_Y, -1], ["mundur", JOY_AXIS_LEFT_Y, 1], ["maju", JOY_AXIS_TRIGGER_RIGHT, 1], ["mundur", JOY_AXIS_TRIGGER_LEFT, 1], ["lihat_l", JOY_AXIS_RIGHT_X, -1], ["lihat_r", JOY_AXIS_RIGHT_X, 1], ["lihat_u", JOY_AXIS_RIGHT_Y, -1], ["lihat_d", JOY_AXIS_RIGHT_Y, 1]]:
		var e := InputEventJoypadMotion.new()
		e.axis = q[1]
		e.axis_value = q[2]
		InputMap.action_add_event(q[0], e)


# ---------------------------------------------------------------- jalan

func pos_at(s: float) -> Vector3:
	var f := clampf(s / step, 0.0, pts.size() - 1.001)
	var i := int(f)
	return pts[i].lerp(pts[i + 1], f - i)


func dir_at(s: float) -> Vector3:
	var i := clampi(int(s / step), 1, pts.size() - 2)
	return (pts[i + 1] - pts[i - 1]).normalized()


func flat_dir(s: float) -> Vector3:
	var d := dir_at(s)
	return Vector3(d.x, 0, d.z).normalized()


func right_at(s: float) -> Vector3:
	var d := dir_at(s)
	return Vector3(-d.z, 0, d.x).normalized()


func side_pos(s: float, off: float) -> Vector3:
	return pos_at(s) + right_at(s) * off


## Titik terdekat di jalan. hint < 0 berarti cari di seluruh jalan.
func nearest(p: Vector3, hint := -1.0) -> float:
	var a := 0
	var b := pts.size() - 1
	if hint >= 0.0:
		a = clampi(int(hint / step) - 16, 0, b)
		b = clampi(int(hint / step) + 16, 0, b)
	var best := INF
	var bi := a
	for i in range(a, b + 1):
		var d := Vector2(p.x - pts[i].x, p.z - pts[i].z).length_squared()
		if d < best:
			best = d
			bi = i
	var dd := dir_at(bi * step)
	return clampf(bi * step + Vector2(p.x - pts[bi].x, p.z - pts[bi].z).dot(Vector2(dd.x, dd.z)), 0.0, length)


## Jarak ke samping dari tengah jalan: kanan positif.
func lateral(p: Vector3, s: float) -> float:
	return (p - pos_at(s)).dot(right_at(s))


func on_deck(s: float) -> bool:
	for d in decks:
		if s > d[0] - 0.6 and s < d[1] + 0.6:
			return true
	return false


func ground(p: Vector3) -> float:
	var h: float = terrain.data.get_height(p) if terrain else 0.0
	return 0.0 if is_nan(h) else h


## Tanah atau lantai jembatan, untuk orang dan barang
func pijak(p: Vector3, s: float) -> float:
	var h := ground(p)
	if on_deck(s) and absf(lateral(p, s)) < 3.6 and p.y > pos_at(s).y - 1.6:
		h = maxf(h, pos_at(s).y)
	return h


## Kekasaran permukaan: aspal 1, aspal rusak 1.8, paving 1.4, jalan tanah 2.2
func kasar(s: float) -> float:
	var k := 0.0
	var j: Array = world.get("aspal", [[0.0, 0.0]])
	for q in j:
		if s >= q[0]:
			k = q[1]
	return [1.0, 1.8, 1.4, 2.2][clampi(roundi(k), 0, 3)]


## Letak samping yang wajar untuk sopir otomatis
func jalur(s: float) -> float:
	for q in decks:
		if s > q[0] - 25.0 and s < q[1] + 6.0:
			return 0.0
	if s > s_market - 40.0:
		return 0.0
	for q in world.get("jalur", []):
		if s > q[0] and s < q[1]:
			return q[2]
	return -1.5


## Arus sungai yang menyeret ke samping di bagian jalan ini (m/s2), kanan positif
func arus(s: float) -> float:
	for q in world.get("arus", []):
		if s > q[0] - 1.0 and s < q[1] + 1.0:
			return 5.0 * float(q[2])
	return 0.0


func permukaan(s: float) -> String:
	for q in tanah:
		if s > q[0] and s < q[1]:
			return q[2]
	return ""


## Tinggi pijakan roda: tanah, papan jembatan, lubang, polisi tidur.
func wheel_ground(p: Vector3, s: float) -> float:
	if on_deck(s) and absf(lateral(p, s)) < 3.5:
		return pos_at(s).y + 0.045 * bump_k * absf(sin(s * PI / 0.95))
	var h := ground(p)
	for o in holes:
		if absf(o[4] - s) < 9.0:
			var d := Vector2(p.x - o[0], p.z - o[1]).length() / float(o[2])
			if d < 1.0:
				h -= float(o[3]) * (1.0 - d * d) * bump_k
	for b in world.bumps:
		if absf(b - s) < 6.0:
			var along := absf((p - pos_at(b)).dot(dir_at(b)))
			if along < 0.8:
				h += 0.19 * cos(along / 0.8 * PI * 0.5) * bump_k
	return h


func start_xform() -> Transform3D:
	var q := side_pos(s_start, -1.2)
	return Transform3D(Basis.looking_at(dir_at(s_start), Vector3.UP), q + Vector3(0, 0.12, 0))


# ---------------------------------------------------------------- tulisan

func jam(t: float) -> String:
	var m := int(t / t_batas * 60.0) + 240
	return "%02d:%02d" % [m / 60, m % 60]


func rp(v: int) -> String:
	var s := str(absi(v))
	var o := ""
	while s.length() > 3:
		o = "." + s.right(3) + o
		s = s.left(-3)
	return ("-" if v < 0 else "") + "Rp" + s + o


## 660000 -> "660rb", 1150000 -> "1,15jt"
func rb(v: int) -> String:
	if absi(v) >= 1000000:
		return str(snappedf(v / 1000000.0, 0.01)).replace(".", ",") + "jt"
	return "%drb" % int(v / 1000)
