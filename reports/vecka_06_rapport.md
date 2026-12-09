# Fredagsrapport – LIA Signaton

**Student:** Biljana Markovic  
**Utbildning:** DS25 – Data Scientist  
**LIA-företag:** Signaton  
**Handledare:** Sead Smailagic  
**Vecka:** 6 (v. 50)  
**Period:** 7–11 december 2026  
**Status:** Klar

---

## Sammanfattning på tre rader

1. Samlade fas 1 i en modulär feature-pipeline (`scripts/features.py`) från WAV till RMS, ZCR och MFCC, testade den och körde den på en syntetisk datamängd, i Python och R.
2. Alla enhetstester stämde med teorin; alla features tillsammans gav 19 av 20 rätt med närmaste centroid, och en enkel VAD med RMS och ZCR blev 100 % rätt på testsignalen.
3. Inget blockerar, men jag behöver mer tid för matematiken och fortsatt vägledning i det praktiska arbetet.

---

## 1. Veckans mål

- Mål 1: Bygga en modulär och reproducerbar pipeline från rå signal till features (MFCC, RMS, ZCR).
- Mål 2: Testa pipelinen mot teorin och använda den på en datamängd (statistik, PCA, enkel klassificering).
- Mål 3: Analysera pipelinens resultat i R och göra en självvärdering av fas 1.

## 2. Genomförda aktiviteter

- Skrev modulen `scripts/features.py` med en funktion per steg: läsa WAV, förbetoning, ramar, RMS, ZCR, effektspektrum, mel-filterbank, log-mel, MFCC och sammanfattning per fil.
- Skrev enhetstester för RMS, ZCR, antal ramar, förbetoningens förstärkning, DCT:ns energibevarande och mel-filterbanken.
- Skapade en syntetisk datamängd med fem klasser (tystnad, brus, ton, vokal "a", vokal "i") och fyra filer per klass, och körde pipelinen till en CSV-fil.
- Utforskade featuresen med spridningsdiagram och PCA, och jämförde tre uppsättningar features med närmaste centroid och leave-one-out.
- Byggde en enkel röstaktivitetsdetektor (VAD) med RMS och ZCR.
- Läste CSV-filen i R, gjorde beskrivande statistik, boxplots, PCA med `prcomp` och samma klassificering, och beräknade RMS, ZCR och MFCC oberoende i R för att kontrollera Python-pipelinen.

## 3. Tekniker och verktyg

**Programmeringsspråk:**  
Python / R

**Bibliotek och verktyg:**  
NumPy, SciPy (`fft.dct`, `signal`, `io.wavfile`), Pandas, Matplotlib, egen modul `scripts/features.py`, R: `read.csv`, `aggregate`, `prcomp`, ggplot2, tuneR, Jupyter Notebook, Visual Studio Code

**Versionshantering:**  
Git och GitHub (branch `vecka-06-pipeline`)

## 4. Resultat och observationer

**Enhetstester:** RMS av en sinus med amplitud 0,8 blev 0,566 (= 0,8/√2), ZCR för 440 Hz blev 0,055 (= 2f/fs), ZCR för vitt brus 0,50, förbetoningen gav 0,03 vid 0 Hz och 1,97 vid 8 000 Hz, och DCT:n bevarade energin.

**Klassificering (närmaste centroid, leave-one-out, 20 filer):**

| Features | Rätt | Förväxlingar |
|---|---|---|
| Bara MFCC 1–12 | 11 (55 %) | tystnad ↔ brus, ton → vokal "a" |
| Bara RMS + ZCR | 18 (90 %) | ton → vokal "a", vokal "i" → vokal "a" |
| Alla 15 | 19 (95 %) | ton → vokal "a" |

MFCC 1–12 beskriver spektrumets form men inte nivån, så tystnad och brus (båda vitt brus) blandas ihop. RMS och ZCR skiljer nivå och brus men inte vokaler. Tillsammans kompletterar de varandra.

**VAD:** med regeln RMS > −40 dB och ZCR < 0,3 blev alla ramar rätt (100 %). Med bara RMS blev det 78,5 %, eftersom bruset markerades som tal.

![Signal och VAD-beslut med RMS och ZCR](figurer/vecka_06_vad.png)

**R mot Python:** RMS, ZCR och MFCC beräknade oberoende i R blev identiska med Python-pipelinen för samma fil.

![Pipelinens steg över tid för en syntetisk vokal](figurer/vecka_06_features_tid.png)

## 5. Utmaningar och problemlösning

Matematiken var fortfarande det svåraste den här veckan. Formlerna bakom MFCC (DCT), PCA och standardisering var nya för mig och tog tid att förstå. Jag hanterade det genom att gå igenom teoridokumentet och notebooken steg för steg och jämföra formlerna med resultaten, till exempel att ZCR för en sinus blir 2f/fs. I det praktiska arbetet behövde jag fortfarande vägledning om vilket som var nästa steg.

## 6. Reflektion och lärdomar

Jag har lärt mig hur stegen från vecka 1–5 hänger ihop i en pipeline som går från ljudfil till features, och varför RMS, ZCR och MFCC kompletterar varandra. Jag tycker att jag för det mesta förstår teorin nu, men i praktiskt arbete behöver jag fortfarande stöd och någon som visar vägen. Jag kommer att fortsätta öva på matematiken och på att själv planera nästa steg, så att jag blir mer självständig i fas 2.

### Självvärdering av fas 1 (vecka 1–6)

Efter fas 1 förstår jag grunderna i teorin: sampling, FFT, filter, STFT och features, och hur de hänger ihop i en pipeline. I det praktiska arbetet behöver jag fortfarande vägledning, framför allt om vilket som är nästa steg och hur jag ska gå vidare. Matematiken är fortfarande mitt svagaste område.

**Det som har gått bäst i fas 1:** Att förstå teorin bakom stegen och att arbeta med Git, GitHub och PowerShell, som jag nu använder säkrare än i början.

**Det jag behöver arbeta mest med inför fas 2:** Matematiken och att arbeta mer självständigt i det praktiska arbetet, så att jag själv kan planera nästa steg.

## 7. Planering inför nästa vecka

Vecka 7 (branch `vecka-07-landskap`), början på fas 2: omvärldsbevakning av röstförbättring (voice enhancement), både traditionella metoder (spectral subtraction, Wiener-filter) och ML/AI-modeller (till exempel RNNoise och DeepFilterNet).

## 8. Länkar och dokumentation

**GitHub:** [Repo](https://github.com/boskocat-blip/Signaton) · PR: [#5 Vecka 6](https://github.com/boskocat-blip/Signaton/pull/5)

**Notebooks:** [`notebooks/vecka_06_pipeline.ipynb`](../notebooks/vecka_06_pipeline.ipynb) · [`R/vecka_06_features.R`](../R/vecka_06_features.R) · [`scripts/features.py`](../scripts/features.py)

**Rapporter:** [`docs/vecka_06_teori.md`](../docs/vecka_06_teori.md)
