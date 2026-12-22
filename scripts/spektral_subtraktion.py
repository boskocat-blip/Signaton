"""Spectral subtraction från scratch (fas 2, vecka 8).

Innehåll:
- egen STFT/ISTFT (Hann, 512 sampel, hopp 128, weighted overlap-add) som är
  lätt att skriva likadant i R,
- tre brusskattningar: från inledningen (första 0,1 s), från de tystaste
  ramarna (percentil, en enkel VAD) och orakel (det sanna bruset, för jämförelse),
- förstärkningsfunktionen för power spectral subtraction med översubtraktion
  alfa och spektralgolv beta (Berouti m.fl. 1979),
- mått på musikaliskt brus och brusreduktion i pauser.

fs = 16 000 Hz, signaler som float i [−1, 1].
"""
import numpy as np

FS = 16_000
NFFT = 512             # 32 ms
HOPP = 128             # 8 ms, 75 % överlapp
EPS = 1e-12


# ---------------------------------------------------------------- STFT

def hann(n):
    """Periodiskt Hann-fönster (samma som scipy.signal.get_window('hann', n))."""
    return 0.5 - 0.5 * np.cos(2 * np.pi * np.arange(n) / n)


def stft(x, nfft=NFFT, hopp=HOPP):
    """Ramar med start i −nfft/2 (nollutfyllnad i båda ändar), Hann, rfft.
    Returnerar en matris (ramar × frekvenser), nfft/2 + 1 frekvenser."""
    pad = nfft // 2
    antal = int(np.ceil((len(x) + 2 * pad - nfft) / hopp)) + 1
    xp = np.zeros((antal - 1) * hopp + nfft)
    xp[pad:pad + len(x)] = x
    idx = np.arange(nfft)[None, :] + hopp * np.arange(antal)[:, None]
    return np.fft.rfft(xp[idx] * hann(nfft), axis=1)


def istft(X, n, nfft=NFFT, hopp=HOPP):
    """Weighted overlap-add: varje ram fönstras igen, summeras och delas med
    summan av fönster² så att istft(stft(x)) == x."""
    w = hann(nfft)
    antal = X.shape[0]
    ramar = np.fft.irfft(X, nfft, axis=1) * w
    y = np.zeros((antal - 1) * hopp + nfft)
    norm = np.zeros_like(y)
    for m in range(antal):
        y[m * hopp:m * hopp + nfft] += ramar[m]
        norm[m * hopp:m * hopp + nfft] += w ** 2
    pad = nfft // 2
    return y[pad:pad + n] / np.maximum(norm[pad:pad + n], EPS)


def hela_ramar(n, nfft=NFFT, hopp=HOPP, slut=None):
    """Index för ramar som ligger helt inne i signalen (inom de första `slut`
    samplen om slut anges). Kantramar med nollor räknas inte med."""
    pad = nfft // 2
    antal = int(np.ceil((n + 2 * pad - nfft) / hopp)) + 1
    start = np.arange(antal) * hopp - pad            # första samplet i ramen
    grans = n if slut is None else min(slut, n)
    return np.where((start >= 0) & (start + nfft <= grans))[0]


# ---------------------------------------------------------------- brusskattning

def brus_inledning(Y, n, langd_s=0.1, fs=FS):
    """Brusets effektspektrum = medel av |Y|² över de ramar som ligger helt
    inom de första langd_s sekunderna (antar att talet börjar med en paus)."""
    m = hela_ramar(n, slut=int(langd_s * fs))
    return np.mean(np.abs(Y[m]) ** 2, axis=0)


def brus_percentil(Y, n, andel=0.2):
    """Enkel VAD: brusets effektspektrum = medel över de andel·M tystaste
    ramarna (lägst total energi). Kräver ingen paus i början."""
    m = hela_ramar(n)
    energi = np.sum(np.abs(Y[m]) ** 2, axis=1)
    k = max(1, int(np.ceil(andel * len(m))))
    tysta = m[np.argsort(energi, kind="stable")[:k]]
    return np.mean(np.abs(Y[tysta]) ** 2, axis=0)


def brus_orakel(brus_sig):
    """Medeleffektspektrum för det sanna bruset (kräver facit, bara för jämförelse)."""
    B = stft(brus_sig)
    m = hela_ramar(len(brus_sig))
    return np.mean(np.abs(B[m]) ** 2, axis=0)


# ---------------------------------------------------------------- spectral subtraction

def forstarkning(Y, P_b, alfa=2.0, beta=0.02):
    """Power spectral subtraction med översubtraktion och spektralgolv:
        |Ŝ|² = max(|Y|² − alfa·P̂_b, beta·P̂_b)  →  G = √( |Ŝ|² / |Y|² ), högst 1."""
    P_y = np.abs(Y) ** 2
    P_s = np.maximum(P_y - alfa * P_b, beta * P_b)
    return np.minimum(np.sqrt(P_s / (P_y + EPS)), 1.0)


def spektral_subtraktion(y, metod="inledning", alfa=2.0, beta=0.02, brus_sig=None):
    """Hela kedjan: STFT → brusskattning → förstärkning → ISTFT med brusig fas.
    Returnerar (ŝ, G)."""
    Y = stft(y)
    if metod == "inledning":
        P_b = brus_inledning(Y, len(y))
    elif metod == "percentil":
        P_b = brus_percentil(Y, len(y))
    elif metod == "orakel":
        P_b = brus_orakel(brus_sig)
    else:
        raise ValueError(f"okänd brusskattning: {metod}")
    G = forstarkning(Y, P_b, alfa, beta)
    return istft(G * Y, len(y)), G


# ---------------------------------------------------------------- mått

def pausramar(ren, troskel=1e-6):
    """Ramar (helt inne i signalen) där det rena talet i praktiken är tyst."""
    S = stft(ren)
    m = hela_ramar(len(ren))
    energi = np.mean(np.abs(S[m]) ** 2, axis=1)
    return m[energi < troskel * energi.max()]


def brusreduktion(ren, brusig, est):
    """Brusreduktion i pauserna (dB): hur mycket svagare signalen är där
    talet är tyst, efter behandlingen jämfört med före."""
    m = pausramar(ren)
    fore = np.sum(np.abs(stft(brusig)[m]) ** 2)
    efter = np.sum(np.abs(stft(est)[m]) ** 2)
    return 10 * np.log10(fore / (efter + EPS))


def musikaliskt_brus(S_hat, P_ref, ren, c=1.0):
    """Andel tid–frekvenspunkter i pauserna där det som släpps igenom är minst
    lika starkt som brusets medeleffekt: |Ŝ|² > c·P_ref. I en paus borde allt
    vara svagt; spridda starka punkter hörs som korta toner = musikaliskt brus."""
    m = pausramar(ren)
    return float(np.mean(np.abs(S_hat[m, 1:-1]) ** 2 > c * P_ref[1:-1]))   # utan DC och Nyquist
