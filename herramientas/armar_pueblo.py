"""Arma los modelos de la gente, los animales y las cosas del pueblo (modelos/pueblo.bin).

    pip install bpy numpy
    git clone --depth 1 https://github.com/makehumancommunity/mpfb2   (cuerpo base, CC0)
    python herramientas/armar_pueblo.py <carpeta mpfb2> modelos/pueblo.bin

El formato es el de modelos/tropa.bin. CUALES=vecina,vaca rehace solo esos y toma el resto de GUARDA=carpeta.
"""
import sys, os, subprocess, pickle, struct, json, zlib, tempfile
from concurrent.futures import ThreadPoolExecutor
import numpy as np

MPFB, SALIDA = sys.argv[1], sys.argv[2]
AQUI = os.path.dirname(os.path.abspath(__file__))
GENTE = {
    "vecino": "camisa,piernas_v,manos_v,chaleco,faja_v,panuelo",
    "viejo": "cabeza_viejo",
    "vecina": "cabeza_m0,blusa,piernas_m,manos_m,corpino,faja_m,pollera,delantal,rebozo,rebozo_cabeza,trenza,trenzas,rodete",
    "vecina2": "cabeza_m1",
    "vieja": "cabeza_m2",
}
ANIMALES = ["vaca", "buey", "mula", "llama"]
CUALES = os.environ.get("CUALES", "").split(",") if os.environ.get("CUALES") else None
GUARDA = os.environ.get("GUARDA") or tempfile.mkdtemp()


def hacer(q):
    sal = os.path.join(GUARDA, q + ".pkl")
    if CUALES and q not in CUALES and os.path.exists(sal):
        return pickle.load(open(sal, "rb"))
    if os.path.exists(sal):
        os.remove(sal)
    if q in GENTE:
        guion = [os.path.join(AQUI, "muestra", "soldado.py"), MPFB, sal, q, GENTE[q]]
    elif q in ANIMALES:
        guion = [os.path.join(AQUI, "muestra", "animales.py"), sal, q]
    else:
        guion = [os.path.join(AQUI, "muestra", q + ".py"), sal]
    r = subprocess.run([sys.executable] + guion, capture_output=True, text=True)
    print(q, *[l for l in (r.stdout + r.stderr).splitlines() if l.startswith("partes:")])
    if not os.path.exists(sal):
        sys.exit(q + "\n" + r.stderr[-3000:])
    return pickle.load(open(sal, "rb"))


partes = {}
with ThreadPoolExecutor(4) as ex:
    for d in ex.map(hacer, [q for q in list(GENTE) + ANIMALES + ["cosas"]]):
        partes.update(d)

partes = {k: x for k, x in partes.items() if not k[0].endswith("_fino")}  # nadie del pueblo tiene primeros planos tan cerca
for (nombre, lejos), (v, n, c, d, i) in partes.items():  # la piel del pecho, que va debajo de la ropa
    if nombre.startswith("cabeza") and not lejos:
        i[:] = [x for t in range(0, len(i), 3) if not all(v[y][1] < .80 for y in i[t:t + 3]) for x in i[t:t + 3]]

indice, cuerpo = [], bytearray()
for (nombre, lejos), (v, n, c, d, i) in sorted(partes.items()):
    indice.append({"n": nombre, "lejos": lejos, "v": len(v), "i": len(i), "desde": len(cuerpo)})
    for a in (np.array(v, "<f4"), np.array(n, "<f4"), np.array(c, "<f4"), np.array(d, "<f4")):
        cuerpo += a.tobytes()
    cuerpo += np.array(i, "<i4").tobytes()
cab = json.dumps(indice).encode()
with open(SALIDA, "wb") as f:
    f.write(struct.pack("<II", len(cab), len(cuerpo)) + cab + zlib.compress(bytes(cuerpo), 9))
print("escrito", SALIDA, os.path.getsize(SALIDA) // 1024, "KB", {n: len(p[4]) // 3 for (n, l), p in partes.items() if not l})
