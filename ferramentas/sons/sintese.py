"""Sintetizador do New Begins: tudo que soa no jogo sai daqui, feito por código.

Peças pequenas (ruídos, osciladores, filtros, envelopes, corda dedilhada,
sinos FM, reverb) que os scripts `efeitos.py` e `musica.py` combinam.
Os sinais são arrays numpy float (mono ou estéreo [n, 2]) em TAXA Hz.
"""
import os
import subprocess
import tempfile
import wave

import numpy as np
from scipy import signal

TAXA = 44100
rng = np.random.default_rng(7)


def semente(n):
    global rng
    rng = np.random.default_rng(n)


def amostras(segundos):
    return max(1, int(round(segundos * TAXA)))


def tempo(segundos):
    return np.arange(amostras(segundos)) / TAXA


# ------------------------------------------------------------------ ruídos

def branco(segundos):
    return rng.uniform(-1, 1, amostras(segundos))


def rosa(segundos):
    """Ruído rosa (1/f): mais natural, como vento e chuva."""
    n = amostras(segundos)
    b = branco(n / TAXA)
    f = np.fft.rfft(b)
    k = np.arange(len(f))
    k[0] = 1
    f /= np.sqrt(k)
    s = np.fft.irfft(f, n)
    return s / (np.max(np.abs(s)) + 1e-9)


def marrom(segundos):
    """Ruído marrom (1/f²): ronco grave (trovão, mar longe)."""
    s = np.cumsum(branco(segundos))
    s = s - signal.lfilter([1], [1, -0.999], s) * 0.001
    s = passa_alta(s, 15)
    return s / (np.max(np.abs(s)) + 1e-9)


# ------------------------------------------------------------------ filtros

def _sos(tipo, freq, ordem=2):
    nyq = TAXA / 2
    if isinstance(freq, (list, tuple)):
        f = [min(max(x / nyq, 1e-4), 0.999) for x in freq]
    else:
        f = min(max(freq / nyq, 1e-4), 0.999)
    return signal.butter(ordem, f, btype=tipo, output="sos")


def passa_baixa(s, freq, ordem=2):
    return signal.sosfilt(_sos("low", freq, ordem), s, axis=0)


def passa_alta(s, freq, ordem=2):
    return signal.sosfilt(_sos("high", freq, ordem), s, axis=0)


def passa_banda(s, baixo, alto, ordem=2):
    return signal.sosfilt(_sos("band", [baixo, alto], ordem), s, axis=0)


def ressonante(s, freq, q=8.0):
    """Filtro de pico (soa 'tom' dentro do ruído)."""
    b, a = signal.iirpeak(min(freq, TAXA / 2 - 10) / (TAXA / 2), q)
    return signal.lfilter(b, a, s)


def filtro_variavel(s, freqs, tipo="low", bloco=256):
    """Filtro cujo corte muda com o tempo (freqs: array por amostra)."""
    out = np.zeros_like(s)
    zi = None
    for i in range(0, len(s), bloco):
        f = float(np.mean(freqs[i:i + bloco]))
        sos = _sos(tipo, max(f, 20.0))
        if zi is None:
            zi = signal.sosfilt_zi(sos) * 0
        out[i:i + bloco], zi = signal.sosfilt(sos, s[i:i + bloco], zi=zi)
    return out


# ------------------------------------------------------------------ envelopes

def env_exp(segundos, decai, ataque=0.002):
    t = tempo(segundos)
    e = np.exp(-t / max(decai, 1e-4))
    a = np.clip(t / max(ataque, 1e-5), 0, 1)
    return e * a


def adsr(segundos, a=0.01, d=0.1, s=0.7, r=0.2):
    n = amostras(segundos)
    na, nd, nr = amostras(a), amostras(d), amostras(r)
    ns = max(n - na - nd - nr, 0)
    e = np.concatenate([
        np.linspace(0, 1, na, endpoint=False),
        np.linspace(1, s, nd, endpoint=False),
        np.full(ns, s),
        np.linspace(s, 0, nr),
    ])
    return _ajustar(e, n)


def _ajustar(x, n):
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros(n - len(x))])


def suave(x, segundos=0.02):
    """Entrada e saída rápidas, sem estalo."""
    n = min(amostras(segundos), len(x) // 2)
    if n < 2:
        return x
    j = np.linspace(0, 1, n)
    x = x.copy()
    if x.ndim == 1:
        x[:n] *= j
        x[-n:] *= j[::-1]
    else:
        x[:n] *= j[:, None]
        x[-n:] *= j[::-1, None]
    return x


# ------------------------------------------------------------------ osciladores

def seno(freq, segundos, fase=0.0):
    t = tempo(segundos)
    if np.ndim(freq):
        return np.sin(2 * np.pi * np.cumsum(freq) / TAXA + fase)
    return np.sin(2 * np.pi * freq * t + fase)


def serra(freq, segundos, harmonicos=24):
    """Serra com harmônicos limitados (sem chiado)."""
    t = tempo(segundos)
    s = np.zeros_like(t)
    for k in range(1, harmonicos + 1):
        if freq * k > TAXA / 2.2:
            break
        s += np.sin(2 * np.pi * freq * k * t) / k
    return s * 0.6


def quadrada(freq, segundos, harmonicos=16):
    t = tempo(segundos)
    s = np.zeros_like(t)
    for k in range(1, harmonicos * 2, 2):
        if freq * k > TAXA / 2.2:
            break
        s += np.sin(2 * np.pi * freq * k * t) / k
    return s * 0.8


def fm(portadora, razao, indice, segundos, decai_indice=None):
    """Sino/madeira FM: portadora modulada por razao*portadora."""
    t = tempo(segundos)
    idx = indice * (np.exp(-t / decai_indice) if decai_indice else 1.0)
    mod = np.sin(2 * np.pi * portadora * razao * t)
    return np.sin(2 * np.pi * portadora * t + idx * mod)


def modal(freqs, decais, ganhos, segundos):
    """Batida em material: soma de senos que decaem (madeira, pedra, osso)."""
    t = tempo(segundos)
    s = np.zeros_like(t)
    for f, d, g in zip(freqs, decais, ganhos):
        s += g * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / d)
    return s


def corda(freq, segundos, brilho=0.5, abafa=0.996):
    """Corda dedilhada (Karplus-Strong)."""
    n = amostras(segundos)
    p = max(2, int(TAXA / freq))
    buf = rng.uniform(-1, 1, p)
    buf = passa_baixa(buf, 1500 + 9000 * brilho)
    out = np.zeros(n)
    for i in range(n):
        v = buf[i % p]
        out[i] = v
        buf[i % p] = abafa * 0.5 * (v + buf[(i + 1) % p])
    return out


def corda_rapida(freq, segundos, brilho=0.5, abafa=0.996):
    """Karplus-Strong vetorizado por períodos (bem mais rápido)."""
    n = amostras(segundos)
    p = max(2, int(round(TAXA / freq)))
    buf = rng.uniform(-1, 1, p)
    buf = passa_baixa(buf, 1500 + 9000 * brilho)
    blocos = []
    total = 0
    while total < n:
        blocos.append(buf.copy())
        total += p
        buf = abafa * 0.5 * (buf + np.roll(buf, -1))
    return np.concatenate(blocos)[:n]


# ------------------------------------------------------------------ espaço

def reverb(s, segundos=2.0, umido=0.3, brilho=4000, pre=0.012, largura=1.0):
    """Reverb por convolução com uma resposta sintética (ruído que decai).
    Devolve estéreo."""
    if s.ndim == 1:
        s = np.stack([s, s], axis=1)
    n = amostras(segundos)
    t = np.arange(n) / TAXA
    canais = []
    for c in range(2):
        ir = rng.uniform(-1, 1, n) * np.exp(-t * 6.9 / segundos)
        ir = passa_baixa(ir, brilho)
        ir = np.concatenate([np.zeros(amostras(pre + 0.004 * c * largura)), ir])
        ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
        canais.append(signal.fftconvolve(s[:, c], ir)[: len(s) + n])
    mol = np.stack(canais, axis=1)
    seco = np.concatenate([s, np.zeros((len(mol) - len(s), 2))])
    return seco * (1 - umido) + mol * umido * 1.6


def estereo(s, pan=0.0):
    """Mono -> estéreo com pan (-1 esquerda, 1 direita)."""
    if s.ndim == 2:
        return s
    a = (pan + 1) * np.pi / 4
    return np.stack([s * np.cos(a), s * np.sin(a)], axis=1)


def mixar(*partes):
    """Soma sinais de tamanhos diferentes (estéreo vence)."""
    n = max(len(p) for p in partes)
    est = any(p.ndim == 2 for p in partes)
    out = np.zeros((n, 2) if est else n)
    for p in partes:
        if est and p.ndim == 1:
            p = estereo(p)
        out[: len(p)] += p
    return out


def colar(base, parte, em_segundos, ganho=1.0):
    """Põe `parte` dentro de `base` a partir de `em_segundos` (cresce se precisar)."""
    i = amostras(em_segundos)
    if base.ndim == 2 and parte.ndim == 1:
        parte = estereo(parte)
    if base.ndim == 1 and parte.ndim == 2:
        base = estereo(base)
    fim = i + len(parte)
    if fim > len(base):
        extra = np.zeros((fim - len(base),) + base.shape[1:])
        base = np.concatenate([base, extra])
    base[i:fim] += parte * ganho
    return base


def normalizar(s, pico=0.89):
    m = np.max(np.abs(s))
    return s * (pico / m) if m > 0 else s


def saturar(s, forca=1.5):
    return np.tanh(s * forca) / np.tanh(forca)


def loop(s, cruzar=1.0):
    """Faz o som dar a volta sem emenda: o fim se mistura no começo."""
    n = amostras(cruzar)
    if len(s) <= 2 * n:
        return s
    corpo = s[:-n].copy()
    fim = s[-n:]
    j = np.linspace(0, 1, n)
    if s.ndim == 2:
        j = j[:, None]
    corpo[:n] = corpo[:n] * j + fim * (1 - j)
    return corpo


def compressor(s, limiar=0.5, razao=3.0, ataque=0.005, solta=0.15):
    nivel = np.abs(s) if s.ndim == 1 else np.max(np.abs(s), axis=1)
    a = np.exp(-1 / (TAXA * ataque))
    r = np.exp(-1 / (TAXA * solta))
    env = signal.lfilter([1 - r], [1, -r], nivel)
    env = np.maximum(env, signal.lfilter([1 - a], [1, -a], nivel))
    ganho = np.where(env > limiar, (limiar + (env - limiar) / razao) / (env + 1e-9), 1.0)
    return s * (ganho if s.ndim == 1 else ganho[:, None])


# ------------------------------------------------------------------ salvar

def salvar(caminho, s, qualidade=5, mono=None):
    """Grava em .ogg (Vorbis) via ffmpeg."""
    s = np.asarray(s, dtype=np.float64)
    s = np.nan_to_num(s)
    if np.max(np.abs(s)) > 0.999:
        s = s / np.max(np.abs(s)) * 0.999
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    canais = 1 if s.ndim == 1 else 2
    dados = (s * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        nome = tmp.name
    with wave.open(nome, "wb") as w:
        w.setnchannels(canais)
        w.setsampwidth(2)
        w.setframerate(TAXA)
        w.writeframes(dados.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", nome, "-c:a", "libvorbis", "-q:a", str(qualidade), caminho], check=True)
    os.unlink(nome)


def nota(n):
    """Frequência da nota MIDI n."""
    return 440.0 * 2 ** ((n - 69) / 12)


# ------------------------------------------------------------------ somas de tamanhos diferentes

class Sinal(np.ndarray):
    """Array de áudio que aceita somar/multiplicar com outro de outro tamanho:
    o mais curto é completado com silêncio (assim dá para juntar um baque de
    0,2 s com um chiado de 0,3 s sem conta)."""

    def __array_ufunc__(self, ufunc, method, *entradas, **kw):
        arrs = [x.view(np.ndarray) if isinstance(x, np.ndarray) else x for x in entradas]
        if "out" in kw:
            kw["out"] = tuple(o.view(np.ndarray) if isinstance(o, np.ndarray) else o for o in kw["out"])
        if (method == "__call__" and ufunc in (np.add, np.subtract, np.multiply) and len(arrs) == 2
                and all(isinstance(a, np.ndarray) and a.ndim >= 1 for a in arrs)
                and arrs[0].shape[0] != arrs[1].shape[0]):
            n = max(a.shape[0] for a in arrs)
            novos = []
            for a in arrs:
                if a.shape[0] < n:
                    a = np.concatenate([a, np.zeros((n - a.shape[0],) + a.shape[1:])])
                novos.append(a)
            a, b = novos
            if a.ndim != b.ndim:  # mono com estéreo
                a = a[:, None] if a.ndim == 1 else a
                b = b[:, None] if b.ndim == 1 else b
            arrs = [a, b]
            kw.pop("out", None)
        res = getattr(ufunc, method)(*arrs, **kw)
        if isinstance(res, np.ndarray):
            return res.view(Sinal)
        return res


def sinalizar(modulo_globais):
    """Faz todas as funções do módulo devolverem Sinal."""
    import functools
    import types
    for nome, f in list(modulo_globais.items()):
        if isinstance(f, types.FunctionType) and f.__module__ == modulo_globais["__name__"] and nome not in ("sinalizar", "salvar"):
            def embrulho(f=f):
                @functools.wraps(f)
                def g(*a, **k):
                    r = f(*a, **k)
                    if isinstance(r, np.ndarray) and not isinstance(r, Sinal):
                        return r.view(Sinal)
                    if isinstance(r, list):
                        return [x.view(Sinal) if isinstance(x, np.ndarray) else x for x in r]
                    return r
                return g
            modulo_globais[nome] = embrulho()


sinalizar(globals())
