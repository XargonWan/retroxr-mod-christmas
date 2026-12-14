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


def oval(c, size, tint, n=8, levels=5):
    rows = []
    for angle in np.linspace(-pi/2, pi/2, levels+1):
        rows.append([np.array(c)+size*p for p in ring(cos(angle), sin(angle), n)])
    for a,b in zip(rows, rows[1:]):
        band(a,b,tint)


def leaf(a, b, width, tint):
    a,b = np.array(a),np.array(b)
    v = b-a
    cross = np.cross(v, [0,1,0] if abs(v[2])>.01 else [0,0,1])
    d = width*cross/np.linalg.norm(cross)
    center = (a+b)/2
    for s in (-1,1):
        p = center+s*d
        for tri in [(a,p,center+[0,-.004,.003]),(b,center+[0,-.004,.003],p)]:
            polygon(tint,*tri)
            polygon(tint,*reversed(tri))


def star(x,y,z,r):
    pts = [[x+sin(i*pi/5)*r*(.46 if i%2 else 1),y,z+cos(i*pi/5)*r*(.46 if i%2 else 1)] for i in range(10)]
    for i in range(10):
        polygon(gold if i%2 else 'ffe8a0', pts[i],pts[i-1],[x,y-r*.21,z])
        polygon(gold,pts[i-1],pts[i],[x,y+.006,z])


green, dark, black = '29734b','134639','272031'
# Two flared brass bells with rolled lips, clappers and a velvet bow.
for s in (-1,1):
    rows = [np.array(ring(r,z,12))+[s*.054,-.05,0] for r,z in
            [(.041,-.076),(.053,-.069),(.05,-.059),(.036,-.045),(.032,.009),(.021,.028),(.007,.036)]]
    for j in range(len(rows)-1):
        band(rows[j],rows[j+1],gold if j%2 else 'ffdd83')
    polygon('803c13',*reversed(rows[0]))
    oval((s*.054,-.05,-.08),(.015,.015,.017),gold)
    leaf((0,-.05,.053),(s*.098,-.055,.084),.028,red)
    leaf((0,-.05,.05),(s*.055,-.05,.017),.012,red)
oval((0,-.055,.054),(.022,.02,.02),red)
save('bells')

for i in range(-3,4):
    x = i*.027
    z = -.125+abs(i)*.027
    leaf((0,-.03,.12),(x,-.03,z),.004,green)
    for s in [-1,1]:
        leaf((x*.65,-.035,z+.062),(x+s*.031,-.052,z),.014,green if s>0 else dark)
    for j in [-1,1]:
        oval((x+j*.008,-.055,z+.042),(.009,.009,.009),cream,6,3)
for s in [-1,1]:
    leaf((0,-.04,.086),(s*.065,-.044,.12),.026,red)
oval((0,-.047,.09),(.014,.014,.014),red)
save('mistletoe')

for s in [-1,1]:
    star(s*.419,-.027,0,.048)
    for j in range(5):
        x = s*(.34-j*.035)
        leaf((x,-.016,-.062),(x+s*.052,-.026,-.036),.013,green)
        oval((x,-.034,-.055),(.009,.009,.009),red,6,3)
    block((0,-.012,s*.077),(.75,.008,.006),gold)
save('sign')

star(.193,-.025,.008,.121)
for j in range(3):
    for i in range(12):
        def tail(u):
            return [.135-.444*u,-.02,.022-j*.032+.07*u*u-.019*j*u]
        a,b = tail(i/12),tail((i+1)/12)
        polygon(cream if j==1 else gold,a,b,np.array(b)+[0,0,-.012],np.array(a)+[0,0,-.012])
        polygon(gold,b,a,np.array(a)+[0,0,-.012],np.array(b)+[0,0,-.012])
save('comet')

# Poinsettia with pointed red bracts and yellow cyathia.
band(ring(.034,0,12),ring(.048,.074,12),'a9312c')
drum(.051,.066,.079,gold,12)
drum(.045,.079,.081,'462322',12)
drum(.005,.08,.173,green,6)
for level,(r,z,tint) in enumerate([(.095,.106,dark),(.092,.135,green),(.091,.165,red),(.062,.185,'f23641')]):
    for i in range(8):
        leaf((0,0,z+.007),polar(r,i*pi/4+.37*level,z+.021*(-1)**i),.022,tint)
for p in ring(.012,.197,7):
    oval(p,(.006,.006,.007),gold,5,3)
save('flower')

for s in [-1,1]:
    oval((s*.022,-.009,.015),(.019,.028,.015),black,8,4)
    oval((s*.041,-.004,.08),(.014,.017,.032),red)
    oval((s*.043,-.014,.06),(.014,.014,.01),cream)
    oval((s*.044,-.016,.05),(.012,.013,.012),dark)
oval((0,0,.067),(.041,.037,.054),red,12,8)
drum(.04,.053,.066,black,12)
block((0,-.04,.059),(.019,.005,.014),gold)
block((0,-.043,.059),(.011,.003,.008),black)
oval((0,0,.133),(.037,.034,.036),'efae82',12,6)
oval((0,-.025,.108),(.034,.018,.026),cream)
for s in [-1,1]:
    oval((s*.013,-.032,.137),(.004,.004,.005),black,6,4)
    oval((s*.01,-.039,.118),(.014,.006,.007),'ffffff')
oval((0,-.039,.126),(.008,.007,.006),'e48368')
band(ring(.039,.15,12),np.array(ring(.008,.192,12))+[.027,0,0],red)
drum(.041,.148,.161,cream,12)
oval((.031,0,.19),(.012,.012,.011),cream)
save('santa')

# Mantel, brick surround, fireback, grate and split logs.
stone,wood = 'ccaa81','633326'
block((0,0,.048),(1.24,.47,.096),stone)
block((0,.123,.472),(1.10,.10,.78),'211d26')
for side in [-1,1]:
    block((side*.458,0,.477),(.18,.36,.78),'593c38')
    for i in range(10):
        for j in range(2):
            block((side*.458,-.101+j*.18,.132+i*.075),(.19,.174,.07),
                  ['8e4232','a8593b','95412e'][(j+i)%3])
    block((side*.457,0,.127),(.223,.407,.066),stone)
    block((side*.457,0,.817),(.224,.409,.064),stone)
for j in range(2):
    for i in range(6):
        block(((i-2.5)*.122,-.04,.716+j*.075),(.117,.298,.072),'9f4c38')
block((0,0,.871),(1.16,.413,.085),wood)
block((0,0,.917),(1.26,.48,.058),'814932')
block((0,-.213,.868),(1.12,.01,.009),gold)
for s in [-1,1]:
    block((s*.21,-.055,.15),(.021,.235,.106),black)
for y,z in [(-.124,.176),(-.012,.179),(-.066,.262)]:
    rows = [np.array([[x,y+.056*cos(a),z+.056*sin(a)] for a in np.arange(10)*tau/10]) for x in [-.316,.316]]
    band(*rows,'552d20')
    polygon('ad6d47',*rows[1])
    polygon('ad6d47',*reversed(rows[0]))
for i in range(7):
    block(((i-3)*.094,-.19,.168),(.012,.012,.137),black)
block((0,-.19,.224),(.58,.014,.017),black)
save('fireplace')

# A stocking with a knitted cuff, contrasting toe and a small hanging loop.
for name,tint in [('stocking',red),('stocking_green',green)]:
    oval((-.035,-.042,-.01),(.057,.035,.15),tint,10,7)
    oval((.014,-.042,-.114),(.103,.035,.052),tint,10,5)
    oval((.092,-.042,-.114),(.04,.035,.047),cream)
    oval((-.066,-.042,-.123),(.03,.036,.034),cream)
    block((-.036,-.042,.103),(.135,.083,.05),cream)
    for x in [-.084,-.046]:
        block((x,-.021,.151),(.009,.012,.063),tint)
    block((-.065,-.021,.181),(.045,.012,.009),tint)
    star(-.035,-.08,.007,.039)
    save(name)

# Alpine star option. Narrow felted leaves around a cluster of tiny florets.
band(ring(.034,0,12),ring(.048,.074,12),'a9312c')
drum(.051,.066,.079,gold,12)
drum(.045,.079,.081,'462322',12)
drum(.004,.08,.173,green,6)
for i in range(8):
    leaf((0,0,.117),polar(.078,i*pi/4,.142),.013,'698756')
for i in range(12):
    leaf((0,0,.18),polar(.081 if i%2 else .057,i*pi/6,.165+.03*(i%2)),.015,'fff9da')
for p in ring(.014,.187,6):
    oval(p,(.007,.007,.008),gold,6,3)
save('edelweiss')
