"""Build the rug and presents with Python and NumPy."""
import json
from math import cos, sin, tau, pi
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "build"
OUT.mkdir(exist_ok=True)
faces = []
gold, cream, red = "efad38", "fff0c1", "be1536"


def save(name):
    print(name, len(faces))
    (OUT / (name + ".json")).write_text(json.dumps(faces))
    faces.clear()


def polygon(color, *pts, channel=0):
    for i in range(1, len(pts) - 1):
        faces.append([color, channel, *[np.round(p, 5).tolist() for p in (pts[0], pts[i], pts[i+1])]])


def polar(r, a, z):
    return np.array([r*cos(a), r*sin(a), z])


def ring(r, z, n, phase=0, scallop=0):
    return [polar(r - scallop*(i % 2), phase + i*tau/n, z + scallop*(i % 2)) for i in range(n)]


def band(low, high, color):
    for i in range(len(low)):
        polygon(color, low[i-1], low[i], high[i], high[i-1])


def drum(r, z, top, color, n=16):
    low, high = ring(r, z, n), ring(r, top, n)
    band(low, high, color)
    polygon(color, *reversed(low))
    polygon(color, *high)


def gem(c, r, color, n, channel=0):
    edge = ring(r, 0, n)
    for i in range(n):
        for sign in (-1, 1):
            polygon(color, c + edge[(i-sign)%n], c + edge[i], c + [0, 0, sign*r*1.25], channel=channel)


# Woven round mat with concentric borders and eight-point Nordic stars.
drum(.97, -.009, .009, "a21432", 64)
for r, width, tint in [(.96, .025, gold), (.92, .012, cream), (.67, .012, cream), (.64, .022, gold)]:
    band(ring(r, .010, 64), ring(r-width, .010, 64), tint)
for i in range(16):
    a = tau*i/16
    c = polar(.79, a, .0105)
    for j in range(8):
        b = a+j*pi/4
        polygon(cream, c, c+polar(.05, b-.36, 0), c+polar(.105, b, 0), c+polar(.05, b+.36, 0))
    polygon(gold, *[polar(.79, a+pi/16, .0105)+v for v in ring(.036, 0, 4, a+pi/16)])
save("rug")


def box(x, y, h, z, color):
    base = [np.array([i*x/2, j*y/2, z]) for i, j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    top = [p+[0,0,h] for p in base]
    band(base, top, color)
    polygon(color, *top)
    polygon(color, *reversed(base))


def block(pos, size, tint):
    start = len(faces)
    box(*size, -size[2]/2, tint)
    for face in faces[start:]:
        face[2:] = [np.round(p+np.array(pos), 5).tolist() for p in face[2:]]


for name, x, y, h, paper, ribbon in [
    ("ruby", .26, .23, .21, red, gold),
    ("mint", .18, .18, .28, "109783", cream),
    ("blue", .37, .26, .14, "214695", "f9be54"),
    ("honey", .16, .15, .12, "f3a133", red),
    ("plum", .54, .50, .28, "762865", gold)
]:
    t = .006
    # Match the five collision panels. The lid overlaps the rim.
    box(x, y, t, -h/2, paper)
    high = h*.92-t
    z = (high-h)/2+t
    for s in (-1, 1):
        block((s*(x-t)/2, 0, z), (t, y, high), paper)
        block((0, s*(y-t)/2, z), (x-2*t, t, high), paper)
        block((s*(x+.001)/2, 0, z), (.002, .037, high), ribbon)
        block((0, s*(y+.001)/2, z), (.037, .002, high), ribbon)
    save(name)
    box(x+.009, y+.009, h*.13, -h*.065, paper)
    box(x+.012, .04, h*.13+.002, -h*.065, ribbon)
    box(.04, y+.012, h*.13+.003, -h*.065, ribbon)
    for s in (-1, 1):
        c = np.array([0, 0, h*.065+.011])
        loop = [c+[s*u*x, 0, v*x] for u,v in [(0,0),(.25,.02),(.29,.12),(.21,.17),(.12,.14)]]
        for j in range(len(loop)):
            p, q = loop[j-1], loop[j]
            d = np.array([0,.017,0])
            polygon(ribbon, p-d, q-d, q+d, p+d)
            polygon(ribbon, p+d, q+d, q-d, p-d)
    gem(c, .018, ribbon, 6)
    save(name+"_lid")
