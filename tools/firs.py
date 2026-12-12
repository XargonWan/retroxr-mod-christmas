"""Generate three original alternative firs. Coordinates in metres, Z up."""
import json
import random
from math import cos, sin, tau, pi
from pathlib import Path
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "build"
OUT.mkdir(exist_ok=True)
faces = []


def poly(tint, *pts, index=0):
    for i in range(1, len(pts)-1):
        faces.append([tint, index, *[np.round(p, 5).tolist() for p in (pts[0],pts[i],pts[i+1])]])


def save(name):
    (OUT / (name+".json")).write_text(json.dumps(faces))
    print(name, len(faces))
    faces.clear()


def radial(a):
    return np.array([cos(a), sin(a), 0.])


Z = np.array([0., 0., 1.])


def cylinder(r, z, h, color):
    for i in range(12):
        p, q = radial(i*tau/12)*r, radial((i+1)*tau/12)*r
        poly(color, p+Z*z, q+Z*z, q+Z*h, p+Z*h)
        poly(color, p+Z*h, q+Z*h, Z*h)
        poly(color, q+Z*z, p+Z*z, Z*z)


def bauble(c, r, color, index=None):
    if index is not None:
        for i in range(4):
            p, q = radial(i*pi/2)*r, radial((i+1)*pi/2)*r
            poly(color, c+p, c+q, c+Z*r, index=index)
            poly(color, c+q, c+p, c-Z*r, index=index)
        return
    for i in range(6):
        p, q = radial(i*pi/3)*r, radial((i+1)*pi/3)*r
        poly(color, c+p*.84-Z*r*.5, c+q*.84-Z*r*.5, c+q*.84+Z*r*.5, c+p*.84+Z*r*.5)
        poly(color, c+p*.84+Z*r*.5, c+q*.84+Z*r*.5, c+Z*r)
        poly(color, c+q*.84-Z*r*.5, c+p*.84-Z*r*.5, c-Z*r)


def spray(base, axis, width, tint, snow):
    # Ridged branch with alternating tapered side shoots. Winding faces up.
    side = np.cross(Z, axis)
    side /= np.linalg.norm(side)
    peak = base+axis*.49+Z*width*.36
    tip = base+axis
    for sign in (-1, 1):
        edge = side*sign*width
        outline = [base, base+axis*.51+edge, base+axis*.46+edge*.49,
                   base+axis*.82+edge*.78, base+axis*.71+edge*.32, tip]
        for j in range(len(outline)-1):
            p, q = outline[j:j+2]
            if sign == 1:
                p, q = q, p
            poly(tint, peak, p, q)
        if snow:
            poly("c0d0db" if sign == 1 else "e5ebee", peak+Z*.009, base+axis*.19+Z*.009,
                 base+axis*.7+edge*.56+Z*.009, tip+Z*.009)


def fir(style):
    rng = random.Random(421)
    uniform = rng.uniform
    nordic = style == "nordic"
    alpine = style == "alpine"
    cylinder(.163, 0, .185, "563929")
    cylinder(.17, .157, .182, "af844b")
    for i in range(8):
        p, q = radial(i*pi/4), radial((i+1)*pi/4)
        poly("593927", p*.048, q*.048, q*.006+Z*1.89, p*.006+Z*1.89)
    greens = (["122524", "18352e", "1f4138", "244e45"] if alpine else
              ["091d13","102d1e","123822","154129","204629"])
    bulbs = []
    levels = 9 if nordic else 12
    for k in range(levels):
        f = k/(levels-1)
        n = round((9 if nordic else 13)-f*5)
        z = .57+f*1.27
        radius = (.56 if nordic else .695)*(1-f)**.82+.066
        for i in range(n):
            angle = tau*i/n+k*2.39+uniform(-.105,.105)
            direction = radial(angle)
            side = np.cross(Z, direction)
            length = radius*uniform(.85,1.08)
            root = Z*(z+uniform(-.038,.038))
            axis = direction*length-Z*(.245 if not nordic else .13)*length
            width = length*(.19 if nordic else .23)
            spray(root, axis, width, rng.choice(greens[:3]), False)
            for s in (-1,1):
                for j, t in enumerate([.21,.48,.69]):
                    start = root+axis*t
                    vec = (direction*(.39-.066*j)+side*s*(.31-.075*j))*length
                    vec += Z*(uniform(-.13,.01)*length+.033+f*.02)
                    spray(start, vec, width*(.74-.12*j), rng.choice(greens[1:]), alpine and (i+j+k)%3 != 1)
            end = root+axis
            if (i+k)%3 == 0 and k < levels-1:
                palette = ["96341b","ab7d36","831426"] if not alpine else ["718999","b39864","9c1b27"]
                d = side*.002
                poly("ae853f", end-d, end+d, end+d-Z*.023, end-d-Z*.023)
                bauble(end-Z*.037, uniform(.024,.037), rng.choice(palette))
            if k < levels-1:
                bulbs.append(end-direction*.018+Z*.008)
            if (i+k)%2 == 0:
                bulbs.append(root+axis*.73+side*length*.24+Z*.016)
    for i in range(11):
        spray(Z*(1.70+i*.013), radial(i*2.39)*(.135-i*.008)+Z*.095, .041, rng.choice(greens), False)
    for i in range(9):
        spray(Z*1.79, radial(i*tau/9)*.055+Z*.143, .04, rng.choice(greens), False)
    if not nordic:
        for s in (-1,1):
            edge = [radial(pi/2+i*pi/5)*(.108 if i%2==0 else .043) for i in range(10)]
            for i in range(10):
                p,q=edge[i],edge[(i-s)%10]
                poly("c19142" if i%2 else "92652d",[p[0],0,1.986+p[1]],[q[0],0,1.986+q[1]],[0,.029*s,1.986])
    save(style)
    for i, c in enumerate(bulbs):
        bauble(c, .012, "ffcf83" if not alpine else "ffebbf", i)
    save(style+"_lights")


if __name__ == "__main__":
    for name in ["classic", "nordic", "alpine"]:
        fir(name)
