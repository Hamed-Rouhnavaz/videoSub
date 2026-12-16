import os
import struct
import zlib

N = 1024
TEAL = (0, 137, 123, 255)
WHITE = (255, 255, 255, 255)
YELLOW = (255, 235, 59, 255)
CLEAR = (0, 0, 0, 0)


def inside(x, y, x0, y0, x1, y1, r):
    if x < x0 or x >= x1 or y < y0 or y >= y1:
        return False
    cx = min(max(x, x0 + r), x1 - r)
    cy = min(max(y, y0 + r), y1 - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def paint(buf, x0, y0, x1, y1, r, color):
    for y in range(y0, y1):
        row = y * N * 4
        for x in range(x0, x1):
            if inside(x, y, x0, y0, x1, y1, r):
                i = row + x * 4
                buf[i:i + 4] = bytes(color)


def chunk(tag, data):
    body = tag + data
    crc = zlib.crc32(body) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + body + struct.pack(">I", crc)


def save(path, buf):
    raw = bytearray()
    for y in range(N):
        raw.append(0)
        raw += buf[y * N * 4:(y + 1) * N * 4]
    header = struct.pack(">IIBBBBB", N, N, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", header)
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def bars(buf):
    paint(buf, 272, 360, 752, 450, 45, WHITE)
    paint(buf, 272, 490, 512, 580, 45, WHITE)
    paint(buf, 532, 490, 652, 580, 45, YELLOW)
    paint(buf, 272, 620, 712, 710, 45, WHITE)


os.makedirs("assets/icon", exist_ok=True)
icon = bytearray(bytes(CLEAR) * (N * N))
paint(icon, 0, 0, N, N, 220, TEAL)
bars(icon)
foreground = bytearray(bytes(CLEAR) * (N * N))
bars(foreground)
save("assets/icon/icon.png", icon)
save("assets/icon/foreground.png", foreground)
print("OK: icons written")
