#!/usr/bin/env python3
"""Gera as imagens originais do repositório persona3fes-r36s (sem assets do jogo)."""
import math, random
from PIL import Image, ImageDraw, ImageFont

import os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "docs", "images")
OUT = os.path.normpath(OUT)
os.makedirs(OUT, exist_ok=True)
BLACK = (17, 17, 19); CHAR = (28, 28, 32); CREAM = (242, 234, 214)
RED = (216, 31, 38); DARKRED = (140, 18, 24); GRAY = (150, 148, 140)
F = "/usr/share/fonts/truetype/noto/"
MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
MONOB = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"

def font(name, size): return ImageFont.truetype(F + name, size)
def black(s): return font("NotoSans-CondensedBlack.ttf", s)
def bold(s): return font("NotoSans-Bold.ttf", s)
def reg(s): return font("NotoSans-Regular.ttf", s) if False else font("NotoSans-Bold.ttf", s)

def halftone(d, x0, y0, x1, y1, color, step=26, rmax=5):
    for y in range(y0, y1, step):
        for x in range(x0, x1, step):
            t = (x - x0) / max(1, (x1 - x0))
            r = 1 + rmax * t
            d.ellipse([x - r, y - r, x + r, y + r], fill=color)

def starburst(d, cx, cy, r_out, r_in, points, color):
    pts = []
    for i in range(points * 2):
        r = r_out if i % 2 == 0 else r_in
        a = math.pi * i / points - math.pi / 2
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    d.polygon(pts, fill=color)

def grain(img, n=2600, alpha=26):
    random.seed(36)
    ov = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    for _ in range(n):
        x, y = random.randrange(img.width), random.randrange(img.height)
        c = (255, 255, 255, alpha) if random.random() < .5 else (0, 0, 0, alpha)
        d.point((x, y), fill=c)
    img.alpha_composite(ov)

def handheld(d, x, y, w, h):
    """Silhueta original de um portátil vertical estilo R36S."""
    d.rounded_rectangle([x, y, x + w, y + h], radius=34, fill=CHAR, outline=CREAM, width=4)
    sx, sy, sw, sh = x + 34, y + 30, w - 68, int(h * 0.52)
    # tela: céu noturno, lua cheia e torre (arte original, sem assets do jogo)
    d.rounded_rectangle([sx, sy, sx + sw, sy + sh], radius=10, fill=(24, 30, 58))
    for i in range(sh):
        t = i / sh
        c = (int(24 + 60 * t), int(30 + 26 * t), int(58 + 30 * (1 - t)))
        d.line([(sx + 3, sy + i), (sx + sw - 3, sy + i)], fill=c)
    mx, my, mr = sx + sw - 74, sy + 66, 42
    d.ellipse([mx - mr, my - mr, mx + mr, my + mr], fill=CREAM)
    d.ellipse([mx - mr + 18, my - mr + 6, mx + mr - 14, my + mr - 20], fill=(214, 205, 182))
    random.seed(3)
    for _ in range(46):
        px, py = random.randrange(sx + 8, sx + sw - 8), random.randrange(sy + 8, sy + sh - 60)
        d.ellipse([px, py, px + 3, py + 3], fill=CREAM)
    # torre em silhueta
    tx = sx + 58
    d.polygon([(tx, sy + sh), (tx + 16, sy + 92), (tx + 30, sy + 60), (tx + 44, sy + 92),
               (tx + 62, sy + sh)], fill=BLACK)
    for wy in range(sy + 104, sy + sh - 16, 22):
        d.rectangle([tx + 24, wy, tx + 36, wy + 10], fill=(250, 205, 90))
    d.polygon([(sx, sy + sh), (sx + sw, sy + sh - 26), (sx + sw, sy + sh)], fill=BLACK)
    d.rounded_rectangle([sx, sy, sx + sw, sy + sh], radius=10, outline=BLACK, width=5)
    # d-pad, botões, analógicos
    cy = y + int(h * 0.70)
    d.rounded_rectangle([x + 40, cy - 13, x + 118, cy + 13], radius=8, fill=(52, 52, 58))
    d.rounded_rectangle([x + 66, cy - 39, x + 92, cy + 39], radius=8, fill=(52, 52, 58))
    for dx, dy, c in [(0, -34, CREAM), (34, 0, RED), (0, 34, CREAM), (-34, 0, CREAM)]:
        bx, by = x + w - 84 + dx, cy + dy
        d.ellipse([bx - 17, by - 17, bx + 17, by + 17], fill=c)
    for ax in (x + 92, x + w - 92):
        ay = y + int(h * 0.885)
        d.ellipse([ax - 30, ay - 30, ax + 30, ay + 30], fill=(52, 52, 58), outline=GRAY, width=3)
        d.ellipse([ax - 16, ay - 16, ax + 16, ay + 16], fill=CHAR)

# ---------- banner ----------
img = Image.new("RGBA", (1280, 640), BLACK + (255,))
d = ImageDraw.Draw(img)
d.polygon([(0, 640), (760, 640), (560, 0), (0, 0)], fill=(22, 22, 26))
halftone(d, 880, 30, 1270, 300, (64, 64, 72))
d.rectangle([0, 596, 1280, 640], fill=RED)
starburst(d, 108, 104, 74, 34, 12, RED)
d.text((108, 104), "R36S", font=black(34), fill=CREAM, anchor="mm")
d.text((64, 196), "PERSONA 3", font=black(118), fill=CREAM)
d.text((64, 306), "FES", font=black(118), fill=CREAM)
w = d.textlength("FES", font=black(118))
d.text((84 + w, 306), "NO R36S", font=black(118), fill=RED)
d.rectangle([68, 448, 620, 454], fill=RED)
d.text((68, 472), "Port nativo via Orpheus  •  Linux ARM64  •  PortMaster", font=bold(27), fill=CREAM)
d.text((68, 512), "Abre direto no jogo  •  Idioma = idioma da sua ISO", font=bold(24), fill=GRAY)
handheld(d, 884, 74, 330, 492)
d.text((64, 618), "RK3326  •  MALI-G31  •  640×480  •  DARKOSRE", font=black(30), fill=CREAM, anchor="lm")
d.text((1216, 618), "EN / PT-BR", font=black(30), fill=CREAM, anchor="rm")
grain(img)
img.convert("RGB").save(f"{OUT}/banner.png")

# ---------- arquitetura ----------
img = Image.new("RGBA", (1280, 720), CREAM + (255,))
d = ImageDraw.Draw(img)
d.rectangle([0, 0, 1280, 96], fill=BLACK)
d.text((48, 48), "COMO O PORT FUNCIONA", font=black(52), fill=CREAM, anchor="lm")
starburst(d, 1206, 48, 40, 18, 12, RED)
boxes = [
    ("SUA ISO", "Persona 3 FES (USA)\nSLUS-21621\ncódigo + assets", BLACK, CREAM),
    ("ORPHEUS", "port nativo do jogo\n(descompilação)\nnão é emulador", RED, CREAM),
    ("ALVO ARM64", "patch deste repo\nLinux aarch64\nCortex-A35", BLACK, CREAM),
    ("SDL3 + FFmpeg", "KMSDRM / GLES\náudio ALSA\nvídeo dos FMVs", RED, CREAM),
    ("R36S", "ArkOS / dArkOSRE\nPortMaster\n640×448 @ 30 FPS", BLACK, CREAM),
]
bw, bh, gap, y0 = 216, 210, 28, 168
x = (1280 - (bw * 5 + gap * 4)) // 2
for i, (t, body, bg, fg) in enumerate(boxes):
    d.rounded_rectangle([x, y0, x + bw, y0 + bh], radius=16, fill=bg)
    d.text((x + bw / 2, y0 + 44), t, font=black(30 if len(t) > 9 else 37), fill=fg, anchor="mm")
    d.rectangle([x + 26, y0 + 76, x + bw - 26, y0 + 80], fill=RED if bg == BLACK else CREAM)
    d.multiline_text((x + bw / 2, y0 + 138), body, font=bold(21), fill=fg, anchor="mm", align="center", spacing=6)
    if i < 4:
        ax = x + bw + 2
        d.polygon([(ax, y0 + bh / 2 - 13), (ax + gap - 4, y0 + bh / 2), (ax, y0 + bh / 2 + 13)], fill=DARKRED)
    x += bw + gap
# idioma pela ISO
d.rounded_rectangle([228, 452, 1052, 622], radius=16, outline=BLACK, width=4)
d.text((640, 492), "SEM INTERFACE — ABRE DIRETO NO JOGO", font=black(40), fill=BLACK, anchor="mm")
d.rounded_rectangle([288, 528, 592, 592], radius=12, fill=BLACK)
d.text((440, 560), "ISO AMERICANA = INGLÊS", font=bold(23), fill=CREAM, anchor="mm")
d.rounded_rectangle([688, 528, 992, 592], radius=12, fill=RED)
d.text((840, 560), "ISO PT-BR = PORTUGUÊS", font=bold(23), fill=CREAM, anchor="mm")
d.text((640, 668), "Base americana (SLUS-21621), limpa ou modificada. O idioma é o da ISO.",
       font=bold(22), fill=(70, 66, 58), anchor="mm")
grain(img, 1600, 16)
img.convert("RGB").save(f"{OUT}/arquitetura.png")

# ---------- terminal de verificação ----------
img = Image.new("RGBA", (1280, 720), (24, 24, 28, 255))
d = ImageDraw.Draw(img)
d.rounded_rectangle([44, 44, 1236, 676], radius=18, fill=(13, 13, 16), outline=(70, 70, 78), width=3)
d.rectangle([44, 44, 1236, 108], fill=(34, 34, 40))
for i, c in enumerate([(216, 31, 38), (240, 190, 70), (90, 190, 110)]):
    d.ellipse([76 + i * 42, 64, 100 + i * 42, 88], fill=c)
d.text((640, 76), "verificação do binário — build aarch64", font=bold(24), fill=CREAM, anchor="mm")
lines = [
    ("$ file p3pc", CREAM, True),
    ("p3pc: ELF 64-bit LSB pie executable, ARM aarch64", GRAY, False),
    ("", GRAY, False),
    ("$ qemu-aarch64 ./p3pc --version", CREAM, True),
    ("Orpheus v0.4.1 (commit 56393ec)", (140, 220, 150), False),
    ("", GRAY, False),
    ("$ readelf -V p3pc | grep GLIBC | sort -Vu | tail -1", CREAM, True),
    ("GLIBC_2.30 — roda do ArkOS clássico ao dArkOSRE", (140, 220, 150), False),
    ("", GRAY, False),
    ("guardas do Orpheus:  no-fma ok  •  ub ok  •  crt ok", CREAM, False),
    ("um launcher só, sem interface: abre direto no jogo", CREAM, False),
    ("SDL3: KMSDRM + EGL/GLES + ALSA   •   FFmpeg 7.1 mínimo", CREAM, False),
    ("", GRAY, False),
    ("# próximo passo: teste no R36S de verdade, com a ISO do jogador", RED, True),
]
y = 142
for text, color, is_bold in lines:
    d.text((84, y), text, font=ImageFont.truetype(MONOB if is_bold else MONO, 25), fill=color)
    y += 38
grain(img, 1400, 14)
img.convert("RGB").save(f"{OUT}/verificacao.png")
print("ok")
