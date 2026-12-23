class_name Pembaru
extends Node
## Update dari GitHub Releases. Saat menu terbuka, game membaca versi.json di rilis terbaru.
## Kalau ada yang lebih baru: unduh .pck, cocokkan SHA-256, tukar SayurSubuh.pck, lalu buka ulang.
## Godot membuka .pck hanya saat membaca isinya, jadi file itu bisa diganti selagi game berjalan.

const REPO := "rezaafzaal/sayur-subuh"
const MESIN := 1                # naikkan kalau .exe atau .dll ikut berubah: pemain diarahkan mengunduh zip lengkap

signal berubah

enum { DIAM, ADA, UNDUH, SIAP, GAGAL, LENGKAP }

var status := DIAM
var baru := {}                  # isi versi.json
var pesan := ""
var _http: HTTPRequest
var _byte := 0
var _macet := 0.0               # detik tanpa data baru
var _dasar := "https://github.com/%s/releases" % REPO


static func versi() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0"))


static func lebih_baru(a: String, b: String) -> bool:
	var x := a.split(".")
	var y := b.split(".")
	for i in maxi(x.size(), y.size()):
		var p := int(x[i]) if i < x.size() else 0
		var q := int(y[i]) if i < y.size() else 0
		if p != q:
			return p > q
	return false


static func _pck() -> String:
	return OS.get_executable_path().get_basename() + ".pck"


static func _pck_baru() -> String:
	return OS.get_executable_path().get_basename() + "-update.pck"


func halaman() -> String:
	return "https://github.com/%s/releases/latest" % REPO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var uji := false
	for a in OS.get_cmdline_user_args():       # uji di komputer sendiri saja
		if a.begins_with("--sumber-update=http://127.0.0.1:"):
			_dasar = a.get_slice("=", 1)
			uji = true
	if not OS.has_feature("template"):
		return
	for f in [_pck_baru(), _pck() + ".lama"]:       # sisa update sebelumnya
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	if (DisplayServer.get_name() == "headless" or "--tes" in OS.get_cmdline_user_args()) and not uji:
		return
	_cek()


func _process(dt: float) -> void:
	if status != UNDUH:
		return
	var n := _http.get_downloaded_bytes()
	_macet = 0.0 if n != _byte else _macet + dt
	_byte = n
	if _macet > 25.0:
		_http.cancel_request()
		_terunduh(HTTPRequest.RESULT_TIMEOUT, 0, [], [])


func _minta() -> HTTPRequest:
	if _http:
		_http.queue_free()
	_http = HTTPRequest.new()
	add_child(_http)
	return _http


func _cek() -> void:
	var h := _minta()
	h.timeout = 12.0
	h.body_size_limit = 65536
	h.request_completed.connect(_periksa)
	h.request(_dasar + "/latest/download/versi.json")


## Tidak ada internet atau belum ada rilis: diam saja, game tetap bisa dimainkan
func _periksa(hasil: int, kode: int, _k: PackedStringArray, badan: PackedByteArray) -> void:
	if hasil != HTTPRequest.RESULT_SUCCESS or kode != 200:
		return
	var j := JSON.new()
	if j.parse(badan.get_string_from_utf8()) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return
	var d: Dictionary = j.data
	var v := str(d.get("versi", ""))
	if RegEx.create_from_string("^[0-9]+(\\.[0-9]+){1,3}$").search(v) == null or RegEx.create_from_string("^[0-9a-f]{64}$").search(str(d.get("sha256", ""))) == null:
		return
	if not lebih_baru(v, versi()):
		return
	baru = {"versi": v, "sha256": d.sha256, "ukuran": int(d.get("ukuran", 0)), "catatan": str(d.get("catatan", "")).left(160)}
	_ganti(LENGKAP if int(d.get("mesin", 1)) != MESIN else ADA)


func _ganti(s: int, p := "") -> void:
	status = s
	pesan = p
	berubah.emit()


func kemajuan() -> float:
	if status != UNDUH or _http == null or int(baru.ukuran) <= 0:
		return 0.0
	return clampf(float(_http.get_downloaded_bytes()) / float(baru.ukuran), 0.0, 1.0)


func unduh() -> void:
	if status == UNDUH:
		return
	var f := FileAccess.open(_pck_baru(), FileAccess.WRITE)
	if f == null or not FileAccess.file_exists(_pck()):
		_ganti(GAGAL, "Folder game tidak bisa ditulis. Pindahkan gamenya ke folder biasa, atau unduh zip-nya.")
		return
	f.close()
	var h := _minta()
	h.use_threads = true
	h.download_file = _pck_baru()
	h.request_completed.connect(_terunduh)
	_byte = 0
	_macet = 0.0
	_ganti(UNDUH)
	if h.request("%s/download/v%s/SayurSubuh.pck" % [_dasar, baru.versi]) != OK:
		_ganti(GAGAL, "Unduhan tidak bisa dimulai.")


func _terunduh(hasil: int, kode: int, _k: PackedStringArray, _b: PackedByteArray) -> void:
	_http.download_file = ""
	if hasil != HTTPRequest.RESULT_SUCCESS or kode != 200:
		DirAccess.remove_absolute(_pck_baru())
		_ganti(GAGAL, "Unduhan terputus. Cek internet, lalu coba lagi.")
	elif FileAccess.get_sha256(_pck_baru()) != baru.sha256:
		DirAccess.remove_absolute(_pck_baru())
		_ganti(GAGAL, "File yang diunduh rusak. Coba lagi.")
	else:
		_ganti(SIAP)


## Yang lama baru dihapus oleh game versi baru saat terbuka. Kalau ada langkah yang gagal, yang lama dikembalikan.
func buka_ulang() -> void:
	var lama := _pck() + ".lama"
	if DirAccess.rename_absolute(_pck(), lama) != OK:
		_ganti(GAGAL, "File game sedang dipakai. Tutup jendela game yang lain, lalu coba lagi.")
		return
	if DirAccess.rename_absolute(_pck_baru(), _pck()) == OK:
		if OS.create_process(OS.get_executable_path(), OS.get_cmdline_args() + _argumen()) > 0:
			get_tree().quit()
			return
		DirAccess.remove_absolute(_pck())
	DirAccess.rename_absolute(lama, _pck())
	_ganti(GAGAL, "Update tidak bisa dipasang. Coba lagi, atau unduh zip-nya.")


func _argumen() -> PackedStringArray:
	var a := PackedStringArray(["--"])
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--sumber-update="):
			a.append(q)
	return a
