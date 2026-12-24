#!/usr/bin/env python3
"""Genera los iconos PNG de CatSoul sin dependencias externas (solo stdlib).

Uso: python3 tools/gen_icons.py
Salida: assets/icon.png (512), assets/icon_192.png, assets/icon_foreground_432.png,
        assets/icon_background_432.png y assets/icon.svg
"""
import math
import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")


def clamp(v, lo=0.0, hi=1.0):
    return lo if v < lo else hi if v > hi else v


def mix(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def smooth(edge0, edge1, x):
    t = clamp((x - edge0) / (edge1 - edge0))
    return t * t * (3.0 - 2.0 * t)


def circle(x, y, cx, cy, r):
    return math.hypot(x - cx, y - cy) - r


def ellipse(x, y, cx, cy, rx, ry):
    dx = (x - cx) / rx
    dy = (y - cy) / ry
    return (math.sqrt(dx * dx + dy * dy) - 1.0) * min(rx, ry)


def rbox(x, y, cx, cy, hw, hh, r):
    dx = abs(x - cx) - (hw - r)
    dy = abs(y - cy) - (hh - r)
    ax = max(dx, 0.0)
    ay = max(dy, 0.0)
    return math.hypot(ax, ay) + min(max(dx, dy), 0.0) - r


def seg(x, y, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay
    wx, wy = x - ax, y - ay
    L = vx * vx + vy * vy
    t = clamp((wx * vx + wy * vy) / L) if L > 0 else 0.0
    return math.hypot(wx - vx * t, wy - vy * t)


def tri(x, y, a, b, c):
    def side(p, q):
        return (x - q[0]) * (p[1] - q[1]) - (p[0] - q[0]) * (y - q[1])
    d1 = side(a, b)
    d2 = side(b, c)
    d3 = side(c, a)
    neg = d1 < 0 or d2 < 0 or d3 < 0
    pos = d1 > 0 or d2 > 0 or d3 > 0
    if neg and pos:
        # distancia aproximada por bordes
        dd = min(seg(x, y, a[0], a[1], b[0], b[1]), seg(x, y, b[0], b[1], c[0], c[1]), seg(x, y, c[0], c[1], a[0], a[1]))
        return dd
    return -min(seg(x, y, a[0], a[1], b[0], b[1]), seg(x, y, b[0], b[1], c[0], c[1]), seg(x, y, c[0], c[1], a[0], a[1]))


def sparkle(x, y, cx, cy, s):
    dx = abs(x - cx)
    dy = abs(y - cy)
    return min(rbox(x, y, cx, cy, s * 0.32, s, s * 0.3), rbox(x, y, cx, cy, s, s * 0.32, s * 0.3))


FUR = (0.985, 0.63, 0.24)
FUR_DARK = (0.86, 0.47, 0.15)
FUR_LIGHT = (1.0, 0.74, 0.40)
BELLY = (1.0, 0.90, 0.78)
STRIPE = (0.74, 0.36, 0.11)
PINK = (1.0, 0.56, 0.68)
NOSE = (0.97, 0.42, 0.54)
EYE = (0.25, 0.86, 0.56)
EYE_RIM = (0.10, 0.42, 0.30)
DARK = (0.09, 0.06, 0.15)
WHITE = (1.0, 0.98, 0.94)
GOLD = (1.0, 0.84, 0.40)


def cat_layer(x, y, out, alpha_scale=1.0):
    """Pinta un gato naranja sobre `out` (x,y en coordenadas 0..1)."""
    # Orejas
    for sx in (-1.0, 1.0):
        def X(px):
            return 0.5 + (px - 0.5) * sx
        outer = tri(x, y, (X(0.215), 0.44), (X(0.27), 0.07), (X(0.47), 0.29))
        a = 1.0 - smooth(-0.004, 0.004, outer)
        if a > 0:
            col = mix(FUR_LIGHT, FUR, clamp((y - 0.08) / 0.36))
            out[:] = [out[i] + (col[i] - out[i]) * a for i in range(3)]
            out.append(max(out[3], a)) if len(out) == 4 else None
    # Cabeza (redondeada) y cuerpo de la cara
    head = ellipse(x, y, 0.5, 0.59, 0.335, 0.295)
    a = 1.0 - smooth(-0.004, 0.004, head)
    if a > 0:
        shade = smooth(0.52, 0.88, y)
        col = mix(FUR_LIGHT, FUR, clamp((y - 0.30) / 0.20))
        col = mix(col, FUR_DARK, shade * 0.55)
        out[:] = [out[i] + (col[i] - out[i]) * a for i in range(3)]
    # Interior de orejas
    for sx in (-1.0, 1.0):
        def X(px):
            return 0.5 + (px - 0.5) * sx
        inner = tri(x, y, (X(0.275), 0.37), (X(0.30), 0.185), (X(0.405), 0.30))
        a = (1.0 - smooth(-0.003, 0.003, inner)) * 0.95
        if a > 0:
            out[:] = [out[i] + (PINK[i] - out[i]) * a for i in range(3)]
    # Rayas de la frente
    for (rx, ry, rw, rh, rot_ignored) in ((0.5, 0.375, 0.026, 0.062, 0), (0.435, 0.40, 0.022, 0.05, 0), (0.565, 0.40, 0.022, 0.05, 0)):
        d = ellipse(x, y, rx, ry, rw, rh)
        a = (1.0 - smooth(-0.003, 0.003, d)) * 0.9
        if a > 0:
            out[:] = [out[i] + (STRIPE[i] - out[i]) * a for i in range(3)]
    # Hocico
    for cx in (0.415, 0.585):
        d = ellipse(x, y, cx, 0.685, 0.078, 0.055)
        a = 0.96 * (1.0 - smooth(-0.004, 0.004, d))
        if a > 0:
            out[:] = [out[i] + (BELLY[i] - out[i]) * a for i in range(3)]
    # Ojos
    for cx in (0.392, 0.608):
        d = ellipse(x, y, cx, 0.575, 0.062, 0.078)
        a = 1.0 - smooth(-0.003, 0.003, d)
        if a > 0:
            rim = ellipse(x, y, cx, 0.575, 0.072, 0.088)
            out[:] = [out[i] + ((EYE_RIM if rim < 0.002 else EYE)[i] - out[i]) * a for i in range(3)]
        d2 = ellipse(x, y, cx, 0.575, 0.021, 0.066)
        a2 = 1.0 - smooth(-0.003, 0.003, d2)
        if a2 > 0:
            out[:] = [out[i] + (DARK[i] - out[i]) * a2 for i in range(3)]
        hi = circle(x, y, cx + 0.02, 0.548, 0.017)
        a3 = 1.0 - smooth(-0.003, 0.003, hi)
        if a3 > 0:
            out[:] = [out[i] + (WHITE[i] - out[i]) * a3 for i in range(3)]
    # Nariz
    nose = tri(x, y, (0.466, 0.655), (0.534, 0.655), (0.5, 0.700))
    a = 1.0 - smooth(-0.003, 0.003, nose)
    if a > 0:
        out[:] = [out[i] + (NOSE[i] - out[i]) * a for i in range(3)]
    # Boca
    mouth = min(seg(x, y, 0.5, 0.70, 0.5, 0.722), seg(x, y, 0.5, 0.722, 0.468, 0.745), seg(x, y, 0.468, 0.745, 0.438, 0.728), seg(x, y, 0.5, 0.722, 0.532, 0.745), seg(x, y, 0.532, 0.745, 0.562, 0.728)) - 0.0075
    a = (1.0 - smooth(-0.003, 0.003, mouth)) * 0.9
    if a > 0:
        out[:] = [out[i] + (STRIPE[i] - out[i]) * a for i in range(3)]
    # Bigotes
    for sx in (-1.0, 1.0):
        def X(px):
            return 0.5 + (px - 0.5) * sx
        for (x1, y1, x2, y2) in ((0.275, 0.655, 0.085, 0.615), (0.27, 0.69, 0.08, 0.705), (0.285, 0.72, 0.115, 0.785)):
            d = seg(x, y, X(x1), y1, X(x2), y2) - 0.009
            a = (1.0 - smooth(-0.003, 0.003, d)) * 0.95
            if a > 0:
                out[:] = [out[i] + (WHITE[i] - out[i]) * a for i in range(3)]


def render(size, mode, ss=2):
    """mode: 'main' | 'fg' | 'bg'."""
    W = size * ss
    rows = bytearray()
    gradient_top = (0.22, 0.14, 0.42)
    gradient_bot = (0.075, 0.05, 0.15)
    for py in range(size):
        rows.append(0)  # filtro PNG 0
        for px in range(size):
            r = g = b = 0.0
            a_acc = 0.0
            for sy in range(ss):
                for sx in range(ss):
                    u = (px + (sx + 0.5) / ss) / size
                    v = (py + (sy + 0.5) / ss) / size
                    if mode == "fg":
                        # lienzo transparente; gato al 68% central
                        out = [0.0, 0.0, 0.0]
                        X = 0.5 + (u - 0.5) / 0.68
                        Y = 0.5 + (v - 0.5) / 0.68
                        col = [0.0, 0.0, 0.0]
                        # sombra suave
                        cat_layer(X, Y, col)
                        dist = math.hypot(X - 0.5, (Y - 0.58) * 1.05)
                        alpha = 1.0 - smooth(0.335, 0.365, dist) if False else 0.0
                        # calcular alfa a partir de la cobertura: recomponer con fondo blanco y negro
                        col = [0.0, 0.0, 0.0]
                        cat_layer(X, Y, col)
                        # aproximar alfa por cobertura de formas: usar máscara
                        mask = [0.0, 0.0, 0.0]
                        cov = coverage_fg(X, Y)
                        r += col[0] * cov
                        g += col[1] * cov
                        b += col[2] * cov
                        a_acc += cov
                        continue
                    # fondo
                    col = [gradient_top[0] + (gradient_bot[0] - gradient_top[0]) * v,
                           gradient_top[1] + (gradient_bot[1] - gradient_top[1]) * v,
                           gradient_top[2] + (gradient_bot[2] - gradient_top[2]) * v]
                    # halo cálido tras el gato
                    glow = math.exp(-((u - 0.5) ** 2 + (v - 0.56) ** 2) / 0.10)
                    col[0] += 0.38 * glow * 0.55
                    col[1] += 0.20 * glow * 0.55
                    col[2] += 0.10 * glow * 0.55
                    # estrellas
                    for (cx, cy, s) in ((0.13, 0.16, 0.042), (0.87, 0.14, 0.034), (0.10, 0.80, 0.030), (0.90, 0.82, 0.042), (0.72, 0.06, 0.022), (0.24, 0.90, 0.020)):
                        d = sparkle(u, v, cx, cy, s)
                        al = (1.0 - smooth(-0.004, 0.004, d)) * 0.9
                        if al > 0:
                            col = [col[i] + (GOLD[i] - col[i]) * al for i in range(3)]
                    # puntitos
                    for (cx, cy, rad) in ((0.20, 0.30, 0.009), (0.82, 0.34, 0.008), (0.06, 0.52, 0.007), (0.93, 0.60, 0.008), (0.30, 0.06, 0.007), (0.66, 0.94, 0.008)):
                        d = circle(u, v, cx, cy, rad)
                        al = (1.0 - smooth(-0.003, 0.003, d)) * 0.75
                        if al > 0:
                            col = [col[i] + (WHITE[i] - col[i]) * al for i in range(3)]
                    if mode == "main" or mode == "bg":
                        if mode == "main":
                            # gato centrado al 100%
                            cat_layer(u, v, col)
                        else:
                            # fondo adaptativo: patrón sutil de huellas
                            for (cx, cy, sc) in ((0.18, 0.22, 0.09), (0.82, 0.24, 0.10), (0.5, 0.88, 0.085)):
                                d = paw(u, v, cx, cy, sc)
                                al = (1.0 - smooth(-0.004, 0.004, d)) * 0.10
                                if al > 0:
                                    col = [col[i] + (WHITE[i] - col[i]) * al for i in range(3)]
                        cover = 1.0
                    else:
                        cover = 0.0
                    if mode == "main":
                        # máscara de esquinas redondeadas
                        d = rbox(u, v, 0.5, 0.5, 0.455, 0.455, 0.115)
                        cover = 1.0 - smooth(-0.004, 0.004, d)
                    r += clamp(col[0]) * cover
                    g += clamp(col[1]) * cover
                    b += clamp(col[2]) * cover
                    a_acc += cover
            n = float(ss * ss)
            if mode == "fg":
                al = clamp(a_acc / n)
                if al > 0.001:
                    rows += bytes((int(clamp(r / a_acc) * 255 + 0.5), int(clamp(g / a_acc) * 255 + 0.5), int(clamp(b / a_acc) * 255 + 0.5), int(al * 255 + 0.5)))
                else:
                    rows += bytes((0, 0, 0, 0))
            else:
                rows += bytes((int(clamp(r / n) * 255 + 0.5), int(clamp(g / n) * 255 + 0.5), int(clamp(b / n) * 255 + 0.5), 255))
    return bytes(rows)


def paw(x, y, cx, cy, s):
    d = ellipse(x, y, cx, cy + 0.25 * s, 0.95 * s, 0.80 * s)
    for (dx, dy, rx, ry) in ((-0.95, -0.35, 0.36, 0.46), (-0.34, -1.0, 0.36, 0.48), (0.34, -1.0, 0.36, 0.48), (0.95, -0.35, 0.36, 0.46)):
        d = min(d, ellipse(x, y, cx + dx * s, cy + dy * s, rx * s, ry * s))
    return d


def coverage_fg(x, y):
    """Cobertura (0..1) del gato para el icono adaptativo (fondo transparente)."""
    m = 1e9
    for sx in (-1.0, 1.0):
        def X(px):
            return 0.5 + (px - 0.5) * sx
        m = min(m, tri(x, y, (X(0.215), 0.44), (X(0.27), 0.07), (X(0.47), 0.29)))
    m = min(m, ellipse(x, y, 0.5, 0.59, 0.335, 0.295))
    # bigotes
    for sx in (-1.0, 1.0):
        def X(px):
            return 0.5 + (px - 0.5) * sx
        for (x1, y1, x2, y2) in ((0.275, 0.655, 0.085, 0.615), (0.27, 0.69, 0.08, 0.705), (0.285, 0.72, 0.115, 0.785)):
            m = min(m, seg(x, y, X(x1), y1, X(x2), y2) - 0.009)
    return 1.0 - smooth(-0.0035, 0.0035, m)


def write_png(path, size, raw_rows):
    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
    ihdr = struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)
    idat = zlib.compress(raw_rows, 9)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b""))


def main():
    os.makedirs(ASSETS, exist_ok=True)
    targets = [
        ("icon.png", 512, "main", 2),
        ("icon_192.png", 192, "main", 3),
        ("icon_foreground_432.png", 432, "fg", 2),
        ("icon_background_432.png", 432, "bg", 2),
    ]
    for name, size, mode, ss in targets:
        data = render(size, mode, ss)
        path = os.path.join(ASSETS, name)
        write_png(path, size, data)
        print("ok", name, size, os.path.getsize(path))
    svg = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#38246b"/><stop offset="1" stop-color="#130d26"/></linearGradient></defs>
<rect x="0" y="0" width="512" height="512" rx="116" fill="url(#g)"/>
<circle cx="256" cy="290" r="170" fill="#ff9f43" opacity=".18"/>
<path d="M110 225 L138 36 L240 148 Z" fill="#ffb055"/><path d="M402 225 L374 36 L272 148 Z" fill="#ffb055"/>
<path d="M140 190 L153 95 L207 154 Z" fill="#ff8fad"/><path d="M372 190 L359 95 L305 154 Z" fill="#ff8fad"/>
<ellipse cx="256" cy="302" rx="172" ry="151" fill="#fb9f3d"/>
<path d="M150 330 Q256 470 362 330" fill="none"/>
<ellipse cx="256" cy="192" rx="14" ry="34" fill="#bd5c1c"/><ellipse cx="222" cy="205" rx="12" ry="27" fill="#bd5c1c"/><ellipse cx="290" cy="205" rx="12" ry="27" fill="#bd5c1c"/>
<ellipse cx="212" cy="352" rx="40" ry="28" fill="#ffe6c7"/><ellipse cx="300" cy="352" rx="40" ry="28" fill="#ffe6c7"/>
<ellipse cx="201" cy="296" rx="32" ry="40" fill="#40db8f"/><ellipse cx="311" cy="296" rx="32" ry="40" fill="#40db8f"/>
<ellipse cx="201" cy="296" rx="11" ry="34" fill="#171026"/><ellipse cx="311" cy="296" rx="11" ry="34" fill="#171026"/>
<circle cx="211" cy="282" r="8" fill="#fff"/><circle cx="321" cy="282" r="8" fill="#fff"/>
<path d="M239 337 H273 L256 360 Z" fill="#f76b8a"/>
<path d="M256 360 V370 M256 370 Q243 382 228 372 M256 370 Q269 382 284 372" stroke="#bd5c1c" stroke-width="6" fill="none" stroke-linecap="round"/>
<g stroke="#fff8ef" stroke-width="5" stroke-linecap="round"><path d="M140 336 L46 316"/><path d="M138 354 L44 364"/><path d="M146 370 L62 404"/><path d="M372 336 L466 316"/><path d="M374 354 L468 364"/><path d="M366 370 L450 404"/></g>
</svg>
'''
    with open(os.path.join(ASSETS, "icon.svg"), "w") as f:
        f.write(svg)


if __name__ == "__main__":
    main()
