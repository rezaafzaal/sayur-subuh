"""Membuat tiga file untuk GitHub Releases di ekspor/rilis/.
Pakai: python sumber/buat_rilis.py "catatan singkat"   (setelah ekspor Windows dari Godot)"""
import hashlib, json, re, sys, zipfile
from pathlib import Path

P = Path(__file__).resolve().parent.parent
W = P / 'ekspor' / 'windows'
R = P / 'ekspor' / 'rilis'
WAJIB = ['SayurSubuh.exe', 'SayurSubuh.pck', 'libeffekseer.x86_64.dll', 'libterrain.windows.release.x86_64.dll']

versi = re.search(r'config/version="([\d.]+)"', (P / 'project.godot').read_text('utf-8')).group(1)
mesin = int(re.search(r'const MESIN := (\d+)', (P / 'scripts' / 'pembaru.gd').read_text('utf-8')).group(1))
for f in WAJIB:
    if not (W / f).exists():
        sys.exit(f'Belum ada {W / f}. Ekspor dulu dari Godot (Project > Export > Windows).')
if not (P / 'cloudflared.exe').exists():
    sys.exit('Belum ada cloudflared.exe di folder proyek. Lihat README bagian "Menerbitkan versi baru".')

pck = (W / 'SayurSubuh.pck').read_bytes()
m = re.search(rb'config/version.{12}([\d.]+)', pck, re.S)
if not m or m.group(1).decode() != versi:
    sys.exit(f'Hasil ekspor bukan versi {versi}. Ekspor ulang dari Godot.')

R.mkdir(parents=True, exist_ok=True)
(R / 'SayurSubuh.pck').write_bytes(pck)
(R / 'versi.json').write_text(json.dumps({
    'versi': versi, 'mesin': mesin, 'sha256': hashlib.sha256(pck).hexdigest(), 'ukuran': len(pck),
    'catatan': (sys.argv[1] if len(sys.argv) > 1 else '')[:160]}, ensure_ascii=False, indent=1), 'utf-8')
with zipfile.ZipFile(R / 'SayurSubuh-Windows.zip', 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for f in WAJIB:
        z.write(W / f, 'SayurSubuh/' + f)
    z.write(P / 'cloudflared.exe', 'SayurSubuh/cloudflared.exe')
    baca = (P / 'BACA DULU.txt').read_text('utf-8').replace('\r', '').replace('\n', '\r\n')
    z.writestr('SayurSubuh/BACA DULU.txt', baca.encode('utf-8'))
    for f in sorted((P / 'lisensi').iterdir()):
        z.write(f, 'SayurSubuh/lisensi/' + f.name)
print(f'Versi {versi} siap di {R}. Tag rilisnya: v{versi}')
