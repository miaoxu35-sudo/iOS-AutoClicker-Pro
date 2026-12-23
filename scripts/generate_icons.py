#!/usr/bin/env python3
"""Pure-stdlib PNG icon generator for SimpleAutoClicker.ipa (no Pillow required)."""
import math
import os
import struct
import sys
import zlib


def write_png(path, width, height, rgba_bytes):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)  # filter type None
        raw.extend(rgba_bytes[y * stride : (y + 1) * stride])

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def render_icon(size):
    buf = bytearray(size * size * 4)
    cx = cy = size * 0.5
    ring_r = size * 0.30
    ring_half_w = size * 0.028
    dot_r = size * 0.105
    tick_in = ring_r * 0.70
    tick_out = ring_r * 1.34
    tick_half_w = size * 0.028

    for y in range(size):
        for x in range(size):
            # Diagonal dark navy -> teal-blue gradient
            t = (x + (size - 1 - y)) / (2.0 * max(1, size - 1))
            r = 12.0 + 18.0 * t
            g = 24.0 + 48.0 * t
            b = 48.0 + 78.0 * t

            dx = x + 0.5 - cx
            dy = y + 0.5 - cy
            dist = math.hypot(dx, dy)

            # Outer cyan crosshair ring (anti-aliased)
            ring_d = abs(dist - ring_r) - ring_half_w
            ring_a = max(0.0, min(1.0, 0.7 - ring_d))

            # 4 crosshair ticks
            tick_h = (abs(dy) <= tick_half_w) and (tick_in <= abs(dx) <= tick_out)
            tick_v = (abs(dx) <= tick_half_w) and (tick_in <= abs(dy) <= tick_out)
            if tick_h or tick_v:
                ring_a = 1.0

            if ring_a > 0.0:
                r = r * (1.0 - ring_a) + 0.0 * ring_a
                g = g * (1.0 - ring_a) + 210.0 * ring_a
                b = b * (1.0 - ring_a) + 255.0 * ring_a

            # Inner amber tap center dot
            dot_a = max(0.0, min(1.0, dot_r - dist + 0.7))
            if dot_a > 0.0:
                r = r * (1.0 - dot_a) + 255.0 * dot_a
                g = g * (1.0 - dot_a) + 165.0 * dot_a
                b = b * (1.0 - dot_a) + 16.0 * dot_a

            idx = (y * size + x) * 4
            buf[idx] = int(max(0, min(255, r)))
            buf[idx + 1] = int(max(0, min(255, g)))
            buf[idx + 2] = int(max(0, min(255, b)))
            buf[idx + 3] = 255
    return bytes(buf)


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out_dir, exist_ok=True)
    for name, sz in [
        ("AppIcon60x60@2x.png", 120),
        ("AppIcon60x60@3x.png", 180),
        ("AppIcon76x76@2x.png", 152),
    ]:
        write_png(os.path.join(out_dir, name), sz, sz, render_icon(sz))


if __name__ == "__main__":
    main()
