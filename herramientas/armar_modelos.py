"""Arma los modelos del juego (modelos/tropa.bin) a partir de los mismos guiones de las muestras.

    pip install bpy numpy
    git clone --depth 1 https://github.com/makehumancommunity/mpfb2   (cuerpo base, CC0)
    python herramientas/armar_modelos.py <carpeta mpfb2> modelos/tropa.bin
"""
import sys, os, subprocess, pickle, struct, json, zlib, tempfile
from concurrent.futures import ThreadPoolExecutor
import numpy as np

MPFB, SALIDA = sys.argv[1], sys.argv[2]
AQUI = os.path.dirname(os.path.abspath(__file__))
# de cada hombre, qué partes se sacan
QUIENES = {
    "patriota": "cabeza_0,torso,piernas,manos,correaje,cinturon,faldon,charreteras,morrion,mochila,cartuchera,vaina,cantimplora,elite,gorra,vincha,bordado,banda,estrella,medallas",
    "realista": "cabeza_1",
    "artillero": "cabeza_2",
    "miliciano": "cabeza_3,poncho,chiripa,sombrero",
    "tambor": "cabeza_4,tambor",
    "gaucho_viejo": "cabeza_5",
    "moreno": "cabeza_6",
    "coya": "cabeza_7",
    "enlistado": "torso_roto,piernas_roto,correaje_roto,rollo,morrion_roto",
    "jinete": "piernas_jinete",
    "belgrano": "cabeza_belgrano,bicornio,faja,flecos",
    "guemes": "cabeza_guemes,sombrero_alzado",
    "jefe_realista": "cabeza_jefe",
    "jugador": "cabeza_jugador",
    "olaneta": "cabeza_olaneta",
    "laserna": "cabeza_laserna",
    "valdes": "cabeza_valdes",
}
tmp = tempfile.mkdtemp()


# Para rehacer solo algunos: CUALES=patriota,canon y GUARDA=carpeta con los demás ya hechos
CUALES = os.environ.get("CUALES", "").split(",") if os.environ.get("CUALES") else None
GUARDA = os.environ.get("GUARDA")


def hacer(q):
    sal = os.path.join(GUARDA or tmp, q + ".pkl")
    if CUALES and q not in CUALES and os.path.exists(sal):
        return pickle.load(open(sal, "rb"))
    if os.path.exists(sal):
        os.remove(sal)
    propios = {"caballo": "caballo.py", "canon": "canon.py"}
    if q in propios:
        guion = [os.path.join(AQUI, "muestra", propios[q]), sal, "juego"]
    else:
        guion = [os.path.join(AQUI, "muestra", "soldado.py"), MPFB, sal, q, QUIENES[q]]
    r = subprocess.run([sys.executable] + guion, capture_output=True, text=True)
    print(q, *[l for l in (r.stdout + r.stderr).splitlines() if l.startswith("partes:") or "Error" in l and "Draco" not in l and "MeshOpt" not in l])
    if not os.path.exists(sal):
        sys.exit(r.stderr[-3000:])
    return pickle.load(open(sal, "rb"))


with ThreadPoolExecutor(4) as ex:
    partes = {}
    for d in ex.map(hacer, list(QUIENES) + ["caballo", "canon"]):
        partes.update(d)



def apoyar(nombres, base, sep, seguir=1.0, tope=9.0):
    """Lo que va encima de la ropa se mueve igual que la ropa que tiene debajo, y siempre queda por afuera."""
    for lejos in (False, True):
        V, T, D = [], [], []
        for b in base:
            v, _, _, d, i = partes[(b, lejos)]
            T += [x + len(V) for x in i]
            V += v
            D += d
        V, D = np.array(V), np.array(D)
        T = np.array(T).reshape(-1, 3)
        A, B, C = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
        N = np.cross(C - A, B - A)
        area = np.linalg.norm(N, axis=1)
        ok = area > 1e-9
        T, A, B, C, N = T[ok], A[ok], B[ok], C[ok], N[ok] / area[ok][:, None]
        for nombre in nombres:
            v, n, c, d, i = partes[(nombre, lejos)]
            for k, p in enumerate(v):
                p = np.array(p)
                q, bar = cercano(p, A, B, C)
                dist = np.linalg.norm(q - p, axis=1)
                # con empate, el triángulo que mira para el mismo lado
                j = np.argmin(dist - .002 * (N @ np.array(n[k])))
                alto = (p - q[j]) @ N[j]
                if alto < sep and dist[j] < tope:
                    v[k] = tuple(p + N[j] * (sep - alto))
                peso = {}
                for w, t in zip(bar[j], T[j]):
                    h1, h2, w2, _ = D[t]
                    peso[int(h1)] = peso.get(int(h1), 0) + w * (1 - w2)
                    peso[int(h2)] = peso.get(int(h2), 0) + w * w2
                if seguir < 1:
                    for h, w in ((int(d[k][0]), 1 - d[k][2]), (int(d[k][1]), d[k][2])):
                        peso[h] = peso.get(h, 0) * 1.0 + w * (1 - seguir) / max(seguir, .01)
                orden = sorted(peso.items(), key=lambda x: -x[1])[:2]
                if len(orden) == 1:
                    orden.append((orden[0][0], 0.0))
                tot = orden[0][1] + orden[1][1]
                d[k] = (orden[0][0], orden[1][0], orden[1][1] / tot, d[k][3])


def cercano(p, A, B, C):
    """El punto más cercano de cada triángulo, y sus pesos."""
    ab, ac, ap = B - A, C - A, p - A
    d00, d01, d11 = (ab * ab).sum(1), (ab * ac).sum(1), (ac * ac).sum(1)
    d20, d21 = (ap * ab).sum(1), (ap * ac).sum(1)
    den = d00 * d11 - d01 * d01
    v = (d11 * d20 - d01 * d21) / den
    w = (d00 * d21 - d01 * d20) / den
    mejores = []
    def lado(o, e):
        t = np.clip(((p - o) * e).sum(1) / np.maximum((e * e).sum(1), 1e-12), 0, 1)
        return t
    t1, t2, t3 = lado(A, ab), lado(A, ac), lado(B, C - B)
    cero = np.zeros_like(t1)
    cand = [np.stack([1 - t1, t1, cero], 1), np.stack([1 - t2, cero, t2], 1), np.stack([cero, 1 - t3, t3], 1)]
    dentro = (v >= 0) & (w >= 0) & (v + w <= 1)
    mejor, mb = None, None
    for b in cand:
        q = A * b[:, :1] + B * b[:, 1:2] + C * b[:, 2:]
        d = np.linalg.norm(q - p, axis=1)
        if mejor is None:
            mejor, mb, md = q, b, d
        else:
            s_ = d < md
            mejor = np.where(s_[:, None], q, mejor); mb = np.where(s_[:, None], b, mb); md = np.minimum(d, md)
    bi = np.stack([1 - v - w, v, w], 1)
    qi = A * bi[:, :1] + B * bi[:, 1:2] + C * bi[:, 2:]
    return np.where(dentro[:, None], qi, mejor), np.where(dentro[:, None], bi, mb)


def recortar(nombre, fuera):
    """Saca los triángulos que nunca se ven (los que cumplen fuera en sus tres puntas)."""
    for lejos in (False, True):
        if (nombre, lejos) in partes:
            v, n, c, d, i = partes[(nombre, lejos)]
            i[:] = [x for t in range(0, len(i), 3) if not all(fuera(v[y]) for y in i[t:t + 3]) for x in i[t:t + 3]]


apoyar(["correaje", "charreteras", "flecos", "elite", "bordado", "banda", "estrella", "medallas", "tambor", "correaje_roto", "rollo"], ["torso"], .003)
apoyar(["poncho"], ["torso"], .010, .02, .035)
apoyar(["cinturon", "faja"], ["torso", "piernas"], .004)
apoyar(["faldon"], ["piernas"], .012, .85)
for q in ("torso", "torso_roto"):
    recortar(q, lambda p: p[1] < .487)
for q in ("piernas", "piernas_roto", "piernas_jinete"):
    recortar(q, lambda p: p[1] > .5)  # el borde del pantalón, que asomaba por la cintura
for nombre, lejos in list(partes):
    if nombre.startswith("cabeza") and not lejos:  # la piel de los hombros, que va debajo de la casaca
        recortar(nombre, lambda p: p[1] < .835 and (p[0] ** 2 + (p[2] + .01) ** 2) ** .5 > .047)

indice, cuerpo = [], bytearray()
for (nombre, lejos), (v, n, c, d, i) in sorted(partes.items()):
    indice.append({"n": nombre, "lejos": lejos, "v": len(v), "i": len(i), "desde": len(cuerpo)})
    for a in (np.array(v, "<f4"), np.array(n, "<f4"), np.array(c, "<f4"), np.array(d, "<f4")):
        cuerpo += a.tobytes()
    cuerpo += np.array(i, "<i4").tobytes()
cab = json.dumps(indice).encode()
os.makedirs(os.path.dirname(SALIDA) or ".", exist_ok=True)
with open(SALIDA, "wb") as f:
    f.write(struct.pack("<II", len(cab), len(cuerpo)) + cab + zlib.compress(bytes(cuerpo), 9))
print("escrito", SALIDA, os.path.getsize(SALIDA) // 1024, "KB")
