extends Node
## Host, gabung, dan terowongan online lewat cloudflared.

signal joined            # kita sudah masuk ruang
signal failed(msg: String)
signal closed(msg: String)
signal players_changed
signal tunnel(status: String, url: String)

const VERSION := 20
const PORT_CARI := 4411

var my_name := "Pemain"
var players := {}        # peer id -> {name, slot}
var online := false
var tunnel_url := ""
var _pid := -1
var _log := ""
var _tun_t := 0.0
var _conn_t := -1.0


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_left)
	multiplayer.connected_to_server.connect(func(): _conn_t = -1.0; _reg.rpc_id(1, my_name, VERSION))
	multiplayer.connection_failed.connect(func(): _fail("Ruang tidak ketemu. Cek alamatnya, dan pastikan tuan rumah masih membuka game."))
	multiplayer.server_disconnected.connect(func(): leave(); closed.emit("Tuan rumah menutup ruang."))


# --- Cari ruang di WiFi yang sama ---------------------------------------

signal rooms_changed
var rooms := {}          # ip -> {nama, isi, t}
var _udp := PacketPeerUDP.new()
var _udp_on := false
var _cast := PacketPeerUDP.new()
var _cast_t := 0.0


func search(on: bool) -> void:
	if on and not _udp_on:
		_udp_on = _udp.bind(PORT_CARI) == OK
	elif not on and _udp_on:
		_udp.close()
		_udp_on = false
		rooms.clear()


func _lan(dt: float) -> void:
	if online and is_server():
		_cast_t -= dt
		if _cast_t <= 0.0:
			_cast_t = 1.0
			_cast.set_broadcast_enabled(true)
			var msg := JSON.stringify({"g": "sayur-subuh", "v": VERSION, "nama": my_name, "isi": players.size()}).to_utf8_buffer()
			_cast.set_dest_address("255.255.255.255", PORT_CARI)
			_cast.put_packet(msg)
	if not _udp_on:
		return
	var changed := false
	while _udp.get_available_packet_count() > 0:
		var q = JSON.parse_string(_udp.get_packet().get_string_from_utf8())
		if q is Dictionary and q.get("g") == "sayur-subuh":
			var ip := _udp.get_packet_ip()
			if not rooms.has(ip) or rooms[ip].isi != q.isi:
				changed = true
			rooms[ip] = {"nama": str(q.nama).left(14), "isi": int(q.isi), "t": 3.5}
	for ip in rooms.keys():
		rooms[ip].t -= dt
		if rooms[ip].t <= 0.0:
			rooms.erase(ip)
			changed = true
	if changed:
		rooms_changed.emit()


func is_server() -> bool:
	return multiplayer.multiplayer_peer != null and multiplayer.is_server()


func my_slot() -> int:
	var p = players.get(multiplayer.get_unique_id())
	return p.slot if p else 0


func solo() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players = {1: {"name": my_name, "slot": 0}}
	online = false
	joined.emit()


## Penyangga besar: komputer yang tersendat (jendela digeser, alt-tab) tidak langsung terputus
func _peer() -> WebSocketMultiplayerPeer:
	var p := WebSocketMultiplayerPeer.new()
	p.handshake_timeout = 15.0
	p.inbound_buffer_size = 4 << 20
	p.outbound_buffer_size = 4 << 20
	p.max_queued_packets = 8192
	return p


func host() -> bool:
	var p := _peer()
	if p.create_server(D.PORT) != OK:
		failed.emit("Port %d sedang dipakai. Tutup game lain yang masih terbuka, lalu coba lagi." % D.PORT)
		return false
	multiplayer.multiplayer_peer = p
	players = {1: {"name": my_name, "slot": 0}}
	online = true
	joined.emit()
	return true


func join(addr: String) -> void:
	addr = addr.strip_edges().trim_suffix("/")
	for pre in ["https://", "http://", "wss://", "ws://"]:
		addr = addr.trim_prefix(pre)
	if addr == "":
		failed.emit("Isi dulu alamat ruangnya.")
		return
	var url := "wss://" + addr if addr.ends_with("trycloudflare.com") else "ws://" + (addr if ":" in addr else "%s:%d" % [addr, D.PORT])
	var p := _peer()
	if p.create_client(url) != OK:
		failed.emit("Alamatnya tidak bisa dibaca.")
		return
	multiplayer.multiplayer_peer = p
	online = true
	_conn_t = 15.0


func _fail(msg: String) -> void:
	leave()
	failed.emit(msg)


func leave() -> void:
	_conn_t = -1.0
	stop_tunnel()
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players = {}
	online = false


@rpc("any_peer", "reliable")
func _reg(n: String, ver: int) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	var used := players.values().map(func(p): return p.slot)
	var slot := -1
	for i in D.MAX_PLAYERS:
		if i not in used:
			slot = i
			break
	if ver != VERSION or slot < 0:
		_reject.rpc_id(id, "Versi game kalian berbeda. Klik Update di menu, lalu coba lagi." if ver != VERSION else "Ruangnya penuh (maksimal 4 orang).")
		return
	players[id] = {"name": n.left(14).strip_edges(), "slot": slot}
	_sync.rpc(players)
	players_changed.emit()


@rpc("authority", "reliable")
func _reject(msg: String) -> void:
	_fail(msg)


@rpc("authority", "reliable")
func _sync(p: Dictionary) -> void:
	# siaran ini juga sampai ke komputer yang belum terdaftar; tunggu sampai nama kita ada di daftar
	var me := multiplayer.get_unique_id()
	if not p.has(me):
		return
	var first := not players.has(me)
	players = p
	if first:
		joined.emit()
	players_changed.emit()


func _left(id: int) -> void:
	if is_server() and players.has(id):
		players.erase(id)
		_sync.rpc(players)
		players_changed.emit()


func lan_ip() -> String:
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10."):
			return a
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169."):
			return a
	return "127.0.0.1"


# --- Terowongan online -------------------------------------------------

func tunnel_exe() -> String:
	var here := OS.get_executable_path().get_base_dir()
	for p in [here + "/cloudflared.exe", ProjectSettings.globalize_path("res://cloudflared.exe"), here + "/cloudflared"]:
		if FileAccess.file_exists(p):
			return p
	return ""


func start_tunnel() -> void:
	if _pid > 0:
		return
	var exe := tunnel_exe()
	if exe == "":
		tunnel.emit("File cloudflared.exe tidak ada di folder game.", "")
		return
	_log = ProjectSettings.globalize_path("user://tunnel.log")
	DirAccess.remove_absolute(_log)
	_pid = OS.create_process(exe, ["tunnel", "--no-autoupdate", "--url", "http://127.0.0.1:%d" % D.PORT, "--logfile", _log])
	_tun_t = 0.0
	tunnel.emit("Membuat alamat online..." if _pid > 0 else "cloudflared tidak bisa dijalankan.", "")


func stop_tunnel() -> void:
	if _pid > 0:
		OS.kill(_pid)
	_pid = -1
	tunnel_url = ""


func _process(dt: float) -> void:
	_lan(dt)
	if _conn_t > 0.0:
		_conn_t -= dt
		if _conn_t <= 0.0:
			_fail("Tidak ada jawaban dari ruang itu.")
	if _pid > 0 and tunnel_url == "":
		var before := int(_tun_t)
		_tun_t += dt
		if int(_tun_t) != before and FileAccess.file_exists(_log):
			var re := RegEx.create_from_string("https://([a-z0-9-]+\\.trycloudflare\\.com)")
			var m := re.search(FileAccess.get_file_as_string(_log))
			if m:
				tunnel_url = m.get_string(1)
				tunnel.emit("", tunnel_url)
		if _tun_t > 40.0:
			stop_tunnel()
			tunnel.emit("Alamat online gagal dibuat. Cek internet, atau main satu WiFi dulu.", "")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		stop_tunnel()
