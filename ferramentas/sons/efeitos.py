"""Todos os efeitos sonoros do New Begins, feitos por síntese.

Uso: python3 efeitos.py <pasta_de_saida> [nomes...]
Cada função devolve um sinal (ou lista de variações). Os loops de ambiente
dão a volta sem emenda.
"""
import os
import sys

import numpy as np

from sintese import *  # noqa: F401,F403
import sintese as S

R = lambda a, b: S.rng.uniform(a, b)  # noqa: E731


# ================================================================== peças

def graos(segundos, por_segundo, baixo, alto, decai=0.004, forca=(0.3, 1.0)):
    """Estalinhos soltos (terra esfarelando, fogo, neve, chuva)."""
    n = S.amostras(segundos)
    out = np.zeros(n)
    k = int(segundos * por_segundo)
    for _ in range(k):
        i = int(R(0, n - 1))
        d = R(decai * 0.5, decai * 1.5)
        g = S.branco(d * 6) * S.env_exp(d * 6, d, 0.0003)
        g = S.passa_banda(g, baixo, alto)
        g *= R(*forca)
        fim = min(n, i + len(g))
        out[i:fim] += g[: fim - i]
    return out


def baque(freq=90, segundos=0.25, decai=0.05, corpo=0.8):
    """Batida surda (pé no chão, soco, bloco caindo)."""
    t = S.tempo(segundos)
    f = freq * (1 + 0.8 * np.exp(-t / 0.01))
    tom = np.sin(2 * np.pi * np.cumsum(f) / S.TAXA) * np.exp(-t / decai) * corpo
    ruido = S.passa_baixa(S.branco(segundos), 600) * S.env_exp(segundos, decai * 0.4)
    return tom + ruido * 0.7


def sopro(segundos, de=300, ate=3000, forca=1.0, curva=1.0):
    """Assobio de ar (golpe, investida): ruído com filtro que varre."""
    n = S.amostras(segundos)
    x = np.linspace(0, 1, n)
    env = np.sin(np.pi * x ** curva) ** 2
    freqs = de + (ate - de) * np.sin(np.pi * x)
    s = S.filtro_variavel(S.rosa(segundos), freqs, "low")
    s = S.filtro_variavel(s, freqs * 0.35, "high")
    return s * env * forca


def voz(f0, segundos, formantes, contorno=None, aspero=0.08, nasal=0.0):
    """Voz de bicho: pulsos glotais passando por formantes."""
    n = S.amostras(segundos)
    x = np.linspace(0, 1, n)
    f = f0 * (contorno(x) if contorno else 1.0)
    f = f * (1 + aspero * S.passa_baixa(S.branco(segundos), 30) * 3)
    fase = np.cumsum(f) / S.TAXA
    pulso = (fase % 1.0) * 2 - 1
    pulso = pulso - np.roll(pulso, 1)  # serra -> trem de pulsos
    pulso = S.passa_baixa(pulso, 4000)
    out = np.zeros(n)
    for fr, g, q in formantes:
        out += S.ressonante(pulso, fr, q) * g
    if nasal:
        out += S.ressonante(S.branco(segundos) * 0.3, 900, 3) * nasal
    return out


def batida_material(material, forca=1.0):
    """Golpe num bloco: o som do material."""
    if material == "pedra":
        f = [R(1400, 1900), R(2600, 3300), R(4100, 4800), R(600, 800)]
        s = S.modal(f, [0.035, 0.02, 0.012, 0.05], [0.7, 0.5, 0.3, 0.5], 0.3)
        s += S.passa_alta(S.branco(0.3), 2500) * S.env_exp(0.3, 0.012) * 0.6
        s += graos(0.25, 40, 1500, 6000, 0.002, (0.1, 0.4))
        return s * forca
    if material == "madeira":
        f = [R(180, 240), R(420, 520), R(850, 1000), R(1500, 1800)]
        s = S.modal(f, [0.09, 0.06, 0.04, 0.02], [0.9, 0.6, 0.35, 0.2], 0.35)
        s += S.passa_banda(S.branco(0.35), 800, 3000) * S.env_exp(0.35, 0.008) * 0.5
        return s * forca
    if material == "folha":
        s = S.passa_alta(S.rosa(0.35), 1800) * S.env_exp(0.35, 0.07, 0.01)
        s += graos(0.3, 120, 2500, 9000, 0.003, (0.1, 0.5))
        return s * forca * 0.8
    if material == "areia":
        s = S.passa_banda(S.rosa(0.3), 1200, 7000) * S.env_exp(0.3, 0.05, 0.004)
        s += graos(0.25, 200, 2000, 8000, 0.002, (0.05, 0.25))
        return s * forca * 0.7
    if material == "neve":
        s = graos(0.25, 600, 600, 4000, 0.003, (0.1, 0.5)) * S.env_exp(0.25, 0.09, 0.01)
        return s * forca
    # terra
    s = baque(R(70, 95), 0.3, 0.05, 0.6)
    s += graos(0.3, 160, 300, 3000, 0.004, (0.1, 0.6)) * S.env_exp(0.3, 0.08)
    return s * forca


def variar(func, n, semente_base):
    out = []
    for i in range(n):
        S.semente(semente_base + i * 13)
        out.append(func(i))
    return out


# ================================================================== ambiente (loops)

def amb_vento():
    seg = 16.0
    s = S.rosa(seg)
    lento = S.passa_baixa(S.branco(seg), 0.25) * 40 + 0.5
    lento = np.clip(lento, 0.15, 1.0)
    corte = 280 + 520 * lento
    s = S.filtro_variavel(s, corte, "low")
    s = S.passa_alta(s, 90)
    s *= 0.5 + 0.5 * lento
    return S.loop(S.normalizar(S.estereo(s) * 0.7 + S.estereo(np.roll(s, 4410)) * 0.3, 0.6), 2.0)


def amb_ventania():
    seg = 14.0
    base = S.rosa(seg)
    rajada = np.clip(S.passa_baixa(S.branco(seg), 0.6) * 60 + 0.5, 0.1, 1.0)
    s = S.filtro_variavel(base, 400 + 2200 * rajada, "low")
    # assobios: tons dentro do ruído que sobem com a rajada
    assobio = np.zeros_like(s)
    for f in (620, 910, 1340):
        assobio += S.ressonante(S.branco(seg), f * (0.8 + 0.4 * rajada.mean()), 40) * 0.12
    s = s * (0.35 + 0.65 * rajada) + assobio * rajada
    s = S.passa_alta(s, 60)
    e = S.estereo(s)
    e[:, 1] = np.roll(s, 3000)
    return S.loop(S.normalizar(e, 0.75), 2.0)


def amb_chuva():
    seg = 12.0
    chiado = S.passa_banda(S.rosa(seg), 900, 9000) * 0.45
    pingos = graos(seg, 900, 1500, 7000, 0.0025, (0.05, 0.4))
    grossos = graos(seg, 60, 400, 2000, 0.008, (0.2, 0.7))
    fundo = S.passa_baixa(S.marrom(seg), 250) * 0.25
    esq = chiado + pingos + grossos + fundo
    S.semente(99)
    dir_ = S.passa_banda(S.rosa(seg), 900, 9000) * 0.45 + graos(seg, 900, 1500, 7000, 0.0025, (0.05, 0.4)) + grossos * 0.7 + fundo
    return S.loop(S.normalizar(np.stack([esq, dir_], 1), 0.7), 1.5)


def amb_chuva_teto():
    seg = 12.0
    s = S.passa_baixa(S.rosa(seg), 700) * 0.6
    s += S.passa_baixa(graos(seg, 300, 300, 1500, 0.006, (0.1, 0.5)), 1200)
    # gotas que pingam da beira do telhado
    for _ in range(14):
        g = S.modal([R(900, 1500)], [0.03], [0.4], 0.12)
        s = S.colar(s, g, R(0, seg - 0.2))
    return S.loop(S.normalizar(S.estereo(s), 0.6), 1.5)


def amb_mar():
    seg = 24.0
    n = S.amostras(seg)
    s = np.zeros(n)
    t = 0.0
    while t < seg:
        dur = R(5.0, 8.0)
        onda = S.rosa(dur)
        x = np.linspace(0, 1, S.amostras(dur))
        env = np.sin(np.pi * np.clip(x * 1.3, 0, 1)) ** 2 * (1 - x) ** 0.4
        corte = 300 + 2600 * env
        onda = S.filtro_variavel(onda, corte, "low") * env
        # o chiado da espuma voltando
        espuma = S.passa_alta(S.rosa(dur), 2500) * np.clip(x - 0.35, 0, 1) * (1 - x) * 1.4
        s = S.colar(s, onda + espuma, t)[:n] if t + dur <= seg else S.colar(s, onda + espuma, t)
        t += dur * R(0.55, 0.75)
    s = s[:n] + S.passa_baixa(S.marrom(seg), 120) * 0.3
    e = S.estereo(s)
    e[:, 1] = np.roll(s, 9000)
    return S.loop(S.normalizar(e, 0.7), 3.0)


def amb_rio():
    seg = 10.0
    s = S.passa_banda(S.rosa(seg), 300, 4000) * 0.4
    # borbulhas: tons curtos que sobem
    for _ in range(int(seg * 45)):
        d = R(0.02, 0.07)
        f0 = R(500, 1600)
        t = S.tempo(d)
        b = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 0.6 * t / d)) / S.TAXA) * S.env_exp(d, d * 0.35, 0.002)
        s = S.colar(s, b * R(0.05, 0.22), R(0, seg - d))
    s = s[: S.amostras(seg)]
    e = S.estereo(s)
    e[:, 1] = np.roll(s, 5000)
    return S.loop(S.normalizar(e, 0.6), 1.5)


def amb_cachoeira():
    seg = 10.0
    s = S.passa_baixa(S.rosa(seg), 3500) + S.passa_baixa(S.marrom(seg), 200) * 0.8
    s += S.passa_alta(S.rosa(seg), 4000) * 0.25
    e = S.estereo(s)
    e[:, 1] = np.roll(s, 7000)
    return S.loop(S.normalizar(e, 0.75), 1.5)


def amb_grilos():
    seg = 12.0
    n = S.amostras(seg)
    out = np.zeros((n, 2))
    for k in range(6):
        f = R(4200, 5600)
        ritmo = R(2.0, 3.6)
        pan = R(-0.9, 0.9)
        ganho = R(0.15, 0.5)
        t = 0.0
        canto = np.zeros(n)
        while t < seg - 0.3:
            pulsos = int(R(2, 4))
            for p in range(pulsos):
                d = 0.018
                c = S.seno(f, d) * np.sin(np.pi * np.linspace(0, 1, S.amostras(d))) ** 2
                i = S.amostras(t + p * 0.03)
                canto[i:i + len(c)] += c[: max(0, min(len(c), n - i))]
            t += 1.0 / ritmo * R(0.85, 1.15)
        out += S.estereo(canto * ganho, pan)
    # o fundo da noite: um sopro bem baixinho (nunca silêncio total)
    out += S.estereo(S.passa_banda(S.rosa(seg), 200, 2000) * 0.03)
    return S.loop(S.normalizar(out, 0.4), 0.5)


def amb_caverna():
    seg = 16.0
    s = S.passa_baixa(S.marrom(seg), 140) * 0.5
    s += S.seno(55, seg) * 0.06 * (1 + 0.3 * np.sin(np.linspace(0, 6.28 * 2, S.amostras(seg))))
    for _ in range(9):
        g = S.modal([R(1300, 2600), R(2800, 3600)], [0.05, 0.03], [0.5, 0.2], 0.2)
        s = S.colar(s, g * R(0.2, 0.5), R(0, seg - 0.3))
    s = s[: S.amostras(seg)]
    return S.loop(S.normalizar(S.reverb(s, 3.0, 0.5, 2500)[: S.amostras(seg)], 0.55), 2.0)


def amb_fogo():
    seg = 8.0
    s = S.passa_baixa(S.rosa(seg), 500) * 0.35
    s += graos(seg, 30, 1500, 6000, 0.003, (0.3, 1.0))  # estalos
    s += graos(seg, 6, 600, 3000, 0.01, (0.5, 1.0))  # pipocos maiores
    s += S.passa_banda(S.rosa(seg), 2000, 6000) * 0.08  # chiado
    e = S.estereo(s)
    e[:, 1] = np.roll(s, 2000)
    return S.loop(S.normalizar(e, 0.6), 1.0)


def amb_furacao():
    seg = 12.0
    ronco = S.passa_baixa(S.marrom(seg), 160) * 1.2
    uivo = S.filtro_variavel(S.rosa(seg), 600 + 400 * np.sin(np.linspace(0, 6.28 * 3, S.amostras(seg))), "low")
    assobio = S.ressonante(S.branco(seg), 780, 25) * 0.3 + S.ressonante(S.branco(seg), 1170, 30) * 0.2
    detritos = graos(seg, 50, 200, 3000, 0.01, (0.2, 0.8))
    s = ronco + uivo + assobio + detritos * 0.5
    e = S.estereo(s)
    e[:, 1] = np.roll(s, 6000)
    return S.loop(S.normalizar(S.saturar(e, 1.3), 0.85), 2.0)


def amb_tremor():
    seg = 9.0
    s = S.passa_baixa(S.marrom(seg), 70) * 1.5
    s += S.passa_baixa(graos(seg, 80, 100, 800, 0.02, (0.2, 1.0)), 900)
    x = np.linspace(0, 1, S.amostras(seg))
    s *= np.sin(np.pi * x) ** 0.6
    return S.normalizar(S.estereo(S.saturar(s, 1.5)), 0.9)


# ================================================================== natureza (pontuais)

def passaro(i):
    tipos = ["trinado", "assobio", "piu", "gorjeio", "sabiá", "pica"]
    tipo = tipos[i % len(tipos)]
    partes = []
    if tipo == "trinado":
        f = R(3200, 4200)
        for k in range(int(R(6, 11))):
            d = 0.045
            t = S.tempo(d)
            c = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.25 * np.sin(np.pi * t / d))) / S.TAXA)
            partes.append((k * 0.06, c * np.sin(np.pi * t / d)))
    elif tipo == "assobio":
        for k, (a, b) in enumerate([(2400, 3300), (3300, 2600)]):
            d = 0.28
            t = S.tempo(d)
            f = a + (b - a) * t / d
            c = np.sin(2 * np.pi * np.cumsum(f) / S.TAXA) * np.sin(np.pi * t / d) ** 1.5
            partes.append((k * 0.36, c))
    elif tipo == "piu":
        for k in range(int(R(2, 4))):
            d = 0.09
            t = S.tempo(d)
            f = 4800 - 2000 * t / d
            partes.append((k * 0.18, np.sin(2 * np.pi * np.cumsum(f) / S.TAXA) * np.sin(np.pi * t / d)))
    elif tipo == "gorjeio":
        t0 = 0.0
        for k in range(int(R(8, 14))):
            d = R(0.03, 0.08)
            t = S.tempo(d)
            a, b = R(2500, 5500), R(2500, 5500)
            f = a + (b - a) * t / d
            partes.append((t0, np.sin(2 * np.pi * np.cumsum(f) / S.TAXA) * np.sin(np.pi * t / d)))
            t0 += d + R(0.01, 0.05)
    elif tipo == "sabiá":
        frase = [(2000, 0.18), (2600, 0.12), (2300, 0.22), (3100, 0.14), (2700, 0.3)]
        t0 = 0.0
        for f0, d in frase:
            t = S.tempo(d)
            f = f0 * (1 + 0.04 * np.sin(2 * np.pi * 28 * t))
            c = np.sin(2 * np.pi * np.cumsum(f) / S.TAXA) + 0.3 * np.sin(4 * np.pi * np.cumsum(f) / S.TAXA)
            partes.append((t0, c * np.sin(np.pi * t / d) ** 1.2))
            t0 += d + 0.04
    else:  # pica-pau ao longe: toc-toc-toc
        for k in range(int(R(8, 14))):
            partes.append((k * 0.055, S.modal([R(900, 1100), 2200], [0.012, 0.006], [1, 0.4], 0.05)))
    s = np.zeros(1)
    for t, p in partes:
        s = S.colar(s, p * 0.5, t)
    s = S.passa_alta(s, 1000)
    return S.normalizar(S.reverb(s, 1.6, 0.35, 6000), 0.6)


def coruja(i):
    s = np.zeros(1)
    padrao = [(0.0, 0.35), (0.55, 0.22), (0.85, 0.5)] if i == 0 else [(0.0, 0.5), (0.7, 0.7)]
    for t, d in padrao:
        tt = S.tempo(d)
        f = 420 * (1 - 0.08 * tt / d)
        c = np.sin(2 * np.pi * np.cumsum(f) / S.TAXA) * np.sin(np.pi * tt / d) ** 0.8
        c += S.passa_banda(S.branco(d), 300, 900) * 0.1 * np.sin(np.pi * tt / d)
        s = S.colar(s, c, t)
    return S.normalizar(S.reverb(s, 2.5, 0.45, 3000), 0.5)


def trovao_perto(i):
    seg = 6.0
    estalo = S.passa_alta(S.branco(0.25), 1500) * S.env_exp(0.25, 0.04, 0.001)
    estalo = S.mixar(estalo, graos(0.4, 300, 800, 6000, 0.003, (0.3, 1.0)) * S.env_exp(0.4, 0.12))
    ronco = S.passa_baixa(S.marrom(seg), 300) * S.env_exp(seg, 1.4, 0.05)
    rolo = S.passa_baixa(graos(seg, 40, 60, 400, 0.08, (0.3, 1.0)), 400) * S.env_exp(seg, 1.8, 0.2)
    s = S.colar(ronco * 1.2 + rolo, estalo * 1.5, 0.0)
    return S.normalizar(S.saturar(S.reverb(s, 3.0, 0.35, 2500), 1.6), 0.8)


def trovao_longe(i):
    seg = 7.0
    ronco = S.passa_baixa(S.marrom(seg), 160) * S.env_exp(seg, 1.8, 0.6)
    rolo = S.passa_baixa(graos(seg, 25, 40, 250, 0.12, (0.3, 1.0)), 250) * S.env_exp(seg, 2.2, 0.8)
    return S.normalizar(S.reverb(ronco + rolo, 3.5, 0.5, 1200), 0.7)


def raio_estalo(i):
    s = S.passa_alta(S.branco(0.6), 800) * S.env_exp(0.6, 0.06, 0.0005)
    s = S.mixar(s, graos(0.5, 500, 1000, 9000, 0.002, (0.3, 1.0)) * S.env_exp(0.5, 0.1))
    return S.normalizar(S.saturar(S.reverb(s, 1.5, 0.3), 2.0), 0.8)


def folhas(i):
    s = S.passa_alta(S.rosa(1.2), 2000) * S.adsr(1.2, 0.2, 0.3, 0.6, 0.5)
    s += graos(1.2, 200, 2500, 9000, 0.003, (0.05, 0.3))
    return S.normalizar(S.estereo(s, R(-0.5, 0.5)), 0.4)


# ================================================================== jogador

def passo(material):
    def f(i):
        if material == "grama":
            s = S.passa_banda(S.rosa(0.22), 900, 6000) * S.env_exp(0.22, 0.04, 0.008)
            s += graos(0.18, 250, 2500, 8000, 0.002, (0.05, 0.3)) + baque(70, 0.15, 0.025, 0.4)
        elif material == "pedra":
            s = baque(R(110, 140), 0.18, 0.02, 0.5) + S.modal([R(1800, 2400), R(3200, 4000)], [0.012, 0.006], [0.25, 0.12], 0.1) * 0.6
            s += graos(0.1, 80, 2000, 7000, 0.0015, (0.05, 0.25))
        elif material == "areia":
            s = S.passa_banda(S.rosa(0.3), 700, 5000) * S.env_exp(0.3, 0.06, 0.02) + baque(60, 0.2, 0.03, 0.3)
        elif material == "madeira":
            s = S.modal([R(140, 180), R(320, 380), R(700, 820)], [0.05, 0.035, 0.02], [0.8, 0.4, 0.2], 0.2) + baque(90, 0.15, 0.02, 0.4)
        elif material == "neve":
            s = graos(0.3, 900, 500, 3500, 0.003, (0.05, 0.5)) * S.env_exp(0.3, 0.09, 0.02) + baque(60, 0.2, 0.03, 0.3)
        elif material == "agua":
            s = S.passa_banda(S.rosa(0.4), 400, 4000) * S.env_exp(0.4, 0.09, 0.01)
            for _ in range(5):
                d = R(0.03, 0.08)
                tt = S.tempo(d)
                b = np.sin(2 * np.pi * np.cumsum(R(600, 1400) * (1 + tt / d)) / S.TAXA) * S.env_exp(d, d * 0.4)
                s = S.colar(s, b * 0.15, R(0.02, 0.25))
        else:  # terra
            s = baque(R(65, 85), 0.22, 0.035, 0.7) + graos(0.18, 120, 500, 3000, 0.003, (0.05, 0.3))
        s = S.passa_baixa(s, 9000)
        return S.normalizar(s, R(0.45, 0.6))
    return f


def pulo(i):
    return S.normalizar(sopro(0.25, 300, 1500, 0.6) + passo("terra")(i) * 0.6, 0.45)


def aterrissar(i):
    return S.normalizar(baque(55, 0.4, 0.07, 1.0) + graos(0.25, 150, 300, 2500, 0.004, (0.1, 0.5)), 0.7)


def bater(material):
    return lambda i: S.normalizar(batida_material(material), R(0.55, 0.7))


def quebrar(material):
    def f(i):
        s = batida_material(material, 1.2)
        if material in ("terra", "areia", "neve"):
            s = S.colar(s, graos(0.6, 250, 200, 3500, 0.005, (0.1, 0.7)) * S.env_exp(0.6, 0.2), 0.03)
        elif material == "pedra":
            s = S.colar(s, graos(0.7, 120, 900, 6000, 0.004, (0.2, 0.9)) * S.env_exp(0.7, 0.22), 0.02)
            s = S.colar(s, baque(70, 0.4, 0.08, 0.6), 0.05)
        elif material == "madeira":
            rachar = S.passa_banda(S.branco(0.3), 600, 4000) * S.env_exp(0.3, 0.05)
            s = S.colar(s, rachar, 0.02)
        else:
            s = S.colar(s, batida_material("folha") * 0.8, 0.05)
        return S.normalizar(S.reverb(s, 0.6, 0.12), 0.75)
    return f


def colocar(material):
    def f(i):
        s = baque(R(85, 110), 0.2, 0.03, 0.8)
        if material == "pedra":
            s += S.modal([R(900, 1300), R(2200, 2600)], [0.03, 0.015], [0.3, 0.15], 0.2)
        elif material == "madeira":
            s += S.modal([R(220, 280), R(600, 700)], [0.05, 0.03], [0.4, 0.2], 0.2)
        else:
            s += graos(0.15, 200, 400, 3000, 0.003, (0.05, 0.3))
        return S.normalizar(s, 0.6)
    return f


def machado(i):
    s = batida_material("madeira", 1.0)
    s += S.modal([R(2400, 2900), R(4300, 5000)], [0.02, 0.01], [0.3, 0.15], 0.35)  # o ferro
    s = S.colar(sopro(0.18, 400, 2500, 0.5), s, 0.14)
    return S.normalizar(S.reverb(s, 0.9, 0.15, 5000), 0.75)


def balanco(i):
    return S.normalizar(sopro(R(0.2, 0.28), R(250, 400), R(2200, 3500), 1.0, 0.8), 0.5)


def acerto(i):
    s = baque(R(70, 100), 0.25, 0.04, 1.0) + S.passa_banda(S.branco(0.15), 300, 2000) * S.env_exp(0.15, 0.02) * 0.8
    return S.normalizar(S.saturar(s, 1.8), 0.8)


def acerto_osso(i):
    s = S.modal([R(1100, 1500), R(2300, 2900), R(3900, 4500)], [0.03, 0.02, 0.01], [0.6, 0.4, 0.25], 0.25)
    s += baque(110, 0.2, 0.03, 0.5) + graos(0.2, 150, 1500, 6000, 0.003, (0.1, 0.6))
    return S.normalizar(s, 0.8)


def dor(i):
    s = baque(60, 0.4, 0.08, 1.0) + S.passa_baixa(S.rosa(0.3), 400) * S.env_exp(0.3, 0.06) * 0.6
    # o coração batendo forte uma vez
    s = S.colar(s, baque(48, 0.2, 0.04, 0.6), 0.18)
    return S.normalizar(S.saturar(s, 2.0), 0.85)


def comer(i):
    s = np.zeros(1)
    for k in range(3):
        m = graos(0.12, 500, 800, 5000, 0.002, (0.1, 0.8)) * S.env_exp(0.12, 0.04)
        s = S.colar(s, m + baque(140, 0.08, 0.01, 0.2), k * R(0.16, 0.2))
    return S.normalizar(s, 0.55)


def pegar_item(i):
    tt = S.tempo(0.12)
    f = R(500, 650) * (1 + 1.2 * tt / 0.12)
    s = np.sin(2 * np.pi * np.cumsum(f) / S.TAXA) * S.env_exp(0.12, 0.04, 0.002)
    return S.normalizar(s + S.corda_rapida(f[-1], 0.2, 0.8) * 0.3, 0.45)


def criar_item(i):
    s = batida_material("madeira", 0.6)
    for k, n in enumerate([72, 76, 79, 84]):
        sino = S.fm(S.nota(n), 3.5, 1.5, 1.2, 0.3) * S.env_exp(1.2, 0.35, 0.003)
        s = S.colar(s, sino * 0.18, 0.08 + k * 0.06)
    return S.normalizar(S.reverb(s, 1.8, 0.3, 7000), 0.6)


def subir_nivel(i):
    s = np.zeros(1)
    for k, n in enumerate([67, 71, 74, 79, 83, 86]):
        sino = S.fm(S.nota(n), 2.0, 2.2, 2.0, 0.5) * S.env_exp(2.0, 0.6, 0.004)
        s = S.colar(s, sino * 0.2, k * 0.08)
    brilho = S.passa_alta(S.rosa(1.5), 6000) * S.adsr(1.5, 0.3, 0.3, 0.3, 0.8) * 0.1
    s = S.colar(s, brilho, 0.2)
    return S.normalizar(S.reverb(s, 2.5, 0.4, 8000), 0.7)


def investida(i):
    s = sopro(0.55, 200, 4000, 1.4, 0.7)
    s = S.colar(s, baque(50, 0.5, 0.1, 1.2), 0.42)
    return S.normalizar(S.saturar(S.reverb(s, 1.2, 0.2), 1.6), 0.9)


def furia_cheia(i):
    seg = 1.6
    t = S.tempo(seg)
    f = 55 * (1 + 0.6 * t / seg)
    s = np.sin(2 * np.pi * np.cumsum(f) / S.TAXA) * (t / seg) ** 1.5
    s += S.serra(110, seg, 10) * 0.25 * (t / seg) ** 2
    s += S.passa_banda(S.rosa(seg), 500, 3000) * (t / seg) ** 2 * 0.4
    s = S.colar(s, S.fm(220, 1.41, 3, 1.5, 0.4) * S.env_exp(1.5, 0.5) * 0.4, seg - 0.1)
    return S.normalizar(S.reverb(S.saturar(s, 1.5), 2.0, 0.3), 0.8)


def morte(i):
    seg = 3.0
    t = S.tempo(seg)
    f = 220 * np.exp(-t * 0.6)
    s = S.serra(1, seg) * 0
    s = np.sin(2 * np.pi * np.cumsum(f) / S.TAXA) * S.env_exp(seg, 1.0, 0.05)
    s += np.sin(2 * np.pi * np.cumsum(f * 1.5) / S.TAXA) * S.env_exp(seg, 0.8, 0.05) * 0.4
    s = S.colar(s, baque(45, 0.8, 0.2, 1.0), 0.0)
    return S.normalizar(S.reverb(s, 3.0, 0.45, 2000), 0.8)


def respingo(i):
    s = S.passa_banda(S.rosa(0.7), 300, 6000) * S.env_exp(0.7, 0.15, 0.005) + baque(60, 0.3, 0.05, 0.5)
    for _ in range(14):
        d = R(0.03, 0.1)
        tt = S.tempo(d)
        b = np.sin(2 * np.pi * np.cumsum(R(500, 1800) * (1 + tt / d)) / S.TAXA) * S.env_exp(d, d * 0.4)
        s = S.colar(s, b * 0.2, R(0.05, 0.6))
    return S.normalizar(s, 0.7)


def nadar(i):
    s = S.passa_banda(S.rosa(0.5), 300, 3000) * S.adsr(0.5, 0.08, 0.1, 0.5, 0.3)
    for _ in range(5):
        d = R(0.03, 0.08)
        tt = S.tempo(d)
        b = np.sin(2 * np.pi * np.cumsum(R(400, 1100) * (1 + tt / d)) / S.TAXA) * S.env_exp(d, d * 0.4)
        s = S.colar(s, b * 0.15, R(0.1, 0.4))
    return S.normalizar(s, 0.45)


def arvore_cai(i):
    seg = 3.2
    # o rangido da madeira e o tombo
    t = S.tempo(1.4)
    rangido = S.serra(1, 1.4) * 0
    f = 90 + 40 * np.sin(2 * np.pi * 3 * t) + 60 * t
    rangido = np.sin(2 * np.pi * np.cumsum(f) / S.TAXA)
    rangido = S.ressonante(np.sign(rangido) * 0.5 + S.branco(1.4) * 0.2, 700, 5) * np.sin(np.pi * t / 1.4)
    queda = sopro(0.8, 200, 1200, 0.7)
    tombo = baque(45, 1.2, 0.25, 1.4) + S.passa_baixa(graos(1.2, 120, 100, 2000, 0.01, (0.2, 1.0)), 2500) * S.env_exp(1.2, 0.35)
    tombo += batida_material("folha", 1.5)
    s = S.colar(rangido * 0.5, queda, 1.0)
    s = S.colar(s, tombo, 1.7)
    return S.normalizar(S.reverb(s[: S.amostras(seg)], 1.5, 0.25), 0.85)


def fogo_acender(i):
    s = sopro(0.7, 200, 2500, 1.0, 0.4) + graos(0.8, 60, 1500, 6000, 0.003, (0.2, 0.9))
    return S.normalizar(S.colar(s, baque(60, 0.4, 0.1, 0.5), 0.0), 0.65)


def tocha_apagar(i):
    s = S.passa_alta(S.rosa(1.0), 2500) * S.env_exp(1.0, 0.35, 0.01)
    s += graos(0.8, 80, 2000, 7000, 0.003, (0.1, 0.5))
    return S.normalizar(s, 0.5)


def porta(abrir):
    def f(i):
        seg = 0.9
        t = S.tempo(seg)
        fr = (180 if abrir else 150) + 70 * np.sin(2 * np.pi * 2.2 * t) * (1 if abrir else -1)
        pulsos = np.sin(2 * np.pi * np.cumsum(fr) / S.TAXA)
        rangido = S.ressonante(np.sign(pulsos) * 0.4 + S.branco(seg) * 0.1, 900, 6) * np.sin(np.pi * t / seg) ** 0.7
        s = rangido * 0.4
        s = S.colar(s, batida_material("madeira", 0.9), seg - 0.15 if not abrir else 0.0)
        return S.normalizar(s, 0.6)
    return f


# ================================================================== bichos

def esqueleto_chacoalha(i):
    s = np.zeros(1)
    for _ in range(int(R(14, 24))):
        osso = S.modal([R(1000, 1600), R(2200, 3200)], [R(0.01, 0.03), 0.01], [0.5, 0.3], 0.06)
        s = S.colar(s, osso * R(0.2, 0.7), R(0, 0.45))
    return S.normalizar(S.reverb(s, 0.8, 0.15), 0.55)


def esqueleto_ataque(i):
    s = esqueleto_chacoalha(i) * 0.6
    s = S.colar(s, sopro(0.25, 300, 2800, 0.8), 0.05)
    # um rangido seco: a mandíbula
    s = S.colar(s, voz(70, 0.35, [(400, 1.0, 4), (1100, 0.4, 6)], lambda x: 1 - 0.3 * x, 0.3) * 0.35, 0.0)
    return S.normalizar(s, 0.7)


def esqueleto_morre(i):
    s = np.zeros(1)
    for k in range(40):
        osso = S.modal([R(800, 1700), R(2000, 3400)], [R(0.02, 0.05), 0.015], [0.6, 0.3], 0.1)
        s = S.colar(s, osso * R(0.2, 0.8), 0.1 + (k / 40) ** 0.7 * 0.9 + R(-0.03, 0.03))
    s = S.colar(s, baque(80, 0.3, 0.05, 0.4), 0.15)
    return S.normalizar(S.reverb(s, 1.2, 0.2), 0.7)


def esqueleto_passo(i):
    return S.normalizar(S.modal([R(900, 1300), R(1900, 2600)], [0.02, 0.01], [0.6, 0.3], 0.08) + baque(120, 0.08, 0.01, 0.3), 0.35)


def aranha_chiado(i):
    seg = R(0.8, 1.3)
    s = S.passa_banda(S.branco(seg), 2500, 9000) * S.adsr(seg, 0.05, 0.1, 0.8, 0.4)
    s *= 1 + 0.4 * np.sin(2 * np.pi * 18 * S.tempo(seg))
    s += voz(45, seg, [(300, 0.6, 3), (800, 0.3, 4)], aspero=0.4) * S.adsr(seg, 0.1, 0.1, 0.6, 0.3) * 0.4
    return S.normalizar(s, 0.6)


def aranha_passos(i):
    s = np.zeros(1)
    t = 0.0
    while t < 0.9:
        s = S.colar(s, S.modal([R(2000, 3500)], [0.004], [1], 0.02) * R(0.3, 1.0), t)
        t += R(0.02, 0.05)
    return S.normalizar(s, 0.35)


def aranha_ataque(i):
    s = aranha_chiado(i)[: S.amostras(0.5)] * S.env_exp(0.5, 0.2)
    s = S.colar(s, baque(90, 0.2, 0.03, 0.8), 0.25)
    s = S.colar(s, S.passa_alta(S.branco(0.1), 3000) * S.env_exp(0.1, 0.02), 0.25)
    return S.normalizar(s, 0.75)


def aranha_morre(i):
    seg = 1.5
    t = S.tempo(seg)
    s = S.passa_banda(S.branco(seg), 1500, 7000) * S.env_exp(seg, 0.4, 0.01)
    s *= 1 + 0.6 * np.sin(2 * np.pi * (30 - 20 * t / seg) * t)
    s = S.colar(s, aranha_passos(i)[: S.amostras(0.6)] * 0.6, 0.2)
    return S.normalizar(s, 0.65)


def porco(i):
    seg = R(0.22, 0.38)
    forma = [(R(500, 650), 1.0, 6), (R(1100, 1350), 0.6, 8), (2400, 0.25, 8)]
    s = voz(R(150, 210), seg, forma, lambda x: 1 + 0.25 * np.sin(np.pi * x) - 0.2 * x, 0.04, nasal=0.04)
    s *= S.adsr(seg, 0.02, 0.05, 0.8, 0.1)
    if i % 2:
        s = S.colar(s, s * 0.8, seg + 0.05)
    return S.normalizar(s, 0.55)


def porco_dor(i):
    seg = 0.5
    s = voz(380, seg, [(900, 1.0, 5), (1900, 0.7, 7), (3200, 0.3, 8)], lambda x: 1 + 0.4 * np.sin(np.pi * x), 0.06, 0.05)
    return S.normalizar(s * S.adsr(seg, 0.01, 0.05, 0.9, 0.15), 0.7)


def javali_bufo(i):
    seg = R(0.35, 0.5)
    s = S.passa_banda(S.branco(seg), 300, 2500) * S.adsr(seg, 0.01, 0.1, 0.5, 0.2) * 0.9
    s += voz(R(70, 90), seg, [(350, 1.0, 4), (900, 0.5, 6)], lambda x: 1 - 0.3 * x, 0.25, 0.5) * 0.7
    return S.normalizar(S.saturar(s, 1.5), 0.65)


def javali_investida(i):
    seg = 0.8
    s = voz(85, seg, [(320, 1.0, 4), (800, 0.6, 5), (1600, 0.3, 7)], lambda x: 1 + 0.5 * x, 0.3, 0.5)
    s *= S.adsr(seg, 0.05, 0.1, 0.9, 0.2)
    return S.normalizar(S.saturar(s, 2.0), 0.8)


def javali_dor(i):
    seg = 0.45
    s = voz(200, seg, [(600, 1.0, 5), (1500, 0.6, 6)], lambda x: 1 + 0.3 * np.sin(np.pi * x), 0.3, 0.5)
    return S.normalizar(S.saturar(s * S.adsr(seg, 0.01, 0.05, 0.9, 0.12), 1.8), 0.7)


def vaca(i):
    """Mugido: grave, longo, com o 'mmm' fechado que abre em 'uuu'."""
    seg = R(1.1, 1.6)
    f0 = R(95, 125) * (1.0 if i < 3 else 1.7)  # 3 em diante: bezerro
    s = voz(f0, seg, [(R(380, 450), 1.0, 5), (R(800, 950), 0.45, 6), (2400, 0.08, 8)],
            lambda x: 1 + 0.18 * np.sin(np.pi * x) - 0.15 * x, 0.04, 0.03)
    s *= S.adsr(seg, 0.18, 0.2, 0.85, 0.35)
    fechado = S.passa_baixa(s, 700)
    x = np.linspace(0, 1, len(s))
    s = fechado * (1 - np.clip(x * 3, 0, 1)) + s * np.clip(x * 3, 0, 1)
    return S.normalizar(S.reverb(s, 1.2, 0.15), 0.6)


def galinha(i):
    """Cacarejo: tó-tó-tó... tóóó."""
    s = np.zeros(1)
    t = 0.0
    n = int(R(3, 6))
    for k in range(n):
        longo = k == n - 1 and i % 2 == 0
        d = 0.32 if longo else R(0.07, 0.11)
        c = voz(R(320, 420) * (1.25 if longo else 1.0), d, [(R(900, 1100), 1.0, 5), (R(1900, 2300), 0.6, 6), (3200, 0.2, 7)],
                lambda x: 1 + 0.3 * np.sin(np.pi * x), 0.05, 0.02) * S.adsr(d, 0.005, 0.03, 0.7, 0.04)
        s = S.colar(s, c, t)
        t += d + R(0.05, 0.12)
    return S.normalizar(s, 0.5)


def galo(i):
    """Cocoricó."""
    s = np.zeros(1)
    t = 0.0
    for d, sobe in [(0.16, 1.0), (0.14, 1.1), (0.18, 1.15), (0.75, 1.25)]:
        c = voz(380 * sobe, d, [(1000, 1.0, 5), (2100, 0.6, 6), (3300, 0.25, 7)],
                (lambda x: 1 + 0.1 * np.sin(np.pi * x) - 0.12 * x ** 2) if d > 0.5 else (lambda x: 1 + 0.15 * np.sin(np.pi * x)), 0.05, 0.02)
        s = S.colar(s, c * S.adsr(d, 0.01, 0.05, 0.8, 0.08), t)
        t += d + 0.03
    return S.normalizar(S.reverb(s, 1.5, 0.25), 0.6)


def pintinho(i):
    s = np.zeros(1)
    for k in range(int(R(2, 5))):
        d = R(0.06, 0.1)
        tt = S.tempo(d)
        f = R(3800, 4600) - 1500 * tt / d
        s = S.colar(s, np.sin(2 * np.pi * np.cumsum(f) / S.TAXA) * np.sin(np.pi * tt / d), k * R(0.15, 0.25))
    return S.normalizar(s, 0.4)


def horda_chega(i):
    """Corneta de guerra ao longe: a horda vem."""
    seg = 4.5
    t = S.tempo(seg)
    s = np.zeros(S.amostras(seg))
    for base, g in [(S.nota(38), 1.0), (S.nota(45), 0.5), (S.nota(50), 0.35)]:
        f = base * (1 + 0.006 * np.sin(2 * np.pi * 5 * t)) * (1 + 0.02 * np.clip(t / 0.4, 0, 1))
        fase = np.cumsum(f) / S.TAXA
        serra = 2 * (fase % 1.0) - 1
        s += serra * g
    s = S.passa_baixa(s, 1400)
    s = S.ressonante(s, 600, 2) * 0.6 + s * 0.6
    s *= S.adsr(seg, 0.6, 0.4, 0.8, 1.6)
    tambor = np.zeros(1)
    for k in range(6):
        tambor = S.colar(tambor, baque(55, 0.6, 0.12, 1.0), 0.4 + k * 0.55)
    s = S.mixar(s * 0.7, tambor * 0.5)
    return S.normalizar(S.reverb(s, 4.0, 0.45, 2500), 0.9)


def noite_vermelha(i):
    """Um sino grave e torto que avisa a noite vermelha."""
    seg = 9.0
    s = np.zeros(S.amostras(seg))
    for razao, g, d in [(1.0, 1.0, 3.5), (2.02, 0.5, 2.5), (2.76, 0.4, 2.0), (5.4, 0.2, 1.0), (0.5, 0.6, 4.0)]:
        s += S.seno(65 * razao, seg) * S.env_exp(seg, d, 0.004) * g
    s += S.fm(65, 1.41, 4, seg, 0.8) * S.env_exp(seg, 2.0) * 0.3
    return S.normalizar(S.reverb(s, 5.0, 0.5, 1800), 0.95)


# ================================================================== interface

def ui_clique(i):
    return S.normalizar(S.modal([R(1800, 2200), 4200], [0.008, 0.004], [1, 0.3], 0.04), 0.35)


def ui_passar(i):
    return S.normalizar(S.modal([2600], [0.004], [1], 0.02), 0.15)


def ui_abrir(i):
    s = S.passa_banda(S.rosa(0.25), 800, 5000) * S.env_exp(0.25, 0.07, 0.02) + batida_material("madeira", 0.5)
    return S.normalizar(s, 0.45)


def ui_fechar(i):
    s = S.passa_banda(S.rosa(0.2), 500, 3000) * S.env_exp(0.2, 0.05, 0.01) + batida_material("madeira", 0.4) * 0.8
    return S.normalizar(s, 0.4)


def ui_arrastar(i):
    return S.normalizar(S.passa_banda(S.rosa(0.15), 1500, 6000) * S.env_exp(0.15, 0.05, 0.01), 0.25)


def ui_soltar(i):
    return S.normalizar(baque(160, 0.12, 0.02, 0.5) + S.modal([900], [0.02], [0.3], 0.1), 0.4)


def ui_erro(i):
    s = S.colar(S.quadrada(180, 0.12, 4) * S.env_exp(0.12, 0.05), S.quadrada(150, 0.15, 4) * S.env_exp(0.15, 0.06), 0.1)
    return S.normalizar(S.passa_baixa(s, 2000), 0.35)


S.sinalizar(globals())


# ================================================================== a lista

def _uma(f):
    return lambda: [f(0)]



# ================================================================== Cb 0.22.0: arco e ferro

def arco_puxar(i):
    """A madeira do arco rangendo e a corda esticando (~1 s)."""
    seg = 0.95
    t = S.tempo(seg)
    rangido = S.passa_banda(S.branco(seg), 500, 1800) * (0.35 + 0.65 * (t / seg)) * 0.25
    # estalinhos da madeira dobrando
    rangido += graos(seg, 30, 300, 1400, 0.006, (0.1, 0.5)) * (t / seg)
    # a corda subindo de tom enquanto estica
    f = 95 + 60 * (t / seg) + R(-5, 5)
    corda = np.sin(2 * np.pi * np.cumsum(f) / S.TAXA) * 0.12 * (t / seg)
    s = (rangido + corda) * S.env_exp(seg, 5.0, 0.08)
    return S.normalizar(S.passa_baixa(s, 5000), 0.45)


def arco_soltar(i):
    """A corda batendo (tuang) e a flecha saindo zunindo."""
    s = S.corda(R(110, 130), 0.6, 0.7, 0.994) * 0.9
    s += baque(R(140, 170), 0.12, 0.015, 0.6)
    s = S.colar(s, sopro(0.35, R(900, 1200), R(4000, 6000), 0.5, 0.6) * 0.7, 0.01)
    return S.normalizar(S.reverb(s, 0.5, 0.08), 0.7)


def flecha_acerta(i):
    """Flecha entrando no bicho: tum seco e a haste vibrando."""
    s = baque(R(90, 120), 0.2, 0.03, 1.0)
    s += S.passa_banda(S.branco(0.08), 800, 3500) * S.env_exp(0.08, 0.01) * 0.7
    s = S.colar(s, S.modal([R(180, 220)], [0.12], [0.25], 0.3), 0.01)
    return S.normalizar(S.saturar(s, 1.5), 0.75)


def flecha_crava(i):
    """Flecha fincando no chão ou na madeira: toc e o tremido da haste."""
    s = S.modal([R(600, 900), R(1500, 2000)], [0.02, 0.01], [0.5, 0.25], 0.15)
    s += baque(R(150, 190), 0.12, 0.02, 0.5)
    trem = S.modal([R(160, 200)], [0.18], [0.3], 0.35) * (1 + 0.6 * np.sin(2 * np.pi * 28 * S.tempo(0.35)))
    s = S.colar(s, trem, 0.01)
    return S.normalizar(s, 0.6)


def quebrar_ferramenta(i):
    """Ferramenta quebrando: estalo, lascas e o ferro tilintando."""
    s = batida_material("madeira", 1.1)
    rachar = S.passa_banda(S.branco(0.35), 700, 5000) * S.env_exp(0.35, 0.06)
    s = S.colar(s, rachar, 0.0)
    s = S.colar(s, S.modal([R(2300, 2700), R(3900, 4400), R(5600, 6100)], [0.08, 0.05, 0.03], [0.3, 0.2, 0.12], 0.4), 0.06)
    s = S.colar(s, graos(0.4, 60, 1500, 6000, 0.004, (0.1, 0.6)) * S.env_exp(0.4, 0.15), 0.08)
    return S.normalizar(S.reverb(s, 0.6, 0.12), 0.8)


SONS = {
    # ambiente (loops)
    "amb_vento": lambda: [amb_vento()],
    "amb_ventania": lambda: [amb_ventania()],
    "amb_chuva": lambda: [amb_chuva()],
    "amb_chuva_teto": lambda: [amb_chuva_teto()],
    "amb_mar": lambda: [amb_mar()],
    "amb_rio": lambda: [amb_rio()],
    "amb_cachoeira": lambda: [amb_cachoeira()],
    "amb_grilos": lambda: [amb_grilos()],
    "amb_caverna": lambda: [amb_caverna()],
    "amb_fogo": lambda: [amb_fogo()],
    "amb_furacao": lambda: [amb_furacao()],
    "amb_tremor": lambda: [amb_tremor()],
    # natureza
    "passaro": lambda: variar(passaro, 6, 100),
    "coruja": lambda: variar(coruja, 2, 200),
    "trovao_perto": lambda: variar(trovao_perto, 3, 300),
    "trovao_longe": lambda: variar(trovao_longe, 3, 400),
    "raio_estalo": lambda: variar(raio_estalo, 2, 450),
    "folhas": lambda: variar(folhas, 3, 470),
    # jogador
    **{"passo_" + m: (lambda m=m: variar(passo(m), 4, 500 + hash(m) % 100)) for m in ["grama", "terra", "pedra", "areia", "madeira", "neve", "agua"]},
    "pulo": lambda: variar(pulo, 2, 600),
    "aterrissar": lambda: variar(aterrissar, 2, 610),
    **{"bater_" + m: (lambda m=m: variar(bater(m), 3, 620 + hash(m) % 50)) for m in ["terra", "pedra", "madeira", "folha", "areia", "neve"]},
    **{"quebrar_" + m: (lambda m=m: variar(quebrar(m), 2, 680 + hash(m) % 50)) for m in ["terra", "pedra", "madeira", "folha", "areia", "neve"]},
    **{"colocar_" + m: (lambda m=m: variar(colocar(m), 2, 740 + hash(m) % 50)) for m in ["terra", "pedra", "madeira"]},
    "machado": lambda: variar(machado, 3, 800),
    "balanco": lambda: variar(balanco, 3, 810),
    "acerto": lambda: variar(acerto, 3, 820),
    "acerto_osso": lambda: variar(acerto_osso, 3, 830),
    "dor": lambda: variar(dor, 2, 840),
    "comer": lambda: variar(comer, 3, 850),
    "pegar_item": lambda: variar(pegar_item, 3, 860),
    "criar_item": lambda: variar(criar_item, 2, 870),
    "subir_nivel": _uma(subir_nivel),
    "investida": lambda: variar(investida, 2, 880),
    "furia_cheia": _uma(furia_cheia),
    "morte": _uma(morte),
    "respingo": lambda: variar(respingo, 2, 890),
    "nadar": lambda: variar(nadar, 3, 900),
    "arvore_cai": lambda: variar(arvore_cai, 2, 910),
    "fogo_acender": _uma(fogo_acender),
    "tocha_apagar": _uma(tocha_apagar),
    "porta_abrir": lambda: variar(porta(True), 2, 920),
    "porta_fechar": lambda: variar(porta(False), 2, 930),
    # bichos
    "esqueleto_chacoalha": lambda: variar(esqueleto_chacoalha, 3, 1000),
    "esqueleto_ataque": lambda: variar(esqueleto_ataque, 2, 1010),
    "esqueleto_morre": lambda: variar(esqueleto_morre, 2, 1020),
    "esqueleto_passo": lambda: variar(esqueleto_passo, 3, 1030),
    "aranha_chiado": lambda: variar(aranha_chiado, 2, 1040),
    "aranha_passos": lambda: variar(aranha_passos, 2, 1050),
    "aranha_ataque": lambda: variar(aranha_ataque, 2, 1060),
    "aranha_morre": _uma(aranha_morre),
    "porco": lambda: variar(porco, 4, 1070),
    "porco_dor": lambda: variar(porco_dor, 2, 1080),
    "javali_bufo": lambda: variar(javali_bufo, 3, 1090),
    "javali_investida": _uma(javali_investida),
    "javali_dor": lambda: variar(javali_dor, 2, 1100),
    "vaca": lambda: variar(vaca, 3, 1110),
    "bezerro": lambda: [vaca(3), vaca(4)],
    "galinha": lambda: variar(galinha, 3, 1120),
    "galo": _uma(galo),
    "pintinho": lambda: variar(pintinho, 2, 1130),
    "horda_chega": _uma(horda_chega),
    "noite_vermelha": _uma(noite_vermelha),
    # interface
    "ui_clique": lambda: variar(ui_clique, 2, 1200),
    "ui_passar": _uma(ui_passar),
    "ui_abrir": _uma(ui_abrir),
    "ui_fechar": _uma(ui_fechar),
    "ui_arrastar": _uma(ui_arrastar),
    "ui_soltar": _uma(ui_soltar),
    "ui_erro": _uma(ui_erro),
    # arco e ferro (Cb 0.22.0)
    "arco_puxar": lambda: variar(arco_puxar, 2, 1300),
    "arco_soltar": lambda: variar(arco_soltar, 3, 1310),
    "flecha_acerta": lambda: variar(flecha_acerta, 3, 1320),
    "flecha_crava": lambda: variar(flecha_crava, 3, 1330),
    "quebrar_ferramenta": _uma(quebrar_ferramenta),
}


def gerar(pasta, nomes=None):
    for nome, fazer in SONS.items():
        if nomes and nome not in nomes:
            continue
        S.semente(abs(hash(nome)) % 100000)
        lista = fazer()
        for k, s in enumerate(lista):
            arq = os.path.join(pasta, f"{nome}.ogg" if len(lista) == 1 else f"{nome}_{k + 1}.ogg")
            S.salvar(arq, S.suave(s, 0.004) if not nome.startswith("amb_") else s, 4)
        print(nome, len(lista), flush=True)


if __name__ == "__main__":
    gerar(sys.argv[1], sys.argv[2:])
