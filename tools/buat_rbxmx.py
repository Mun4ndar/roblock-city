"""Bungkus berkas .luau menjadi satu model .rbxmx (Folder berisi ModuleScript) supaya bisa dikirim ke Studio
tanpa Rojo: unggah lewat Open Cloud (assetType Model) lalu insert_asset, kemudian pindahkan tiap ModuleScript.

    python tools/buat_rbxmx.py keluaran.rbxmx src/server/Services/DragService.luau src/client/...

Nama ModuleScript = jalur Studio lengkap dengan titik diganti "__" (lihat tools/studio_pull.py untuk petanya),
jadi skrip pemasang di Studio tahu ke mana tiap modul harus pergi.
"""
import os
import sys
from xml.sax.saxutils import escape

PREFIXES = [
    ("src/shared/", "ReplicatedStorage.Shared."),
    ("src/server/", "ServerScriptService.Server."),
    ("src/client/", "StarterPlayer.StarterPlayerScripts.Client."),
    ("map/", "ServerStorage.MapBuilders."),
]


def studio_path(path: str) -> str:
    path = path.replace("\\", "/")
    for folder, prefix in PREFIXES:
        if path.startswith(folder):
            return prefix + path[len(folder):-len(".luau")].replace("/", ".")
    raise SystemExit("jalur tidak dikenal: " + path)


def main() -> None:
    out = sys.argv[1]
    items = []
    for path in sys.argv[2:]:
        source = open(path, encoding="utf-8").read().replace("\r\n", "\n")
        name = studio_path(path).replace(".", "__")
        items.append(
            '<Item class="ModuleScript"><Properties><string name="Name">%s</string>'
            '<ProtectedString name="Source">%s</ProtectedString></Properties></Item>' % (name, escape(source))
        )
    xml = (
        '<roblox version="4"><Item class="Folder"><Properties><string name="Name">KirimanSkrip</string></Properties>'
        + "".join(items)
        + "</Item></roblox>"
    )
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    open(out, "w", encoding="utf-8").write(xml)
    print("ditulis", out, len(items), "modul", len(xml), "byte")


if __name__ == "__main__":
    main()
