# Sayur Subuh

![Sayur Subuh](sumber/cuplikan.jpg)

Bawa pikap penuh sayur dari gunung ke pasar sebelum jam 5 pagi. Game co-op 1 sampai 4 pemain untuk Windows.
Sopir cuma melihat jalan, penjaga bak menahan sayur supaya tidak terlempar, dan kernet bergelantung di samping sambil teriak arah.

## Unduh dan main

**[Unduh Sayur Subuh untuk Windows (sekitar 100 MB)](https://github.com/rezaafzaal/sayur-subuh/releases/latest/download/SayurSubuh-Windows.zip)**

1. Ekstrak semua isi zip ke satu folder biasa, misalnya di Documents.
2. Buka `SayurSubuh.exe`. Kalau muncul layar biru "Windows protected your PC", klik **More info**, lalu **Run anyway**. Game ini belum punya tanda tangan digital.
3. Main bareng: satu orang klik **Buat ruang**, yang lain klik **Gabung**. Beda tempat juga bisa lewat tombol **Buka untuk teman beda tempat**.

Kalau ada versi baru, tombol **Update** muncul di menu. Tidak perlu mengunduh zip lagi.

---

# Untuk pengembang

Buka folder ini dengan **Godot 4.5.1**.
Saat pertama dibuka, Godot mengimpor aset sebentar. Setelah itu tekan F5.

## Mau mengubah apa?

| Yang diubah | File |
| --- | --- |
| **Sayur terlalu gampang atau susah jatuh** | `scripts/muatan.gd`, deretan `static var` paling atas |
| Orang terlalu gampang atau susah jatuh | `scripts/awak.gd`, konstanta paling atas |
| Kapan pikap rusak, biaya montir | `scripts/mogok.gd` (`BATAS`, `MONTIR`) |
| Rasa menyetir: tenaga, rem, cengkeraman, pegas | `scripts/truck.gd`, konstanta paling atas |
| Waktu tiap jalan, setoran 7 hari, harga, denda, toko, tingkat kesulitan, tombol | `scripts/data.gd` |
| Asep dan Ujang | `scripts/bot.gd` |
| Monyet, lalu lintas, ombak, arus sungai, tilang | `scripts/kejadian.gd` |
| Awan panas, batu api, bara | `scripts/letusan.gd` |
| Lampu merah, kereta, ruko | `scripts/kota.gd` |
| Aturan ronde dan jaringan | `scripts/game.gd` |
| Gunung, jalan, langit, cuaca | `scripts/world.gd` |
| Bentuk pikap, orang, hewan, bangunan | `scripts/models.gd` |
| Menu dan tampilan saat main | `scripts/hud.gd` |
| Buat ruang, gabung, alamat online | `scripts/net.gd` |
| Tombol update | `scripts/pembaru.gd` |

Angka per jalan (goyangan, lumpur, lampu merah, rel, dan lainnya) ada di `data/<jalan>/world.json`.

## Alat yang dipakai

- **Jolt Physics** (bawaan Godot): pikap dan sayurnya (26 sampai 34 benda).
- **Terrain3D 1.1.0**: enam peta, masing-masing 1 km persegi.
- **Recast** (navigasi bawaan Godot): monyet, ayam, bebek, babi, penyu, dan warga.
- **Effekseer 1.70e.10**: efek tepukan, tabrakan, dan kembang api.

Folder addon di sini hanya berisi versi Windows dan Linux supaya ukurannya kecil.
Untuk Android, macOS, atau web, unduh addon lengkapnya dari rilis resminya.

Satu baris di `addons/effekseer/src/EffekseerResourceImportPlugin.gd` saya ubah
(`return null` menjadi `return ERR_FILE_CANT_READ`) supaya bisa dibuka di Godot 4.8.

## Jaringan

Tuan rumah menghitung semua fisika, lalu mengirim keadaan 20 kali per detik lewat WebSocket port 4410.
Komputer lain menghitung badan pemainnya sendiri dan menggambar sisanya. Pencarian ruang di WiFi memakai UDP port 4411.
Lampu merah, kereta, dan ombak dihitung dari jam permainan, jadi sama di semua komputer tanpa dikirim.
Tombol "Buka untuk teman beda tempat" menjalankan `cloudflared.exe`. Taruh file itu di folder proyek ini kalau mau mencobanya dari editor.

## Membuat peta, tekstur, dan suara ulang

Skripnya ada di `sumber/` (butuh Python dengan numpy, scipy, Pillow, dan ffmpeg).
Nama jalan: `kelok`, `tanjakan`, `pantai`, `rimba`, `kota`, `lahar`.

```
python sumber/gen_peta.py kota     # khusus kelok pakai: python sumber/gen_world.py
godot --headless --path . res://sumber/bake.tscn -- --peta=kota
python sumber/gen_tex.py           # tekstur, bagian 1
python sumber/gen_tex2.py          # bagian 2
python sumber/gen_audio.py         # musik dan efek suara, bagian 1
python sumber/gen_audio2.py        # bagian 2
python sumber/gen_audio3.py        # bagian 3
```

Hapus isi `data/<jalan>/terrain/` sebelum menjalankan `bake.tscn`.

## Menerbitkan versi baru

1. Naikkan `config/version` di `project.godot`, misalnya dari 2.1 ke 2.2.
   Kalau isi pesan jaringan berubah, naikkan juga `VERSION` di `scripts/net.gd` supaya versi lama tidak bisa ikut masuk ruang.
2. Di Godot: Project > Export > Windows > Export Project, simpan sebagai `ekspor/windows/SayurSubuh.exe`.
   Pasang export template 4.5.1 dulu kalau diminta.
3. Taruh [`cloudflared.exe`](https://github.com/cloudflare/cloudflared/releases/latest) (file `cloudflared-windows-amd64.exe`, ganti namanya) di folder proyek ini. Cukup sekali.
4. Jalankan `python sumber/buat_rilis.py "Jalan baru dan perbaikan"`. Hasilnya tiga file di `ekspor/rilis/`.
5. Di GitHub: Releases > Draft a new release. Buat tag `v2.2` (huruf v dan nomor versinya), unggah ketiga file itu, lalu Publish.

Tombol Update membaca `versi.json` dari rilis terbaru, jadi ketiga file harus ikut diunggah dan namanya jangan diubah.
Pemain hanya mengunduh `SayurSubuh.pck` (sekitar 51 MB). Kalau versi Godot atau addon berubah, naikkan `MESIN` di `scripts/pembaru.gd`:
pemain lama lalu diarahkan ke halaman unduhan, karena .exe dan .dll-nya ikut berganti.
