"""Arma modelos/ciudad.bin: casas y edificios de cada región, y lo que hay en la calle.

    pip install bpy numpy
    python herramientas/armar_ciudad.py modelos/ciudad.bin

El formato es el de modelos/tropa.bin, sin huesos. Las formas están en herramientas/muestra/ciudad.py.
"""
import sys, os, subprocess, pickle, struct, json, zlib, tempfile
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sal = os.path.join(tempfile.mkdtemp(), "ciudad.pkl")
subprocess.run([sys.executable, os.path.join(AQUI, "muestra", "ciudad.py"), sal], check=True)
partes = pickle.load(open(sal, "rb"))
indice, cuerpo = [], bytearray()
for (nombre, lejos), (v, n, c, d, i) in sorted(partes.items()):
    indice.append({"n": nombre, "lejos": lejos, "v": len(v), "i": len(i), "desde": len(cuerpo)})
    for a in (v, n, c):
        cuerpo += np.array(a, "<f4").tobytes()
    cuerpo += np.array(i, "<i4").tobytes()
cab = json.dumps(indice).encode()
with open(sys.argv[1], "wb") as f:
    f.write(struct.pack("<II", len(cab), len(cuerpo)) + cab + zlib.compress(bytes(cuerpo), 9))
print("escrito", sys.argv[1], os.path.getsize(sys.argv[1]) // 1024, "KB")
