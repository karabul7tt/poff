#!/usr/bin/env python3
"""
Blok v2 - Orijinal Brick Ölçülerinde Minimal Kare Blok (50 x 50 x 15 mm)

Özellikler:
  - Dış ölçüler : 50.0 x 50.0 x 15.0 mm (orijinal Brick ile birebir)
  - Üst yüzey   : %100 düz pürüzsüz (sonradan UV baskı / şekil / logo eklemeye hazır)
  - İç mimari   : Desteksiz (monotonik basamaklı) 3 katmanlı yuva:
      1) Ø26.5 mm NFC yuvası (üst duvara 1.4 mm mesafe — anında iPhone okuması)
      2) 39.0 x 39.0 mm ağırlık + mıknatıs yuvası (38x38x5-6 mm çelik plaka + 4x Ø8x3 mm N52 mıknatıs = ~90g tok his)
      3) 45.0 x 45.0 mm arka kapak yuvası (0.4 mm gömülü kapak + 1 mm kaydırmaz silikon ped birleşim çizgisini gizler)
  - 6 Renk      : Beyaz, Siyah, Kırmızı, Pembe, Yeşil, Lacivert
"""

import os
import struct
import math
import numpy as np
from scipy.spatial import Delaunay
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Circle, Rectangle

OUT_DIR = os.path.dirname(os.path.abspath(__file__))

# ---------------------------------------------------------------------------
# Parametrik Ölçüler (mm) — Orijinal Brick (50 x 50 x 15 mm)
# ---------------------------------------------------------------------------
SIZE = 50.0                # 50 x 50 mm kare
HEIGHT = 15.0              # 15 mm kalınlık
CORNER_R = 7.5             # Minimal yuvarlatılmış köşe

# Katman 1 (z = 0.0 -> 2.0 mm): Arka kapak + kaydırmaz ped yuvası
LID_POCKET_SIZE = 45.0
LID_POCKET_R = 5.5
LID_POCKET_DEPTH = 2.0
LID_THICKNESS = 1.6        # 0.4 mm gömülü oturur -> 1 mm kaydırmaz silikon ped birleşimi tamamen gizler
LID_CLEARANCE = 0.25       # Kenar başı baskı boşluğu

# Katman 2 (z = 2.0 -> 12.0 mm): 38x38x5-6mm çelik ağırlık plakası + 4x Ø8x3mm N52 mıknatıs
WEIGHT_CAVITY_SIZE = 39.0
WEIGHT_CAVITY_R = 4.0
WEIGHT_Z_TOP = 12.0        # Toplam 10.0 mm iç yükseklik (6 mm çelik + 3 mm mıknatıs + 1 mm ince EVA/yapıştırıcı)

# Katman 3 (z = 12.0 -> 13.6 mm): Ø25 mm Anti-Metal NTAG215 NFC çip yuvası
NFC_DIAMETER = 26.5
NFC_RADIUS = NFC_DIAMETER / 2.0
NFC_TOP_WALL = 1.4         # Üst yüzeyden NFC'ye kalan duvar kalınlığı
NFC_Z_TOP = HEIGHT - NFC_TOP_WALL  # 13.6 mm


# ---------------------------------------------------------------------------
# 2D Geometri & Üçgenleme Yardımcıları
# ---------------------------------------------------------------------------
def rounded_rect_points(size, radius, pts_per_corner=24, edge_samples=16):
    h = size / 2.0
    r = min(radius, h - 0.01)
    c = h - r
    pts = []
    corners = [
        ( c,  c, 0.0,                 math.pi / 2.0),
        (-c,  c, math.pi / 2.0,       math.pi),
        (-c, -c, math.pi,             3.0 * math.pi / 2.0),
        ( c, -c, 3.0 * math.pi / 2.0, 2.0 * math.pi),
    ]
    for idx, (cx, cy, a0, a1) in enumerate(corners):
        for a in np.linspace(a0, a1, pts_per_corner, endpoint=False):
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
        ncx, ncy, na0, _ = corners[(idx + 1) % 4]
        p_start = (cx + r * math.cos(a1), cy + r * math.sin(a1))
        p_end = (ncx + r * math.cos(na0), ncy + r * math.sin(na0))
        for t in np.linspace(0.0, 1.0, edge_samples, endpoint=False):
            pts.append((
                p_start[0] + (p_end[0] - p_start[0]) * t,
                p_start[1] + (p_end[1] - p_start[1]) * t,
            ))
    return np.array(pts, dtype=np.float64)


def circle_points(cx, cy, radius, n=64):
    angles = np.linspace(0.0, 2.0 * math.pi, n, endpoint=False)
    return np.column_stack([cx + radius * np.cos(angles), cy + radius * np.sin(angles)])


def inside_rounded_rect(px, py, size, radius):
    h = size / 2.0
    r = min(radius, h - 0.01)
    qx = np.abs(px) - (h - r)
    qy = np.abs(py) - (h - r)
    dx = np.maximum(qx, 0.0)
    dy = np.maximum(qy, 0.0)
    dist = np.sqrt(dx * dx + dy * dy) + np.minimum(np.maximum(qx, qy), 0.0) - r
    return dist <= 1e-6


def inside_circle(px, py, cx, cy, radius):
    return (px - cx) ** 2 + (py - cy) ** 2 <= (radius + 1e-6) ** 2


def triangulate_planar_region(outer_loops, hole_loops, inside_fn, z, normal_up=True, grid_step=2.0):
    boundary_pts = np.vstack(outer_loops + hole_loops)
    xmin, ymin = boundary_pts.min(axis=0)
    xmax, ymax = boundary_pts.max(axis=0)

    xs = np.arange(xmin + grid_step, xmax, grid_step)
    ys = np.arange(ymin + grid_step, ymax, grid_step)
    gx, gy = np.meshgrid(xs, ys)
    cand = np.column_stack([gx.ravel(), gy.ravel()])
    cand = cand[inside_fn(cand[:, 0], cand[:, 1])]

    if len(cand) > 0:
        dists = np.min(
            np.sqrt(((cand[:, None, :] - boundary_pts[None, :, :]) ** 2).sum(axis=2)),
            axis=1,
        )
        cand = cand[dists > 0.8]
        all_pts = np.vstack([boundary_pts, cand])
    else:
        all_pts = boundary_pts

    tri = Delaunay(all_pts)
    simplices = tri.simplices
    p0 = all_pts[simplices[:, 0]]
    p1 = all_pts[simplices[:, 1]]
    p2 = all_pts[simplices[:, 2]]
    centroids = (p0 + p1 + p2) / 3.0
    keep = inside_fn(centroids[:, 0], centroids[:, 1])

    area2 = (p1[:, 0] - p0[:, 0]) * (p2[:, 1] - p0[:, 1]) - (p1[:, 1] - p0[:, 1]) * (p2[:, 0] - p0[:, 0])
    keep &= (np.abs(area2) > 1e-8)

    tris = []
    for s, a2 in zip(simplices[keep], area2[keep]):
        i0, i1, i2 = int(s[0]), int(s[1]), int(s[2])
        ccw = a2 > 0
        if (normal_up and not ccw) or (not normal_up and ccw):
            i1, i2 = i2, i1
        tris.append((
            (all_pts[i0, 0], all_pts[i0, 1], z),
            (all_pts[i1, 0], all_pts[i1, 1], z),
            (all_pts[i2, 0], all_pts[i2, 1], z),
        ))
    return tris


def loft_ring(ring_bottom, z_bottom, ring_top, z_top, outward=True):
    assert len(ring_bottom) == len(ring_top)
    n = len(ring_bottom)
    tris = []
    for i in range(n):
        j = (i + 1) % n
        b0 = (ring_bottom[i, 0], ring_bottom[i, 1], z_bottom)
        b1 = (ring_bottom[j, 0], ring_bottom[j, 1], z_bottom)
        t0 = (ring_top[i, 0],    ring_top[i, 1],    z_top)
        t1 = (ring_top[j, 0],    ring_top[j, 1],    z_top)
        if outward:
            tris.append((b0, b1, t1))
            tris.append((b0, t1, t0))
        else:
            tris.append((b0, t1, b1))
            tris.append((b0, t0, t1))
    return tris


def extrude_wall(ring, z0, z1, outward=True):
    return loft_ring(ring, z0, ring, z1, outward=outward)


def verify_watertight(tris, name):
    def q(v):
        return (round(v[0], 5), round(v[1], 5), round(v[2], 5))

    directed_edges = {}
    vol6 = 0.0
    xs, ys, zs = [], [], []
    for v0, v1, v2 in tris:
        p0, p1, p2 = q(v0), q(v1), q(v2)
        for a, b in ((p0, p1), (p1, p2), (p2, p0)):
            directed_edges[(a, b)] = directed_edges.get((a, b), 0) + 1
        vol6 += (
            v0[0] * (v1[1] * v2[2] - v1[2] * v2[1])
            - v0[1] * (v1[0] * v2[2] - v1[2] * v2[0])
            + v0[2] * (v1[0] * v2[1] - v1[1] * v2[0])
        )
        for v in (v0, v1, v2):
            xs.append(v[0]); ys.append(v[1]); zs.append(v[2])

    bad_edges = sum(1 for (a, b), cnt in directed_edges.items() if cnt != 1 or directed_edges.get((b, a), 0) != 1)
    vol_cm3 = (vol6 / 6.0) / 1000.0
    bbox = (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))
    print(f"[{name}] triangles={len(tris)}, watertight={'YES' if bad_edges == 0 else f'NO ({bad_edges})'}, "
          f"bbox={bbox[0]:.2f}x{bbox[1]:.2f}x{bbox[2]:.2f} mm, volume={vol_cm3:.2f} cm3")
    if bad_edges != 0 or vol_cm3 <= 0:
        raise RuntimeError(f"Invalid mesh {name}: bad_edges={bad_edges}, vol={vol_cm3}")
    return bbox, vol_cm3


def write_binary_stl(path, tris, header_text="Blok 50x50x15mm Flat Minimal Block"):
    header = header_text.encode("ascii")[:80].ljust(80, b"\x00")
    with open(path, "wb") as f:
        f.write(header)
        f.write(struct.pack("<I", len(tris)))
        for v0, v1, v2 in tris:
            ux, uy, uz = v1[0] - v0[0], v1[1] - v0[1], v1[2] - v0[2]
            vx, vy, vz = v2[0] - v0[0], v2[1] - v0[1], v2[2] - v0[2]
            nx = uy * vz - uz * vy
            ny = uz * vx - ux * vz
            nz = ux * vy - uy * vx
            norm = math.sqrt(nx * nx + ny * ny + nz * nz)
            if norm > 1e-12:
                nx /= norm; ny /= norm; nz /= norm
            else:
                nx, ny, nz = 0.0, 0.0, 1.0
            f.write(struct.pack(
                "<12fH",
                nx, ny, nz,
                v0[0], v0[1], v0[2],
                v1[0], v1[1], v1[2],
                v2[0], v2[1], v2[2],
                0,
            ))


# ---------------------------------------------------------------------------
# 1. Ana Gövde (50 x 50 x 15 mm, Üstü Tam Düz — UV Baskıya Hazır)
# ---------------------------------------------------------------------------
def build_body():
    tris = []

    outer_z_profile = [
        (0.0,          SIZE - 1.0,  CORNER_R - 0.5),
        (0.5,          SIZE,        CORNER_R),
        (HEIGHT - 1.3, SIZE,        CORNER_R),
        (HEIGHT - 0.8, SIZE - 0.35, CORNER_R - 0.18),
        (HEIGHT - 0.3, SIZE - 1.10, CORNER_R - 0.55),
        (HEIGHT,       SIZE - 2.0,  CORNER_R - 1.0),
    ]
    outer_rings = [rounded_rect_points(s, r, pts_per_corner=24, edge_samples=16) for (_, s, r) in outer_z_profile]
    for k in range(len(outer_z_profile) - 1):
        tris.extend(loft_ring(
            outer_rings[k], outer_z_profile[k][0],
            outer_rings[k + 1], outer_z_profile[k + 1][0],
            outward=True,
        ))

    ring_bottom_outer = outer_rings[0]
    ring_top_outer = outer_rings[-1]
    ring_lid_pocket = rounded_rect_points(LID_POCKET_SIZE, LID_POCKET_R, pts_per_corner=24, edge_samples=16)
    ring_weight_cav = rounded_rect_points(WEIGHT_CAVITY_SIZE, WEIGHT_CAVITY_R, pts_per_corner=20, edge_samples=14)
    ring_nfc = circle_points(0.0, 0.0, NFC_RADIUS, n=64)

    # Üst yüzey (%100 düz pürüzsüz, z = 15.0, normal +Z)
    tris.extend(triangulate_planar_region(
        outer_loops=[ring_top_outer],
        hole_loops=[],
        inside_fn=lambda x, y: inside_rounded_rect(x, y, SIZE - 2.0, CORNER_R - 1.0),
        z=HEIGHT,
        normal_up=True,
        grid_step=2.8,
    ))

    # Alt yüz halka kenar (z = 0.0, normal -Z)
    tris.extend(triangulate_planar_region(
        outer_loops=[ring_bottom_outer],
        hole_loops=[ring_lid_pocket],
        inside_fn=lambda x, y: (
            inside_rounded_rect(x, y, SIZE - 1.0, CORNER_R - 0.5)
            & ~inside_rounded_rect(x, y, LID_POCKET_SIZE, LID_POCKET_R)
        ),
        z=0.0,
        normal_up=False,
        grid_step=1.4,
    ))

    # Katman 1: Arka kapak yuvası duvarı (z = 0.0 -> 2.0) + omuz yüzeyi (z = 2.0)
    tris.extend(extrude_wall(ring_lid_pocket, 0.0, LID_POCKET_DEPTH, outward=False))
    tris.extend(triangulate_planar_region(
        outer_loops=[ring_lid_pocket],
        hole_loops=[ring_weight_cav],
        inside_fn=lambda x, y: (
            inside_rounded_rect(x, y, LID_POCKET_SIZE, LID_POCKET_R)
            & ~inside_rounded_rect(x, y, WEIGHT_CAVITY_SIZE, WEIGHT_CAVITY_R)
        ),
        z=LID_POCKET_DEPTH,
        normal_up=False,
        grid_step=1.5,
    ))

    # Katman 2: Çelik ağırlık + mıknatıs yuvası duvarı (z = 2.0 -> 12.0) + omuz yüzeyi (z = 12.0)
    tris.extend(extrude_wall(ring_weight_cav, LID_POCKET_DEPTH, WEIGHT_Z_TOP, outward=False))
    tris.extend(triangulate_planar_region(
        outer_loops=[ring_weight_cav],
        hole_loops=[ring_nfc],
        inside_fn=lambda x, y: (
            inside_rounded_rect(x, y, WEIGHT_CAVITY_SIZE, WEIGHT_CAVITY_R)
            & ~inside_circle(x, y, 0.0, 0.0, NFC_RADIUS)
        ),
        z=WEIGHT_Z_TOP,
        normal_up=False,
        grid_step=1.8,
    ))

    # Katman 3: Anti-Metal NFC yuvası duvarı (z = 12.0 -> 13.6) + tavan (z = 13.6, normal -Z)
    tris.extend(extrude_wall(ring_nfc, WEIGHT_Z_TOP, NFC_Z_TOP, outward=False))
    tris.extend(triangulate_planar_region(
        outer_loops=[ring_nfc],
        hole_loops=[],
        inside_fn=lambda x, y: inside_circle(x, y, 0.0, 0.0, NFC_RADIUS),
        z=NFC_Z_TOP,
        normal_up=False,
        grid_step=2.5,
    ))

    return tris


# ---------------------------------------------------------------------------
# 2. Arka Kapak (44.5 x 44.5 x 1.6 mm)
# ---------------------------------------------------------------------------
def build_backplate():
    tris = []
    w = LID_POCKET_SIZE - 2.0 * LID_CLEARANCE  # 44.5 mm
    r = LID_POCKET_R - LID_CLEARANCE           # 5.25 mm
    h = LID_THICKNESS                          # 1.6 mm

    profile = [
        (0.0,      w - 0.4, r - 0.2),
        (0.2,      w,       r),
        (h - 0.2,  w,       r),
        (h,        w - 0.4, r - 0.2),
    ]
    rings = [rounded_rect_points(s, cr, pts_per_corner=24, edge_samples=16) for (_, s, cr) in profile]
    for k in range(len(profile) - 1):
        tris.extend(loft_ring(rings[k], profile[k][0], rings[k + 1], profile[k + 1][0], outward=True))

    tris.extend(triangulate_planar_region(
        outer_loops=[rings[0]],
        hole_loops=[],
        inside_fn=lambda x, y: inside_rounded_rect(x, y, w - 0.4, r - 0.2),
        z=0.0,
        normal_up=False,
        grid_step=3.0,
    ))
    tris.extend(triangulate_planar_region(
        outer_loops=[rings[-1]],
        hole_loops=[],
        inside_fn=lambda x, y: inside_rounded_rect(x, y, w - 0.4, r - 0.2),
        z=h,
        normal_up=True,
        grid_step=3.0,
    ))
    return tris


# ---------------------------------------------------------------------------
# 3. 6 Renk & Teknik Kesit Önizlemesi (blok-preview.png)
# ---------------------------------------------------------------------------
def render_preview(out_path):
    fig = plt.figure(figsize=(15, 8.2), facecolor="#0F1012")
    fig.suptitle(
        "BLOK — 50 × 50 × 15 mm Minimal Kare Blok (~90g)  |  6 Renk Serisi & İç Katman Mimarisi",
        color="#F4F4F5",
        fontsize=14.5,
        fontweight="bold",
        y=0.955,
    )

    colorways = [
        ("Beyaz",    "#F2F2EF", "#D6D5D0", True),
        ("Siyah",    "#191A1E", "#2E3036", False),
        ("Kırmızı",  "#C93338", "#9E2429", False),
        ("Pembe",    "#E893B0", "#CC7493", True),
        ("Yeşil",    "#2E6F4E", "#21543A", False),
        ("Lacivert", "#1D2F50", "#14223B", False),
    ]

    # Sol panel: 3 sütun x 2 satır (6 renk)
    for idx, (label, fill, border, is_light) in enumerate(colorways):
        row, col = divmod(idx, 3)
        ax = fig.add_axes([0.03 + col * 0.165, 0.51 - row * 0.41, 0.15, 0.34], facecolor="#0F1012")
        ax.set_xlim(-32, 32)
        ax.set_ylim(-36, 32)
        ax.set_aspect("equal")
        ax.axis("off")

        ax.add_patch(FancyBboxPatch(
            (-24.5, -26.5), 49, 49,
            boxstyle="round,pad=0,rounding_size=7.5",
            facecolor="#000000", alpha=0.45, edgecolor="none",
        ))
        ax.add_patch(FancyBboxPatch(
            (-25, -25), 50, 50,
            boxstyle="round,pad=0,rounding_size=7.5",
            facecolor=fill, edgecolor=border, linewidth=2.0,
        ))
        ax.add_patch(FancyBboxPatch(
            (-23.7, -23.7), 47.4, 47.4,
            boxstyle="round,pad=0,rounding_size=6.6",
            facecolor="none", edgecolor="#FFFFFF", alpha=0.55 if is_light else 0.16, linewidth=1.1,
        ))
        ax.text(0, -33, label, color="#E4E4E7", ha="center", va="center", fontsize=10.5, fontweight="medium")

    fig.text(
        0.27, 0.04,
        "Üst yüzey %100 düz pürüzsüz — sonradan UV baskı ile şekil / ikon / özel seri eklemeye hazır",
        color="#A1A1AA", ha="center", fontsize=9.5, style="italic",
    )

    # Sağ üst: İç yerleşim şeması
    ax_bot = fig.add_axes([0.56, 0.38, 0.40, 0.50], facecolor="#16171B")
    ax_bot.set_xlim(-31, 31)
    ax_bot.set_ylim(-31, 31)
    ax_bot.set_aspect("equal")
    ax_bot.set_title("İç Yerleşim (Arka Kapak Açık — 50 × 50 mm)", color="#E4E4E7", fontsize=11, pad=8)
    for sp in ax_bot.spines.values():
        sp.set_color("#27272A")
    ax_bot.tick_params(colors="#71717A", labelsize=8)

    ax_bot.add_patch(FancyBboxPatch(
        (-25, -25), 50, 50, boxstyle="round,pad=0,rounding_size=7.5",
        facecolor="#23252B", edgecolor="#52525B", linewidth=1.5,
    ))
    ax_bot.add_patch(FancyBboxPatch(
        (-22.5, -22.5), 45, 45, boxstyle="round,pad=0,rounding_size=5.5",
        facecolor="#1C1E23", edgecolor="#A1A1AA", linestyle="--", linewidth=1.0,
    ))
    ax_bot.add_patch(FancyBboxPatch(
        (-19.5, -19.5), 39, 39, boxstyle="round,pad=0,rounding_size=4.0",
        facecolor="#2D3038", edgecolor="#94A3B8", linewidth=1.3,
    ))
    ax_bot.add_patch(Circle((0, 0), NFC_RADIUS, facecolor="#1E3A5F", edgecolor="#60A5FA", linewidth=1.7))
    ax_bot.text(0, 1.5, "Anti-Metal\nNTAG215", color="#BFDBFE", ha="center", va="center", fontsize=8.5, fontweight="bold")
    ax_bot.text(0, -6.5, "Ø26.5 mm", color="#93C5FD", ha="center", va="center", fontsize=7.5)

    for cx, cy in [(-13.5, -13.5), (13.5, -13.5), (13.5, 13.5), (-13.5, 13.5)]:
        ax_bot.add_patch(Circle((cx, cy), 4.0, facecolor="#4A3219", edgecolor="#F59E0B", linewidth=1.5))
        ax_bot.text(cx, cy, "N52", color="#FDE68A", ha="center", va="center", fontsize=6.5, fontweight="bold")

    ax_bot.text(0, -28.0, "38×38 mm Çelik Ağırlık Plakası + 4× Ø8×3 mm N52 Mıknatıs", color="#A1A1AA", ha="center", fontsize=8)

    # Sağ alt: Yan kesit (15 mm)
    ax_sec = fig.add_axes([0.56, 0.08, 0.40, 0.22], facecolor="#16171B")
    ax_sec.set_xlim(-30, 30)
    ax_sec.set_ylim(-2.5, 17.5)
    ax_sec.set_title("Yan Kesit (Toplam 15.0 mm — ~90g Ağırlık Dizilimi)", color="#E4E4E7", fontsize=10, pad=6)
    for sp in ax_sec.spines.values():
        sp.set_color("#27272A")
    ax_sec.tick_params(colors="#71717A", labelsize=8)

    ax_sec.add_patch(Rectangle((-25, 0), 50, HEIGHT, facecolor="#272930", edgecolor="#71717A", linewidth=1.2))
    # NFC (12.0 -> 13.6)
    ax_sec.add_patch(Rectangle((-12.5, 12.2), 25, 1.3, facecolor="#2563EB", edgecolor="#93C5FD", linewidth=1.0))
    ax_sec.text(0, 12.85, "Anti-Metal NFC (1.4mm üst duvar)", color="white", ha="center", va="center", fontsize=7, fontweight="bold")
    # Çelik ağırlık (5.2 -> 11.2)
    ax_sec.add_patch(Rectangle((-19, 5.2), 38, 6.0, facecolor="#525866", edgecolor="#CBD5E1", linewidth=1.0))
    ax_sec.text(0, 8.2, "38×38×6 mm Çelik Ağırlık (~68g)", color="#F8FAFC", ha="center", va="center", fontsize=7.5, fontweight="bold")
    # Mıknatıslar (2.0 -> 5.0)
    for sx in (-13.5, 13.5):
        ax_sec.add_patch(Rectangle((sx - 4.0, 2.1), 8.0, 3.0, facecolor="#D97706", edgecolor="#FDE68A", linewidth=1.0))
        ax_sec.text(sx, 3.6, "N52", color="#18181B", ha="center", va="center", fontsize=6.5, fontweight="bold")
    # Arka kapak (0.4 -> 2.0)
    ax_sec.add_patch(Rectangle((-22.25, 0.4), 44.5, 1.6, facecolor="#3F3F46", edgecolor="#D4D4D8", linewidth=0.9))
    # Kaydırmaz silikon ped (-0.6 -> 0.4)
    ax_sec.add_patch(Rectangle((-22.0, -0.6), 44.0, 1.0, facecolor="#111113", edgecolor="#71717A", linewidth=0.8))
    ax_sec.text(0, -1.7, "Arka Kapak (1.6mm) + 1mm Kaydırmaz Silikon Ped (birleşimi gizler)", color="#A1A1AA", ha="center", va="center", fontsize=7)

    plt.savefig(out_path, dpi=180, facecolor=fig.get_facecolor())
    plt.close(fig)
    print(f"[preview] Saved {out_path}")


def main():
    body_tris = build_body()
    verify_watertight(body_tris, "blok-body.stl")
    write_binary_stl(os.path.join(OUT_DIR, "blok-body.stl"), body_tris, "Blok v2 Body 50x50x15mm Flat")

    lid_tris = build_backplate()
    verify_watertight(lid_tris, "blok-backplate.stl")
    write_binary_stl(os.path.join(OUT_DIR, "blok-backplate.stl"), lid_tris, "Blok v2 Backplate 44.5x44.5x1.6mm")

    render_preview(os.path.join(OUT_DIR, "blok-preview.png"))
    print("BLOK V2 HARDWARE UPDATED SUCCESSFULLY.")


if __name__ == "__main__":
    main()
