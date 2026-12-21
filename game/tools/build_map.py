"""
Generator greybox map "Pasar Malam Terakhir" (Fase A).

Menulis file Rojo .model.json untuk Workspace:
  Map, FuseSpawns, Enemy/PatrolPoints, HidingSpots, Objectives/ElectricalPanel, PlayerSpawn
lalu (opsional) menggambar peta tampak atas dan mengecek navigasi
(semua titik penting harus bisa dicapai dari spawn).

Pakai:
  python3 tools/build_map.py                 # tulis model.json
  python3 tools/build_map.py --check out.png # + render & cek navigasi

Satuan = stud. Sumbu: X = barat(-)/timur(+), Z = utara(-)/selatan(+), Y = atas.
Lantai berada di Y = 0.
"""

import json
import math
import os
import random
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "src", "Workspace")

rng = random.Random(1998)

# ---------------------------------------------------------------------------
# Palet warna (redup, sedikit kebiruan / kecokelatan)
# ---------------------------------------------------------------------------
C = {
    "ground": (52, 50, 48),
    "asphalt": (44, 44, 46),
    "fence": (78, 74, 70),
    "gate": (96, 46, 40),
    "stall_closed": (92, 88, 82),
    "stall_open": (104, 92, 74),
    "shutter": (70, 76, 80),
    "roof_a": (120, 58, 50),
    "roof_b": (56, 84, 96),
    "roof_c": (110, 96, 52),
    "wood": (92, 70, 50),
    "metal": (84, 88, 92),
    "rust": (110, 72, 50),
    "locker": (60, 78, 66),
    "barrel": (98, 74, 48),
    "cart": (150, 140, 120),
    "tarp": (60, 72, 96),
    "glass": (170, 190, 200),
    "building": (100, 98, 92),
    "panel": (70, 74, 70),
    "slot_off": (60, 30, 30),
    "carousel": (128, 96, 110),
    "wheel": (150, 150, 160),
    "gondola": (120, 60, 60),
    "kabin7": (150, 30, 30),
    "bulb": (255, 196, 120),
    "marker_fuse": (255, 210, 40),
    "marker_patrol": (200, 60, 255),
    "marker_hide": (40, 220, 120),
    "spawn": (90, 90, 96),
}


# ---------------------------------------------------------------------------
# Matematika rotasi (matriks 3x3, baris)
# ---------------------------------------------------------------------------
def mat_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def rot_y(deg):
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return [[c, 0, s], [0, 1, 0], [-s, 0, c]]


def rot_z(deg):
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return [[c, -s, 0], [s, c, 0], [0, 0, 1]]


def rot_x(deg):
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return [[1, 0, 0], [0, c, -s], [0, s, c]]


IDENT = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]


def apply(m, v):
    return [sum(m[i][k] * v[k] for k in range(3)) for i in range(3)]


# ---------------------------------------------------------------------------
# Representasi instance
# ---------------------------------------------------------------------------
ALL_PARTS = []  # untuk render & cek navigasi


def r3(v):
    return [round(x, 4) for x in v]


def part(name, size, pos, color, material="SmoothPlastic", rot=IDENT, shape=None,
         transparency=0.0, collide=True, query=True, touch=False, cast_shadow=True,
         children=None, attrs=None, tags=None, walk_block=None):
    """Buat Part. pos = pusat part (world). walk_block: paksa ikut/tidak ikut cek navigasi."""
    props = {
        "Anchored": True,
        "Size": r3(size),
        "CFrame": {"CFrame": {"position": r3(pos), "orientation": [r3(row) for row in
                                                         [[rot[0][0], rot[0][1], rot[0][2]],
                                                          [rot[1][0], rot[1][1], rot[1][2]],
                                                          [rot[2][0], rot[2][1], rot[2][2]]]]}},
        "Color": {"Color3uint8": list(color)},
        "Material": material,
        "TopSurface": "Smooth",
        "BottomSurface": "Smooth",
        "CanCollide": collide,
        "CanQuery": query,
        "CanTouch": touch,
        "CastShadow": cast_shadow,
    }
    if transparency:
        props["Transparency"] = transparency
    if shape:
        props["Shape"] = shape
    if tags:
        props["Tags"] = tags
    node = {"Name": name, "ClassName": "Part", "Properties": props}
    if attrs:
        node["attributes"] = attrs
    if children:
        node["Children"] = children
    ALL_PARTS.append({"name": name, "size": size, "pos": pos, "rot": rot, "shape": shape,
                      "collide": collide, "color": color, "transparency": transparency,
                      "walk_block": walk_block})
    return node


def box(name, size, x, z, base_y=0.0, color=C["stall_closed"], yaw=0, **kw):
    """Part kotak yang 'berdiri' di base_y (Y pusat dihitung otomatis)."""
    return part(name, size, [x, base_y + size[1] / 2, z], color, rot=rot_y(yaw), **kw)


def upright_cylinder(name, height, diameter, x, z, base_y=0.0, color=C["barrel"], **kw):
    # Silinder Roblox memanjang di sumbu X lokal -> putar 90 derajat di Z supaya tegak.
    return part(name, [height, diameter, diameter], [x, base_y + height / 2, z], color,
                rot=rot_z(90), shape="Cylinder", **kw)


def model(name, children, attrs=None, tags=None, primary=None, cls="Model"):
    node = {"Name": name, "ClassName": cls, "Children": children}
    props = {}
    if attrs:
        node["attributes"] = attrs
    if tags:
        props["Tags"] = tags
    if props:
        node["Properties"] = props
    return node


def folder(name, children):
    return {"Name": name, "ClassName": "Folder", "Children": children}


def point_light(rng_, brightness, color=(1.0, 0.76, 0.5), shadows=True):
    return {"Name": "Light", "ClassName": "PointLight",
            "Properties": {"Range": rng_, "Brightness": brightness,
                           "Color": {"Color3": list(color)}, "Shadows": shadows}}


def helper_part(name, x, y, z, yaw=0):
    """Titik bantu tak terlihat (HidePoint/ExitPoint dsb)."""
    return part(name, [1, 1, 1], [x, y, z], (255, 255, 255), rot=rot_y(yaw),
                transparency=1, collide=False, query=False, walk_block=False)


# ---------------------------------------------------------------------------
# Ukuran map
# ---------------------------------------------------------------------------
HALF_X = 150
HALF_Z = 130
WALL_H = 12
WALL_T = 2

# ---------------------------------------------------------------------------
# 1. Lantai & pagar keliling
# ---------------------------------------------------------------------------
def build_boundary():
    kids = []
    kids.append(part("Ground", [2 * HALF_X + 40, 1, 2 * HALF_Z + 60], [0, -0.5, 10], C["ground"],
                     material="Concrete", walk_block=False))
    # Jalan aspal utama (hanya visual, tipis)
    kids.append(part("MainPath", [16, 0.1, 230], [0, 0.05, 10], C["asphalt"], material="Asphalt",
                     collide=False, query=False, walk_block=False))
    kids.append(part("CrossPathNorth", [280, 0.1, 12], [0, 0.05, -40], C["asphalt"], material="Asphalt",
                     collide=False, query=False, walk_block=False))
    kids.append(part("CrossPathSouth", [280, 0.1, 12], [0, 0.05, 90], C["asphalt"], material="Asphalt",
                     collide=False, query=False, walk_block=False))

    y = WALL_H / 2
    kids.append(part("FenceNorth", [2 * HALF_X + WALL_T, WALL_H, WALL_T], [0, y, -HALF_Z], C["fence"],
                     material="Concrete"))
    kids.append(part("FenceWest", [WALL_T, WALL_H, 2 * HALF_Z], [-HALF_X, y, 0], C["fence"],
                     material="Concrete"))
    kids.append(part("FenceEast", [WALL_T, WALL_H, 2 * HALF_Z], [HALF_X, y, 0], C["fence"],
                     material="Concrete"))
    gate_half = 10
    seg = HALF_X - gate_half
    kids.append(part("FenceSouthWest", [seg + WALL_T / 2, WALL_H, WALL_T],
                     [-(gate_half + seg / 2) - WALL_T / 4, y, HALF_Z], C["fence"], material="Concrete"))
    kids.append(part("FenceSouthEast", [seg + WALL_T / 2, WALL_H, WALL_T],
                     [(gate_half + seg / 2) + WALL_T / 4, y, HALF_Z], C["fence"], material="Concrete"))
    return folder("Boundary", kids)


# ---------------------------------------------------------------------------
# 2. Area pintu masuk: gerbang, gapura, loket tiket
# ---------------------------------------------------------------------------
def build_entrance():
    kids = []
    # Gerbang utama (pintu masuk sekaligus pintu keluar). Terkunci sampai listrik pulih.
    kids.append(part("MainGate", [20, WALL_H - 1, 1.5], [0, (WALL_H - 1) / 2, HALF_Z], C["gate"],
                     material="DiamondPlate", attrs={"Locked": True}, tags=["MainGate"]))
    # Gapura
    for sx in (-1, 1):
        kids.append(box("ArchPillar", [3, 18, 3], sx * 11.5, HALF_Z, color=C["rust"], material="Metal"))
    kids.append(part("ArchBeam", [26, 3, 3], [0, 19.5, HALF_Z], C["roof_a"], material="Metal"))

    # Loket tiket: bangunan kecil 14x14 dengan DUA pintu (timur & utara) -> bukan jalan buntu.
    bx, bz = -24, 108
    w, h, t = 14, 9, 1  # pintu selebar 7 stud
    lk = []
    # Dinding selatan dengan jendela loket (bagian bawah & atas)
    lk.append(box("WallSouthLower", [w, 3, t], bx, bz + w / 2, color=C["building"], material="Brick"))
    lk.append(box("WallSouthUpper", [w, 3, t], bx, bz + w / 2, base_y=6, color=C["building"], material="Brick"))
    lk.append(box("WallSouthLeft", [3, 3, t], bx - 5.5, bz + w / 2, base_y=3, color=C["building"], material="Brick"))
    lk.append(box("WallSouthRight", [3, 3, t], bx + 5.5, bz + w / 2, base_y=3, color=C["building"], material="Brick"))
    lk.append(box("Counter", [8, 0.4, 2], bx, bz + w / 2 - 1, base_y=3, color=C["wood"], material="WoodPlanks"))
    # Dinding barat utuh
    lk.append(box("WallWest", [t, h, w], bx - w / 2, bz, color=C["building"], material="Brick"))
    # Dinding timur dengan pintu (lebar 6)
    lk.append(box("WallEastA", [t, h, 3.5], bx + w / 2, bz - 5.25, color=C["building"], material="Brick"))
    lk.append(box("WallEastB", [t, h, 3.5], bx + w / 2, bz + 5.25, color=C["building"], material="Brick"))
    lk.append(box("WallEastTop", [t, 1.5, 7], bx + w / 2, bz, base_y=7.5, color=C["building"], material="Brick"))
    # Dinding utara dengan pintu (lebar 7)
    lk.append(box("WallNorthA", [3.5, h, t], bx - 5.25, bz - w / 2, color=C["building"], material="Brick"))
    lk.append(box("WallNorthB", [3.5, h, t], bx + 5.25, bz - w / 2, color=C["building"], material="Brick"))
    lk.append(box("WallNorthTop", [7, 1.5, t], bx, bz - w / 2, base_y=7.5, color=C["building"], material="Brick"))
    lk.append(box("Roof", [w + 2, 0.6, w + 2], bx, bz, base_y=h, color=C["roof_a"], material="Metal"))
    lamp = box("CeilingBulb", [0.8, 0.8, 0.8], bx, bz, base_y=h - 1, color=C["bulb"], material="Neon",
               collide=False, query=False, walk_block=False,
               children=[point_light(14, 0.9)], tags=["FlickerLight"])
    lk.append(lamp)
    kids.append(model("TicketBooth", lk))

    # Tumpukan peti & pos jaga di sisi timur plaza (penghalang pandangan)
    kids.append(box("GuardPost", [8, 8, 8], 26, 112, color=C["building"], material="Brick"))
    kids.append(box("GuardPostRoof", [10, 0.6, 10], 26, 112, base_y=8, color=C["roof_b"], material="Metal"))
    for i, (cx, cz) in enumerate([(14, 100), (17, 103), (36, 100)]):
        kids.append(box("Crate", [4, 4, 4], cx, cz, color=C["wood"], material="WoodPlanks", yaw=rng.uniform(-20, 20)))
    # Pagar antrean rendah
    for i in range(3):
        kids.append(box("QueueRail", [0.4, 3, 14], -8 - i * 4, 96, color=C["metal"], material="Metal"))
    # Kantong pelarian di luar gerbang (Fase B): pagar 3 sisi supaya pemain
    # yang sudah kabur tidak berkeliaran ke luar map.
    pz0, pz1 = HALF_Z + 1, HALF_Z + 24
    kids.append(box("EscapeWallWest", [WALL_T, WALL_H, pz1 - pz0], -17, (pz0 + pz1) / 2, color=C["fence"], material="Concrete"))
    kids.append(box("EscapeWallEast", [WALL_T, WALL_H, pz1 - pz0], 17, (pz0 + pz1) / 2, color=C["fence"], material="Concrete"))
    kids.append(box("EscapeWallSouth", [36, WALL_H, WALL_T], 0, pz1, color=C["fence"], material="Concrete"))
    kids.append(box("EscapeRoad", [32, 0.1, pz1 - pz0], 0, (pz0 + pz1) / 2, color=C["asphalt"], material="Asphalt",
                    collide=False, query=False, walk_block=False))
    return folder("Entrance", kids)


# ---------------------------------------------------------------------------
# 3. Jalan Kuliner (barisan kios makanan, sisi barat)
# ---------------------------------------------------------------------------
STALL_LEN = 12
STALL_DEPTH = 8


def stall(x, z, facing_east, idx):
    """Kios. 70% tertutup rolling door (blok padat), 30% terbuka (meja + dinding belakang)."""
    yaw = 0
    front = 1 if facing_east else -1
    roof_color = rng.choice([C["roof_a"], C["roof_b"], C["roof_c"]])
    kids = []
    if rng.random() < 0.7:
        kids.append(box("Body", [STALL_DEPTH, 7, STALL_LEN], x, z, color=C["stall_closed"], material="Concrete"))
        kids.append(box("Shutter", [0.3, 6, STALL_LEN - 1], x + front * (STALL_DEPTH / 2 + 0.15), z,
                        color=C["shutter"], material="Metal"))
    else:
        back_x = x - front * (STALL_DEPTH / 2 - 0.3)
        kids.append(box("BackWall", [0.6, 7, STALL_LEN], back_x, z, color=C["stall_open"], material="WoodPlanks"))
        kids.append(box("SideA", [STALL_DEPTH, 7, 0.6], x, z - STALL_LEN / 2 + 0.3, color=C["stall_open"], material="WoodPlanks"))
        kids.append(box("SideB", [STALL_DEPTH, 7, 0.6], x, z + STALL_LEN / 2 - 0.3, color=C["stall_open"], material="WoodPlanks"))
        kids.append(box("Counter", [1.5, 3.5, STALL_LEN - 1.2], x + front * (STALL_DEPTH / 2 - 0.75), z,
                        color=C["wood"], material="WoodPlanks"))
    kids.append(box("Awning", [STALL_DEPTH + 3, 0.4, STALL_LEN + 0.5], x + front * 1.5, z, base_y=7.6,
                    color=roof_color, material="Fabric", walk_block=False))
    return model("Stall%02d" % idx, kids)


def stall_row(x, facing_east, start_idx, z_from=85, z_to=-55):
    """Satu baris kios dari utara ke selatan, dengan gang silang tiap 3 kios."""
    out = []
    z = z_from
    count = 0
    idx = start_idx
    while z - STALL_LEN >= z_to:
        out.append(stall(x, z - STALL_LEN / 2, facing_east, idx))
        idx += 1
        count += 1
        z -= STALL_LEN
        if count % 3 == 0:
            z -= 10  # gang silang selebar 10 stud
    return out, idx


def build_food_street():
    kids = []
    idx = 1
    # Baris W1 menempel pagar barat, menghadap timur
    row, idx = stall_row(-HALF_X + 1 + STALL_DEPTH / 2, True, idx)
    kids += row
    # Baris W2 ganda punggung-ke-punggung
    row, idx = stall_row(-123, False, idx)
    kids += row
    row, idx = stall_row(-115, True, idx)
    kids += row
    # Baris W3 menghadap barat, punggungnya ke area karnaval
    row, idx = stall_row(-93, False, idx)
    kids += row
    # Lampu gantung di lorong
    return folder("FoodStreet", kids)


# ---------------------------------------------------------------------------
# 4. Area karnaval tengah: komidi putar, booth permainan, peti
# ---------------------------------------------------------------------------
def build_carnival():
    kids = []
    cx, cz = -15, 35
    car = []
    car.append(upright_cylinder("Base", 0.8, 28, cx, cz, color=C["carousel"], material="WoodPlanks", walk_block=False))
    car.append(upright_cylinder("Pillar", 12, 4, cx, cz, base_y=0.8, color=C["metal"], material="Metal"))
    car.append(upright_cylinder("Canopy", 1.2, 30, cx, cz, base_y=12.8, color=C["roof_a"], material="Fabric", walk_block=False))
    for i in range(8):
        a = math.radians(i * 45 + 22.5)
        px, pz = cx + math.cos(a) * 10, cz + math.sin(a) * 10
        car.append(box("HorsePole", [0.5, 12, 0.5], px, pz, base_y=0.8, color=C["wheel"], material="Metal"))
        car.append(box("Horse", [1.2, 2.5, 3.5], px, pz, base_y=2.5, color=C["wood"], material="WoodPlanks",
                       yaw=-(i * 45 + 22.5)))
    kids.append(model("Carousel", car))

    # Booth permainan (lempar gelang, tembak kaleng) = penghalang pandangan besar
    booths = [(28, 55, 0), (28, 15, 0), (-55, 70, 90), (-55, 0, 90), (12, -15, 90)]
    for i, (bx, bz, yaw) in enumerate(booths):
        b = []
        b.append(box("Body", [10, 8, 7], bx, bz, color=C["stall_open"], material="WoodPlanks", yaw=yaw))
        b.append(box("Roof", [11, 0.5, 8], bx, bz, base_y=8, color=rng.choice([C["roof_a"], C["roof_c"]]),
                     material="Fabric", yaw=yaw, walk_block=False))
        kids.append(model("GameBooth%02d" % (i + 1), b))

    # Peti & tumpukan barang
    crates = [(-40, 45), (-38, 49), (5, 70), (8, 73), (-60, 35), (40, 35), (-30, -5), (0, 85), (-70, 55)]
    for (x, z) in crates:
        s = rng.choice([3, 4, 5])
        kids.append(box("Crate", [s, s, s], x, z, color=C["wood"], material="WoodPlanks", yaw=rng.uniform(0, 90)))
    # Tong Setan (wall of death): silinder kayu besar, penghalang pandangan ikonik
    kids.append(model("TongSetan", [
        upright_cylinder("Drum", 10, 20, 48, -72, color=C["wood"], material="WoodPlanks"),
        upright_cylinder("Rim", 0.6, 21, 48, -72, base_y=10, color=C["roof_a"], material="Metal", walk_block=False),
        box("Stairs", [3, 5, 6], 48, -61, color=C["metal"], material="DiamondPlate"),
    ]))
    # Panggung dangdut di sisi selatan-timur plaza
    kids.append(box("Stage", [22, 4, 12], 48, 88, color=C["wood"], material="WoodPlanks"))
    kids.append(box("StageBackdrop", [22, 10, 1], 48, 94, base_y=4, color=C["roof_b"], material="Fabric"))
    for sx in (-1, 1):
        kids.append(box("Speaker", [3, 6, 3], 48 + sx * 13, 86, color=(30, 30, 32), material="SmoothPlastic"))
    # Tenda kecil
    kids.append(box("TentRoof", [16, 0.4, 12], -40, 15, base_y=8, color=C["tarp"], material="Fabric", walk_block=False))
    for sx in (-1, 1):
        for sz in (-1, 1):
            kids.append(box("TentPole", [0.5, 8, 0.5], -40 + sx * 7.5, 15 + sz * 5.5, color=C["metal"], material="Metal"))
    return folder("Carnival", kids)


# ---------------------------------------------------------------------------
# 5. Area bianglala (utara tengah)
# ---------------------------------------------------------------------------
def build_ferris_wheel():
    kids = []
    cx, cz = -10, -92
    R = 32
    hub_y = R + 8  # cincin paling bawah di Y=8, di atas kepala pemain
    wheel = []
    # Bidang roda = XY (menghadap selatan). Cincin dari 20 segmen.
    n = 20
    seg_len = 2 * R * math.sin(math.pi / n) + 0.6
    for i in range(n):
        a = 2 * math.pi * i / n
        px, py = cx + R * math.cos(a), hub_y + R * math.sin(a)
        rot = rot_z(math.degrees(a) + 90)
        for dz in (-2, 2):
            wheel.append(part("Rim", [seg_len, 1, 1], [px, py, cz + dz], C["wheel"], material="Metal", rot=rot,
                              walk_block=False))
    for i in range(10):
        a = 2 * math.pi * i / 10
        px, py = cx + (R / 2) * math.cos(a), hub_y + (R / 2) * math.sin(a)
        wheel.append(part("Spoke", [R, 0.5, 0.5], [px, py, cz], C["wheel"], material="Metal",
                          rot=rot_z(math.degrees(a)), walk_block=False))
    wheel.append(part("Hub", [6, 3, 3], [cx, hub_y, cz], C["metal"], material="Metal", rot=rot_y(90),
                      shape="Cylinder", walk_block=False))
    # Kabin (gondola) yang masih tergantung. Kabin 7 diberi warna & atribut khusus (lore).
    for i in range(10):
        a = 2 * math.pi * i / 10 + 0.3
        px, py = cx + R * math.cos(a), hub_y + R * math.sin(a) - 3
        if py < 10:  # kabin terlalu rendah dilewati (diganti kabin jatuh di tanah)
            continue
        is7 = (i == 7)
        wheel.append(part("Kabin%d" % i, [4, 3.5, 4], [px, py, cz], C["kabin7"] if is7 else C["gondola"],
                          material="Metal", attrs={"CabinNumber": i}, walk_block=False))
    # Kaki A-frame di depan & belakang roda
    for dz in (-5, 5):
        for sx in (-1, 1):
            ang = 22 * sx
            leg_len = hub_y / math.cos(math.radians(ang)) + 1
            ox = math.tan(math.radians(ang)) * hub_y / 2
            wheel.append(part("Leg", [1.5, leg_len, 1.5], [cx - ox, hub_y / 2, cz + dz], C["rust"],
                              material="Metal", rot=rot_z(ang)))
    kids.append(model("FerrisWheel", wheel))

    # Platform naik dan pagar antrean
    kids.append(box("BoardingPlatform", [18, 1, 8], cx, cz + 12, color=C["wood"], material="WoodPlanks", walk_block=False))
    kids.append(box("Operator Booth", [6, 7, 6], cx + 16, cz + 14, color=C["building"], material="Brick"))
    kids.append(box("OperatorRoof", [7, 0.5, 7], cx + 16, cz + 14, base_y=7, color=C["roof_b"], material="Metal", walk_block=False))
    # Pagar antrean zig-zag (rendah: bisa terlihat di atasnya, tapi memperlambat jalan)
    for i in range(4):
        off = 6 if i % 2 == 0 else -6
        kids.append(box("QueueRail", [22, 3, 0.4], cx + off, cz + 22 + i * 5, color=C["metal"], material="Metal"))
    # Kabin jatuh di tanah (penghalang pandangan)
    fallen = [(-42, -108, 30), (-38, -70, 70), (25, -110, 15), (22, -72, 50)]
    for (x, z, yaw) in fallen:
        kids.append(part("FallenCabin", [5, 4.5, 5], [x, 2.0, z], C["gondola"], material="Metal",
                         rot=mat_mul(rot_y(yaw), rot_x(18))))
    # Pagar rendah keliling area bianglala (ada celah di beberapa sisi)
    fence_segments = [((-50, -60), (-30, -60)), ((10, -60), (30, -60)),
                      ((-55, -120), (-55, -75)), ((35, -120), (35, -95))]
    for (a, b) in fence_segments:
        mx, mz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        yaw = -math.degrees(math.atan2(b[1] - a[1], b[0] - a[0]))
        kids.append(box("LowFence", [L, 3, 0.5], mx, mz, color=C["rust"], material="Metal", yaw=yaw))
    return folder("FerrisWheelArea", kids)


# ---------------------------------------------------------------------------
# 6. Gedung teknisi (timur laut) — tempat panel listrik
# ---------------------------------------------------------------------------
MB = {"x0": 72, "x1": 126, "z0": -129, "z1": -98, "h": 12, "t": 1.5}


def build_maintenance():
    x0, x1, z0, z1, h, t = MB["x0"], MB["x1"], MB["z0"], MB["z1"], MB["h"], MB["t"]
    kids = []
    col = C["building"]
    # Dinding selatan dengan pintu lebar 7 di x=84..91 dan x=108..115 (dua pintu)
    doors = [(84, 91), (108, 115)]
    xs = [x0] + [d for pair in doors for d in pair] + [x1]
    for i in range(0, len(xs), 2):
        a, b = xs[i], xs[i + 1]
        kids.append(box("WallSouth", [b - a, h, t], (a + b) / 2, z1, color=col, material="Brick"))
    for (a, b) in doors:
        kids.append(box("DoorLintel", [b - a, 3, t], (a + b) / 2, z1, base_y=h - 3, color=col, material="Brick"))
    # Dinding barat dengan pintu di z=-118..-111
    kids.append(box("WallWestA", [t, h, -118 - z0], x0, (z0 + -118) / 2, color=col, material="Brick"))
    kids.append(box("WallWestB", [t, h, z1 - -111], x0, (-111 + z1) / 2, color=col, material="Brick"))
    kids.append(box("WallWestLintel", [t, 3, 7], x0, -114.5, base_y=h - 3, color=col, material="Brick"))
    # Dinding timur utuh (utara = pagar keliling)
    kids.append(box("WallEast", [t, h, z1 - z0], x1, (z0 + z1) / 2, color=col, material="Brick"))
    # Sekat dalam: ruang gudang (barat) & ruang generator (timur), dengan bukaan 7 stud
    kids.append(box("Partition", [t, h, 18], 100, z0 + 9, color=col, material="Brick"))
    kids.append(box("Roof", [x1 - x0 + 2, 0.8, z1 - z0 + 2], (x0 + x1) / 2, (z0 + z1) / 2, base_y=h,
                    color=C["roof_b"], material="Metal", walk_block=False))
    # Isi ruangan: rak & mesin (penghalang)
    kids.append(box("Shelf", [10, 7, 2.5], 86, -126.5, color=C["metal"], material="Metal"))
    kids.append(box("Generator", [8, 5, 6], 118, -108, color=C["rust"], material="Metal"))
    kids.append(box("CableSpool", [3, 3, 3], 106, -104, color=C["wood"], material="WoodPlanks"))
    for (x, z) in [(86, -110), (112, -118)]:
        kids.append(box("CeilingBulb", [0.8, 0.8, 0.8], x, z, base_y=h - 1.2, color=C["bulb"], material="Neon",
                        collide=False, query=False, walk_block=False,
                        children=[point_light(20, 0.8)], tags=["FlickerLight"]))
    return folder("MaintenanceBuilding", kids)


def build_electrical_panel():
    """Panel listrik utama. Fase B menambahkan ProximityPrompt & logika di sini."""
    px, pz = 114, -127.6
    kids = []
    kids.append(box("PanelBody", [8, 7, 1.6], px, pz, base_y=1, color=C["panel"], material="DiamondPlate"))
    for i in range(5):
        kids.append(part("FuseSlot%d" % (i + 1), [0.9, 1.6, 0.4], [px - 3 + i * 1.5, 5, pz + 0.95],
                         C["slot_off"], material="Neon", collide=False, query=False,
                         attrs={"SlotIndex": i + 1}, walk_block=False))
    kids.append(box("Lever", [0.6, 2.2, 0.6], px + 3.2, pz + 1, base_y=2, color=C["metal"], material="Metal",
                    walk_block=False))
    # Titik interaksi di depan panel (tempat pemain berdiri)
    kids.append(helper_part("InteractPoint", px, 3, pz + 3.5))
    return model("ElectricalPanel", kids, attrs={"Powered": False}, tags=["ElectricalPanel"])


# ---------------------------------------------------------------------------
# 7. Gudang gerobak (sisi timur)
# ---------------------------------------------------------------------------
def build_yard():
    kids = []
    containers = [(88, 45, 0), (130, 12, 0), (82, -42, 90), (132, -62, 0), (110, 78, 90)]
    for i, (x, z, yaw) in enumerate(containers):
        kids.append(box("Container%02d" % (i + 1), [12, 10, 28], x, z, yaw=yaw,
                        color=rng.choice([C["rust"], C["tarp"], C["roof_a"]]), material="Metal"))
    # Tenda terpal besar (atap saja + tiang)
    tx, tz = 106, -10
    kids.append(box("TarpRoof", [22, 0.4, 18], tx, tz, base_y=9, color=C["tarp"], material="Fabric", walk_block=False))
    for sx in (-1, 1):
        for sz in (-1, 1):
            kids.append(box("TarpPole", [0.5, 9, 0.5], tx + sx * 10.5, tz + sz * 8.5, color=C["metal"], material="Metal"))
    # Tumpukan peti / ban / meja
    for (x, z) in [(70, 10), (73, 13), (120, 40), (65, 70), (140, 95), (100, -75), (96, -78), (60, -20)]:
        s = rng.choice([3, 4, 5])
        kids.append(box("Crate", [s, s, s], x, z, color=C["wood"], material="WoodPlanks", yaw=rng.uniform(0, 90)))
    return folder("CartYard", kids)


# ---------------------------------------------------------------------------
# 8. Tiang lampu (cahaya cukup agar tetap bisa dinavigasi di HP)
# ---------------------------------------------------------------------------
LAMPS = [
    (6, 112), (-6, 92), (-134, 70), (-134, 0), (-134, -45), (-104, 50), (-104, -20),
    (-75, 90), (-70, 20), (-70, -40), (4, 50), (-30, 60), (30, -30), (-20, -50),
    (20, -60), (-50, -90), (60, -90), (60, 20), (95, 15), (120, -30), (140, 60), (70, 95),
    (13, 148),  # lampu di luar gerbang: "cahaya keselamatan" (Fase B)
]


def build_lamps():
    kids = []
    for i, (x, z) in enumerate(LAMPS):
        lp = []
        lp.append(box("Pole", [0.6, 11, 0.6], x, z, color=C["metal"], material="Metal"))
        tags = ["FlickerLight"] if i % 3 == 0 else None
        lp.append(box("Bulb", [1, 1, 1], x, z, base_y=10.5, color=C["bulb"], material="Neon",
                      collide=False, query=False, walk_block=False,
                      children=[point_light(30, 1.4)], tags=tags))
        kids.append(model("LampPost%02d" % (i + 1), lp))
    return folder("Lamps", kids)


# ---------------------------------------------------------------------------
# 9. Tempat sembunyi
# ---------------------------------------------------------------------------
def yaw_front(yaw):
    """Arah depan (LookVector) untuk yaw tertentu: CFrame Roblox menghadap -Z lokal."""
    r = math.radians(yaw)
    return (-math.sin(r), -math.cos(r))


def hiding_locker(idx, x, z, yaw):
    fx, fz = yaw_front(yaw)
    k = []
    k.append(box("Body", [4, 8, 3], x, z, yaw=yaw, color=C["locker"], material="CorrodedMetal"))
    k.append(box("Door", [3.4, 7, 0.2], x + fx * 1.6, z + fz * 1.6, base_y=0.5, yaw=yaw,
                 color=C["metal"], material="CorrodedMetal", walk_block=False))
    k.append(helper_part("HidePoint", x, 3, z, yaw))
    k.append(helper_part("ExitPoint", x + fx * 4, 3, z + fz * 4, yaw))
    return model("Locker%02d" % idx, k, attrs={"SpotType": "Locker", "SpotId": "HIDE_%02d" % idx, "Capacity": 1},
                 tags=["HidingSpot"])


def hiding_barrel(idx, x, z, exit_yaw):
    fx, fz = yaw_front(exit_yaw)
    k = []
    k.append(upright_cylinder("Body", 6, 5, x, z, color=C["barrel"], material="WoodPlanks"))
    k.append(upright_cylinder("Lid", 0.4, 5.4, x, z, base_y=6, color=C["wood"], material="WoodPlanks", walk_block=False))
    k.append(helper_part("HidePoint", x, 3, z, exit_yaw))
    k.append(helper_part("ExitPoint", x + fx * 4.5, 3, z + fz * 4.5, exit_yaw))
    return model("Barrel%02d" % idx, k, attrs={"SpotType": "Barrel", "SpotId": "HIDE_%02d" % idx, "Capacity": 1},
                 tags=["HidingSpot"])


def hiding_cart(idx, x, z, yaw):
    """Gerobak makanan dengan rok terpal. Pemain bersembunyi di kolongnya (berbaring)."""
    fx, fz = yaw_front(yaw)
    # vektor samping (sumbu X lokal)
    r = math.radians(yaw)
    sx_, sz_ = math.cos(r), -math.sin(r)
    k = []
    k.append(box("Deck", [9, 0.6, 5], x, z, base_y=2.8, yaw=yaw, color=C["cart"], material="Wood"))
    k.append(box("GlassCase", [7, 3, 4], x, z, base_y=3.4, yaw=yaw, color=C["glass"], material="Glass",
                 transparency=0.6, walk_block=False))
    k.append(box("Canopy", [10, 0.3, 6], x, z, base_y=8, yaw=yaw, color=C["roof_a"], material="Fabric", walk_block=False))
    for s in (-1, 1):
        k.append(box("CanopyPole", [0.3, 4.6, 0.3], x + sx_ * s * 4.5, z + sz_ * s * 4.5, base_y=3.4, yaw=yaw,
                     color=C["metal"], material="Metal", walk_block=False))
    # Rok terpal: belakang + dua sisi (depan terbuka sebagian = jalan masuk)
    k.append(box("SkirtBack", [9, 2.6, 0.2], x - fx * 2.4, z - fz * 2.4, base_y=0.2, yaw=yaw, color=C["tarp"], material="Fabric"))
    k.append(box("SkirtLeft", [0.2, 2.6, 5], x - sx_ * 4.4, z - sz_ * 4.4, base_y=0.2, yaw=yaw, color=C["tarp"], material="Fabric"))
    k.append(box("SkirtRight", [0.2, 2.6, 5], x + sx_ * 4.4, z + sz_ * 4.4, base_y=0.2, yaw=yaw, color=C["tarp"], material="Fabric"))
    k.append(box("SkirtFront", [6, 2.6, 0.2], x + fx * 2.4 - sx_ * 1.5, z + fz * 2.4 - sz_ * 1.5, base_y=0.2, yaw=yaw,
                 color=C["tarp"], material="Fabric"))
    for s in (-1, 1):
        k.append(part("Wheel", [0.6, 2.4, 2.4], [x + sx_ * s * 3.2 + fx * 2.7, 1.2, z + sz_ * s * 3.2 + fz * 2.7],
                      C["wood"], material="Wood", rot=rot_y(yaw), shape="Cylinder", walk_block=False))
    k.append(helper_part("HidePoint", x, 1.2, z, yaw))
    k.append(helper_part("ExitPoint", x + fx * 5, 3, z + fz * 5, yaw))
    return model("FoodCart%02d" % idx, k, attrs={"SpotType": "FoodCart", "SpotId": "HIDE_%02d" % idx, "Capacity": 1},
                 tags=["HidingSpot"])


def build_hiding_spots():
    spots = []
    i = 1
    # Lemari: (x, z, yaw) — yaw menentukan arah pintu/keluar
    for (x, z, yaw) in [(-29, 104, -90), (80, -126, 180), (92, -101, 0), (36, 15, -90)]:
        spots.append(hiding_locker(i, x, z, yaw)); i += 1
    # Tong: (x, z, arah keluar)
    for (x, z, yaw) in [(-32, 40, -90), (8, 30, 90), (64, 30, -90), (128, -90, 90), (-30, -78, 0)]:
        spots.append(hiding_barrel(i, x, z, yaw)); i += 1
    # Gerobak
    for (x, z, yaw) in [(-137.5, 25, -90), (-108.5, 72, -90), (-108.5, -35, -90), (66, 55, 90), (95, -25, 180)]:
        spots.append(hiding_cart(i, x, z, yaw)); i += 1
    return folder("HidingSpots", spots)


# ---------------------------------------------------------------------------
# 10. Marker: titik munculnya sekring & titik patroli
# ---------------------------------------------------------------------------
FUSE_SPAWNS = [
    # (id, zona, x, y, z)
    ("FS_ENT_1", "Entrance", -24, 3.9, 113),     # di meja jendela loket
    ("FS_ENT_2", "Entrance", 36, 1, 104),
    ("FS_FOOD_1", "FoodStreet", -134, 1, 12),
    ("FS_FOOD_2", "FoodStreet", -104, 1, -50),
    ("FS_CARN_1", "Carnival", -15, 1.8, 47),     # di pinggir komidi putar
    ("FS_CARN_2", "Carnival", 22, 1, -15),
    ("FS_FERRIS_1", "FerrisWheel", -10, 2, -82),  # di platform naik
    ("FS_FERRIS_2", "FerrisWheel", -45, 1, -100),
    ("FS_YARD_1", "CartYard", 106, 1, -10),       # di bawah tenda terpal
    ("FS_YARD_2", "CartYard", 120, 1, 50),
]

PATROL_POINTS = [
    ("PP_01", "Entrance", 0, 95), ("PP_02", "FoodStreet", -134, 60), ("PP_03", "FoodStreet", -134, -30),
    ("PP_04", "FoodStreet", -104, 30), ("PP_05", "FoodStreet", -104, -48), ("PP_06", "Carnival", -15, 10),
    ("PP_07", "Carnival", -70, 45), ("PP_08", "Carnival", 15, 75), ("PP_09", "Carnival", 40, -5),
    ("PP_10", "FerrisWheel", -10, -47), ("PP_11", "FerrisWheel", -45, -115), ("PP_12", "FerrisWheel", 25, -95),
    ("PP_13", "Maintenance", 86, -112), ("PP_14", "Maintenance", 114, -118), ("PP_15", "CartYard", 100, 30),
    ("PP_16", "CartYard", 110, -45), ("PP_17", "CartYard", 140, 100), ("PP_18", "CartYard", 70, -75),
]


def build_markers():
    fuses = []
    for (fid, zone, x, y, z) in FUSE_SPAWNS:
        fuses.append(part(fid, [1, 1.6, 1], [x, y, z], C["marker_fuse"], material="Neon", transparency=0.3,
                          collide=False, query=False, walk_block=False,
                          attrs={"SpawnId": fid, "Zone": zone}, tags=["FuseSpawn"]))
    patrol = []
    for (pid, zone, x, z) in PATROL_POINTS:
        patrol.append(part(pid, [2, 0.4, 2], [x, 0.2, z], C["marker_patrol"], material="Neon", transparency=0.4,
                           collide=False, query=False, walk_block=False,
                           attrs={"PointId": pid, "Zone": zone}, tags=["PatrolPoint"]))
    return folder("FuseSpawns", fuses), folder("PatrolPoints", patrol)


SPAWN_POS = (0, 0.5, 116)


ESCAPE_ZONE = {"center": (0, 4, 141), "size": (28, 8, 14)}


def build_escape_zone():
    """Escape trigger (Fase B). Server mengecek posisi pemain di dalam kotak ini."""
    cx, cy, cz = ESCAPE_ZONE["center"]
    return part("EscapeZone", list(ESCAPE_ZONE["size"]), [cx, cy, cz], (60, 255, 120), material="ForceField",
                transparency=0.7, collide=False, query=False, walk_block=False, tags=["EscapeZone"])


# Jalur gerbang yang wajib dilewati sebelum masuk EscapeZone (anti-teleport, review GPT PR #2)
GATE_PASSAGE = {"center": (0, 4, 129), "size": (20, 8, 12)}
# Area dalam pagar pasar
MARKET_BOUNDS = {"center": (0, 10, 0), "size": (2 * HALF_X - 2, 30, 2 * HALF_Z - 2)}


def build_escape_helpers():
    out = []
    for name, data, tag, color in (("EscapeGatePassage", GATE_PASSAGE, "EscapeGatePassage", (255, 200, 60)),
                                   ("MarketBounds", MARKET_BOUNDS, "MarketBounds", (80, 160, 255))):
        cx, cy, cz = data["center"]
        out.append(part(name, list(data["size"]), [cx, cy, cz], color, material="ForceField",
                        transparency=0.85 if name != "MarketBounds" else 0.97,
                        collide=False, query=False, walk_block=False, tags=[tag]))
    return out


def build_spawn():
    return part("PlayerSpawn", [12, 1, 6], list(SPAWN_POS), C["spawn"], material="Concrete", walk_block=False)


# ---------------------------------------------------------------------------
# Tulis file
# ---------------------------------------------------------------------------
def spawn_location_json():
    node = build_spawn()
    node["ClassName"] = "SpawnLocation"
    node["Properties"]["Neutral"] = True
    node["Properties"]["Duration"] = 0
    node["Properties"]["Transparency"] = 0
    return node


def write(name, node):
    os.makedirs(OUT_DIR, exist_ok=True)
    node = dict(node)
    node.pop("Name", None)
    with open(os.path.join(OUT_DIR, name + ".model.json"), "w", encoding="utf-8") as f:
        json.dump(node, f, indent=1, ensure_ascii=False)


def build_all():
    map_folder = folder("Map", [build_boundary(), build_entrance(), build_food_street(), build_carnival(),
                                build_ferris_wheel(), build_maintenance(), build_yard(), build_lamps()])
    panel = build_electrical_panel()
    hiding = build_hiding_spots()
    fuses, patrol = build_markers()
    spawn = spawn_location_json()
    write("Map", map_folder)
    write("Objectives", folder("Objectives", [panel, build_escape_zone()] + build_escape_helpers()))
    write("HidingSpots", hiding)
    write("FuseSpawns", fuses)
    write("Enemy", folder("Enemy", [patrol]))
    write("PlayerSpawn", spawn)
    return {"hiding": hiding, "panel": panel}


# ---------------------------------------------------------------------------
# Render & cek navigasi
# ---------------------------------------------------------------------------
def corners(p):
    sx, sy, sz = p["size"]
    out = []
    for a in (-1, 1):
        for b in (-1, 1):
            for c in (-1, 1):
                v = apply(p["rot"], [a * sx / 2, b * sy / 2, c * sz / 2])
                out.append((p["pos"][0] + v[0], p["pos"][1] + v[1], p["pos"][2] + v[2]))
    return out


def hull(points):
    pts = sorted(set((round(x, 3), round(z, 3)) for x, z in points))
    if len(pts) <= 2:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def blocks_walking(p):
    if p["walk_block"] is False:
        return False
    if not p["collide"]:
        return False
    cs = corners(p)
    ymin = min(c[1] for c in cs)
    ymax = max(c[1] for c in cs)
    return ymin < 4.5 and ymax > 1.2  # setinggi badan & tidak bisa dilangkahi


def check_and_render(png_path):
    import numpy as np
    from matplotlib.path import Path
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    from matplotlib.patches import Polygon

    res = 1.0
    xs = np.arange(-HALF_X, HALF_X + 0.01, res)
    zs = np.arange(-HALF_Z, HALF_Z + 30.01, res)  # termasuk kantong pelarian di luar gerbang
    XX, ZZ = np.meshgrid(xs, zs)
    pts = np.column_stack([XX.ravel(), ZZ.ravel()])
    blocked = np.zeros(XX.shape, dtype=bool)
    gate_cells = np.zeros(XX.shape, dtype=bool)  # sel yang ditutup MainGate
    polys = []
    for p in ALL_PARTS:
        cs = corners(p)
        h = hull([(c[0], c[2]) for c in cs])
        if len(h) < 3:
            continue
        polys.append((p, h))
        if blocks_walking(p):
            path = Path(h)
            minx = min(q[0] for q in h); maxx = max(q[0] for q in h)
            minz = min(q[1] for q in h); maxz = max(q[1] for q in h)
            sel = (pts[:, 0] >= minx - 1) & (pts[:, 0] <= maxx + 1) & (pts[:, 1] >= minz - 1) & (pts[:, 1] <= maxz + 1)
            idx = np.where(sel)[0]
            if len(idx):
                inside = path.contains_points(pts[idx])
                target = gate_cells if p["name"] == "MainGate" else blocked
                target.ravel()[idx[inside]] = True

    def dilate(b, r):
        out = b.copy()
        ri = int(math.ceil(r / res))
        for dx in range(-ri, ri + 1):
            for dz in range(-ri, ri + 1):
                if dx * dx + dz * dz > ri * ri:
                    continue
                out |= np.roll(np.roll(b, dx, axis=1), dz, axis=0)
        return out

    report = []
    runs = (("Pemain (radius 1.5)", 1.5, False), ("Pak Darto (radius 2.0)", 2.0, False),
            ("Pemain, gerbang terbuka", 1.5, True), ("Pemain, gerbang tertutup", 1.5, None))
    for label, radius, gate_open in runs:
        grid = dilate(blocked if gate_open else (blocked | gate_cells), radius)
        # BFS dari spawn
        from collections import deque
        def cell(x, z):
            return int(round((z - zs[0]) / res)), int(round((x - xs[0]) / res))
        start = cell(SPAWN_POS[0], SPAWN_POS[2])
        if label.startswith("Pak"):
            start = cell(-15, 10)
        seen = np.zeros(grid.shape, dtype=bool)
        q = deque([start]); seen[start] = True
        while q:
            r_, c_ = q.popleft()
            for dr, dc in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nr, nc = r_ + dr, c_ + dc
                if 0 <= nr < grid.shape[0] and 0 <= nc < grid.shape[1] and not seen[nr, nc] and not grid[nr, nc]:
                    seen[nr, nc] = True
                    q.append((nr, nc))

        def reachable(x, z):
            r_, c_ = cell(x, z)
            # titik dianggap tercapai jika ada sel bebas tercapai dalam radius 3 stud
            for dr in range(-3, 4):
                for dc in range(-3, 4):
                    rr, cc = r_ + dr, c_ + dc
                    if 0 <= rr < grid.shape[0] and 0 <= cc < grid.shape[1] and seen[rr, cc]:
                        return True
            return False

        if gate_open is None:
            # gerbang tertutup: escape zone TIDAK boleh tercapai
            cx, _, cz = ESCAPE_ZONE["center"]
            report.append("%s: EscapeZone %s" % (label, "TERCAPAI (BUG!)" if reachable(cx, cz) else "tidak tercapai (benar)"))
            continue
        if gate_open:
            cx, _, cz = ESCAPE_ZONE["center"]
            report.append("%s: EscapeZone %s dari spawn" % (label, "tercapai" if reachable(cx, cz) else "TIDAK tercapai (BUG!)"))
            continue
        targets = []
        targets += [(f[0], f[2], f[4]) for f in FUSE_SPAWNS]
        targets += [(p_[0], p_[2], p_[3]) for p_ in PATROL_POINTS]
        targets.append(("PanelInteract", 114, -124.1))
        for sp in HIDE_EXITS:
            targets.append(sp)
        bad = [t for t in targets if not reachable(t[1], t[2])]
        report.append("%s: %d/%d titik tercapai dari %s%s" % (
            label, len(targets) - len(bad), len(targets), "spawn" if label.startswith("Pemain") else "tengah karnaval",
            ("" if not bad else " — GAGAL: " + ", ".join(b[0] for b in bad))))

    # Render
    fig, ax = plt.subplots(figsize=(13, 11.5), dpi=110)
    ax.set_facecolor((0.2, 0.2, 0.19))
    for p, h in polys:
        if p["transparency"] >= 1 or p["name"] == "MarketBounds":
            continue
        top = max(c[1] for c in corners(p))
        col = tuple(v / 255 for v in p["color"])
        alpha = 0.95 if blocks_walking(p) else 0.35
        if p["name"] in ("Ground",):
            continue
        ax.add_patch(Polygon(h, closed=True, facecolor=col, edgecolor=(0, 0, 0, 0.25), lw=0.3, alpha=alpha,
                             zorder=1 + top / 100))
    for (fid, zone, x, y, z) in FUSE_SPAWNS:
        ax.plot(x, z, marker="*", color="#ffd22e", markersize=14, markeredgecolor="k", zorder=10)
        ax.annotate(fid.replace("FS_", ""), (x, z), textcoords="offset points", xytext=(5, 5), color="#ffd22e", fontsize=7, zorder=11)
    for (pid, zone, x, z) in PATROL_POINTS:
        ax.plot(x, z, marker="o", color="#c84bff", markersize=6, zorder=10)
    for (sid, x, z) in HIDE_EXITS:
        ax.plot(x, z, marker="s", color="#28dc78", markersize=6, markeredgecolor="k", zorder=10)
    ax.plot(SPAWN_POS[0], SPAWN_POS[2], marker="P", color="white", markersize=14, markeredgecolor="k", zorder=10)
    ax.plot(114, -124, marker="D", color="#ff5040", markersize=10, markeredgecolor="k", zorder=10)
    labels = [(-115, 100, "JALAN KULINER"), (-15, 95, "AREA KARNAVAL"), (-10, -50, "BIANGLALA"),
              (100, -92, "GEDUNG TEKNISI"), (105, 95, "GUDANG GEROBAK"), (0, 124, "GERBANG")]
    for (x, z, t) in labels:
        ax.text(x, z, t, color="white", fontsize=10, ha="center", weight="bold", zorder=12,
                bbox=dict(facecolor=(0, 0, 0, 0.5), edgecolor="none"))
    ax.set_xlim(-HALF_X - 5, HALF_X + 5)
    ax.set_ylim(HALF_Z + 30, -HALF_Z - 5)  # utara di atas
    ax.set_aspect("equal")
    ax.set_title("Pasar Malam Terakhir — Greybox Fase B (tampak atas, utara di atas)\n"
                 "★ titik sekring   ● titik patroli   ■ tempat sembunyi (titik keluar)   ✚ spawn   ◆ panel listrik",
                 fontsize=10)
    ax.text(-HALF_X, HALF_Z + 28, "\n".join(report), color="white", fontsize=8, va="bottom",
            bbox=dict(facecolor=(0, 0, 0, 0.6), edgecolor="none"))
    fig.tight_layout()
    fig.savefig(png_path)
    return report


HIDE_EXITS = []


def collect_hide_exits(hiding_folder):
    for m in hiding_folder["Children"]:
        for c in m["Children"]:
            if c["Name"] == "ExitPoint":
                p = c["Properties"]["CFrame"]["CFrame"]["position"]
                HIDE_EXITS.append((m["attributes"]["SpotId"], p[0], p[2]))


if __name__ == "__main__":
    built = build_all()
    collect_hide_exits(built["hiding"])
    n_parts = len(ALL_PARTS)
    print("Part dibuat:", n_parts)
    if len(sys.argv) >= 3 and sys.argv[1] == "--check":
        for line in check_and_render(sys.argv[2]):
            print(line)
