"""Compone los dos toques del final de la batalla: victoria (clarines y redoblante) y derrota (trompa y timbal). Obra propia.
Uso: python3 herramientas/armar_toques.py sonidos. Necesita lo mismo que armar_musica.py."""
import subprocess
import sys
import tempfile

import mido

from armar_musica import BANCO, HZ, Pista, T, redoble, golpe


def grabar(pistas, ppm, dura, salida):
    m = mido.MidiFile(ticks_per_beat=T)
    ini = mido.MidiTrack([mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(ppm))])
    m.tracks += [ini] + [p.pista() for p in pistas]
    with tempfile.TemporaryDirectory() as d:
        m.save(f"{d}/a.mid")
        subprocess.run(["fluidsynth", "-ni", "-g", "0.8", "-r", str(HZ), "-F", f"{d}/a.wav", BANCO, f"{d}/a.mid"], check=True, stdout=subprocess.DEVNULL)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"{d}/a.wav", "-t", str(dura), "-af", f"loudnorm=I=-15:TP=-1.5,afade=t=out:st={dura - 1.2}:d=1.2", "-ar", str(HZ), "-c:a", "libvorbis", "-q:a", "4", salida], check=True)


def victoria(salida):
    caja, bombo, timbal = Pista(48, 9, 118), Pista(48, 9, 120), Pista(47, 0, 112)
    redoble(caja, 0, .95, 40, 112)
    frase = [(1, 62, .3), (1.5, 62, .2), (1.75, 62, .2), (2, 69, .9), (3, 66, .45), (3.5, 69, .45), (4, 74, 3.4)]
    metales = [Pista(56, 1, 112, 50), Pista(56, 2, 98, 78), Pista(57, 3, 100, 60)]
    for t, n, d in frase:
        metales[0].nota(t, n, d, 112)
        metales[1].nota(t, n - (5 if n in (69, 74) else 4 if n == 66 else 5), d, 98)
        metales[2].nota(t, n - 12, d, 100)
        golpe(caja, t, 104, t == int(t))
    for n in (50, 57, 62, 66):
        metales[2].nota(4, n, 3.4, 96)
    redoble(caja, 4, 2.4, 96, 50)
    for t in (1, 2, 3, 4):
        bombo.nota(t, 36, 1, 108); timbal.nota(t, 38 if t != 3 else 45, .9, 106)
    bombo.nota(4, 49, 4, 104)
    grabar([caja, bombo, timbal] + metales, 112, 5.2, salida)


def derrota(salida):
    trompa, bajo, timbal, caja = Pista(60, 1, 112), Pista(48, 2, 90), Pista(47, 0, 104), Pista(48, 9, 100)
    for t, n, d in [(0, 62, 1.4), (1.5, 60, .5), (2, 57, 1.9), (4, 58, 1.4), (5.5, 57, .5), (6, 50, 3)]:
        trompa.nota(t, n, d, 86)
    for t, ns, d in [(0, (38, 50, 53, 57), 4), (4, (34, 46, 50, 53), 2), (6, (38, 45, 50, 53), 3.2)]:
        for n in ns:
            bajo.nota(t, n, d, 64)
    for t in (0, 2, 4, 6):
        timbal.nota(t, 38, 1.5, 78); timbal.nota(t + .4, 38, 1, 50)
    redoble(caja, 6, 2, 46, 14)
    grabar([trompa, bajo, timbal, caja], 76, 7.4, salida)


if __name__ == "__main__":
    victoria(sys.argv[1] + "/victoria.ogg")
    derrota(sys.argv[1] + "/derrota.ogg")
