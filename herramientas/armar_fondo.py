# Une cielo, sierras y jinetes con acabado de óleo. fondo.py <carpeta con andes.png y jinetes.png> <carpeta de salida>
import sys, numpy as np
from PIL import Image, ImageFilter
ent, sal = sys.argv[1:3]
W, H = 1920, 1080
g = np.random.default_rng(1816)
def suave(n, w, h):
    return np.asarray(Image.fromarray(n.astype('f4')).resize((w, h), Image.BICUBIC))
def fbm(w, h, fx, fy, oct=7):
    r = np.zeros((h, w), 'f4'); a = 1; s = 0
    for o in range(oct):
        r += a * suave(g.random((max(2, int(fy*2**o))+1, max(2, int(fx*2**o))+1)), w, h); s += a; a *= .55
    return r / s
def paso(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def caja(a, r):
    a = np.pad(a, [(r+1, r), (r+1, r)] + [(0, 0)]*(a.ndim-2), 'edge').cumsum(0).cumsum(1); k = 2*r+1
    return (a[k:, k:] - a[:-k, k:] - a[k:, :-k] + a[:-k, :-k]) / k**2
def oleo(im, r):
    # Filtro de Kuwahara: cada punto toma el promedio del vecino más parejo, como pinceladas
    im = im.astype('f8'); h, w = im.shape[:2]; lum = im[..., :3].mean(-1)
    m = caja(im, r); v = caja(lum**2, r) - caja(lum, r)**2
    mejor = np.full((h, w), 1e9); res = im.copy(); Y, X = np.mgrid[:h, :w]
    for dy, dx in [(-r, -r), (-r, r), (r, -r), (r, r)]:
        yy, xx = np.clip(Y+dy, 0, h-1), np.clip(X+dx, 0, w-1); q = v[yy, xx] < mejor
        mejor = np.where(q, v[yy, xx], mejor); res[q] = m[yy, xx][q]
    return res
y, x = np.mgrid[:H, :W].astype('f4'); u, v = x/W, y/H
# Cielo: sol bajo detrás de San Martín
sx, sy = .665, .60
d = np.hypot((u-sx)*1.5, v-sy)
k = [(0, (52, 66, 92)), (.25, (110, 104, 112)), (.45, (205, 140, 88)), (.62, (250, 196, 116)), (1, (250, 200, 120))]
cielo = np.stack([np.interp(v + .12*np.abs(u-sx), [a for a, _ in k], [c[i] for _, c in k]) for i in range(3)], -1)
cielo += np.exp(-(d/.20)**2)[..., None]*np.array([70, 62, 40]) + np.exp(-(d/.5)**2)[..., None]*np.array([45, 22, 0])
n = fbm(W, H, 3, 7); n = (n-n.min())/(n.max()-n.min()); n2 = fbm(W, H, 5, 14)
nube = paso(.44, .74, n + .25*(n2-.5))
luz = np.clip((n - np.roll(n, -22, 0))*6 + .45, 0, 1)[..., None]
cn = np.array([70, 58, 70])*(1-luz) + np.array([255, 190, 125])*luz
cn = cn*(.75+.5*np.exp(-(d/.45)**2)[..., None])
cielo = cielo*(1-.8*nube[..., None]) + cn*.8*nube[..., None]
def abrir(n): return np.asarray(Image.open(f'{ent}/{n}.png').convert('RGBA').resize((W, H), Image.LANCZOS)).astype('f4')
a = abrir('andes'); al = a[..., 3:]/255
bruma = np.clip(.62 - 1.1*np.abs(v-.66) + .45*np.exp(-(d/.35)**2) + .25*(n2-.5), .10, .88)[..., None]
bruma = bruma*(1-.6*paso(.64, .70, v))[..., None]
sierra = np.clip(a[..., :3]*1.25+8, 0, 255)*(1-bruma) + np.array([238, 172, 108])*bruma
f = cielo*(1-al) + sierra*al
lejos = paso(.635, .66, v)[..., None]                              # la columna, con pincel fino para que se lea
f = np.clip(f, 0, 255); f = oleo(oleo(f, 4), 2)*(1-lejos) + oleo(f, 1)*lejos
rayos = np.exp(-(d/.55)**2)*.10; f = f + (255-f)*rayos[..., None]*np.array([1, .8, .5])
tela = (g.random((H, W))-.5)*7 + 2.2*np.sin(x*1.9)*np.sin(y*1.9)
vin = 1-.42*paso(.45, .95, np.hypot((u-.62)*.95, v-.5))
f = np.clip((f+tela[..., None])*vin[..., None], 0, 255)
Image.fromarray(f.astype('u1')).save(f'{sal}/fondo.jpg', quality=90)
j = abrir('jinetes'); al = j[..., 3:]/255
pm = np.concatenate([j[..., :3]*al, j[..., 3:]], -1)
o = oleo(pm, 2)
c = o[..., :3]/np.maximum(o[..., 3:]/255, .02)
c = np.clip((c-128)*1.12+122, 0, 255)
c = c*(1-.55*paso(.82, 1.0, v))[..., None]                       # el suelo se apaga hacia abajo
c = c*np.array([1.04, .98, .90]) + np.array([30, 16, 4])*np.exp(-(d/.35)**2)[..., None] + tela[..., None]
Image.fromarray(np.concatenate([np.clip(c, 0, 255), np.clip(o[..., 3:], 0, 255)], -1).astype('u1'), 'RGBA').save(f'{sal}/proceres.png', optimize=True)
