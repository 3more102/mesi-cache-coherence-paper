#!/usr/bin/env python3
"""Schematic figures for the directory. Drawings, not measurements."""
from pathlib import Path

out = Path(__file__).resolve().parent / "results"
STYLE = ('<style>text{font-family:Helvetica,Arial,sans-serif;font-size:13px;fill:#222}'
         '.s{font-size:11px;fill:#555}.h{font-size:15px;font-weight:600}</style>')


def box(x, y, w, h, label, fill="#fff", sub=()):
    t = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="4" fill="{fill}" stroke="#444"/>'
    top = y + h / 2 + 5 - 7 * len(sub)
    t += f'<text x="{x + w / 2}" y="{top}" text-anchor="middle">{label}</text>'
    for i, s in enumerate(sub):
        t += f'<text class="s" x="{x + w / 2}" y="{top + 15 * (i + 1)}" text-anchor="middle">{s}</text>'
    return t


def save(name, w, h, body):
    (out / name).write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" '
                            f'height="{h}">{STYLE}<rect width="{w}" height="{h}" fill="#fff"/>{body}</svg>\n')


# Structure.
b = ""
for i, n in enumerate(("Core 0", "Core 1", "…", "Core P−1")):
    x = 20 + 190 * i
    b += box(x, 20, 170, 30, n, "#eef")
    b += box(x, 62, 170, 78, "L1 controller", "#fff", ("states M, E, S, I", "one outstanding miss", "victim buffer"))
b += box(20, 180, 740, 58, "Message network, HOP cycles per traversal", "#f5f5f5",
         ("requests with the store word · probes · replies with dirty data · grants · unblocks",))
for i, n in enumerate(("Home bank 0", "…", "Home bank B−1")):
    x = 20 + 255 * i
    b += box(x, 278, 230, 112, n, "#fff7ec", ("round-robin arbiter", "full in-memory directory and data slice",
                                              "one transaction at a time", "rider merge path (RIDE)"))
for x in (105, 295, 485, 675):
    b += f'<path d="M{x} 140V180" stroke="#444" fill="none"/>'
for x in (135, 390, 645):
    b += f'<path d="M{x} 238V278" stroke="#444" fill="none"/>'
save("architecture.svg", 780, 410, b)

# Service of four waiting stores to one line, with HOP=1 and no array delay.
C = {"req": "#cfe2f3", "probe": "#f9cb9c", "grant": "#b6d7a8", "unblock": "#ddd", "ride": "#d95f02"}
u = 15
b = '<text class="h" x="16" y="24">Conventional directory: one line transfer per store</text>'
x = 90
for p in range(4):
    y = 40 + 26 * p
    b += f'<text x="16" y="{y + 15}">Core {p}</text>'
for p in range(4):
    y = 40 + 26 * p
    for kind, n in (("req", 2), ("probe", 4), ("grant", 2), ("unblock", 2)):
        b += f'<rect x="{x}" y="{y}" width="{n * u}" height="20" fill="{C[kind]}" stroke="#fff"/>'
        x += n * u
b += '<text class="h" x="16" y="180">Ride-along service: one transfer, waiting stores complete at home</text>'
for p in range(4):
    b += f'<text x="16" y="{211 + 26 * p}">Core {p}</text>'
x = 90
for kind, n in (("req", 2), ("probe", 4)):
    b += f'<rect x="{x}" y="196" width="{n * u}" height="20" fill="{C[kind]}" stroke="#fff"/>'
    x += n * u
for p in (1, 2, 3):
    b += f'<rect x="{x}" y="{196 + 26 * p}" width="{u}" height="20" fill="{C["ride"]}" stroke="#fff"/>'
    x += u
for kind, n in (("grant", 2), ("unblock", 2)):
    b += f'<rect x="{x}" y="196" width="{n * u}" height="20" fill="{C[kind]}" stroke="#fff"/>'
    x += n * u
x = 90
for kind, label in (("req", "request, lookup"), ("probe", "probe, reply"), ("grant", "grant with line"),
                    ("unblock", "unblock"), ("ride", "rider served at home")):
    b += f'<rect x="{x}" y="318" width="13" height="13" fill="{C[kind]}"/><text class="s" x="{x + 18}" y="329">{label}</text>'
    x += 122
b += '<text class="s" x="16" y="352">Schematic. Block lengths are illustrative and are not measured.</text>'
save("ride-timing.svg", 760, 364, b)
