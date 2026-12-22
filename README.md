# Signaton – Data Science LIA Project

**Student:** Biljana Markovic  
**Education:** DS25 – Data Scientist, EC Utbildning  
**Company:** Signaton  
**Supervisor:** Sead Smailagic  
**Period:** November 2, 2026 – April 16, 2027  
**Duration:** 24 weeks (120 Yhp)

## Project Overview

This repository contains the code, experiments, documentation, and results developed during my Data Science internship (LIA) at Signaton.

The project focuses on **Digital Signal Processing (DSP), Voice Enhancement, and Wake Word Detection**, with an emphasis on comparing traditional signal processing techniques with modern Machine Learning and Deep Learning approaches.

Python and R are used for signal processing, statistical analysis, visualization, and model evaluation.

## Project Objectives

The main objectives are to:

- Understand digital audio representation and signal processing fundamentals.
- Develop a reproducible audio data processing pipeline.
- Implement and evaluate traditional voice enhancement techniques.
- Explore ML/AI-based voice enhancement models.
- Develop and evaluate wake word detection methods.
- Compare approaches using objective and subjective evaluation metrics.
- Provide data-driven recommendations to Signaton.

## Project Phases

| Phase | Weeks | Focus |
|---|---|---|
| Phase 1 | 1–6 | DSP Fundamentals & Data Pipeline |
| Phase 2 | 7–12 | Voice Enhancement: Traditional vs. ML/AI |
| Phase 3 | 13–18 | Wake Word Detection, Evaluation & Comparison |
| Phase 4 | 19–24 | Documentation, Reporting & Final Presentation |

## Technologies and Tools

**Programming Languages**
- Python
- R

**Libraries**
- NumPy
- SciPy
- Pandas
- Matplotlib
- SoundFile
- tuneR
- ggplot2
- signal (R)
- Librosa (optional; the mel filterbank and cepstrum are implemented from scratch in Week 5)

**Development Tools**
- Visual Studio Code
- Jupyter Notebook
- Git and GitHub

Additional tools and frameworks will be introduced as the project progresses.

## Repository Structure

```text
Signaton/
├── data/              # Generated audio files (not committed)
├── docs/              # Theory and project documentation
├── notebooks/         # Python experiments
├── R/                 # R scripts
├── scripts/           # Python modules (features.py: feature pipeline, utvardering.py: enhancement test bed, spektral_subtraktion.py)
├── outputs/           # Generated results, e.g. feature CSV (not committed)
├── figures/           # Generated figures (not committed)
├── reports/           # Weekly progress reports
├── requirements.txt   # Python dependencies
├── .gitignore         # Git exclusions
└── README.md          # Project overview
```

## Weekly Progress

### Week 1 – Environment Setup and Git Workflow

- Configured the Python virtual environment.
- Installed and tested Python libraries.
- Set up R in Visual Studio Code.
- Created and executed a Jupyter Notebook.
- Tested signal visualization in R.
- Configured Git and the GitHub remote.

Files: `notebooks/vecka_01_setup.ipynb`, `R/vecka_01_setup.R`, `docs/vecka_01_setup.md`, `reports/vecka_01_rapport.md`

### Week 2 – Sampling, Quantization, Aliasing and Data Capture

- Sampled a 440 Hz sine wave at 16 000, 2 000 and 600 Hz.
- Demonstrated aliasing (440 Hz → 160 Hz at fs = 600 Hz, 1 200 Hz → 800 Hz at fs = 2 000 Hz) and verified it with FFT.
- Implemented 2-, 4-, 8- and 16-bit quantization and calculated MSE and SQNR (≈ 6 dB per bit).
- Generated a 16-bit PCM WAV file in Python and verified its format in both Python and R.
- Notebook, R script and theory notes use the same parameters and examples.

Files: `notebooks/vecka_02_sampling_kvantisering_aliasing.ipynb`, `R/vecka_02_sampling.R`, `docs/vecka_02_teori.md`, `reports/vecka_02_rapport.md`

### Week 3 – FFT, Window Functions and PSD

- Computed amplitude spectra with FFT and showed how frequency resolution depends on the analysis length (Δf = fs/N).
- Demonstrated spectral leakage (437.5 Hz on-bin vs. 440 Hz between bins at N = 1 024).
- Compared rectangular, Hann, Hamming and Blackman windows (sidelobes −13/−31/−43/−58 dB, ENBW, main lobe width) and showed that a −40 dB tone is hidden by leakage without a window.
- Estimated PSD with periodogram and Welch; verified Parseval, the noise floor (1.25·10⁻⁶) and SNR (≈ 15 dB).
- Same experiments in R (base `fft`, own Welch implementation, `ggplot2`).

Files: `notebooks/vecka_03_fft_fonster_psd.ipynb`, `R/vecka_03_fft_psd.R`, `docs/vecka_03_teori.md`, `reports/vecka_03_rapport.md`

### Week 4 – Digital Filter Design (FIR/IIR)

- Derived the frequency response of a moving-average filter and verified it against the formula.
- Designed a 101-tap FIR lowpass (window method, Hamming) with linear phase and a constant 50-sample delay.
- Designed a 4th-order Butterworth IIR lowpass, checked stability (poles inside the unit circle) and compared orders 2, 4 and 8.
- Compared FIR and IIR (attenuation, delay, phase, cost) and applied a zero-phase 300–3400 Hz bandpass to a noisy test signal (SNR 2.7 → 21 dB).
- Same experiments in R with the `signal` package.

Files: `notebooks/vecka_04_filterdesign.ipynb`, `R/vecka_04_filter.R`, `docs/vecka_04_teori.md`, `reports/vecka_04_rapport.md`

### Week 5 – STFT, Mel-Spectrograms and Cepstrum

- Computed STFT spectrograms (Hann, 32 ms frames, 8 ms hop), verified COLA and perfect reconstruction with the inverse STFT.
- Showed the time–frequency trade-off on a chirp: the narrowest peak occurs at N ≈ 2·fs/√k = 512.
- Built a synthetic vowel ("a" → "i") with a pulse-train source and formant resonators, and visualised harmonics and formants.
- Implemented a 40-band mel filterbank and log-mel spectrogram from scratch.
- Used the cepstrum to estimate f0 (160 Hz) and liftering to recover the formant envelope.
- Same experiments in R (own STFT, mel filterbank and cepstrum, ggplot2).

Files: `notebooks/vecka_05_stft_mel_cepstrum.ipynb`, `R/vecka_05_stft_mel.R`, `docs/vecka_05_teori.md`, `reports/vecka_05_rapport.md`

### Week 6 – Feature Extraction and Data Pipeline (end of Phase 1)

- Built a modular feature pipeline in `scripts/features.py`: WAV → pre-emphasis → 25 ms frames → RMS, ZCR → FFT → 40 mel filters → log → DCT → 13 MFCC → CSV.
- Unit-tested every step against theory (RMS = A/√2, ZCR = 2f/fs, pre-emphasis gain, DCT energy preservation).
- Ran the pipeline on a synthetic dataset (silence, noise, tone, vowels "a" and "i"), explored it with PCA and compared feature sets with a leave-one-out nearest-centroid classifier (MFCC only 55 %, RMS + ZCR 90 %, all 95 %).
- Built a simple voice activity detector from RMS and ZCR (100 % frame accuracy on the test signal vs. 79 % with RMS only).
- R reads the pipeline output (CSV), does statistics, PCA (`prcomp`) and the same classification, and recomputes RMS, ZCR and MFCC independently (identical to Python).

Files: `scripts/features.py`, `notebooks/vecka_06_pipeline.ipynb`, `R/vecka_06_features.R`, `docs/vecka_06_teori.md`, `reports/vecka_06_rapport.md`

### Week 7 – Voice Enhancement Landscape and Evaluation Test Bed (Phase 2)

- Reviewed the voice enhancement landscape: traditional DSP (spectral subtraction, Wiener filter, MMSE-STSA, noise estimation) and ML/AI (RNNoise, DeepFilterNet, waveform, transformer and diffusion models), plus evaluation metrics.
- Built a reusable test bed in `scripts/utvardering.py`: synthetic speech, three noise types (white, pink, babble), mixing at an exact SNR, and the metrics SNR, segmental SNR and SI-SDR.
- Showed that white and pink noise are stationary while babble is not, the main weakness of traditional methods.
- Ran 120 mixtures (SNR −5 to 10 dB): a fixed 300–3400 Hz bandpass filter makes speech worse (−2.9 dB SI-SDR), while oracle masks give the upper bound (IBM +11.6 dB, IRM +11.0 dB, ideal Wiener +12.0 dB).
- Verified that resampling 16 → 48 → 16 kHz (needed for RNNoise and DeepFilterNet) is practically lossless (SI-SDR 38.6 dB).
- R computes confidence intervals, plots the results and recomputes all three metrics independently (identical to Python).

Files: `scripts/utvardering.py`, `notebooks/vecka_07_landskap_testbadd.ipynb`, `R/vecka_07_utvardering.R`, `docs/vecka_07_teori.md`, `reports/vecka_07_rapport.md`

### Week 8 – Spectral Subtraction from Scratch (Python + R)

- Implemented power spectral subtraction with over-subtraction (α) and a spectral floor (β) in `scripts/spektral_subtraktion.py`, using a hand-written STFT/ISTFT (weighted overlap-add, exact reconstruction).
- Compared three noise estimates: the first 0.1 s, the 20 % quietest frames (a simple VAD) and the true noise (oracle).
- Derived and confirmed that the share of musical-noise peaks in speech pauses is e^(−(α+1)) for white noise.
- On the week 7 test bed (α = 3, β = 0.01): +5.0 dB SI-SDR with the initial-silence estimate (white 8.0, pink 5.3, babble 1.6 dB), compared with +12.0 dB for the ideal Wiener mask.
- Re-implemented the whole method in R from scratch; R and Python give the same output signal (max difference ≈ 5·10⁻¹³).

Files: `scripts/spektral_subtraktion.py`, `notebooks/vecka_08_spectral_subtraction.ipynb`, `R/vecka_08_spectral_subtraction.R`, `docs/vecka_08_teori.md`, `reports/vecka_08_rapport.md`

### Upcoming Work

**Phase 2 (Weeks 9–12):** Wiener filter and A/B comparison with spectral subtraction (week 9), RNNoise and DeepFilterNet (week 10), evaluation with PESQ, STOI and statistics (week 11), and a mid-term summary (week 12).

## Running the Project

### Python

Create a virtual environment:

```bash
python -m venv .venv
```

Activate it on Windows PowerShell:

```powershell
.\.venv\Scripts\Activate.ps1
```

Install dependencies:

```bash
python -m pip install -r requirements.txt
```

Open the Jupyter notebooks in Visual Studio Code and select the `.venv` Python kernel.

### R

Install the packages used by the R scripts:

```r
install.packages(c("tuneR", "ggplot2", "signal"))
```

Run the notebook for a week first (it creates `data/test_signal_440hz.wav`), then run the R script from the project root:

```r
source("R/vecka_02_sampling.R")
source("R/vecka_03_fft_psd.R")
source("R/vecka_04_filter.R")
source("R/vecka_05_stft_mel.R")
source("R/vecka_06_features.R")   # kör vecka 6-notebooken först
source("R/vecka_07_utvardering.R") # kör vecka 7-notebooken först
source("R/vecka_08_spectral_subtraction.R") # kör vecka 8-notebooken först
```

## Documentation

The repository includes weekly reports, theoretical notes, experiments and reflections.

Weekly reports are stored in the `reports/` directory.

The report template is available in `docs/fredagsrapport_mall.md` and the Git workflow in `docs/git_workflow.md`.

## Project Status

**Current stage:** Phase 2 – Voice Enhancement: Traditional vs. ML/AI (Weeks 7–12)

**Completed:** Weeks 1–8 (Phase 1 and Weeks 7–8 of Phase 2)

**Next milestone:** Week 9 – Wiener Filter and Comparison with Spectral Subtraction

---

*This repository documents my learning process, technical development and practical application of Data Science methods during my LIA internship at Signaton.*