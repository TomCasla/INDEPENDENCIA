"""Mide, cuadro por cuadro, si el arma se mete en el cuerpo, si los pies bajan del piso y si las manos agarran bien.

    godot --headless --path . --script herramientas/sacar_huesos.gd -- huesos.bin
    python herramientas/revisar_choques.py huesos.bin [tipo] [pose]
Pide numpy y scipy. Las medidas están en las del modelo: 0,01 es un centímetro y medio.
"""
import sys, json
import numpy as np
from scipy.spatial import cKDTree

ARMA, BAQUETA, MANOS = 13, 15, (32, 33, 34, 35)
NOMBRES = "pelvis torso cabeza brazo_d ante_d brazo_i ante_i muslo_d pierna_d muslo_i pierna_i pie_d pie_i arma gorro baqueta lomo cuello testa".split() + ["pata"] * 12 + ["cola"] + ["mano_d", "mano_i", "dedos_d", "dedos_i", "rienda"]
f = open(sys.argv[1], "rb")
while True:
    l = f.readline()
    if not l:
        break
    c = json.loads(l)
    v = np.frombuffer(f.read(c["v"] * 12), "<f4").reshape(-1, 3)
    h = np.frombuffer(f.read(c["v"] * 16), "<f4").reshape(-1, 4)
    t = np.frombuffer(f.read(c["i"] * 4), "<i4").reshape(-1, 3)
    M = np.frombuffer(f.read(len(c["pasos"]) * c["huesos"] * 48), "<f4").reshape(len(c["pasos"]), c["huesos"], 3, 4)
    if len(sys.argv) > 2 and c["tipo"] != sys.argv[2]:
        continue
    h1, h2, w = h[:, 0].astype(int), h[:, 1].astype(int), h[:, 2:3]
    v4 = np.c_[v, np.ones(len(v))]
    arma = np.unique(t[(h1[t] == ARMA).all(1)])
    cuerpo = t[~np.isin(h1[t], (ARMA, BAQUETA) + MANOS + (36,)).any(1)]
    peor = {}
    for (pose, k), m in zip(c["pasos"], M):
        if len(sys.argv) > 3 and pose != sys.argv[3]:
            continue
        p = np.einsum("nij,nj->ni", m[h1], v4) * (1 - w) + np.einsum("nij,nj->ni", m[h2], v4) * w
        r = peor.setdefault(pose, {"piso": (0, 0, ""), "arma": (0, 0, "")})
        b = p[:, 1].argmin()
        if p[b, 1] < r["piso"][0]:
            r["piso"] = (p[b, 1], k, NOMBRES[h1[b]])
        g = p[arma]
        if not len(g) or np.ptp(g, axis=0).max() < .05:  # sin arma en la mano
            continue
        A, B, C = p[cuerpo[:, 0]], p[cuerpo[:, 1]], p[cuerpo[:, 2]]
        N = np.cross(C - A, B - A)
        largo = np.linalg.norm(N, axis=1) + 1e-12
        N /= largo[:, None]
        cen = (A + B + C) / 3
        ok = largo > 1e-8
        d, j = cKDTree(cen[ok]).query(g, k=6)
        # adentro: del lado de atrás de casi todas las caras vecinas
        s = ((g[:, None] - cen[ok][j]) * N[ok][j]).sum(2)
        hondo = np.where((s < 0).all(1) & (d[:, 0] < .06), -s.max(1), 0)
        x = hondo.argmax()
        if hondo[x] > r["arma"][0]:
            r["arma"] = (hondo[x], k, NOMBRES[h1[cuerpo[ok][j[x, 0], 0]]])
    print("==", c["tipo"])
    for pose, r in peor.items():
        x, y = r["piso"], r["arma"]
        malo = " <--" if x[0] < -.012 or y[0] > .016 else ""
        if malo or len(sys.argv) > 3:
            print("%-14s piso %.3f (%.2f %s)   arma %.3f (%.2f %s)%s" % (pose, x[0], x[1], x[2], y[0], y[1], y[2], malo))
