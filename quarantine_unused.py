#!/usr/bin/env python3
"""Pindahkan file yang tidak dipakai ke folder _trash/ (BISA DIKEMBALIKAN), bukan menghapus.
Jalankan dari root project dengan Godot DITUTUP:

    python3 quarantine_unused.py            # tingkat A saja (aman)
    python3 quarantine_unused.py A B        # A + aset sumber yang sudah digantikan
    python3 quarantine_unused.py A B C      # + yang "mungkin" (cek dulu)
    python3 quarantine_unused.py --restore  # kembalikan semuanya

Tiap file ikut membawa pasangan .import / .uid-nya. Setelah dites, hapus permanen:
    git rm -r -f _trash   (lalu commit)
"""
import os, shutil, sys

A = [  # sampah / duplikat / kosong / sudah digantikan -> aman
    "optimize_textures.py", "patch_android_fix.py", "patch_project.py", "patch_touch.py", "patch_touch2.py",
    "touch_controls.gd", "touch_manager.gd",            # duplikat; yang dipakai ada di scripts/ui/
    "type_sfx.patch", "test_ending_audio.gd",
    "scripts/main/main.gd",                              # duplikat; yang dipakai scenes/main/main.gd
    "scenes/endings/hallandeira.gd",                     # duplikat hallpng.gd, tidak dipasang di scene
    "scenes/npc/PastSelf.tscn", "scenes/npc/suami.tscn", # versi lama (diganti diri_masa_lalu & Husband)
    "src/autoload/save_manager.gd",                      # kosong, tidak dipakai
    "events/day_01.gd", "events/day_02.gd", "events/day_03.gd", "events/day_04.gd",
    "events/day_05.gd", "events/day_06.gd", "events/day_07.gd",   # semua kosong (0 byte)
    "assets/ui/glitch.mp4",                              # game memakai glitch.ogv
    "assets/audio/sfx/Project_1.wav",                    # 15 MB, tidak dirujuk
    "assets/audio/bgm/text.txt", "assets/audio/sfx/text.txt",
]
B = [  # aset SUMBER yang sudah digantikan versi assets/optimized/ (simpan arsipnya di luar repo)
    "assets/characters/CHR-01_Anak.png", "assets/characters/CHR-01_Diri Masa Lalu.png",
    "assets/characters/CHR-01_Eira.png", "assets/characters/CHR-01_Suami Eira.png",
    "assets/characters/Sprite_EIRA - Diagonal.png", "assets/ui/UI.png",
    "assets/environment/Preview Floor Tileset 24 x 36.png",
    "assets/environment/derived/Pagar Kiri.png", "assets/environment/derived/Pagar Kanan.png",
    "assets/environment/derived/LORONG GABUNGAN)-pixel-snapper-export.png",
    "assets/environment/derived/floor_full.png",
]
C = [  # tidak dirujuk apa pun, tapi MUNGKIN rencana ke depan -> cek dulu
    "src/autoload/fragment_manager.gd", "data/days/days.json",   # sistem fragmen, tidak di-autoload
    "assets/audio/sfx/walk.wav", "assets/audio/sfx/walk_carpet.wav", "assets/audio/sfx/interact.wav",
    "assets/audio/bgm/true ending.mp3", "assets/audio/sfx/no signal sound effect screen effect.mp3",
    "assets/font/DotGothic16/DotGothic16-Regular.ttf", "assets/font/DotGothic16/OFL.txt",
    "assets/characters/CHR-02_Eira.png", "assets/characters/EIRA (3).png",
    "assets/ui/mainbg.png", "assets/ui/edrfghj.png", "assets/ui/bgbgbg.png", "assets/ui/game preview.png",
    "assets/ui/SAURUS (2).png", "assets/ui/SAURUS (3).png", "assets/ui/SAURUS.png", "assets/ui/SAURUS CIRCLE.png",
    "assets/objects/OBJ_04 Noda Darah.png", "assets/objects/OBJ_06 Coretan Merah .png", "assets/objects/OBJ_07 Cermin 01.png",
    "assets/environment/Noda Darah 2.png", "assets/environment/Noda Darah 4.png", "assets/environment/Noda Darah 5.png",
    "assets/environment/ENV_05 Sink 02.png.png", "assets/environment/ENV _03 Metal Door 01.png.png",
    "assets/endings/END-03_Good_Ending_Artwork___makam_bunga__256x256_128x128.png",
]
TRASH = "_trash"


def siblings(p):
    return [p] + [p + e for e in (".import", ".uid") if os.path.exists(p + e)]


def move(paths):
    total = 0
    for p in paths:
        if not os.path.exists(p):
            continue
        for q in siblings(p):
            dst = os.path.join(TRASH, q)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            total += os.path.getsize(q)
            shutil.move(q, dst)
        print("  dipindah:", p)
    return total


def restore():
    for d, _, fs in os.walk(TRASH):
        for f in fs:
            if f == ".gdignore":
                continue
            src = os.path.join(d, f)
            dst = os.path.relpath(src, TRASH)
            os.makedirs(os.path.dirname(dst) or ".", exist_ok=True)
            shutil.move(src, dst)
    print("Dikembalikan. Folder _trash boleh dihapus.")


if not os.path.exists("project.godot"):
    sys.exit("Jalankan dari root project.")
args = sys.argv[1:]
if "--restore" in args:
    restore(); sys.exit()
tiers = [a for a in args if a in ("A", "B", "C")] or ["A"]
os.makedirs(TRASH, exist_ok=True)
open(os.path.join(TRASH, ".gdignore"), "w").close()   # Godot mengabaikan folder ini
total = 0
for t in tiers:
    print(f"== Tingkat {t}")
    total += move({"A": A, "B": B, "C": C}[t])
print(f"Selesai: {total/1e6:.1f} MB dipindah ke {TRASH}/. Buka Godot, jalankan game, cek semua scene.")
