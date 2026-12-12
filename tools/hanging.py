"""Generate front-facing wreaths, tinsel, fir sprigs and one LED."""
import random
from math import pi, tau, cos, sin
import numpy as np
from firs import Z, faces, radial, poly, spray, bauble, save


def upright(name):
    for tri in faces:
        for i in [2,3,4]:
            x,y,z = tri[i]
            tri[i] = [x,-z,y]
    save(name)


def bow(c, red, shade):
    for side in (-1, 1):
        def p(x,y,z):
            return c + [side*x,y,z]
        seam = p(.095,.012,.025)
        outline = [c, p(.087,.054,0), p(.114,.042,.005),
                   p(.106,-.028,.002), p(.081,-.037,0), c]
        for j in range(5):
            poly(red if j in [0,2,4] else shade, seam, outline[j], outline[j+1])
        poly(shade, c,p(.022,0,-.006),p(.082,-.117,.004),p(.046,-.093,0))
        poly(red,c,p(.046,-.093,0),p(.024,-.124,.01))
    bauble(c+Z*.019,.025,red)


def star(c, r, color):
    ring = [c+radial(i*pi/5+pi/2)*r*(.46 if i%2 else 1) for i in range(10)]
    for j in range(10):
        poly(color,ring[j-1],ring[j],c+Z*r*.4)


def wreath(style):
    rng = random.Random(412)
    snow = style == "frost"
    brass = style == "brass"
    n = 48
    for i in range(n):
        a = i*tau/n
        v, t = radial(a), radial(a+pi/2)
        p = v*.213
        q = radial(a+tau/n)*.213
        # The dark core is visible from behind when carried.
        for j in range(6):
            def rim(x, b):
                return x+np.linalg.norm(x)**-1*x*.045*np.cos(b)+Z*(.035+.032*np.sin(b))
            poly("163629",rim(p,j*tau/6),rim(q,j*tau/6),rim(q,(j+1)*tau/6),rim(p,(j+1)*tau/6))
        if brass and .4 < a < 2.45:
            continue
        greens = ["104234","206149","173e2d","225239","2c6847"]
        for k in (-1,0,1):
            spray(p+Z*(.043 if k else .059),t*.084+v*k*rng.uniform(.046,.089)+Z*.014,
                  .036,rng.choice(greens),snow and (i+k)%3==0)
        if i%4==0:
            bauble(p+Z*.08,.024,("e7f2ff" if snow else "e5b651") if i%8 else
                   ("98b7cf" if snow else "da9b30" if brass else "bc1834"))
        if i%4==2:
            for j in range(3):
                bauble(p+Z*.08+radial(j*tau/3)*.016,.013,"d9ecf4" if snow else "a7192b")
    if brass:
        for j in range(13):
            a = .35+j*.16
            star(radial(a)*.215+Z*.078,.033 if j%2==0 else .015,"ffcc62")
        star(Z*.076,.089,"fac453")
        poly("cca14b",[-.002,.08,.075],[.002,.08,.075],[.002,.215,.075],[-.002,.215,.075])
    elif snow:
        for i in range(6):
            star(radial(i*tau/6)*.208+Z*.111,.041,"ffebc5")
    else:
        bow(np.array([0.,-.19,.108]),"d41b38","820824")
    upright(style)


for id in ["holly","frost","brass"]:
    wreath(id)

# Local X follows the wire. Crossed foil strips twist around the cable.
for i in range(20):
    direction = radial(i*2.4)
    d = np.array([0., direction[0], direction[1]])
    x = np.array([1.,0.,0.])
    c = x*(i/20-.5)*.056
    p = c+d*(.031+i%3*.006)+x*(.016 if i%2 else -.016)
    poly(["ffd87a","bb7c27","ffe5a5","de9b2b"][i%4],c-.005*x,c+.005*x,p+.004*x,p-.004*x)
save("foil")
bauble(np.zeros(3),.015,"ffce7b",0)
save("bulb_lights")

# One five-sprig whorl per 5 cm interval, pointing along local X.
# Rotate each spray into its own plane so the garland has foliage on all sides.
for i, color in enumerate(["195235", "26754a", "123d30", "298056", "175c41"]):
    a = tau*i/5
    start = len(faces)
    spray(np.array([-.036, 0., 0.]), np.array([.074, .048+.007*(i%2), .003]),
          .022, color, False)
    for tri in faces[start:]:
        for j in (2,3,4):
            x,y,z = tri[j]
            tri[j] = [x, round(y*cos(a)-z*sin(a),5), round(y*sin(a)+z*cos(a),5)]
# Wrap the exposed centre with low, overlapping shoots.
for i, color in enumerate(["286649", "204e35", "1b6340"]):
    a = tau*i/3
    start = len(faces)
    spray(np.array([-.041, 0., .012]), np.array([.093, .011, .008]), .027, color, False)
    for tri in faces[start:]:
        for j in (2,3,4):
            x,y,z = tri[j]
            tri[j] = [x, round(y*cos(a)-z*sin(a),5), round(y*sin(a)+z*cos(a),5)]
save("sprig")
