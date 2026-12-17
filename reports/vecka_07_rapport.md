# Fredagsrapport – LIA Signaton

**Student:** Biljana Markovic  
**Utbildning:** DS25 – Data Scientist  
**LIA-företag:** Signaton  
**Handledare:** Sead Smailagic  
**Vecka:** 7 (v. 51)  
**Period:** 14–18 december 2026  
**Status:** Klar

---

## Sammanfattning på tre rader

1. Började fas 2 med en omvärldsbevakning av röstförbättring (traditionell DSP och ML/AI) och byggde en testbädd med metriker (SNR, segSNR, SI-SDR) i Python och R.
2. Ett fast bandpassfilter gjorde talet sämre (−2,9 dB SI-SDR), medan orakel-masker visar att upp till cirka 12 dB förbättring är möjligt; babbel är svårast eftersom det inte är stationärt.
3. Inget blockerar tekniskt, men tempot är högt: jag behöver mer tid för de nya begreppen och matematiken.

---

## 1. Veckans mål

- Mål 1: Kartlägga landskapet för röstförbättring: traditionella metoder och ML/AI-modeller, deras styrkor och svagheter.
- Mål 2: Bygga en återanvändbar testbädd (rent tal, brus vid exakt SNR, objektiva metriker) för vecka 8–11.
- Mål 3: Ta fram en övre gräns (orakel-masker) och välja vilka metoder som implementeras i fas 2.

## 2. Genomförda aktiviteter

- Läste om och sammanfattade spectral subtraction, Wiener-filter, MMSE-STSA och brusskattning, samt ML/AI-modeller som RNNoise, DeepFilterNet, vågformsmodeller, transformer- och diffusionsmodeller (`docs/vecka_07_teori.md`).
- Skrev modulen `scripts/utvardering.py` med syntetiskt tal, tre brustyper (vitt, rosa, babbel), blandning vid exakt SNR, metrikerna SNR, segmentellt SNR och SI-SDR, STFT/ISTFT och orakel-masker.
- Skrev enhetstester, bland annat att SNR blir exakt, att SI-SDR inte påverkas av volymen och att STFT → ISTFT ger tillbaka signalen.
- Mätte hur stationärt bruset är i fem frekvensband.
- Körde 120 blandningar (3 brustyper × 4 SNR × 10 signaler) med fem metoder: brusig, bandpass, IBM, IRM och ideal Wiener.
- Kontrollerade att omsampling 16 → 48 → 16 kHz fungerar inför RNNoise och DeepFilterNet.
- I R: konfidensintervall, figurer och en oberoende beräkning av SNR, segSNR och SI-SDR för att kontrollera Python.

## 3. Tekniker och verktyg

**Programmeringsspråk:**  
Python / R

**Bibliotek och verktyg:**  
NumPy, SciPy (`signal.stft`, `istft`, `butter`, `resample_poly`), Pandas, Matplotlib, egen modul `scripts/utvardering.py`, R: `read.csv`, `aggregate`, `tapply`, `qt`, ggplot2, tuneR, Jupyter Notebook, Visual Studio Code

**Versionshantering:**  
Git och GitHub (branch `vecka-07-landskap`)

## 4. Resultat och observationer

**Landskapet i korthet:** traditionella metoder skattar bruset under pauser och antar att det är stationärt. De är enkla och snabba men ger musikaliskt brus och klarar icke-stationärt brus dåligt. ML/AI-metoder lär sig hur tal ser ut från träningsdata och klarar svårare brus, men kräver data och beräkning. RNNoise och DeepFilterNet är öppna modeller som kör i realtid och väljs för vecka 10.

**Brusets stationaritet** (variation av nivån över tid, medel över fem band): vitt 0,6 dB, rosa 0,7 dB, babbel 9,4 dB.

**Förbättring i SI-SDR** (medel av 120 blandningar, SNR in −5 till 10 dB, 95 % konfidensintervall):

| Metod | Förbättring (dB) | 95 % KI |
|---|---|---|
| bandpass 300–3400 Hz | −2,9 | [−3,6; −2,3] |
| IRM (orakel) | 11,0 | [10,5; 11,4] |
| IBM (orakel) | 11,6 | [11,2; 12,1] |
| ideal Wiener (orakel) | 12,0 | [11,5; 12,5] |

Bandpassfiltret skär bort tal under 300 Hz och över 3 400 Hz och gör därför talet sämre. Orakel-maskerna kräver facit och visar taket för vad en mask-baserad metod kan nå. Babbel gav minst förbättring (cirka 10 dB) och vitt brus mest (cirka 13,5 dB).

![SI-SDR ut mot SNR in för varje brustyp och metod](figurer/vecka_07_orakel.png)

![Orakel-masker för babbel vid 0 dB](figurer/vecka_07_masker.png)

**Omsampling:** 16 → 48 → 16 kHz gav SI-SDR 38,6 dB, alltså försumbar påverkan.

**R mot Python:** SNR, segSNR och SI-SDR beräknade oberoende i R blev identiska med Python för samma WAV-filer.

## 5. Utmaningar och problemlösning

Den här veckan kom väldigt många nya begrepp, till exempel spectral subtraction, Wiener-filter, orakel-masker och SI-SDR, och ärligt talat visste jag nästan ingenting om dem innan. Matematiken var också ganska svår och krävde mycket fokus. Engelska källor var inget problem, men jag har svårare att hänga med när samma sak förklaras på svenska. Jag hanterade det genom att gå igenom teoridokumentet och notebooken steg för steg, och genom att läsa förklaringar på mitt modersmål vid sidan av. I praktiken stötte jag också på att R inte gick att starta från PowerShell, vilket jag löste genom att öppna en R-terminal i VS Code.

## 6. Reflektion och lärdomar

Jag har fått en första överblick över röstförbättring: att de flesta metoder skattar en mask i STFT-domänen, att traditionella metoder har svårt med icke-stationärt brus, och att man behöver facit och flera metriker för att kunna mäta förbättring. Det blir samtidigt allt mer utmanande att lära sig, och ibland känns tiden för kort för allt som ska hinnas med. Jag behöver öva mer på matematiken och på de nya begreppen, och jag tror att det hjälper att ta ett begrepp i taget och stämma av med handledaren när jag kör fast.

## 7. Planering inför nästa vecka

Vecka 8 (branch `vecka-08-spectral-subtraction`): implementera spectral subtraction från scratch i Python och R, med brusskattning från pauser (VAD från vecka 6), och utvärdera den i testbädden mot orakel-maskerna.

## 8. Länkar och dokumentation

**GitHub:** [Repo](https://github.com/boskocat-blip/Signaton) · PR: [#6 Vecka 7](https://github.com/boskocat-blip/Signaton/pull/6)

**Notebooks:** [`notebooks/vecka_07_landskap_testbadd.ipynb`](../notebooks/vecka_07_landskap_testbadd.ipynb) · [`R/vecka_07_utvardering.R`](../R/vecka_07_utvardering.R) · [`scripts/utvardering.py`](../scripts/utvardering.py)

**Rapporter:** [`docs/vecka_07_teori.md`](../docs/vecka_07_teori.md)
