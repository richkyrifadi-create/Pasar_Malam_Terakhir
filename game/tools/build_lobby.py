#!/usr/bin/env python3
"""
build_lobby.py — generator map place Lobby (antrean per level kesulitan).

Keputusan Richky (2026-12-21): lobby punya zona antrean terpisah untuk Easy,
Normal, dan Hard. Pemain memilih level dengan masuk ke zonanya.

Output: lobby/Workspace/Lobby.model.json (jangan diedit manual; jalankan ulang skrip ini).
Pemakaian: python3 tools/build_lobby.py
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "lobby", "Workspace", "Lobby.model.json")

IDENT_ORIENT = [0, 0, 0]


def part(name, size, pos, color, material="SmoothPlastic", transparency=0.0, collide=True,
         query=True, touch=False, attrs=None, tags=None, children=None, cls="Part", orient=None):
    props = {
        "Anchored": True,
        "Size": size,
        "CFrame": {"CFrame": {"position": pos, "orientation": orient or [[1, 0, 0], [0, 1, 0], [0, 0, 1]]}},
        "Color": {"Color3uint8": color},
        "Material": material,
        "TopSurface": "Smooth",
        "BottomSurface": "Smooth",
        "CanCollide": collide,
        "CanQuery": query,
        "CanTouch": touch,
    }
    if transparency:
        props["Transparency"] = transparency
    if tags:
        props["Tags"] = tags
    node = {"Name": name, "ClassName": cls, "Properties": props}
    if attrs:
        node["attributes"] = attrs
    if children:
        node["Children"] = children
    return node


def sign_gui(title, subtitle, color):
    """SurfaceGui statis di muka depan papan (Front = -Z lokal, menghadap spawn)."""
    return {
        "Name": "SignGui", "ClassName": "SurfaceGui",
        "Properties": {"Face": "Back", "SizingMode": "PixelsPerStud", "PixelsPerStud": 40,
                       "LightInfluence": 0, "AlwaysOnTop": False},
        "Children": [
            {"Name": "Title", "ClassName": "TextLabel", "Properties": {
                "Size": {"UDim2": [[1, 0], [0.6, 0]]}, "BackgroundTransparency": 1,
                "Text": title, "TextScaled": True, "Font": "GothamBlack",
                "TextColor3": {"Color3uint8": color}}},
            {"Name": "Subtitle", "ClassName": "TextLabel", "Properties": {
                "Position": {"UDim2": [[0, 0], [0.6, 0]]}, "Size": {"UDim2": [[1, 0], [0.4, 0]]},
                "BackgroundTransparency": 1, "Text": subtitle, "TextScaled": True, "Font": "GothamMedium",
                "TextColor3": {"Color3uint8": [230, 225, 215]}}},
        ],
    }


ZONES = [
    # (difficulty, judul, subjudul, x, warna)
    ("Easy", "EASY", "Penjelajah", -40, [90, 200, 120]),
    ("Normal", "NORMAL", "Penyintas", 0, [240, 190, 60]),
    ("Hard", "HARD", "Malam Terakhir", 40, [220, 70, 60]),
]
ZONE_Z = -20
ZONE_SIZE = 18


def build():
    children = []
    # Lantai dan pagar keliling (pemain tidak bisa keluar area lobby)
    children.append(part("Floor", [140, 1, 100], [0, -0.5, 0], [38, 34, 40], material="Concrete"))
    for name, size, pos in [
        ("WallN", [140, 8, 1], [0, 4, -50]), ("WallS", [140, 8, 1], [0, 4, 50]),
        ("WallW", [1, 8, 100], [-70, 4, 0]), ("WallE", [1, 8, 100], [70, 4, 0]),
    ]:
        children.append(part(name, size, pos, [52, 46, 50], material="WoodPlanks"))

    spawn = part("LobbySpawn", [10, 1, 10], [0, 0.5, 30], [70, 60, 70], cls="SpawnLocation",
                 tags=["LobbySpawn"])
    spawn["Properties"]["Neutral"] = True
    spawn["Properties"]["Duration"] = 0
    children.append(spawn)

    for difficulty, title, subtitle, x, color in ZONES:
        zone_children = [
            # Lantai zona (visual)
            part("Pad", [ZONE_SIZE, 0.4, ZONE_SIZE], [x, 0.2, ZONE_Z], [c // 3 for c in color],
                 material="Neon", transparency=0.35, collide=False, query=False),
            # Volume deteksi (dibaca server). Tidak terlihat dan tidak bisa ditabrak.
            part("Zone", [ZONE_SIZE, 10, ZONE_SIZE], [x, 5, ZONE_Z], color, transparency=1,
                 collide=False, query=False, tags=["QueueZone"], attrs={"Difficulty": difficulty}),
            # Titik keluar: tempat pemain dipindah saat keluar antrean / zona penuh
            part("ExitPoint", [2, 1, 2], [x, 0.5, ZONE_Z + ZONE_SIZE / 2 + 6], color, transparency=1,
                 collide=False, query=False),
            # Papan nama di belakang zona
            part("Sign", [ZONE_SIZE, 6, 0.6], [x, 9, ZONE_Z - ZONE_SIZE / 2 - 1], [24, 22, 26],
                 children=[sign_gui(title, subtitle, color)]),
            # Tiang pembatas kiri-kanan (menandai pintu masuk dari depan)
            part("PostL", [1, 6, 1], [x - ZONE_SIZE / 2, 3, ZONE_Z + ZONE_SIZE / 2], color, material="Neon"),
            part("PostR", [1, 6, 1], [x + ZONE_SIZE / 2, 3, ZONE_Z + ZONE_SIZE / 2], color, material="Neon"),
        ]
        children.append({"Name": "Queue_" + difficulty, "ClassName": "Model", "Children": zone_children})

    root = {"ClassName": "Folder", "Children": children}
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w") as f:
        json.dump(root, f, indent=1)
    print("Lobby.model.json ditulis:", os.path.relpath(OUT))


if __name__ == "__main__":
    build()
