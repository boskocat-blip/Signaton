# Vecka 6 — Teori och förväntade resultat: features och data pipeline

Teorin hör ihop med `scripts/features.py`, `notebooks/vecka_06_pipeline.ipynb` och `R/vecka_06_features.R`. fs = 16 000 Hz. Alla signaler är syntetiska.

## Pipelinen

```
WAV → float [−1, 1] → förbetoning → ramar (25 ms / 10 ms)
    → RMS, ZCR
    → Hann + FFT (512) → |X|² → 40 mel-filter → log (dB) → DCT → 13 MFCC
    → medel och standardavvikelse per fil → CSV
```

Koden är **modulär**: varje steg är en egen funktion i `scripts/features.py`, testas för sig och kan återanvändas i fas 2 och 3. Pipelinen är **reproducerbar**: samma indata och samma parametrar ger alltid samma CSV.

## Ramar

Antal ramar för N sampel, ramlängd L och hopp H (utan utfyllnad):

```
antal = 1 + ⌊(N − L) / H⌋        N = 16 000, L = 400, H = 160 → 98 ramar
```

25 ms och 10 ms är standard för tal: kort nog för att talet ska vara ungefär stationärt, lång nog för flera perioder av grundtonen (vecka 5).

## RMS

```
RMS = √( (1/L) · Σ x[n]² ),      RMS_dB = 20·log10(RMS)   (dBFS)
```

Mäter energin i ramen. För en sinus med amplitud A är RMS = A/√2 (vecka 2): A = 0,8 ger 0,566 (−4,9 dBFS).

## ZCR (zero crossing rate)

```
ZCR = (1/(L−1)) · Σ 1[ sign(x[n]) ≠ sign(x[n−1]) ]
```

Andelen intilliggande sampelpar där signalen byter tecken.

- En sinus med frekvens f byter tecken två gånger per period, alltså 2f gånger per sekund: **ZCR = 2f/fs**. 440 Hz ger 0,055.
- Vitt brus har oberoende sampel med tecken + eller − med sannolikhet ½ vardera, så ett byte sker med sannolikhet ½: **ZCR ≈ 0,5**.
- Tonande tal (vokaler) har låg ZCR, ungefär 0,05–0,15. Tonlösa ljud (s, f) och brus har hög ZCR.

ZCR är alltså ett grovt mått på "dominerande frekvens" som inte kräver någon FFT.

## Förbetoning

```
y[n] = x[n] − α·x[n−1],   α = 0,97        H(z) = 1 − α·z⁻¹
|H(f)| = | 1 − α·e^(−j2πf/fs) |
```

Ett FIR-högpassfilter av ordning 1 (vecka 4): |H(0)| = 0,03 (−30,5 dB) och |H(fs/2)| = 1,97 (+5,9 dB). Talets spektrum faller med frekvensen; förbetoningen jämnar ut det så att formanter vid höga frekvenser får mer vikt i MFCC.

## MFCC

1. Hann-fönster och FFT → effektspektrum |X[k]|² (vecka 3).
2. 40 triangulära mel-filter → mel-energier M_i (vecka 5).
3. Logaritm: L_i = 10·log10(M_i).
4. **DCT-II** (ortonormal) av L_i, de första 13 koefficienterna:

```
c_k = s_k · Σ_{i=0}^{M−1} L_i · cos( π·k·(2i + 1) / (2M) ),   s_0 = √(1/M),  s_k = √(2/M) för k ≥ 1
```

- **c_0** är √M · medelvärdet av log-mel, alltså den totala nivån.
- **c_1, c_2, …** beskriver spektrumets form: c_1 hur mycket energin lutar från låga till höga frekvenser, högre koefficienter allt finare detaljer.
- Att bara behålla 13 av 40 är **liftering** på mel-skalan (vecka 5): höljet (formanterna) behålls, detaljerna (övertonerna) tas bort.
- Den ortonormala DCT:n bevarar energin (Parseval): Σ c_k² = Σ L_i² när alla 40 koefficienter tas med.

**Förväntat:** MFCC 1–12 är nästan oberoende av nivån. Tystnad och brus (båda vitt brus) får därför nästan samma MFCC 1–12 och skiljs bara av c_0 och RMS.

## Sammanfattning per fil

Ramfeatures sammanfattas till medelvärde och standardavvikelse per fil: (RMS, RMS_dB, ZCR, 13 MFCC) × 2 = 32 features. Det ger en tabell med en rad per fil, som kan analyseras statistiskt.

## PCA

Featuresen standardiseras (z = (x − medel)/std) och sedan:

```
X = U·Σ·Vᵀ  (SVD),     förklarad varians för komponent i = σ_i² / Σ_j σ_j²
```

Projektionen på de två första kolumnerna i V ger en 2D-bild av datamängden.

## Klassificering med närmaste centroid och leave-one-out

- **Centroid** för en klass = medelvärdet av klassens standardiserade feature-vektorer.
- En fil får den klass vars centroid ligger närmast (euklidiskt avstånd).
- **Leave-one-out:** varje fil klassificeras med centroider beräknade utan den filen, så att modellen aldrig testas på data den har sett.

**Förväntat** (5 klasser × 4 filer): bara MFCC 1–12 cirka 55 % (tystnad och brus blandas), bara RMS + ZCR cirka 90 % (ton och vokaler blandas), alla tillsammans cirka 95 %.

## Röstaktivitetsdetektering (VAD)

```
tal ⇔ RMS_dB > −40  och  ZCR < 0,3
```

RMS skiljer ljud från tystnad, ZCR skiljer tonande ljud från brus. **Förväntat:** 100 % rätt på testsignalen, mot cirka 79 % med bara RMS.

## Koppling till projektet

- **Fas 2:** VAD behövs för att skatta bruset under pauser i talet (spectral subtraction, Wiener-filter).
- **Fas 3:** log-mel och MFCC är indata till wake word-modellen.
- Modulen `scripts/features.py` återanvänds i båda faserna.
