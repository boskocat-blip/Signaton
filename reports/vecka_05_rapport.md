# Fredagsrapport – LIA Signaton

**Student:** Biljana Markovic  
**Utbildning:** DS25 – Data Scientist  
**LIA-företag:** Signaton  
**Handledare:** Sead Smailagic  
**Vecka:** 5 (v. 49)  
**Period:** 30 november – 4 december 2026  
**Status:** Klar

---

## Sammanfattning på tre rader

1. Analyserade tidsvarierande signaler med STFT och spektrogram, byggde ett mel-filterbank och använde cepstrum på en syntetisk vokal, i Python och R.
2. Kortaste toppbredden för chirpen fanns vid N = 512 som teorin förutsade, cepstrum gav f0 = 160 Hz och höljet visade formanterna nära de sanna värdena.
3. Inget blockerar tekniskt, men matematiken är fortfarande svår och jag behöver mer tid för att förstå den.

---

## 1. Veckans mål

- Mål 1: Förstå STFT, spektrogram och avvägningen mellan tids- och frekvensupplösning.
- Mål 2: Förstå mel-skalan och bygga ett mel-filterbank och log-mel-spektrogram.
- Mål 3: Förstå källa-filter-modellen och använda cepstrum för att skatta grundton och formanter, i Python och R.

## 2. Genomförda aktiviteter

- Beräknade spektrogrammet för en chirp (100 → 4 000 Hz), kontrollerade COLA och återskapade signalen med invers STFT.
- Jämförde ramlängder 128–2 048 sampel och mätte toppens bredd för att visa avvägningen mellan tid och frekvens.
- Byggde en syntetisk vokal ("a" följt av "i") med ett pulståg på 160 Hz och tre formantresonatorer, och studerade dess spektrogram.
- Implementerade mel-skalan och ett mel-filterbank med 40 triangulära filter, och beräknade log-mel-spektrogrammet.
- Beräknade cepstrum, skattade grundtonen och tog fram det spektrala höljet med liftering.
- Gjorde samma beräkningar i R med egen STFT, mel-filterbank och cepstrum, och ritade med `ggplot2`.

## 3. Tekniker och verktyg

**Programmeringsspråk:**  
Python / R

**Bibliotek och verktyg:**  
NumPy (FFT), SciPy (`signal.stft`, `istft`, `lfilter`, `find_peaks`), Pandas, Matplotlib, R: base `fft`, `stats::filter`, ggplot2, Jupyter Notebook, Visual Studio Code

**Versionshantering:**  
Git och GitHub (branch `vecka-05-stft`)

## 4. Resultat och observationer

**STFT av chirpen** (N = 512, hopp 128): toppfrekvensen följer den sanna frekvensen med ett RMS-fel på 3,5 Hz (Δf = 31,25 Hz). Invers STFT återskapar signalen med ett fel på 6·10⁻¹⁶.

**Avvägning tid–frekvens:**

| N | Ram | Uppmätt toppbredd |
|---|---|---|
| 128 | 8 ms | 248 Hz |
| 256 | 16 ms | 125 Hz |
| 512 | 32 ms | 75 Hz |
| 1 024 | 64 ms | 123 Hz |
| 2 048 | 128 ms | 248 Hz |

Den smalaste toppen fanns vid N = 512, precis som formeln N ≈ 2·fs/√k ≈ 512 förutsäger.

![Spektrogram av chirpen med tre ramlängder](figurer/vecka_05_avvagning.png)

**Mel:** 1 000 Hz motsvarar 1 000 mel och 8 000 Hz 2 840 mel. 40 mel-band ersätter 257 frekvensbinar.

**Cepstrum:**

| Vokal | Kvefrens-topp | f0 | Sanna formanter | Uppskattade formanter |
|---|---|---|---|---|
| "a" | 6,25 ms | 160 Hz | 700, 1 220, 2 600 Hz | 711, 1 195, 2 562 Hz |
| "i" | 6,25 ms | 160 Hz | 270, 2 290, 3 010 Hz | 254, 2 281, 2 980 Hz |

![Cepstrum och spektralt hölje för "a"](figurer/vecka_05_cepstrum.png)

## 5. Utmaningar och problemlösning

Även den här veckan var matematiken svår för mig, eftersom det mesta var nytt: STFT, mel-skalan och särskilt cepstrum med begrepp som kvefrens och liftering. Jag gick igenom notebooken och skriptet steg för steg, körde samma experiment i både Python och R och tittade på om resultaten stämde med teorin. Det hjälpte att resultaten gick att kontrollera med konkreta siffror, till exempel att cepstrum gav grundtonen 160 Hz, men jag kan ännu inte härleda formlerna på egen hand.

## 6. Reflektion och lärdomar

Det mesta i veckans material var nytt för mig, och jag förstår det ännu bara delvis. Jag har fått en grundläggande bild av att ett spektrogram visar hur frekvensinnehållet ändras över tid, och att man måste välja mellan bra tidsupplösning och bra frekvensupplösning. Mel-skalan och cepstrum behöver jag arbeta mer med.

Jag kommer att fortsätta öva genom att gå igenom skriptet igen och ändra parametrar i notebooken, till exempel ramlängden, för att se vad som händer. Log-mel-spektrogram och liknande features kommer att användas för wake word-detektion senare i projektet, så det är viktigt att jag bygger upp förståelsen nu.

## 7. Planering inför nästa vecka

Vecka 6 (branch `vecka-06-pipeline`): feature extraction (MFCC, RMS, ZCR) och en data pipeline från rå signal till features, samt självvärdering av fas 1.

## 8. Länkar och dokumentation

**GitHub:** [Repo](https://github.com/boskocat-blip/Signaton) · PR: [#4 Vecka 5](https://github.com/boskocat-blip/Signaton/pull/4)

**Notebooks:** [`notebooks/vecka_05_stft_mel_cepstrum.ipynb`](../notebooks/vecka_05_stft_mel_cepstrum.ipynb) · [`R/vecka_05_stft_mel.R`](../R/vecka_05_stft_mel.R)

**Rapporter:** [`docs/vecka_05_teori.md`](../docs/vecka_05_teori.md)
