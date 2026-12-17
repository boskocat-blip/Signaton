# Vecka 7 — Omvärldsbevakning: voice enhancement, traditionell DSP och ML/AI

Teorin hör ihop med `scripts/utvardering.py`, `notebooks/vecka_07_landskap_testbadd.ipynb` och `R/vecka_07_utvardering.R`. Den sammanfattar landskapet som fas 2 (vecka 7–12) bygger på och motiverar vilka metoder som implementeras.

## 1. Problemet

Enkanalig röstförbättring (single-channel speech enhancement): en mikrofon tar upp tal och brus samtidigt.

```
y[n] = s[n] + b[n]          y = brusigt, s = rent tal, b = brus
```

Målet är att skatta ŝ[n] så nära s[n] som möjligt, utan att känna till s eller b.

Nästan alla metoder arbetar i STFT-domänen (vecka 5). Där blir blandningen Y(t, f) = S(t, f) + B(t, f) i varje tid–frekvens-punkt, och förbättringen blir en **mask** (förstärkning) G(t, f) mellan 0 och 1:

```
Ŝ(t, f) = G(t, f) · Y(t, f)        →  ISTFT  →  ŝ[n]
```

Masken ska vara nära 1 där talet dominerar och nära 0 där bruset dominerar. Fasen tas oftast från den brusiga signalen.

Skillnaden mellan metoderna är **hur masken skattas**: från en statistisk modell (traditionell DSP) eller från data (ML/AI).

## 2. Traditionella metoder (DSP)

Gemensamt: bruset skattas från pauser i talet (med VAD, vecka 6) eller statistiskt, och antas vara **stationärt**, alltså ha samma spektrum även när talet hörs.

| Metod | Idé | Formel för masken |
|---|---|---|
| Spectral subtraction (Boll 1979) | dra bort brusets skattade effektspektrum | G = max(1 − P̂_b / \|Y\|², β) |
| Wiener-filter | minimera medelkvadratfelet (MSE) | G = ξ / (1 + ξ),  ξ = P_s / P_b (a priori-SNR) |
| MMSE-STSA / log-MMSE (Ephraim–Malah 1984, 1985) | optimal skattning av amplituden med en statistisk talmodell | mer komplex funktion av ξ och a posteriori-SNR |
| Decision-directed (Ephraim–Malah) | jämnar ut skattningen av ξ över tid | ξ̂ = α·\|Ŝ_föregående\|²/P̂_b + (1 − α)·max(γ − 1, 0) |
| Brusskattning: minimum statistics (Martin 2001) | bruset = de lägsta effektvärdena i ett glidande fönster, ingen VAD behövs | |
| Subspace- och Kalman-metoder | dela upp signalen i tal- och brusdelrum, eller modellera talet som en AR-process | |

**Styrkor:** enkla, snabba, inga träningsdata, lätta att förklara och att implementera från scratch.

**Svagheter:**
- **Musikaliskt brus:** när skattningen slår fel i enstaka tid–frekvens-punkter blir små toner kvar, som låter som "pip" (vecka 8).
- **Icke-stationärt brus** (babbel, trafik, musik) skattas dåligt, eftersom skattningen från pausen inte stämmer när talet kommer.
- Avvägning mellan brusreduktion och talförvrängning styrs av parametrar (β, α) som måste ställas in för hand.

## 3. ML/AI-metoder

Ett neuralt nätverk lär sig att gå från brusig till ren signal genom att tränas på många exempel av (brusig, ren). Träningsdata skapas precis som i testbädden: rent tal + brus vid olika SNR.

| Familj | Exempel | Vad nätverket skattar | Kommentar |
|---|---|---|---|
| Hybrid DSP + liten RNN | **RNNoise** (Valin 2018) | förstärkning i cirka 20 frekvensband + tonhöjdsfilter | mycket liten och snabb, realtid på en vanlig CPU, 48 kHz |
| Mask + djup filtrering | **DeepFilterNet** 1–3 (Schröter m.fl. 2022–2023) | förstärkning i ERB-band + ett komplext filter för låga frekvenser | realtid, cirka 2 miljoner parametrar, 48 kHz |
| Mask i STFT med CNN/RNN | IRM-skattning, CRN, FullSubNet | IRM eller komplex mask | klassisk forskningslinje |
| Vågform end-to-end | Conv-TasNet, Demucs (Défossez m.fl. 2020) | ŝ[n] direkt | ingen STFT, ofta större modeller |
| Transformer / Mamba / GAN | CMGAN, MP-SENet, SEMamba | magnitud och fas | bäst på benchmarks, tunga, oftast inte realtid |
| Generativa (diffusion) | SGMSE+, ROSE-CD | samplar ren signal från en lärd fördelning | mycket hög kvalitet, men kan "hitta på" ljud och är långsamma |

**Styrkor:** klarar icke-stationärt brus, eftersom nätverket har lärt sig hur tal ser ut och inte bara hur bruset ser ut. Ger ofta mindre musikaliskt brus.

**Svagheter:** kräver träningsdata och beräkningskraft. Kan generalisera dåligt till brus som inte fanns i träningen. Svårare att förklara (black box).

**Trend:** de bästa modellerna på standardtestet VoiceBank-DEMAND ligger kring PESQ 3,5–3,7 (till exempel SEMamba 3,55 och 3,69 med efterbehandling), men de är för stora för realtid. För produkter är RNNoise och DeepFilterNet de vanligaste öppna valen, eftersom de kör i realtid på en CPU.

## 4. Utvärdering

| Metrik | Mäter | Kräver facit? | Område | Var i projektet |
|---|---|---|---|---|
| SNR | allt fel som brus | ja | dB | v. 7 |
| Segmentellt SNR | SNR per ram, medel | ja | [−10, 35] dB | v. 7 |
| **SI-SDR** (Le Roux m.fl. 2019) | förvrängning, oberoende av volym | ja | dB | v. 7, huvudmetrik |
| PESQ (ITU-T P.862) | upplevd kvalitet | ja | cirka 1–4,5 | v. 11 |
| STOI (Taal m.fl. 2011) | förståelighet | ja | 0–1 | v. 11 |
| DNSMOS | upplevd kvalitet utan facit | nej | 1–5 | möjligt v. 11 |
| MOS (lyssningstest) | människors bedömning | nej | 1–5 | v. 16 |

**SI-SDR:**

```
α = ⟨ŝ, s⟩ / ‖s‖²,      SI-SDR = 10·log10( ‖α·s‖² / ‖ŝ − α·s‖² )
```

α skalar facit så att volymskillnader inte räknas som fel. Om ŝ = 0,5·s blir SNR bara 6 dB men SI-SDR oändligt, eftersom signalen är perfekt.

**Varning (Goodharts lag):** en metod kan optimeras mot en metrik utan att låta bättre. Därför används flera metriker och till sist ett lyssningstest.

**Standarddata:** VoiceBank-DEMAND (rent tal + verkligt brus, 16 kHz eller 48 kHz) och DNS Challenge (Microsoft, stora mängder tal och brus).

## 5. Orakel-masker: den övre gränsen

Om S och B är kända kan den bästa masken räknas ut:

```
IBM:            G = 1 om |S|² > |B|², annars 0
IRM:            G = √( |S|² / (|S|² + |B|²) )
Ideal Wiener:   G = |S|² / (|S|² + |B|²)
```

De kan inte användas i verkligheten, men de visar vad en mask-baserad metod som mest kan uppnå. Både traditionella metoder och neurala nätverk försöker skatta just en sådan mask.

**Förväntat i testbädden** (120 blandningar, SNR −5 till 10 dB):

| Metod | Förbättring i SI-SDR (medel) |
|---|---|
| bandpass 300–3400 Hz | cirka −3 dB (sämre) |
| IRM | cirka 11 dB |
| IBM | cirka 11,5 dB |
| Ideal Wiener | cirka 12 dB (bäst, optimal i MSE-mening) |

Babbel ger lägst förbättring (cirka 10 dB), vitt brus högst (cirka 13,5 dB).

## 6. Jämförelse och val för projektet

| | Traditionell DSP | ML/AI (RNNoise, DeepFilterNet) |
|---|---|---|
| Träningsdata | behövs inte | behövs (färdigtränade modeller finns) |
| Beräkning | mycket låg | låg till medel, realtid på CPU |
| Stationärt brus | bra | bra |
| Icke-stationärt brus | dåligt | bättre |
| Artefakter | musikaliskt brus | ibland dämpat eller förvrängt tal |
| Förklarbarhet | hög | låg |
| Implementeras i projektet | från scratch, v. 8–9 | färdiga modeller, v. 10 |

**Val:**
- **Vecka 8:** spectral subtraction från scratch (Python + R), brus skattat med VAD från vecka 6.
- **Vecka 9:** Wiener-filter med decision-directed skattning, jämförelse med spectral subtraction.
- **Vecka 10:** RNNoise och DeepFilterNet. Båda är öppen källkod, kör i realtid och har färdigtränade modeller. De arbetar med 48 kHz, så signalerna omsamplas 16 → 48 → 16 kHz. Testbädden visar att omsamplingen ger SI-SDR på cirka 39 dB, alltså försumbar påverkan.
- **Vecka 11:** PESQ, STOI och statistisk jämförelse (konfidensintervall, parade test) i Python och R.

Huvudfrågan för fas 2: **slår ML/AI traditionell DSP, och hur nära oraklet kommer de?**

## Källor

- S. Boll, "Suppression of acoustic noise in speech using spectral subtraction", IEEE Trans. ASSP, 1979.
- Y. Ephraim, D. Malah, "Speech enhancement using a minimum mean-square error short-time spectral amplitude estimator", IEEE Trans. ASSP, 1984.
- R. Martin, "Noise power spectral density estimation based on optimal smoothing and minimum statistics", IEEE Trans. SAP, 2001.
- J.-M. Valin, "A Hybrid DSP/Deep Learning Approach to Real-Time Full-Band Speech Enhancement", MMSP 2018. Kod och demo: https://jmvalin.ca/demo/rnnoise/ (version 0.2 med modeller tränade på öppna data).
- H. Schröter m.fl., "DeepFilterNet: A Low Complexity Speech Enhancement Framework for Full-Band Audio based on Deep Filtering", ICASSP 2022, och "DeepFilterNet: Perceptually Motivated Real-Time Speech Enhancement", Interspeech 2023 (arXiv:2305.08227). Kod: https://github.com/Rikorose/DeepFilterNet
- A. Défossez m.fl., "Real Time Speech Enhancement in the Waveform Domain", Interspeech 2020.
- "An Investigation of Incorporating Mamba for Speech Enhancement" (SEMamba), arXiv:2405.06573.
- J. Le Roux m.fl., "SDR – Half-baked or Well Done?", ICASSP 2019 (arXiv:1811.02508).
- C. H. Taal m.fl., "An Algorithm for Intelligibility Prediction of Time–Frequency Weighted Noisy Speech" (STOI), IEEE Trans. ASLP, 2011.
- ITU-T P.862, "Perceptual evaluation of speech quality (PESQ)", 2001.
- "The PESQetarian: On the Relevance of Goodhart's Law for Speech Enhancement", arXiv:2406.03460.
