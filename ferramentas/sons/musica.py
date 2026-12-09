"""As músicas do New Begins, compostas e tocadas por código.

Uso: python3 musica.py <pasta_de_saida> [faixas...]

Instrumentos sintetizados (harpa, piano, sino, flauta, cordas, pad, coro,
metais, baixo, tambores) e um compositor pequeno: escala/modo, acordes por
grau, motivos que se repetem e variam (frases A A' B A''). Cada faixa tem o
clima de um momento do jogo. As de combate dão a volta sem emenda.
"""
import os
import sys

import numpy as np

import sintese as S

TAXA = S.TAXA

MODOS = {
    "maior": [0, 2, 4, 5, 7, 9, 11],
    "menor": [0, 2, 3, 5, 7, 8, 10],
    "dorico": [0, 2, 3, 5, 7, 9, 10],
    "lidio": [0, 2, 4, 6, 7, 9, 11],
    "mixolidio": [0, 2, 4, 5, 7, 9, 10],
    "frigio": [0, 1, 3, 5, 7, 8, 10],
    "menor_harm": [0, 2, 3, 5, 7, 8, 11],
}


# ================================================================== instrumentos

def _t(seg):
    return np.arange(S.amostras(seg)) / TAXA


def _solta(x, dur, r):
    """Envelope de soltura a partir de `dur` segundos (a nota acaba)."""
    n = len(x)
    i = min(n, S.amostras(dur))
    e = np.ones(n)
    nr = S.amostras(r)
    fim = min(n, i + nr)
    e[i:fim] = np.linspace(1, 0, nr)[: fim - i]
    e[fim:] = 0
    return x * e


def harpa(n, dur, vel=1.0):
    f = S.nota(n)
    s = S.corda_rapida(f, dur + 2.0, brilho=0.35 + 0.3 * vel, abafa=0.9992 if f < 400 else 0.998)
    s = S.passa_baixa(s, 5000)
    return _solta(s, dur + 1.6, 0.4) * vel * 0.6


def piano(n, dur, vel=1.0):
    f = S.nota(n)
    seg = dur + 2.5
    t = _t(seg)
    s = np.zeros_like(t)
    for k in range(1, 9):
        fk = f * k * np.sqrt(1 + 0.0004 * k * k)
        if fk > TAXA / 2.3:
            break
        s += np.sin(2 * np.pi * fk * t) * np.exp(-t * (0.5 + 0.45 * k) * (f / 300) ** 0.3) / k ** (1.6 - 0.5 * vel)
    martelo = S.passa_banda(S.branco(0.03), 1000, 5000) * S.env_exp(0.03, 0.006) * 0.15
    s[: len(martelo)] += martelo
    s *= np.clip(t / 0.003, 0, 1)
    return _solta(s, dur + 0.15, 0.35) * vel * 0.35


def sino(n, dur, vel=1.0):
    f = S.nota(n)
    seg = dur + 3.0
    s = S.fm(f, 3.5, 1.8 * vel, seg, 0.5) * S.env_exp(seg, 1.4, 0.002)
    s += S.seno(f * 2.76, seg) * S.env_exp(seg, 0.6) * 0.15
    s += S.seno(f * 5.4, seg) * S.env_exp(seg, 0.25) * 0.06
    return s * vel * 0.28


def kalimba(n, dur, vel=1.0):
    f = S.nota(n)
    seg = dur + 1.5
    s = S.fm(f, 7.0, 1.2, seg, 0.03) * S.env_exp(seg, 0.55, 0.001)
    s += S.seno(f * 5.9, seg) * S.env_exp(seg, 0.08) * 0.25
    return s * vel * 0.35


def flauta(n, dur, vel=1.0):
    f0 = S.nota(n)
    seg = dur + 0.4
    t = _t(seg)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.3) / 0.4, 0, 1)
    f = f0 * vib
    fase = np.cumsum(f) / TAXA
    s = np.sin(2 * np.pi * fase) + 0.18 * np.sin(4 * np.pi * fase) + 0.05 * np.sin(6 * np.pi * fase)
    sopro = S.passa_banda(S.branco(seg), f0 * 0.8, min(f0 * 4, 12000)) * 0.12
    s = (s + sopro) * S.adsr(seg, 0.07, 0.1, 0.85, 0.3)
    return s * vel * 0.32


def cordas(n, dur, vel=1.0, ataque=0.25):
    f0 = S.nota(n)
    seg = dur + 0.8
    t = _t(seg)
    s = np.zeros_like(t)
    for desv in (-0.0035, 0.0, 0.0041):
        vib = 1 + 0.004 * np.sin(2 * np.pi * (5.0 + desv * 300) * t + desv * 900)
        fase = np.cumsum(f0 * (1 + desv) * vib) / TAXA
        s += 2 * (fase % 1.0) - 1
    s = S.passa_baixa(s, min(1800 + f0 * 3, 7000))
    s = S.passa_alta(s, 80)
    return s * S.adsr(seg, ataque, 0.2, 0.8, 0.6) * vel * 0.13


def pad(notas, dur, vel=1.0, brilho=900):
    seg = dur + 2.5
    t = _t(seg)
    s = np.zeros_like(t)
    for n in notas:
        f0 = S.nota(n)
        for desv in (-0.005, 0.005):
            fase = np.cumsum(f0 * (1 + desv) * np.ones_like(t)) / TAXA
            s += 2 * (fase % 1.0) - 1
    lfo = brilho * (1 + 0.35 * np.sin(2 * np.pi * 0.08 * t))
    s = S.filtro_variavel(s, lfo, "low", 1024)
    return s * S.adsr(seg, 1.6, 0.6, 0.8, 2.4) * vel * 0.07


def baixo(n, dur, vel=1.0):
    f = S.nota(n)
    seg = dur + 0.4
    s = S.seno(f, seg) + S.passa_baixa(S.serra(f, seg, 8), 500) * 0.4
    return s * S.adsr(seg, 0.01, 0.25, 0.7, 0.25) * vel * 0.35


def coro(n, dur, vel=1.0, vogal="a"):
    formantes = {"a": [(750, 1.0, 6), (1150, 0.5, 7), (2700, 0.18, 9)],
                 "o": [(500, 1.0, 6), (850, 0.5, 7), (2500, 0.1, 9)],
                 "u": [(330, 1.0, 6), (700, 0.35, 7), (2400, 0.08, 9)]}[vogal]
    f0 = S.nota(n)
    seg = dur + 1.5
    t = _t(seg)
    s = np.zeros_like(t)
    for k, desv in enumerate((-0.004, 0.0, 0.005)):
        vib = 1 + 0.007 * np.sin(2 * np.pi * (4.6 + k * 0.4) * t + k)
        fase = np.cumsum(f0 * (1 + desv) * vib) / TAXA
        pulso = 2 * (fase % 1.0) - 1
        pulso = pulso - np.roll(pulso, 1)
        v = np.zeros_like(t)
        for fr, g, q in formantes:
            v += S.ressonante(pulso, fr, q) * g
        s += v
    s += S.passa_banda(S.branco(seg), 600, 3000) * 0.02
    return S.passa_baixa(s, 5000) * S.adsr(seg, 0.6, 0.3, 0.85, 1.2) * vel * 0.25


def metal(n, dur, vel=1.0):
    """Metais (trompa/trombone): serra com o filtro abrindo no ataque."""
    f0 = S.nota(n)
    seg = dur + 0.5
    t = _t(seg)
    fase = np.cumsum(f0 * (1 + 0.003 * np.sin(2 * np.pi * 5 * t))) / TAXA
    s = 2 * (fase % 1.0) - 1
    abre = 300 + (1500 + 2000 * vel) * np.clip(t / 0.09, 0, 1) * (0.7 + 0.3 * np.exp(-t / 0.4))
    s = S.filtro_variavel(s, abre, "low", 256)
    return s * S.adsr(seg, 0.04, 0.2, 0.75, 0.3) * vel * 0.3


# percussão --------------------------------------------------------

def taiko(vel=1.0, grave=1.0):
    seg = 1.2
    t = _t(seg)
    f = 60 * grave * (1 + 1.2 * np.exp(-t / 0.03))
    s = np.sin(2 * np.pi * np.cumsum(f) / TAXA) * np.exp(-t / 0.35)
    s += S.passa_baixa(S.branco(seg), 900) * np.exp(-t / 0.05) * 0.6
    s += S.passa_banda(S.branco(seg), 150, 600) * np.exp(-t / 0.15) * 0.4
    return S.saturar(s, 1.4) * vel * 0.8


def tom(grave=1.0, vel=1.0):
    seg = 0.6
    t = _t(seg)
    f = 120 * grave * (1 + 0.6 * np.exp(-t / 0.02))
    s = np.sin(2 * np.pi * np.cumsum(f) / TAXA) * np.exp(-t / 0.18)
    s += S.passa_banda(S.branco(seg), 200, 1500) * np.exp(-t / 0.03) * 0.5
    return s * vel * 0.5


def caixa(vel=1.0):
    seg = 0.35
    t = _t(seg)
    s = np.sin(2 * np.pi * 190 * t) * np.exp(-t / 0.05) * 0.5
    s += S.passa_alta(S.branco(seg), 1500) * np.exp(-t / 0.08)
    return s * vel * 0.35


def chocalho(vel=1.0):
    seg = 0.12
    s = S.passa_alta(S.branco(seg), 5000) * S.adsr(seg, 0.01, 0.03, 0.4, 0.06)
    return s * vel * 0.15


def prato(vel=1.0, crescer=False, seg=2.5):
    t = _t(seg)
    s = S.passa_alta(S.branco(seg), 4000) + S.passa_banda(S.branco(seg), 2000, 6000) * 0.5
    if crescer:
        s *= (t / seg) ** 3
    else:
        s *= np.exp(-t / 0.8)
    return s * vel * 0.18


# ================================================================== o compositor

class Faixa:
    def __init__(self, bpm, compassos, tempos=4, sala=2.6, umido=0.28):
        self.bpm = bpm
        self.batida = 60.0 / bpm
        self.tempos = tempos
        self.dur = compassos * tempos * self.batida
        n = S.amostras(self.dur + 8.0)
        self.seco = np.zeros((n, 2))
        self.envio = np.zeros((n, 2))  # vai para o reverb
        self.sala = sala
        self.umido = umido

    def b(self, compasso, tempo=0.0):
        """Segundos do começo até o compasso/tempo."""
        return (compasso * self.tempos + tempo) * self.batida

    def tocar(self, som, quando, pan=0.0, ganho=1.0, rev=0.3):
        s = S.estereo(np.asarray(som), pan)
        i = S.amostras(quando)
        if i >= len(self.seco):
            return
        fim = min(len(self.seco), i + len(s))
        self.seco[i:fim] += s[: fim - i] * ganho
        self.envio[i:fim] += s[: fim - i] * ganho * rev

    def nota(self, instr, n, compasso, tempo, batidas, vel=1.0, pan=0.0, rev=0.3, **kw):
        dur = batidas * self.batida
        humano = S.rng.uniform(-0.008, 0.008)
        self.tocar(instr(n, dur, vel, **kw), self.b(compasso, tempo) + humano, pan, 1.0, rev)

    def acabar(self, laco=False, fade=4.0):
        mol = S.reverb(self.envio, self.sala, 1.0, 5000)
        mix = self.seco.copy()
        mix[: len(mol)] += mol[: len(mix)] * 0.9
        if laco:
            # o rabo do reverb que passa do fim volta para o começo: dá a volta sem emenda
            corte = S.amostras(self.dur)
            rabo = mix[corte:]
            mix = mix[:corte].copy()
            mix[: len(rabo)] += rabo
        else:
            mix = mix[: S.amostras(self.dur + 6.0)]
            n = S.amostras(fade)
            mix[-n:] *= np.linspace(1, 0, n)[:, None] ** 1.5
        mix = S.passa_alta(mix, 30)
        mix = S.compressor(mix, 0.45, 2.5)
        return S.normalizar(mix, 0.85)


def escala(raiz, modo):
    iv = MODOS[modo]
    return lambda grau: raiz + iv[grau % 7] + 12 * (grau // 7)


def acorde(esc, grau, notas=3, abrir=False):
    """Tríade/tétrade pelo grau da escala."""
    out = [esc(grau + 2 * k) for k in range(notas)]
    if abrir:
        out = [out[0] - 12] + out[1:]
    return out


def motivo(semente, compassos=2, densidade=0.5):
    """Um motivo: lista de (tempo, batidas, passo_na_escala relativo)."""
    rnd = np.random.default_rng(semente)
    ritmos = [[1, 1, 1, 1], [1.5, 0.5, 1, 1], [2, 1, 1], [1, 0.5, 0.5, 2], [0.5, 0.5, 1, 2], [3, 1], [1, 1, 2], [2, 2]]
    out = []
    pos = 0.0
    passo = 0
    for c in range(compassos):
        r = ritmos[rnd.integers(len(ritmos))] if rnd.random() < 0.5 + densidade * 0.5 else [4]
        for d in r:
            if rnd.random() < 0.12 and out:
                pos += d  # pausa
                continue
            passo += int(rnd.choice([-2, -1, -1, 0, 1, 1, 2, 3, -3]))
            passo = int(np.clip(passo, -4, 7))
            out.append((pos, d, passo))
            pos += d
    # fecha na nota do acorde
    if out:
        p, d, _ = out[-1]
        out[-1] = (p, d, 0 if rnd.random() < 0.6 else 2)
    return out


def tocar_motivo(fx, instr, mot, esc, grau_base, compasso, vel=0.8, pan=0.0, rev=0.35, oitava=0, var=0, **kw):
    for pos, d, passo in mot:
        p = passo + (var if pos >= 4 else 0)
        n = esc(grau_base + p) + 12 * oitava
        cmp = compasso + int(pos // fx.tempos)
        tmp = pos % fx.tempos
        fx.nota(instr, n, cmp, tmp, d * 0.95, vel * S.rng.uniform(0.85, 1.05), pan, rev, **kw)


# ================================================================== as faixas

def amanhecer():
    """Calma, clara: harpa em arpejo, pad, flauta cantando. Ré dórico."""
    S.semente(11)
    fx = Faixa(78, 64, sala=3.0)
    esc = escala(62, "dorico")
    prog = [0, 6, 2, 3, 0, 4, 5, 3]  # i VII III IV i v vi IV (dórico)
    A = motivo(101, 2, 0.4)
    B = motivo(102, 2, 0.6)
    for c in range(64):
        g = prog[(c // 2) % len(prog)]
        ac = acorde(esc, g, 3)
        if c % 2 == 0:
            fx.tocar(pad([n - 12 for n in ac], 8 * fx.batida, 0.9, 700), fx.b(c), 0, 1.0, 0.5)
            fx.nota(baixo, ac[0] - 24, c, 0, 7.5, 0.6, 0, 0.1)
        # harpa: arpejo subindo e descendo em colcheias
        arp = [ac[0], ac[1], ac[2], ac[1] + 12, ac[2] + 12 - (0 if c % 4 < 2 else 12), ac[1] + 12, ac[2], ac[1]]
        if 4 <= c < 60:
            for k, n in enumerate(arp):
                fx.nota(harpa, n, c, k * 0.5, 1.5, 0.55 + 0.15 * (k == 0), -0.3 + 0.08 * k, 0.4)
    # flauta: A (8-15), A' (16-23), B (24-31), harpa só (32-39), A'' com sino (40-55)
    for inicio, mot, var, inst, oit in [(8, A, 0, flauta, 1), (12, A, 1, flauta, 1), (16, B, 0, flauta, 1), (20, A, -1, flauta, 1),
                                         (28, B, 1, flauta, 1), (40, A, 0, flauta, 1), (44, B, 2, flauta, 1), (48, A, 0, sino, 1), (52, A, 1, flauta, 1)]:
        for rep in range(2):
            g = prog[((inicio + rep * 2) // 2) % len(prog)]
            tocar_motivo(fx, inst, mot, esc, g, inicio + rep * 2, 0.8 if inst is flauta else 0.6, 0.15, 0.45, oit, var * rep)
    return fx.acabar()


def campos():
    """Aberta, andando: violão dedilhado, cordas, sinos. Sol lídio."""
    S.semente(12)
    fx = Faixa(94, 72, sala=2.4)
    esc = escala(55, "lidio")
    prog = [0, 1, 4, 0, 5, 1, 3, 4]
    A = motivo(201, 2, 0.7)
    B = motivo(202, 2, 0.5)
    padrao = [0, 2, 1, 2, 0, 2, 1, 3]  # dedilhado: índices no acorde
    for c in range(72):
        g = prog[(c // 2) % len(prog)]
        ac = acorde(esc, g, 4)
        if c % 2 == 0:
            fx.nota(baixo, ac[0] - 12, c, 0, 3.5, 0.55, 0, 0.1)
            fx.nota(baixo, ac[0] - 12 + 7, c + 1, 0, 3.5, 0.45, 0, 0.1)
            if c >= 16:
                for k, n in enumerate(ac[:3]):
                    fx.nota(cordas, n, c, 0, 8, 0.55, -0.4 + 0.4 * k, 0.5)
        for k, idx in enumerate(padrao):
            fx.nota(harpa, ac[idx] + 12, c, k * 0.5, 1.0, 0.5 + 0.2 * (k % 4 == 0), 0.25, 0.3)
        if c >= 8 and c % 2 == 0:
            fx.nota(chocalho_n, 0, c, 1.0, 0.5, 0.6, 0.5, 0.1)
            fx.nota(chocalho_n, 0, c, 3.0, 0.5, 0.6, 0.5, 0.1)
    for inicio, mot, var in [(8, A, 0), (12, A, 1), (16, B, 0), (20, A, 2), (32, A, 0), (36, B, -1), (40, A, 1), (44, B, 0),
                             (56, A, 0), (60, A, 2), (64, B, 0)]:
        for rep in range(2):
            g = prog[((inicio + rep * 2) // 2) % len(prog)]
            inst = sino if 32 <= inicio < 48 else flauta
            tocar_motivo(fx, inst, mot, esc, g, inicio + rep * 2, 0.75, -0.1, 0.4, 1, var * rep)
    return fx.acabar()


def chocalho_n(n, dur, vel=1.0):
    return chocalho(vel)


def mata_profunda():
    """Misteriosa, úmida: drone grave, kalimba esparsa, flauta distante. Lá eólio."""
    S.semente(13)
    fx = Faixa(66, 48, sala=4.0, umido=0.4)
    esc = escala(57, "menor")
    prog = [0, 0, 5, 3, 0, 6, 3, 4]
    A = motivo(301, 2, 0.3)
    for c in range(48):
        g = prog[(c // 2) % len(prog)]
        ac = acorde(esc, g, 3)
        if c % 2 == 0:
            fx.tocar(pad([ac[0] - 24, ac[0] - 12, ac[2] - 12], 8 * fx.batida, 1.0, 450), fx.b(c), 0, 1.0, 0.6)
        # kalimba: notas soltas, como gotas
        for k in range(4):
            if S.rng.random() < 0.55:
                n = ac[int(S.rng.integers(3))] + 12 * int(S.rng.integers(0, 2))
                fx.nota(kalimba, n, c, k + S.rng.choice([0, 0.5]), 1.0, S.rng.uniform(0.4, 0.8), S.rng.uniform(-0.7, 0.7), 0.6)
    for inicio, var in [(8, 0), (16, -1), (28, 0), (36, 2)]:
        for rep in range(2):
            g = prog[((inicio + rep * 2) // 2) % len(prog)]
            tocar_motivo(fx, flauta, A, esc, g, inicio + rep * 2, 0.6, 0.35, 0.7, 0, var * rep)
    for c in (12, 24, 40):
        fx.tocar(sino(esc(0) - 12, 4, 0.5), fx.b(c), -0.5, 1.0, 0.8)
    return fx.acabar(fade=6.0)


def noite_estrelada():
    """Noite: celesta (sino) devagar sobre pad quente. Mi menor dórico."""
    S.semente(14)
    fx = Faixa(62, 44, sala=3.6, umido=0.4)
    esc = escala(64, "dorico")
    prog = [0, 3, 5, 4, 0, 3, 6, 4]
    A = motivo(401, 2, 0.35)
    B = motivo(402, 2, 0.4)
    for c in range(44):
        g = prog[(c // 2) % len(prog)]
        ac = acorde(esc, g, 4)
        if c % 2 == 0:
            fx.tocar(pad([n - 12 for n in ac], 8 * fx.batida, 0.9, 650), fx.b(c), 0, 1.0, 0.5)
            fx.nota(baixo, ac[0] - 24, c, 0, 7.6, 0.45, 0, 0.15)
        if 4 <= c < 40:
            for k in (0, 1.5, 3):
                fx.nota(piano, ac[int(k) % 4] - (12 if k == 0 else 0), c, k, 1.5, 0.35, -0.2, 0.5)
    for inicio, mot, var in [(6, A, 0), (10, B, 0), (14, A, 1), (22, B, 1), (26, A, 0), (32, A, 2), (36, B, 0)]:
        for rep in range(2):
            g = prog[((inicio + rep * 2) // 2) % len(prog)]
            tocar_motivo(fx, sino, mot, esc, g, inicio + rep * 2, 0.6, 0.25, 0.55, 1, var * rep)
    return fx.acabar(fade=6.0)


def neve():
    """Gelo: sinos altos e cristalinos, pad bem aberto, espaço grande. Fá lídio."""
    S.semente(15)
    fx = Faixa(58, 40, sala=5.0, umido=0.5)
    esc = escala(65, "lidio")
    prog = [0, 1, 0, 4, 5, 1, 3, 0]
    A = motivo(501, 2, 0.25)
    for c in range(40):
        g = prog[(c // 2) % len(prog)]
        ac = acorde(esc, g, 4)
        if c % 2 == 0:
            fx.tocar(pad([ac[0] - 12, ac[2], ac[3] + 12], 8 * fx.batida, 0.7, 1400), fx.b(c), 0, 1.0, 0.6)
        for k in range(8):
            if S.rng.random() < 0.35:
                fx.nota(sino, ac[int(S.rng.integers(4))] + 12, c, k * 0.5, 2, S.rng.uniform(0.25, 0.5), S.rng.uniform(-0.8, 0.8), 0.7)
    for inicio, var in [(8, 0), (16, 1), (26, 0), (32, -1)]:
        for rep in range(2):
            g = prog[((inicio + rep * 2) // 2) % len(prog)]
            tocar_motivo(fx, flauta, A, esc, g, inicio + rep * 2, 0.55, 0.0, 0.6, 1, var * rep)
    return fx.acabar(fade=7.0)


def horizonte():
    """Vista de cima do morro: piano e cordas crescendo, esperança. Dó maior/mixolídio."""
    S.semente(16)
    fx = Faixa(76, 64, sala=3.0)
    esc = escala(60, "maior")
    prog = [0, 4, 5, 3, 0, 4, 3, 4]
    A = motivo(601, 2, 0.55)
    B = motivo(602, 2, 0.65)
    for c in range(64):
        g = prog[(c // 2) % len(prog)]
        ac = acorde(esc, g, 3)
        if c % 2 == 0:
            fx.nota(baixo, ac[0] - 24, c, 0, 7.5, 0.5 + 0.2 * (c >= 32), 0, 0.15)
            if c >= 16:
                for k, n in enumerate(ac):
                    fx.nota(cordas, n - 12 + 12 * (c >= 40), c, 0, 8, 0.45 + 0.25 * (c >= 32), -0.5 + 0.5 * k, 0.5)
        # piano em semínimas que se abrem
        for k in range(4):
            n = ac[k % 3] + (12 if k == 3 else 0)
            fx.nota(piano, n, c, k, 1.2, 0.45 + 0.1 * (k == 0), -0.2, 0.4)
    for inicio, mot, var, inst in [(8, A, 0, piano), (12, A, 1, piano), (16, B, 0, flauta), (24, A, 0, flauta), (32, A, 0, cordas),
                                   (36, B, 1, cordas), (40, A, 2, cordas), (48, A, 0, piano), (52, B, 0, flauta), (56, A, 0, flauta)]:
        for rep in range(2):
            g = prog[((inicio + rep * 2) // 2) % len(prog)]
            tocar_motivo(fx, inst, mot, esc, g, inicio + rep * 2, 0.75 if inst is not cordas else 0.9, 0.1, 0.45, 1, var * rep)
    for c in (31, 47):
        fx.tocar(prato(0.6, True, 2 * fx.batida * 2), fx.b(c, 0), 0, 1.0, 0.4)
    return fx.acabar()


def caverna():
    """Debaixo da terra: drone, pingos tonais, coro baixinho ao longe. Dó frígio."""
    S.semente(17)
    fx = Faixa(56, 32, sala=5.5, umido=0.55)
    esc = escala(48, "frigio")
    for c in range(32):
        if c % 4 == 0:
            fx.tocar(pad([esc(0) - 12, esc(4) - 12, esc(0)], 16 * fx.batida, 1.0, 350), fx.b(c), 0, 1.0, 0.6)
        if c % 8 == 4:
            fx.nota(coro, esc(int(S.rng.choice([0, 1, 4]))), c, 0, 14, 0.5, S.rng.uniform(-0.5, 0.5), 0.8, vogal="u")
        for k in range(4):
            if S.rng.random() < 0.3:
                fx.nota(kalimba, esc(int(S.rng.integers(0, 8))) + 24, c, k + S.rng.uniform(0, 0.5), 1.0, 0.35, S.rng.uniform(-0.9, 0.9), 0.9)
    return fx.acabar(fade=7.0)


def combate():
    """Luta: tambores, cordas em ostinato de semicolcheias, metais, coro no refrão. Ré menor."""
    S.semente(18)
    fx = Faixa(132, 48, sala=2.2, umido=0.25)
    esc = escala(50, "menor")
    prog = [0, 0, 5, 5, 3, 3, 4, 4, 0, 0, 5, 5, 6, 6, 4, 4]
    for c in range(48):
        g = prog[c % len(prog)]
        ac = acorde(esc, g, 3)
        refrao = 16 <= c < 32 or c >= 40
        # tambores: taiko no 1 e no 3, toms correndo, caixa no 2 e 4
        fx.tocar(taiko(1.0), fx.b(c, 0), 0, 1.0, 0.25)
        fx.tocar(taiko(0.7, 1.1), fx.b(c, 2.5), 0.1, 1.0, 0.25)
        fx.tocar(taiko(0.8), fx.b(c, 3), -0.1, 1.0, 0.25)
        if c >= 8:
            for k in (1, 3):
                fx.tocar(caixa(0.8), fx.b(c, k), 0.2, 1.0, 0.2)
            for k in range(8):
                fx.tocar(chocalho(0.5 + 0.3 * (k % 2 == 0)), fx.b(c, k * 0.5), 0.4, 1.0, 0.05)
        if c % 4 == 3:
            for k, gr in enumerate((1.4, 1.2, 1.0, 0.85)):
                fx.tocar(tom(gr, 0.8), fx.b(c, 2 + k * 0.5), -0.3 + 0.2 * k, 1.0, 0.2)
        # ostinato de cordas
        if c >= 4:
            for k in range(16):
                n = [ac[0], ac[0], ac[1], ac[0], ac[2], ac[0], ac[1], ac[0]][k % 8]
                fx.nota(cordas, n - 12, c, k * 0.25, 0.22, 0.55 + 0.25 * (k % 4 == 0), -0.3, 0.2, ataque=0.01)
        fx.nota(baixo, ac[0] - 24, c, 0, 1.5, 0.8, 0, 0.05)
        fx.nota(baixo, ac[0] - 24, c, 2.5, 1.0, 0.7, 0, 0.05)
        # metais: chamadas
        if c >= 8 and c % 2 == 0:
            for k, n in enumerate(ac):
                fx.nota(metal, n - 12, c, 0, 1.5, 0.8, -0.4 + 0.4 * k, 0.3)
                fx.nota(metal, n - 12, c, 1.75, 0.75, 0.7, -0.4 + 0.4 * k, 0.3)
        # coro no refrão
        if refrao and c % 2 == 0:
            for n in ac:
                fx.nota(coro, n, c, 0, 7.5, 0.7, 0, 0.5, vogal="a")
            fx.nota(metal, ac[2] + 12, c, 0, 3.8, 0.6, 0.3, 0.4)
        if c in (15, 31, 39):
            fx.tocar(prato(0.8, True, 4 * fx.batida), fx.b(c), 0, 1.0, 0.3)
        if c in (16, 32, 40):
            fx.tocar(prato(1.0, False), fx.b(c), 0, 1.0, 0.3)
    return fx.acabar(laco=True)


def noite_vermelha():
    """Noite vermelha: tensa e pesada. Sino grave, coro escuro, tambores lentos e
    ostinato em menor harmônico. Dó."""
    S.semente(19)
    fx = Faixa(104, 40, sala=3.4, umido=0.35)
    esc = escala(48, "menor_harm")
    prog = [0, 0, 1, 1, 0, 0, 5, 4]
    for c in range(40):
        g = prog[(c // 2) % len(prog)]
        ac = acorde(esc, g, 3)
        tenso = c >= 16
        fx.tocar(taiko(1.1, 0.8), fx.b(c, 0), 0, 1.0, 0.35)
        if tenso:
            fx.tocar(taiko(0.8, 0.9), fx.b(c, 1.5), 0.1, 1.0, 0.35)
            fx.tocar(taiko(0.9, 0.8), fx.b(c, 2), -0.1, 1.0, 0.35)
            for k in range(4):
                fx.tocar(tom(0.9 - 0.08 * k, 0.5), fx.b(c, 3 + k * 0.25), 0.3, 1.0, 0.2)
        if c % 4 == 0:
            fx.tocar(sino(ac[0] - 12, 6, 0.8), fx.b(c), -0.3, 1.0, 0.7)
        # ostinato grave que sobe meio tom (o menor harmônico morde)
        if c >= 4:
            for k in range(8):
                n = [ac[0], ac[0] + 1, ac[0], ac[1], ac[0], ac[0] + 1, ac[2], ac[1]][k]
                fx.nota(cordas, n - 12, c, k * 0.5, 0.45, 0.6 + 0.2 * (k == 0), 0.3, 0.25, ataque=0.02)
        if c % 2 == 0:
            fx.nota(baixo, ac[0] - 24, c, 0, 7.5, 0.7, 0, 0.1)
            if c >= 8:
                for n in ac:
                    fx.nota(coro, n - 12, c, 0, 7.6, 0.7 + 0.2 * tenso, 0, 0.6, vogal="o")
        if tenso and c % 4 == 2:
            fx.nota(metal, ac[0] - 12, c, 0, 3.5, 0.85, -0.3, 0.4)
            fx.nota(metal, ac[0] - 5, c, 0, 3.5, 0.75, 0.3, 0.4)
    return fx.acabar(laco=True)


FAIXAS = {
    "amanhecer": amanhecer,
    "campos": campos,
    "mata_profunda": mata_profunda,
    "noite_estrelada": noite_estrelada,
    "neve": neve,
    "horizonte": horizonte,
    "caverna": caverna,
    "combate": combate,
    "noite_vermelha": noite_vermelha,
}


if __name__ == "__main__":
    pasta = sys.argv[1]
    os.makedirs(pasta, exist_ok=True)
    for nome, f in FAIXAS.items():
        if len(sys.argv) > 2 and nome not in sys.argv[2:]:
            continue
        s = f()
        S.salvar(os.path.join(pasta, nome + ".ogg"), s, 5)
        print(nome, round(len(s) / TAXA, 1), "s", flush=True)
