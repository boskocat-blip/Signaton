"""Testbädd och utvärdering för röstförbättring (fas 2, vecka 7–11).

Modulen innehåller:
- syntetiskt tal och tre brustyper (vitt, rosa, babbel),
- blandning av tal och brus vid ett exakt SNR,
- objektiva metriker: SNR, segmentellt SNR och SI-SDR,
- STFT/ISTFT och orakel-masker (IBM, IRM, ideal Wiener) som övre gräns,
- en enkel klassisk baslinje (bandpass 300–3400 Hz från vecka 4).

Alla funktioner arbetar med fs = 16 000 Hz och float-signaler i [−1, 1].
"""
import numpy as np
from scipy import signal as sg

FS = 16_000
NFFT = 512            # STFT-fönster 32 ms
HOPP = 128            # 8 ms, 75 % överlapp (Hann uppfyller COLA)
EPS = 1e-12

FORMANTER = {          # (formanter i Hz, bandbredder i Hz), vecka 5
    "a": ([700, 1220, 2600], [80, 90, 120]),
    "i": ([270, 2290, 3010], [60, 100, 120]),
    "u": ([300, 870, 2240], [60, 90, 120]),
}


# ---------------------------------------------------------------- signaler

def _pulstag(f0_start, f0_slut, n, fs=FS):
    """Pulståg vars grundton glider linjärt från f0_start till f0_slut."""
    f0 = np.linspace(f0_start, f0_slut, n)
    fas = np.cumsum(f0) / fs                       # antal perioder hittills
    x = np.zeros(n)
    x[1:][np.diff(np.floor(fas)) > 0] = 1.0        # en puls per ny period
    return x


def _formantfilter(x, formanter, bandbredder, fs=FS):
    """Kaskad av andra ordningens resonatorer (en per formant)."""
    for f, b in zip(formanter, bandbredder):
        r = np.exp(-np.pi * b / fs)
        theta = 2 * np.pi * f / fs
        x = sg.lfilter([1 - r], [1, -2 * r * np.cos(theta), r * r], x)
    return x


def _ramp(n, fs=FS, ms=20):
    """Amplitudhölje med mjuk start och slut (undviker klick)."""
    k = min(int(ms * fs / 1000), n // 2)
    h = np.ones(n)
    h[:k] = np.linspace(0, 1, k)
    h[n - k:] = np.linspace(1, 0, k)
    return h


def syntetiskt_tal(rng, langd=2.0, fs=FS):
    """Talliknande signal: vokaler med glidande grundton, korta frikativor
    ("s"-liknande högfrekvent brus) och pauser. Normerad till max 0,9."""
    n_tot = int(langd * fs)
    x = np.zeros(n_tot)
    pos = int(rng.uniform(0.15, 0.25) * fs)          # börjar med en paus
    while pos < n_tot - int(0.25 * fs):
        if rng.random() < 0.3:                         # frikativa
            n = int(rng.uniform(0.06, 0.12) * fs)
            seg = sg.lfilter(*sg.butter(4, 4000, "highpass", fs=fs), rng.standard_normal(n))
            seg = 0.25 * seg / np.max(np.abs(seg))
        else:                                          # vokal
            n = int(rng.uniform(0.12, 0.30) * fs)
            f0 = rng.uniform(100, 220)
            form, bw = FORMANTER[rng.choice(list(FORMANTER))]
            seg = _formantfilter(_pulstag(f0, f0 * rng.uniform(0.85, 1.15), n, fs), form, bw, fs)
            seg = rng.uniform(0.5, 1.0) * seg / np.max(np.abs(seg))
        n = min(n, n_tot - pos)
        x[pos:pos + n] += seg[:n] * _ramp(n, fs)
        pos += n + int(rng.uniform(0.03, 0.20) * fs)   # paus mellan ljuden
    return 0.9 * x / np.max(np.abs(x))


def brus(typ, n, rng, fs=FS):
    """Brus av typen 'vitt', 'rosa' (1/f-effekt) eller 'babbel' (sex syntetiska
    talare samtidigt). Normerat till RMS = 1."""
    if typ == "vitt":
        b = rng.standard_normal(n)
    elif typ == "rosa":
        spek = np.fft.rfft(rng.standard_normal(n))
        f = np.fft.rfftfreq(n, 1 / fs)
        spek[1:] /= np.sqrt(f[1:])                    # effekt ∝ 1/f
        spek[0] = 0
        b = np.fft.irfft(spek, n)
    elif typ == "babbel":
        # varje talare förskjuts cirkulärt så att pauserna hamnar på olika ställen
        b = sum(np.roll(syntetiskt_tal(rng, n / fs, fs), rng.integers(n)) for _ in range(6))
    else:
        raise ValueError(f"okänd brustyp: {typ}")
    b = b - b.mean()
    return b / np.sqrt(np.mean(b ** 2))


def blanda(ren, brus_sig, snr_db):
    """Skalar bruset så att SNR blir exakt snr_db och returnerar (brusig, skalat brus)."""
    p_s = np.mean(ren ** 2)
    p_n = np.mean(brus_sig ** 2)
    g = np.sqrt(p_s / (p_n * 10 ** (snr_db / 10)))
    return ren + g * brus_sig, g * brus_sig


# ---------------------------------------------------------------- metriker

def snr(ren, est):
    """SNR i dB: allt som skiljer est från ren räknas som fel."""
    return 10 * np.log10(np.sum(ren ** 2) / (np.sum((ren - est) ** 2) + EPS))


def si_sdr(ren, est):
    """Skalinvariant SDR i dB (Le Roux m.fl. 2019)."""
    ren = ren - ren.mean()
    est = est - est.mean()
    alfa = np.dot(est, ren) / (np.dot(ren, ren) + EPS)   # optimal skalning
    mal = alfa * ren
    fel = est - mal
    return 10 * np.log10(np.sum(mal ** 2) / (np.sum(fel ** 2) + EPS))


def seg_snr(ren, est, ram=400, hopp=160, gr=(-10.0, 35.0)):
    """Segmentellt SNR: SNR per ram (25 ms), begränsat till [−10, 35] dB och
    medelvärdesbildat över ramar där talet är aktivt."""
    antal = 1 + (len(ren) - ram) // hopp
    idx = np.arange(ram)[None, :] + hopp * np.arange(antal)[:, None]
    s, e = ren[idx], (ren - est)[idx]
    p_s = np.sum(s ** 2, axis=1)
    varden = np.clip(10 * np.log10(p_s / (np.sum(e ** 2, axis=1) + EPS) + EPS), *gr)
    aktiv = p_s > 1e-4 * p_s.max()                       # hoppa över pauser
    return float(varden[aktiv].mean())


# ---------------------------------------------------------------- STFT och orakel

def stft(x, fs=FS):
    _, _, X = sg.stft(x, fs, window="hann", nperseg=NFFT, noverlap=NFFT - HOPP)
    return X


def istft(X, n, fs=FS):
    _, x = sg.istft(X, fs, window="hann", nperseg=NFFT, noverlap=NFFT - HOPP)
    return x[:n]


def orakel_mask(ren, brus_sig, typ):
    """Ideal mask beräknad från de rena komponenterna (kräver facit).
    'ibm' = ideal binär mask, 'irm' = ideal ratio mask, 'wiener' = ideal Wiener."""
    S, N = np.abs(stft(ren)) ** 2, np.abs(stft(brus_sig)) ** 2
    if typ == "ibm":
        return (S > N).astype(float)
    if typ == "irm":
        return np.sqrt(S / (S + N + EPS))
    if typ == "wiener":
        return S / (S + N + EPS)
    raise ValueError(f"okänd mask: {typ}")


def tillampa_mask(brusig, mask):
    """Multiplicerar brusiga STFT:n med masken och går tillbaka till tidsdomänen."""
    return istft(stft(brusig) * mask, len(brusig))


def bandpass(x, lag=300, hog=3400, fs=FS):
    """Klassisk baslinje (vecka 4): Butterworth 4:e ordningen, nollfas."""
    sos = sg.butter(4, [lag, hog], "bandpass", fs=fs, output="sos")
    return sg.sosfiltfilt(sos, x)
