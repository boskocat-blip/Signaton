"""Feature-pipeline för Signaton LIA (vecka 6).

Från rå ljudsignal till features per ram och per fil:

    WAV → float [−1, 1] → förbetoning → ramar (25 ms, hopp 10 ms)
        → RMS, ZCR
        → Hann + FFT → effektspektrum → mel-filterbank → log-mel → DCT → MFCC

Modulen bygger på veckorna 2–5 (WAV/PCM, FFT och fönster, filter, STFT och mel)
och används av notebooks/vecka_06_pipeline.ipynb. Resultatet läses i R av R/vecka_06_features.R.
"""
from pathlib import Path

import numpy as np
import pandas as pd
from scipy.fft import dct
from scipy.io import wavfile

FS = 16000
RAM = 400        # 25 ms
HOPP = 160       # 10 ms
NFFT = 512
N_MELS = 40
N_MFCC = 13
ALFA = 0.97      # förbetoning
EPS = 1e-10


def las_wav(path):
    """Läser en WAV-fil och returnerar (signal som float i [−1, 1], samplingsfrekvens)."""
    fs, data = wavfile.read(path)
    if data.ndim > 1:                       # stereo → mono
        data = data.mean(axis=1)
    if np.issubdtype(data.dtype, np.integer):
        data = data / float(np.iinfo(data.dtype).max + 1)
    return data.astype(np.float64), fs


def forbetona(x, alfa=ALFA):
    """Förbetoning y[n] = x[n] − α·x[n−1]: ett enkelt högpassfilter (FIR) som lyfter höga frekvenser."""
    return np.append(x[0], x[1:] - alfa * x[:-1])


def dela_i_ramar(x, ram=RAM, hopp=HOPP):
    """Delar signalen i överlappande ramar. Returnerar en matris (antal ramar × ram)."""
    if len(x) < ram:
        x = np.pad(x, (0, ram - len(x)))
    antal = 1 + (len(x) - ram) // hopp
    index = np.arange(ram)[None, :] + hopp * np.arange(antal)[:, None]
    return x[index]


def rms(ramar):
    """Root mean square per ram: √(medel(x²))."""
    return np.sqrt(np.mean(ramar ** 2, axis=1))


def rms_db(ramar):
    """RMS i dBFS: 20·log10(RMS)."""
    return 20 * np.log10(rms(ramar) + EPS)


def zcr(ramar):
    """Zero crossing rate: andel intilliggande sampelpar med teckenbyte (0 … 1)."""
    tecken = np.signbit(ramar)
    return np.mean(tecken[:, 1:] != tecken[:, :-1], axis=1)


def hann(n):
    """Periodiskt Hann-fönster (samma som scipy.signal.get_window('hann', n))."""
    return 0.5 - 0.5 * np.cos(2 * np.pi * np.arange(n) / n)


def effektspektrum(ramar, nfft=NFFT):
    """|FFT|² av varje Hann-fönstrad ram. Returnerar (antal ramar × nfft/2 + 1)."""
    return np.abs(np.fft.rfft(ramar * hann(ramar.shape[1]), nfft, axis=1)) ** 2


def hz_till_mel(f):
    return 2595 * np.log10(1 + np.asarray(f, dtype=float) / 700)


def mel_till_hz(m):
    return 700 * (10 ** (np.asarray(m, dtype=float) / 2595) - 1)


def mel_filterbank(n_mels=N_MELS, nfft=NFFT, fs=FS, f_min=0.0, f_max=None):
    """Triangulära filter jämnt fördelade på mel-skalan (samma som vecka 5)."""
    f_max = fs / 2 if f_max is None else f_max
    punkter = mel_till_hz(np.linspace(hz_till_mel(f_min), hz_till_mel(f_max), n_mels + 2))
    f_bin = np.fft.rfftfreq(nfft, 1 / fs)
    bank = np.zeros((n_mels, len(f_bin)))
    for i in range(n_mels):
        upp = (f_bin - punkter[i]) / (punkter[i + 1] - punkter[i])
        ner = (punkter[i + 2] - f_bin) / (punkter[i + 2] - punkter[i + 1])
        bank[i] = np.maximum(0, np.minimum(upp, ner))
    return bank


def log_mel(effekt, bank):
    """Log-mel i dB: 10·log10(effekt · bankᵀ). Returnerar (antal ramar × n_mels)."""
    return 10 * np.log10(effekt @ bank.T + EPS)


def mfcc(logmel, n_mfcc=N_MFCC):
    """MFCC = DCT-II (ortonormal) av log-mel, de första n_mfcc koefficienterna."""
    return dct(logmel, type=2, norm="ortho", axis=1)[:, :n_mfcc]


def ramfeatures(x, fs=FS):
    """Alla features per ram som en tabell: tid, RMS, RMS (dB), ZCR, mfcc_0 … mfcc_12."""
    if fs != FS:
        raise ValueError(f"Pipelinen förväntar fs = {FS} Hz, fick {fs} Hz")
    ramar = dela_i_ramar(x)                      # RMS och ZCR på den råa signalen
    ramar_fb = dela_i_ramar(forbetona(x))        # spektrala features efter förbetoning
    koeff = mfcc(log_mel(effektspektrum(ramar_fb), mel_filterbank()))
    df = pd.DataFrame({
        "tid_s": (np.arange(len(ramar)) * HOPP + RAM / 2) / fs,
        "rms": rms(ramar),
        "rms_db": rms_db(ramar),
        "zcr": zcr(ramar),
    })
    for i in range(N_MFCC):
        df[f"mfcc_{i}"] = koeff[:, i]
    return df


def sammanfatta(df):
    """Sammanfattar ramfeatures till en rad per fil: medelvärde och standardavvikelse."""
    kolumner = [k for k in df.columns if k != "tid_s"]
    medel = df[kolumner].mean().add_suffix("_medel")
    std = df[kolumner].std().add_suffix("_std")
    return pd.concat([medel, std])


def kor_pipeline(mapp, utfil=None):
    """Kör hela pipelinen på alla WAV-filer i en mapp. Klassen tas från filnamnet (före första '_')."""
    rader = []
    for path in sorted(Path(mapp).glob("*.wav")):
        x, fs = las_wav(path)
        rad = sammanfatta(ramfeatures(x, fs))
        rad["fil"] = path.name
        rad["klass"] = path.stem.split("_")[0]
        rader.append(rad)
    tabell = pd.DataFrame(rader)
    tabell = tabell[["fil", "klass"] + [k for k in tabell.columns if k not in ("fil", "klass")]]
    if utfil is not None:
        Path(utfil).parent.mkdir(parents=True, exist_ok=True)
        tabell.to_csv(utfil, index=False)
    return tabell
