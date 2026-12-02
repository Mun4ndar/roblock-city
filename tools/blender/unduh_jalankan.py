"""Pembantu: muat + proses + warnai + potret empat sudut untuk satu mobil unduhan. Dipanggil dari Blender:

    KUNCI = "afansa"; exec(open(r'...\\tools\\blender\\unduh_jalankan.py').read())
"""
exec(open(r'D:\ROBLOX STUDIO\.claude\worktrees\xenodochial-mahavira-83d558\tools\blender\mobil_unduhan.py').read())
_k = KUNCI
muat(_k)
_info = proses(_k)
_c = ATURAN[_k]["warna"]
warnai(_k, (_c[0], _c[1], _c[2], 1))
_L = _info["L"]
potret(_k, "u_%s_depan" % _k, (-_L * 0.75, -_L * 1.05, _L * 0.42), (0, 0, _info["H"] * 0.42), lens=45, res=(800, 520))
potret(_k, "u_%s_belakang" % _k, (_L * 0.75, _L * 1.05, _L * 0.42), (0, 0, _info["H"] * 0.42), lens=45, res=(800, 520))
print({k: _info[k] for k in ("L", "W", "H", "r", "wb", "track", "wheel_y", "total")})
print(ekspor(_k)[0])
