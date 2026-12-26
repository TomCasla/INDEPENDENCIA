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
    "patriota": "cabeza_0,torso,piernas,manos,correaje,cinturon,faldon,charreteras,morrion,mochila,cartuchera,vaina,cantimplora",
    "realista": "cabeza_1",
    "artillero": "cabeza_2",
    "miliciano": "cabeza_3,poncho,chiripa,sombrero",
    "tambor": "cabeza_4",
    "belgrano": "cabeza_belgrano,bicornio,faja,flecos",
    "guemes": "cabeza_guemes,sombrero_alzado",
    "jefe_realista": "cabeza_jefe",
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
