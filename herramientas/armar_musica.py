"""Compone y arma la música de combate del juego: marcha en re menor con redoblantes. Obra propia.
Uso: python3 armar_musica.py <salida.ogg>. Necesita mido, numpy, ffmpeg, fluidsynth y el banco FluidR3_GM.sf2 (licencia MIT)."""
import random
import subprocess
import sys
import tempfile

import mido
import numpy as np

BANCO = "/usr/share/sounds/sf2/FluidR3_GM.sf2"
HZ = 44100
PPM = 106            # negras por minuto
T = 480              # tics por negra
COMPASES = 72
azar = random.Random(1816)

# Partes: comienzo de cada una, en compases
INTRO, TEMA, TEMA2, TENSION, FINAL, SALIDA = 0, 8, 24, 40, 48, 64
RE, SOL, SIB, FA, LA, DO = "Dm", "Gm", "Bb", "F", "A", "C"
ACORDES = {"Dm": (38, 3, 7), "Gm": (43, 3, 7), "Bb": (34, 4, 7), "F": (41, 4, 7), "A": (33, 4, 7), "C": (36, 4, 7)}
VUELTA = [RE, RE, SIB, LA, RE, SOL, LA, RE, SIB, FA, SOL, LA, RE, SIB, LA, RE]
ARMONIA = [RE]*4 + [RE, SIB, SOL, LA] + VUELTA + VUELTA + [RE, RE, SIB, SIB, SOL, SOL, LA, LA] + VUELTA + [RE, SIB, SOL, LA, RE, RE, LA, LA]
# Melodía de 16 compases: (nota, tiempos)
MELODIA = [(62,1.5),(62,.5),(69,2), (67,1),(65,1),(64,1.5),(62,.5), (65,1.5),(67,.5),(65,1),(62,1), (64,3),(57,1),
           (62,1.5),(62,.5),(69,2), (70,1.5),(69,.5),(67,1),(70,1), (69,1.5),(67,.5),(64,1),(61,1), (62,4),
           (74,3),(72,1), (72,1.5),(70,.5),(69,2), (70,1.5),(69,.5),(67,1),(62,1), (64,2),(69,2),
           (74,1.5),(72,.5),(69,2), (70,1.5),(69,.5),(65,1),(67,1), (69,1.5),(70,.5),(69,.5),(67,.5),(64,.5),(61,.5), (62,4)]
assert sum(d for _, d in MELODIA) == 64 and len(ARMONIA) == COMPASES


class Pista:
    def __init__(self, programa, canal, vol, paneo=64):
        self.canal, self.ev = canal, []
        self.ini = [mido.Message("program_change", channel=canal, program=programa),
                    mido.Message("control_change", channel=canal, control=7, value=vol),
                    mido.Message("control_change", channel=canal, control=10, value=paneo)]

    def nota(self, t, n, dur, v, suelto=6):
        t = max(0, t * T + azar.uniform(-suelto, suelto))
        v = int(max(1, min(127, v + azar.uniform(-4, 4))))
        self.ev += [(t, 1, n, v), (t + max(20, dur * T), 0, n, 0)]

    def pista(self):
        p, antes = mido.MidiTrack(self.ini), 0
        for t, on, n, v in sorted(self.ev):
            p.append(mido.Message("note_on" if on else "note_off", channel=self.canal, note=n, velocity=v, time=int(t) - antes))
            antes = int(t)
        return p


def redoble(p, t, dur, v0, v1, n=38):
    """Golpes seguidos, alternando manos, de v0 a v1."""
    k = int(dur * 10)
    for i in range(k):
        f = i / max(1, k - 1)
        p.nota(t + dur * i / k, n, .08, (v0 + (v1 - v0) * f) * (1 if i % 2 == 0 else .84), 2)


def golpe(p, t, v, mordente=False):
    if mordente:
        p.nota(t - .05, 38, .05, v * .5, 1)
    p.nota(t, 38, .1, v, 3)


def redoblantes():
    p = Pista(48, 9, 118)
    marcha = [("X..xX.xxX..xx.xx"), ("X..xX.xxX.xxX..."), ("X.xxx.xxX..xx.xx")]
    for c in range(COMPASES):
        t = c * 4
        fuerza = 1.0
        if c < 4:
            fuerza = .62 + .07 * c
        elif TENSION <= c < FINAL:
            fuerza = .55 + .05 * (c - TENSION)
        elif c >= FINAL and c < SALIDA:
            fuerza = 1.08
        elif c >= SALIDA + 4:
            fuerza = .75
        ultimo = c % 4 == 3
        if c in (TEMA - 1, FINAL - 1):            # gran redoble que lleva a la parte siguiente
            redoble(p, t, 3.9, 38, 122)
            continue
        if TENSION <= c < FINAL and c % 2:        # suspenso: redoble que crece y corta en seco
            redoble(p, t, 3, 26, 50 + 7 * (c - TENSION))
            golpe(p, t + 3, 96 * fuerza + 12, True)
            continue
        dibujo = marcha[1 if ultimo else (2 if c % 4 == 2 else 0)]
        for i, g in enumerate(dibujo):
            if g != ".":
                golpe(p, t + i / 4, (108 if g == "X" else 62) * fuerza, g == "X" and i % 8 == 0)
        if ultimo:
            redoble(p, t + 3, .92, 52 * fuerza, 100 * fuerza)
        elif c % 2:
            redoble(p, t + 1, .45, 50 * fuerza, 74 * fuerza)
    return p


def bombo():
    p = Pista(48, 9, 120)
    for c in range(COMPASES):
        t, v = c * 4, 84 if c < 4 or TENSION <= c < FINAL else 104
        p.nota(t, 36, 1, v)
        if not TENSION <= c < FINAL:
            p.nota(t + 2, 36, 1, v - 14)
            if c % 4 == 3:
                p.nota(t + 3.5, 36, .5, v - 20)
        if c in (TEMA, TEMA2, TEMA2 + 8, FINAL, FINAL + 8, SALIDA):
            p.nota(t, 49, 4, 92)
    return p


def timbales():
    p = Pista(47, 0, 112, 58)
    for c, a in enumerate(ARMONIA):
        r = ACORDES[a][0]; r += 12 if r < 38 else 0
        t = c * 4
        if TENSION <= c < FINAL:
            for i in range(8 if c % 2 == 0 else 16):
                d = 4 / (8 if c % 2 == 0 else 16)
                p.nota(t + i * d, r, d, 44 + (c - TENSION) * 7 + (10 if i % 4 == 0 else 0))
        else:
            for x, v in ((0, 104), (1.5, 74), (2, 92), (3, 80), (3.5, 86)) if c >= 4 else ((0, 86), (2, 70)):
                p.nota(t + x, r, .5, v)
    return p


def cuerdas_graves(prog, canal, vol, pan, octava):
    """Motivo insistente de violonchelos y contrabajos, corto y marcado."""
    p = Pista(prog, canal, vol, pan)
    for c, a in enumerate(ARMONIA):
        r, ter, qui = ACORDES[a]
        r += octava; t = c * 4
        if c < 4:
            p.nota(t, r, 3.8, 66 + 5 * c)
            continue
        if TENSION <= c < FINAL:
            for i in range(16):
                p.nota(t + i / 4, r + (1 if i % 8 == 6 and a != LA else 0), .17, 56 + 5 * (c - TENSION) + (18 if i % 4 == 0 else 0))
            continue
        for i, x in enumerate((0, .5, .75, 1, 1.5, 2, 2.5, 2.75, 3, 3.5)):
            n = r + (0, 0, 0, ter, 0, qui, 0, 0, ter, 0)[i]
            p.nota(t + x, n, .3 if x % 1 == 0 else .18, 100 if x % 2 == 0 else 78)
    return p


def colchon():
    p = Pista(48, 3, 84, 74)
    for c, a in enumerate(ARMONIA):
        r, ter, qui = ACORDES[a]
        if c < 4 or TENSION <= c < TENSION + 2:
            continue
        r += 12 if r >= 38 else 24
        v = 60 if c < TEMA2 else 74
        if TENSION <= c < FINAL:
            v = 48 + 6 * (c - TENSION)
        for n in (r, r + ter, r + qui) + ((r + 12,) if c >= TEMA2 else ()):
            p.nota(c * 4, n + (12 if c >= FINAL and c < SALIDA else 0), 3.95, v)
    return p


def melodia(prog, canal, vol, pan, desde, octava, fuerza, largo=.9):
    p = Pista(prog, canal, vol, pan)
    for c0 in desde:
        t = c0 * 4
        for n, d in MELODIA:
            p.nota(t, n + octava, d * largo, fuerza + (10 if t % 4 == 0 else 0))
            t += d
    return p


def metales_graves():
    p = Pista(57, 7, 96, 50)
    for c, a in enumerate(ARMONIA):
        if c < 4 or (TEMA <= c < TEMA + 8):
            continue
        r, ter, qui = ACORDES[a]; r += 12 if r < 41 else 0
        if TENSION <= c < FINAL:
            if c % 2:
                p.nota(c * 4 + 3, r, .8, 80 + 4 * (c - TENSION)); p.nota(c * 4 + 3, r + qui, .8, 76 + 4 * (c - TENSION))
            continue
        for x, d in ((0, 1.2), (1.5, .4), (2, 1.6)):
            for n in (r, r + qui):
                p.nota(c * 4 + x, n, d, 84 if c < FINAL else 98)
    return p


def clarines():
    """Toques militares que contestan al final de cada frase."""
    p = Pista(56, 8, 88, 82)
    toque = ((0, 69, .22), (.25, 69, .12), (.5, 69, .4), (1, 74, .4), (1.5, 69, .4), (2, 77, 1.6))
    en_la = ((0, 69, .22), (.25, 69, .12), (.5, 69, .4), (1, 73, .4), (1.5, 69, .4), (2, 76, 1.6))
    for c in (7, TEMA + 15, TEMA2 + 15, FINAL + 7, FINAL + 15, SALIDA + 4):
        for x, n, d in toque if ARMONIA[c] != LA else en_la:
            p.nota(c * 4 + x, n, d, 84)
    for c in (TEMA2 + 3, TEMA2 + 11, FINAL + 3, FINAL + 11):
        for x, n, d in en_la:
            p.nota(c * 4 + x, n, d, 80)
    return p


def tocar(pistas, sala):
    m = mido.MidiFile(ticks_per_beat=T)
    m.tracks.append(mido.MidiTrack([mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(PPM))]))
    m.tracks += [p.pista() for p in pistas]
    with tempfile.TemporaryDirectory() as d:
        m.save(f"{d}/m.mid")
        subprocess.run(["fluidsynth", "-niq", "-g", ".5", "-r", str(HZ), "-R", "1", "-C", "0", "-o", f"synth.reverb.room-size={sala}",
                        "-o", "synth.reverb.level=.7", "-o", "synth.reverb.damp=.3", "-o", "synth.polyphony=1024",
                        "-T", "raw", "-O", "s16", "-F", f"{d}/m.raw", BANCO, f"{d}/m.mid"], check=True)
        y = np.fromfile(f"{d}/m.raw", "<i2").reshape(-1, 2).astype(float) / 32768
    # La cola del final se suma al principio, para que la vuelta no se note
    n = int(COMPASES * 4 * 60 / PPM * HZ)
    y = np.pad(y, ((0, max(0, n - len(y))), (0, 0)))
    r = y[:n].copy(); cola = y[n:2 * n]; r[:len(cola)] += cola
    return r


if __name__ == "__main__":
    capas = {
        "redoblantes": (tocar([redoblantes()], .55), .125),
        "bombo": (tocar([bombo()], .7), .085),
        "orquesta": (tocar([timbales(), cuerdas_graves(48, 1, 108, 44, 0), cuerdas_graves(43, 2, 100, 80, 0), cuerdas_graves(42, 4, 104, 50, 12), colchon(),
                            melodia(60, 5, 112, 46, (TEMA, TEMA2, FINAL), 0, 92), melodia(57, 6, 92, 72, (TEMA2, FINAL), -12, 88),
                            melodia(56, 10, 84, 78, (FINAL,), 0, 88), melodia(48, 11, 92, 60, (FINAL,), 12, 86, .97),
                            metales_graves(), clarines()], .75), .15),
    }
    y = 0
    for nombre, (x, nivel) in capas.items():
        eficaz = np.sqrt((x ** 2).mean())
        print(nombre, "pico", round(np.abs(x).max(), 2), "eficaz", round(eficaz, 3))
        y = y + x * nivel / eficaz
    y = np.tanh(y * .55) * .82             # mismo volumen que la música del menú, sin picos
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(HZ), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", sys.argv[1]], input=y.astype("<f4").tobytes(), check=True)
