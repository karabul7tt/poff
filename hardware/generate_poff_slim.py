#!/usr/bin/env python3
"""
poff Slim (Seçenek 1) — 50 x 50 x 8.5 mm TEK PARÇA, KAPAKSIZ, DÜŞÜK MALİYETLİ MODEL
+ Adım Adım Görsel Montaj Rehberi (poff-secenek1-montaj.png)

Neden daha ucuz ve kolay?
  - Arka kapak YOK (tek parça basılır -> %45 daha ucuz ve hızlı baskı)
  - 45x45x1 mm hazır yapışkanlı siyah silikon/EVA ped arkayı tek hamlede kapatır
  - Toplam montaj süresi: 15 saniye
"""

import os
import sys
import math
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Circle, Rectangle, FancyArrowPatch

OUT_DIR = os.path.dirname(os.path.abspath(__file__))
ARTIFACT_DIR = "/Users/mehmetkarabul7tt/.gemini/antigravity/brain/3675dd35-26fb-4c3a-89f6-3c69bfa8c420"

# Mevcut poff geometri yardımcılarını import et
sys.path.insert(0, OUT_DIR)
import generate_poff_stl as base

SIZE = 50.0
HEIGHT = 8.5               # 15 mm yerine 8.5 mm -> ~%45 daha hızlı & ucuz baskı!
CORNER_R = 9.5

PAD_POCKET_SIZE = 45.5     # 45x45x1 mm hazır silikon/EVA pedin sıfıra sıfır oturduğu yuva
PAD_POCKET_R = 7.0
PAD_POCKET_DEPTH = 1.0     # z = 0.0 -> 1.0 mm

MAG_CAVITY_SIZE = 36.0     # Mıknatıs + ince demir pul yuvası (z = 1.0 -> 5.6 mm = 4.6 mm derinlik)
MAG_CAVITY_R = 5.0
MAG_Z_TOP = 5.6

NFC_DIAMETER = 26.5        # Ø25 mm Anti-Metal NTAG215 yuvası (z = 5.6 -> 7.1 mm)
NFC_RADIUS = NFC_DIAMETER / 2.0
NFC_Z_TOP = HEIGHT - 1.4   # 7.1 mm (üst duvara 1.4 mm -> iPhone anında okur)


def build_poff_slim():
    tris = []

    outer_z_profile = [
        (0.0,           SIZE - 0.8,  CORNER_R - 0.4),
        (0.4,           SIZE,        CORNER_R),
        (HEIGHT - 1.3,  SIZE,        CORNER_R),
        (HEIGHT - 0.75, SIZE - 0.40, CORNER_R - 0.20),
        (HEIGHT - 0.30, SIZE - 1.15, CORNER_R - 0.58),
        (HEIGHT,        SIZE - 2.0,  CORNER_R - 1.0),
    ]
    outer_rings = [base.rounded_rect_points(s, r, pts_per_corner=24, edge_samples=16) for (_, s, r) in outer_z_profile]
    for k in range(len(outer_z_profile) - 1):
        tris.extend(base.loft_ring(
            outer_rings[k], outer_z_profile[k][0],
            outer_rings[k + 1], outer_z_profile[k + 1][0],
            outward=True,
        ))

    ring_bottom_outer = outer_rings[0]
    ring_top_outer = outer_rings[-1]
    ring_pad_pocket = base.rounded_rect_points(PAD_POCKET_SIZE, PAD_POCKET_R, pts_per_corner=24, edge_samples=16)
    ring_mag_cav = base.rounded_rect_points(MAG_CAVITY_SIZE, MAG_CAVITY_R, pts_per_corner=20, edge_samples=14)
    ring_nfc = base.circle_points(0.0, 0.0, NFC_RADIUS, n=64)

    # Üst yüz: Brick 4 köşe kanalı + oyma 'poff'
    corner_grooves = [base.make_corner_arc_groove(q) for q in range(4)]
    groove_paths = [base.MplPath(g) for g in corner_grooves]
    front_glyphs = base.extract_poff_glyph_loops(target_width=22.0, mirror_x=False)
    front_glyph_paths = [(base.MplPath(o), [base.MplPath(h) for h in hs]) for (o, hs) in front_glyphs]

    all_top_holes = list(corner_grooves) + [o for (o, _) in front_glyphs]

    tris.extend(base.triangulate_planar_region(
        outer_loops=[ring_top_outer],
        hole_loops=all_top_holes,
        inside_fn=lambda x, y: (
            base.inside_rounded_rect(x, y, SIZE - 2.0, CORNER_R - 1.0)
            & ~base.points_in_any_polygon(x, y, groove_paths)
            & ~base.points_in_any_polygon(x, y, [op for (op, _) in front_glyph_paths])
        ),
        z=HEIGHT,
        normal_up=True,
        grid_step=2.0,
        min_dist=0.5,
    ))

    for _, holes in front_glyphs:
        for h in holes:
            hp = base.MplPath(h)
            tris.extend(base.triangulate_planar_region(
                outer_loops=[h],
                hole_loops=[],
                inside_fn=lambda x, y, hp=hp: hp.contains_points(np.column_stack([x, y])),
                z=HEIGHT,
                normal_up=True,
                grid_step=1.2,
                min_dist=0.35,
            ))

    z_groove = HEIGHT - base.GROOVE_DEPTH
    for g, gp in zip(corner_grooves, groove_paths):
        tris.extend(base.extrude_wall(g, z_groove, HEIGHT, outward=False))
        tris.extend(base.triangulate_planar_region(
            outer_loops=[g],
            hole_loops=[],
            inside_fn=lambda x, y, gp=gp: gp.contains_points(np.column_stack([x, y])),
            z=z_groove,
            normal_up=True,
            grid_step=1.0,
            min_dist=0.3,
        ))

    z_text = HEIGHT - base.TEXT_DEPTH_FRONT
    for (outer, holes), (op, hps) in zip(front_glyphs, front_glyph_paths):
        tris.extend(base.extrude_wall(outer, z_text, HEIGHT, outward=False))
        for h in holes:
            tris.extend(base.extrude_wall(h, z_text, HEIGHT, outward=True))
        tris.extend(base.triangulate_planar_region(
            outer_loops=[outer],
            hole_loops=holes,
            inside_fn=lambda x, y, op=op, hps=hps: base.points_in_glyphs(x, y, [(op, hps)]),
            z=z_text,
            normal_up=True,
            grid_step=1.0,
            min_dist=0.3,
        ))

    # Alt halka çerçeve (z = 0.0)
    tris.extend(base.triangulate_planar_region(
        outer_loops=[ring_bottom_outer],
        hole_loops=[ring_pad_pocket],
        inside_fn=lambda x, y: (
            base.inside_rounded_rect(x, y, SIZE - 0.8, CORNER_R - 0.4)
            & ~base.inside_rounded_rect(x, y, PAD_POCKET_SIZE, PAD_POCKET_R)
        ),
        z=0.0,
        normal_up=False,
        grid_step=1.4,
    ))

    # Katman 1: Silikon/EVA ped yuvası (z = 0.0 -> 1.0)
    tris.extend(base.extrude_wall(ring_pad_pocket, 0.0, PAD_POCKET_DEPTH, outward=False))
    tris.extend(base.triangulate_planar_region(
        outer_loops=[ring_pad_pocket],
        hole_loops=[ring_mag_cav],
        inside_fn=lambda x, y: (
            base.inside_rounded_rect(x, y, PAD_POCKET_SIZE, PAD_POCKET_R)
            & ~base.inside_rounded_rect(x, y, MAG_CAVITY_SIZE, MAG_CAVITY_R)
        ),
        z=PAD_POCKET_DEPTH,
        normal_up=False,
        grid_step=1.6,
    ))

    # Katman 2: Mıknatıs + ağırlık yuvası (z = 1.0 -> 5.6)
    tris.extend(base.extrude_wall(ring_mag_cav, PAD_POCKET_DEPTH, MAG_Z_TOP, outward=False))
    tris.extend(base.triangulate_planar_region(
        outer_loops=[ring_mag_cav],
        hole_loops=[ring_nfc],
        inside_fn=lambda x, y: (
            base.inside_rounded_rect(x, y, MAG_CAVITY_SIZE, MAG_CAVITY_R)
            & ~base.inside_circle(x, y, 0.0, 0.0, NFC_RADIUS)
        ),
        z=MAG_Z_TOP,
        normal_up=False,
        grid_step=1.8,
    ))

    # Katman 3: NFC çip yuvası (z = 5.6 -> 7.1)
    tris.extend(base.extrude_wall(ring_nfc, MAG_Z_TOP, NFC_Z_TOP, outward=False))
    tris.extend(base.triangulate_planar_region(
        outer_loops=[ring_nfc],
        hole_loops=[],
        inside_fn=lambda x, y: base.inside_circle(x, y, 0.0, 0.0, NFC_RADIUS),
        z=NFC_Z_TOP,
        normal_up=False,
        grid_step=2.5,
    ))

    return tris


def render_assembly_infographic(out_paths):
    fig = plt.figure(figsize=(16, 9.2), facecolor="#FFFFFF")
    fig.suptitle(
        "poff (Seçenek 1 — Tek Parça 8.5 mm)  |  15 Saniyede Nasıl Üretilir & Birleştirilir?",
        color="#111318",
        fontsize=17,
        fontweight="bold",
        y=0.955,
    )
    fig.text(
        0.5, 0.905,
        "Arka kapak YOK • Vida YOK • Tek parça 3D baskı + 3 basit malzeme → Toplam ürün maliyeti ~65–85 TL",
        color="#646B77",
        fontsize=11.5,
        ha="center",
    )

    # Üst bölüm: 4 adım yan yana kartlar
    steps = [
        ("ADIM 1", "Tek Parça Gövde\n(3D Baskıdan Çıkar)", "~25–35 TL", "body"),
        ("ADIM 2", "NFC Etiketi\nEn Dibe Yapıştır", "~15–25 TL", "nfc"),
        ("ADIM 3", "Mıknatıs + Pul\nOrtaya Oturt", "~10–15 TL", "mag"),
        ("ADIM 4", "Silikon Ped ile\nArkayı Kapat — BİTTİ!", "~5 TL", "pad"),
    ]

    for idx, (tag, title, cost, kind) in enumerate(steps):
        ax = fig.add_axes([0.035 + idx * 0.24, 0.37, 0.215, 0.49], facecolor="#F6F7F9")
        ax.set_xlim(-34, 34)
        ax.set_ylim(-44, 36)
        ax.set_aspect("equal")
        ax.axis("off")

        # Kart çerçevesi
        ax.add_patch(FancyBboxPatch(
            (-33, -43), 66, 78, boxstyle="round,pad=0,rounding_size=5",
            facecolor="#F6F7F9", edgecolor="#E5E7EB", linewidth=1.6,
        ))
        # Adım etiketi
        ax.add_patch(FancyBboxPatch(
            (-14, 24), 28, 7.5, boxstyle="round,pad=0,rounding_size=3.5",
            facecolor="#2563EB", edgecolor="none",
        ))
        ax.text(0, 27.7, tag, color="white", ha="center", va="center", fontsize=9.5, fontweight="bold")

        # Blok arkadan görünüm (ortak taban)
        ax.add_patch(FancyBboxPatch(
            (-21, -18), 42, 42, boxstyle="round,pad=0,rounding_size=7",
            facecolor="#1B1D22", edgecolor="#3A3D46", linewidth=1.5,
        ))
        # Dış silikon ped yuvası (45.5mm ölçekli)
        ax.add_patch(FancyBboxPatch(
            (-18.5, -15.5), 37, 37, boxstyle="round,pad=0,rounding_size=5",
            facecolor="#252830", edgecolor="#525663", linestyle="--", linewidth=1.0,
        ))
        # Orta mıknatıs/ağırlık çukuru
        ax.add_patch(FancyBboxPatch(
            (-14.5, -11.5), 29, 29, boxstyle="round,pad=0,rounding_size=3.5",
            facecolor="#2E323D", edgecolor="#64748B", linewidth=1.0,
        ))
        # En dip NFC çukuru
        ax.add_patch(Circle((0, 3), 10.5, facecolor="#1F2430", edgecolor="#60A5FA", linestyle=":", linewidth=1.3))

        if kind == "body":
            ax.text(0, 3, "Boş\nYuva", color="#93C5FD", ha="center", va="center", fontsize=8.5, fontweight="bold")
        elif kind in ("nfc", "mag"):
            # Anti-Metal NFC etiketi yapışmış
            ax.add_patch(Circle((0, 3), 10.0, facecolor="#2563EB", edgecolor="#BFDBFE", linewidth=1.6))
            ax.text(0, 3, "NFC\nNTAG215", color="white", ha="center", va="center", fontsize=8, fontweight="bold")
        if kind == "mag":
            # Demir pul + 2 mıknatıs üstüne oturtulmuş
            ax.add_patch(Circle((0, 3), 11.8, facecolor="none", edgecolor="#CBD5E1", linewidth=3.5, alpha=0.85))
            ax.add_patch(Circle((-7.5, -4.5), 4.2, facecolor="#F59E0B", edgecolor="#FEF3C7", linewidth=1.3))
            ax.add_patch(Circle(( 7.5, 10.5), 4.2, facecolor="#F59E0B", edgecolor="#FEF3C7", linewidth=1.3))
            ax.text(-7.5, -4.5, "N52", color="#111318", ha="center", va="center", fontsize=6.5, fontweight="bold")
            ax.text( 7.5, 10.5, "N52", color="#111318", ha="center", va="center", fontsize=6.5, fontweight="bold")
        elif kind == "pad":
            # Arka yüz tamamen 45x45 siyah silikon/EVA pedle kapandı!
            ax.add_patch(FancyBboxPatch(
                (-18.2, -15.2), 36.4, 36.4, boxstyle="round,pad=0,rounding_size=4.8",
                facecolor="#111215", edgecolor="#22C55E", linewidth=2.2,
            ))
            ax.text(0, 5.5, "45×45 mm", color="#E4E4E7", ha="center", va="center", fontsize=9, fontweight="bold")
            ax.text(0, -1.5, "Kaydırmaz\nSilikon Ped", color="#4ADE80", ha="center", va="center", fontsize=8.5, fontweight="bold")

        # Başlık ve maliyet
        ax.text(0, -26.5, title, color="#111318", ha="center", va="center", fontsize=10, fontweight="bold")
        ax.text(0, -37.5, cost, color="#2563EB", ha="center", va="center", fontsize=10, fontweight="bold")

        # Kartlar arası ok
        if idx < 3:
            fig.text(0.262 + idx * 0.24, 0.62, "➜", color="#2563EB", fontsize=22, fontweight="bold", ha="center", va="center")

    # Alt bölüm: Yandan Kesit (Sandviç görünümü — gözünde %100 canlansın!)
    ax_s = fig.add_axes([0.05, 0.06, 0.90, 0.25], facecolor="#F8FAFC")
    ax_s.set_xlim(-55, 55)
    ax_s.set_ylim(-4.0, 12.5)
    ax_s.axis("off")

    ax_s.add_patch(FancyBboxPatch(
        (-54, -3.6), 108, 15.6, boxstyle="round,pad=0,rounding_size=1.8",
        facecolor="#F8FAFC", edgecolor="#E2E8F0", linewidth=1.4,
    ))
    ax_s.text(-51, 10.6, "YANDAN KESİT — Toplam 8.5 mm (İç Dizilim)", color="#111318", fontsize=11, fontweight="bold")

    # Ana plastik gövde (ortada kesit: -25 -> +25, y = 0 -> 8.5)
    ax_s.add_patch(Rectangle((-25, 0.0), 50, 8.5, facecolor="#1E2028", edgecolor="#0F172A", linewidth=1.8))
    # İç boşluk arka planı
    ax_s.add_patch(Rectangle((-18, 1.0), 36, 4.6, facecolor="#334155", edgecolor="none"))
    ax_s.add_patch(Rectangle((-13.2, 5.6), 26.4, 1.5, facecolor="#334155", edgecolor="none"))

    # Üstte iPhone dokunma noktası
    ax_s.text(0, 9.3, "↓  iPhone'u Üst Yüzeye Dokundur (Oyma 'poff')  ↓", color="#2563EB", ha="center", fontsize=9.2, fontweight="bold")

    # NFC etiketi (y = 5.7 -> 7.0)
    ax_s.add_patch(Rectangle((-12.5, 5.7), 25.0, 1.3, facecolor="#2563EB", edgecolor="#93C5FD", linewidth=1.2))
    ax_s.text(0, 6.35, "1) Anti-Metal NFC (Ø25 mm)", color="white", ha="center", va="center", fontsize=8.2, fontweight="bold")

    # Demir pul + Mıknatıs (y = 1.4 -> 4.6)
    ax_s.add_patch(Rectangle((-15.0, 3.2), 30.0, 1.8, facecolor="#94A3B8", edgecolor="#E2E8F0", linewidth=1.0))
    ax_s.text(0, 4.1, "2) İnce Demir Pul (Ağırlık Hissi)", color="#0F172A", ha="center", va="center", fontsize=8, fontweight="bold")
    for mx in (-10.0, 10.0):
        ax_s.add_patch(Rectangle((mx - 4.5, 1.2), 9.0, 2.0, facecolor="#F59E0B", edgecolor="#FEF3C7", linewidth=1.0))
        ax_s.text(mx, 2.2, "N52", color="#111318", ha="center", va="center", fontsize=7.5, fontweight="bold")

    # Alt kaydırmaz silikon ped (y = 0.0 -> 1.0)
    ax_s.add_patch(Rectangle((-22.5, 0.0), 45.0, 1.0, facecolor="#16A34A", edgecolor="#BBF7D0", linewidth=1.2))
    ax_s.text(0, -1.6, "3) 45×45×1 mm Yapışkanlı Kaydırmaz Silikon/EVA Ped  —  Hem Kapağın Yerini Tutar Hem Buzdolabını Çizmez!", color="#15803D", ha="center", va="center", fontsize=9.2, fontweight="bold")

    # Sağ/sol açıklama kutuları
    ax_s.text(28, 6.4, "← 3D yazıcıdan TEK PARÇA çıkar", color="#334155", fontsize=9, fontweight="bold", va="center")
    ax_s.text(28, 3.8, "← 1 damla yapıştırıcıyla sabitlenir", color="#334155", fontsize=9, va="center")
    ax_s.text(28, 0.6, "← Kağıdını soyup arkaya yapıştır", color="#15803D", fontsize=9, fontweight="bold", va="center")

    for p in out_paths:
        plt.savefig(p, dpi=180, facecolor=fig.get_facecolor())
        print(f"[diagram] Saved {p}")
    plt.close(fig)


def main():
    tris = build_poff_slim()
    base.verify_watertight(tris, "poff-slim.stl")
    stl_path = os.path.join(OUT_DIR, "poff-slim.stl")
    base.write_binary_stl(stl_path, tris, "poff Slim 50x50x8.5mm Single-Piece Capless")

    render_assembly_infographic([
        os.path.join(OUT_DIR, "poff-secenek1-montaj.png"),
        os.path.join(ARTIFACT_DIR, "poff-secenek1-montaj.png"),
    ])
    print("POFF SLIM & ASSEMBLY DIAGRAM READY.")


if __name__ == "__main__":
    main()
