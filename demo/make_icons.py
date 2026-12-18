#!/usr/bin/env python3
"""用标准库生成 PWA 图标（无 PIL 依赖）。

画法：柿子橙圆角底 + 白色冰箱轮廓（上冷藏/下冷冻） + 门缝把手。
输出：icons/icon-192.png / icon-512.png / apple-touch-icon.png / favicon.png
"""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

OUT = Path(__file__).resolve().parent
ICONS = OUT / "icons"
ICONS.mkdir(exist_ok=True)

ACCENT = (0xDD, 0x62, 0x38)
ACCENT_DK = (0xB9, 0x4E, 0x29)
WHITE = (0xFF, 0xFF, 0xFF)
COLD = (0xE8, 0xF1, 0xF7)


def rounded_rect(x: int, y: int, w: int, h: int, r: int, size: int) -> set[tuple[int, int]]:
    """返回圆角矩形覆盖的像素集合。"""
    pts: set[tuple[int, int]] = set()
    r = min(r, w // 2, h // 2)
    for py in range(max(0, y), min(size, y + h)):
        for px in range(max(0, x), min(size, x + w)):
            dx = max(x + r - px, 0, px - (x + w - r - 1))
            dy = max(y + r - py, 0, py - (y + h - r - 1))
            if dx * dx + dy * dy <= r * r:
                pts.add((px, py))
    return pts


def write_png(path: Path, size: int, pixels: list[list[tuple[int, int, int]]]) -> None:
    raw = bytearray()
    for row in pixels:
        raw.append(0)  # filter: none
        for r, g, b in row:
            raw.extend((r, g, b))

    def chunk(tag: bytes, data: bytes) -> bytes:
        return (struct.pack(">I", len(data)) + tag + data
                + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))

    png = (b"\x89PNG\r\n\x1a\n"
           + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
           + chunk(b"IEND", b""))
    path.write_bytes(png)


def render(size: int) -> list[list[tuple[int, int, int]]]:
    px = [[ACCENT for _ in range(size)] for _ in range(size)]

    # 圆角背景：角落退回深橙，使轮廓更清晰
    corner = rounded_rect(0, 0, size, size, int(size * 0.22), size)
    for y in range(size):
        for x in range(size):
            if (x, y) not in corner:
                px[y][x] = ACCENT_DK

    # 圆角矩形冰箱：单位坐标系 0..100 缩放到实际尺寸
    def R(v: float) -> int:
        return round(v * size / 100)

    body = rounded_rect(R(29), R(13), R(42), R(74), R(6), size)
    freezer = rounded_rect(R(31), R(15), R(38), R(24), R(4), size)
    for y in range(size):
        for x in range(size):
            if (x, y) in body:
                px[y][x] = WHITE
            if (x, y) in freezer:
                px[y][x] = COLD

    # 门缝 + 把手（抽屉式矩形描边）
    def hline(x0: int, x1: int, y: int, color, thickness: int = 1) -> None:
        for yy in range(y, min(size, y + thickness)):
            for xx in range(max(0, x0), min(size, x1)):
                px[yy][xx] = color

    def vline(x: int, y0: int, y1: int, color, thickness: int = 1) -> None:
        for xx in range(x, min(size, x + thickness)):
            for yy in range(max(0, y0), min(size, y1)):
                px[yy][xx] = color

    seam = ACCENT_DK
    hline(R(31), R(69), R(50), seam, max(1, size // 128))   # 冷藏/冷冻分缝
    hline(R(31), R(69), R(41), seam, max(1, size // 128))   # 冷冻抽屉上沿
    vline(R(63), R(26), R(33), seam, max(2, size // 64))    # 上把手
    vline(R(63), R(56), R(66), seam, max(2, size // 64))    # 下把手
    return px


for s, name in [(192, "icon-192.png"), (512, "icon-512.png"), (180, "apple-touch-icon.png")]:
    write_png(ICONS / name, s, render(s))
    print(f"generated {ICONS / name} ({s}x{s})")

write_png(OUT / "favicon.png", 64, render(64))
print(f"generated {OUT / 'favicon.png'} (64x64)")
