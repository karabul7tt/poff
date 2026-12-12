#!/usr/bin/env python3
"""
poff - Brick Formunda Minimal Kare Odak Bloğu (50 x 50 x 15 mm)
Ön yüzünde (üst) ve arka yüzünde (kapak) oyma "poff" logosu + 4 köşeli ince kanal.

Çıktılar:
  - poff-body.stl      : 50.0 x 50.0 x 15.0 mm ana gövde (üstte oyma 'poff' + 4 köşe kanalı)
  - poff-backplate.stl : 44.5 x 44.5 x 1.6 mm arka kapak (altta oyma 'poff')
"""

import os
import struct
import math
import numpy as np
from scipy.spatial import Delaunay
import matplotlib
matplotlib.use("Agg")
from matplotlib.textpath import TextPath
from matplotlib.font_manager import FontProperties
from matplotlib.path import Path as MplPath

OUT_DIR = os.path.dirname(os.path.abspath(__file__))

# Brick ile birebir dış ölçüler (mm)
SIZE = 50.0
HEIGHT = 15.0
CORNER_R = 9.5             # Brick'in yumuşak yuvarlatılmış kare köşeleri

# İç katmanlar (desteksiz monotonik basamaklı)
LID_POCKET_SIZE = 45.0
LID_POCKET_R = 7.0
LID_POCKET_DEPTH = 2.0
LID_THICKNESS = 1.6
LID_CLEARANCE = 0.25

WEIGHT_CAVITY_SIZE = 38.0
WEIGHT_CAVITY_R = 5.0
WEIGHT_Z_TOP = 12.0

NFC_DIAMETER = 26.5
NFC_RADIUS = NFC_DIAMETER / 2.0
NFC_TOP_WALL = 1.4
NFC_Z_TOP = HEIGHT - NFC_TOP_WALL  # 13.6 mm

TEXT_DEPTH_FRONT = 0.55    # Ön yüz oyma derinliği (z = 14.45 -> 15.0)
TEXT_DEPTH_BACK = 0.45     # Arka kapak oyma derinliği (z = 0.0 -> 0.45)
GROOVE_DEPTH = 0.45        # 4 köşeli kenar kanalı derinliği


# ---------------------------------------------------------------------------
# 2D Kontur & Poligon Yardımcıları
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


def poly_signed_area(pts):
    x = pts[:, 0]
    y = pts[:, 1]
    return 0.5 * np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y)


def resample_closed_loop(pts, max_seg=0.45):
    """Kapalı poligonu tutarlı segment uzunluğuyla yeniden örnekler (tekrarlı noktaları temizler)."""
    cleaned = [pts[0]]
    for p in pts[1:]:
        if np.hypot(p[0] - cleaned[-1][0], p[1] - cleaned[-1][1]) > 1e-4:
            cleaned.append(p)
    if len(cleaned) > 1 and np.hypot(cleaned[0][0] - cleaned[-1][0], cleaned[0][1] - cleaned[-1][1]) < 1e-4:
        cleaned.pop()
    arr = np.array(cleaned, dtype=np.float64)
    out = []
    n = len(arr)
    for i in range(n):
        a = arr[i]
        b = arr[(i + 1) % n]
        dist = math.hypot(b[0] - a[0], b[1] - a[1])
        steps = max(1, int(math.ceil(dist / max_seg)))
        for s in range(steps):
            t = s / steps
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return np.array(out, dtype=np.float64)


def make_corner_arc_groove(quadrant, half_span=20.0, arc_r=6.8, width=1.15, leg_len=5.2):
    """
    Brick'in üst yüzündeki 4 köşeli ince kanal parçalarından birini CCW poligon olarak üretir.
    quadrant: 0=(+x,+y), 1=(-x,+y), 2=(-x,-y), 3=(+x,-y)
    """
    # İlk çeyrekte (+x, +y) şerit merkez eğrisini üret, sonra döndür
    cx = half_span - arc_r
    cy = half_span - arc_r
    hw = width / 2.0

    # Dış kenar (aşağıdan yukarıya, sonra sola)
    r_out = arc_r + hw
    r_in = arc_r - hw
    ang_out = np.linspace(0.0, math.pi / 2.0, 14)
    ang_in = np.linspace(math.pi / 2.0, 0.0, 14)

    pts = []
    # Sağ bacak alt uç yuvarlama
    start_x = cx + arc_r
    start_y = cy - leg_len
    for a in np.linspace(math.pi, 2.0 * math.pi, 7, endpoint=True):
        pts.append((start_x + hw * math.cos(a), start_y + hw * math.sin(a)))
    # Dış yay
    for a in ang_out:
        pts.append((cx + r_out * math.cos(a), cy + r_out * math.sin(a)))
    # Üst bacak sol uç yuvarlama
    end_x = cx - leg_len
    end_y = cy + arc_r
    for a in np.linspace(math.pi / 2.0, 3.0 * math.pi / 2.0, 7, endpoint=True):
        pts.append((end_x + hw * math.cos(a), end_y + hw * math.sin(a)))
    # İç yay
    for a in ang_in:
        pts.append((cx + r_in * math.cos(a), cy + r_in * math.sin(a)))

    arr = np.array(pts, dtype=np.float64)
    theta = quadrant * (math.pi / 2.0)
    ct, st = math.cos(theta), math.sin(theta)
    rot = np.column_stack([arr[:, 0] * ct - arr[:, 1] * st, arr[:, 0] * st + arr[:, 1] * ct])
    rot = resample_closed_loop(rot, max_seg=0.5)
    if poly_signed_area(rot) < 0:
        rot = rot[::-1]
    return rot


def extract_poff_glyph_loops(target_width=21.5, mirror_x=False):
    """
    'poff' kelimesini kalın geometrik fonttan temiz CCW dış / CW iç delik poligonları olarak çıkarır.
    Dönüş: list of (outer_ccw, [hole_ccw, ...])
    """
    fp = FontProperties(family="DejaVu Sans", weight="bold")
    tp = TextPath((0, 0), "poff", size=12.0, prop=fp)
    raw_polys = tp.to_polygons()

    # Ölçekle & merkezle
    all_v = np.vstack(raw_polys)
    xmin, ymin = all_v.min(axis=0)
    xmax, ymax = all_v.max(axis=0)
    cx, cy = (xmin + xmax) / 2.0, (ymin + ymax) / 2.0
    scale = target_width / (xmax - xmin)

    cleaned = []
    for p in raw_polys:
        q = (p - np.array([cx, cy])) * scale
        if mirror_x:
            q[:, 0] = -q[:, 0]
        q = resample_closed_loop(q, max_seg=0.35)
        if len(q) >= 3 and abs(poly_signed_area(q)) > 0.05:
            cleaned.append(q)

    # Hangi poligon hangi poligonun içinde (delik tespiti: 'p' ve 'o' iç boşlukları)
    paths = [MplPath(p) for p in cleaned]
    parent = [-1] * len(cleaned)
    areas = [abs(poly_signed_area(p)) for p in cleaned]
    for i, p in enumerate(cleaned):
        sample = p[0]
        best_parent = -1
        best_area = float("inf")
        for j, path_j in enumerate(paths):
            if i == j:
                continue
            if areas[j] > areas[i] and path_j.contains_point(sample):
                if areas[j] < best_area:
                    best_area = areas[j]
                    best_parent = j
        parent[i] = best_parent

    glyphs = []
    for i, p in enumerate(cleaned):
        if parent[i] == -1:
            outer = p if poly_signed_area(p) > 0 else p[::-1]
            holes = []
            for j, h in enumerate(cleaned):
                if parent[j] == i:
                    holes.append(h if poly_signed_area(h) > 0 else h[::-1])
            glyphs.append((outer, holes))
    return glyphs


def points_in_any_polygon(px, py, mpl_paths):
    pts = np.column_stack([px, py])
    res = np.zeros(len(pts), dtype=bool)
    for mp in mpl_paths:
        res |= mp.contains_points(pts)
    return res


def points_in_glyphs(px, py, glyph_paths):
    """glyph_paths: list of (outer_MplPath, [hole_MplPath, ...])"""
    pts = np.column_stack([px, py])
    res = np.zeros(len(pts), dtype=bool)
    for outer_p, hole_ps in glyph_paths:
        inside = outer_p.contains_points(pts)
        for hp in hole_ps:
            inside &= ~hp.contains_points(pts)
        res |= inside
    return res


def triangulate_planar_region(outer_loops, hole_loops, inside_fn, z, normal_up=True, grid_step=2.0, min_dist=0.55):
    boundary_pts = np.vstack(outer_loops + hole_loops)
    xmin, ymin = boundary_pts.min(axis=0)
    xmax, ymax = boundary_pts.max(axis=0)

    xs = np.arange(xmin + grid_step, xmax, grid_step)
    ys = np.arange(ymin + grid_step, ymax, grid_step)
    gx, gy = np.meshgrid(xs, ys)
    cand = np.column_stack([gx.ravel(), gy.ravel()])
    if len(cand) > 0:
        cand = cand[inside_fn(cand[:, 0], cand[:, 1])]

    if len(cand) > 0:
        # Bellek dostu blok mesafe hesabı
        keep_c = np.ones(len(cand), dtype=bool)
        for start in range(0, len(cand), 256):
            chunk = cand[start:start + 256]
            d2 = ((chunk[:, None, :] - boundary_pts[None, :, :]) ** 2).sum(axis=2)
            keep_c[start:start + 256] = np.min(d2, axis=1) > (min_dist ** 2)
        cand = cand[keep_c]
        all_pts = np.vstack([boundary_pts, cand]) if len(cand) > 0 else boundary_pts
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


def write_binary_stl(path, tris, header_text="poff 50x50x15mm NFC Focus Block"):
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
# 1. Ana Gövde (poff-body.stl) — Ön yüzde oyma 'poff' + 4 köşeli Brick kanalı
# ---------------------------------------------------------------------------
def build_poff_body():
    tris = []

    outer_z_profile = [
        (0.0,          SIZE - 1.0,  CORNER_R - 0.5),
        (0.5,          SIZE,        CORNER_R),
        (HEIGHT - 1.5, SIZE,        CORNER_R),
        (HEIGHT - 0.9, SIZE - 0.45, CORNER_R - 0.22),
        (HEIGHT - 0.35, SIZE - 1.30, CORNER_R - 0.65),
        (HEIGHT,       SIZE - 2.2,  CORNER_R - 1.1),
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

    # Üst yüz detayları: 4 köşeli kanal + 'poff' yazısı
    corner_grooves = [make_corner_arc_groove(q) for q in range(4)]
    groove_paths = [MplPath(g) for g in corner_grooves]

    front_glyphs = extract_poff_glyph_loops(target_width=22.0, mirror_x=False)
    front_glyph_paths = [(MplPath(o), [MplPath(h) for h in hs]) for (o, hs) in front_glyphs]

    all_top_holes = list(corner_grooves)
    for outer, _ in front_glyphs:
        all_top_holes.append(outer)

    # Üst ana düzlem (z = 15.0): dış alan - 4 kanal - harflerin dış konturları
    tris.extend(triangulate_planar_region(
        outer_loops=[ring_top_outer],
        hole_loops=all_top_holes,
        inside_fn=lambda x, y: (
            inside_rounded_rect(x, y, SIZE - 2.2, CORNER_R - 1.1)
            & ~points_in_any_polygon(x, y, groove_paths)
            & ~points_in_any_polygon(x, y, [op for (op, _) in front_glyph_paths])
        ),
        z=HEIGHT,
        normal_up=True,
        grid_step=2.0,
        min_dist=0.5,
    ))

    # Harf içi adacıklar ('p' ve 'o' iç boşlukları z = 15.0'da yüksek kalır)
    for _, holes in front_glyphs:
        for h in holes:
            hp = MplPath(h)
            tris.extend(triangulate_planar_region(
                outer_loops=[h],
                hole_loops=[],
                inside_fn=lambda x, y, hp=hp: hp.contains_points(np.column_stack([x, y])),
                z=HEIGHT,
                normal_up=True,
                grid_step=1.2,
                min_dist=0.35,
            ))

    # 4 köşeli kanal tabanı & yan duvarları
    z_groove = HEIGHT - GROOVE_DEPTH
    for g, gp in zip(corner_grooves, groove_paths):
        tris.extend(extrude_wall(g, z_groove, HEIGHT, outward=False))
        tris.extend(triangulate_planar_region(
            outer_loops=[g],
            hole_loops=[],
            inside_fn=lambda x, y, gp=gp: gp.contains_points(np.column_stack([x, y])),
            z=z_groove,
            normal_up=True,
            grid_step=1.0,
            min_dist=0.3,
        ))

    # 'poff' oyma tabanı & yan duvarları
    z_text = HEIGHT - TEXT_DEPTH_FRONT
    for (outer, holes), (op, hps) in zip(front_glyphs, front_glyph_paths):
        tris.extend(extrude_wall(outer, z_text, HEIGHT, outward=False))
        for h in holes:
            tris.extend(extrude_wall(h, z_text, HEIGHT, outward=True))
        tris.extend(triangulate_planar_region(
            outer_loops=[outer],
            hole_loops=holes,
            inside_fn=lambda x, y, op=op, hps=hps: points_in_glyphs(x, y, [(op, hps)]),
            z=z_text,
            normal_up=True,
            grid_step=1.0,
            min_dist=0.3,
        ))

    # Alt yüz & iç katmanlar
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
# 2. Arka Kapak (poff-backplate.stl) — Arka yüzde oyma 'poff' logosu
# ---------------------------------------------------------------------------
def build_poff_backplate():
    tris = []
    w = LID_POCKET_SIZE - 2.0 * LID_CLEARANCE  # 44.5 mm
    r = LID_POCKET_R - LID_CLEARANCE           # 6.75 mm
    h = LID_THICKNESS                          # 1.6 mm

    profile = [
        (0.0,     w - 0.4, r - 0.2),
        (0.2,     w,       r),
        (h - 0.2, w,       r),
        (h,       w - 0.4, r - 0.2),
    ]
    rings = [rounded_rect_points(s, cr, pts_per_corner=24, edge_samples=16) for (_, s, cr) in profile]
    for k in range(len(profile) - 1):
        tris.extend(loft_ring(rings[k], profile[k][0], rings[k + 1], profile[k + 1][0], outward=True))

    # Üst yüz (içte kalır, tamamen düz, normal +Z)
    tris.extend(triangulate_planar_region(
        outer_loops=[rings[-1]],
        hole_loops=[],
        inside_fn=lambda x, y: inside_rounded_rect(x, y, w - 0.4, r - 0.2),
        z=h,
        normal_up=True,
        grid_step=3.0,
    ))

    # Alt yüz (dışa bakar, arkadan bakınca düz okunması için mirror_x=True)
    back_glyphs = extract_poff_glyph_loops(target_width=18.0, mirror_x=True)
    back_glyph_paths = [(MplPath(o), [MplPath(hs_i) for hs_i in hs]) for (o, hs) in back_glyphs]
    back_outers = [o for (o, _) in back_glyphs]

    tris.extend(triangulate_planar_region(
        outer_loops=[rings[0]],
        hole_loops=back_outers,
        inside_fn=lambda x, y: (
            inside_rounded_rect(x, y, w - 0.4, r - 0.2)
            & ~points_in_any_polygon(x, y, [op for (op, _) in back_glyph_paths])
        ),
        z=0.0,
        normal_up=False,
        grid_step=2.2,
        min_dist=0.45,
    ))

    # Harf içi adacıklar z = 0.0
    for _, holes in back_glyphs:
        for hole in holes:
            hp = MplPath(hole)
            tris.extend(triangulate_planar_region(
                outer_loops=[hole],
                hole_loops=[],
                inside_fn=lambda x, y, hp=hp: hp.contains_points(np.column_stack([x, y])),
                z=0.0,
                normal_up=False,
                grid_step=1.2,
                min_dist=0.3,
            ))

    # Arka 'poff' oyma tavanı (z = TEXT_DEPTH_BACK, normal -Z) ve duvarları
    z_back_text = TEXT_DEPTH_BACK
    for (outer, holes), (op, hps) in zip(back_glyphs, back_glyph_paths):
        tris.extend(extrude_wall(outer, 0.0, z_back_text, outward=False))
        for hole in holes:
            tris.extend(extrude_wall(hole, 0.0, z_back_text, outward=True))
        tris.extend(triangulate_planar_region(
            outer_loops=[outer],
            hole_loops=holes,
            inside_fn=lambda x, y, op=op, hps=hps: points_in_glyphs(x, y, [(op, hps)]),
            z=z_back_text,
            normal_up=False,
            grid_step=1.0,
            min_dist=0.3,
        ))

    return tris


def main():
    body_tris = build_poff_body()
    verify_watertight(body_tris, "poff-body.stl")
    write_binary_stl(os.path.join(OUT_DIR, "poff-body.stl"), body_tris, "poff Body 50x50x15mm Front Engraved")

    lid_tris = build_poff_backplate()
    verify_watertight(lid_tris, "poff-backplate.stl")
    write_binary_stl(os.path.join(OUT_DIR, "poff-backplate.stl"), lid_tris, "poff Backplate 44.5x44.5x1.6mm Back Engraved")
    print("POFF FRONT+BACK ENGRAVED STLS GENERATED SUCCESSFULLY.")


if __name__ == "__main__":
    main()
