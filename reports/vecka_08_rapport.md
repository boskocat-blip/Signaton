# Fredagsrapport – LIA Signaton

**Student:** Biljana Markovic  
**Utbildning:** DS25 – Data Scientist  
**LIA-företag:** Signaton  
**Handledare:** Sead Smailagic  
**Vecka:** 8 (v. 52)  
**Period:** 21–25 december 2026  
**Status:** Klar

---

## Sammanfattning på tre rader

1. Implementerade spectral subtraction från scratch i Python och R (egen STFT, brusskattning, översubtraktion och spektralgolv) och utvärderade den i testbädden från vecka 7.
2. Metoden förbättrade SI-SDR med cirka 5–9 dB för stationärt brus men bara cirka 2 dB för babbel, och nådde ungefär halva vägen till den ideala Wiener-masken (12 dB).
3. Inget blockerar mig just nu, men jag upplever att veckans innehåll är ganska omfattande.

---

## 1. Veckans mål

- Mål 1: Implementera spectral subtraction från scratch, med en statistisk signalmodell och brusskattning.
- Mål 2: Förstå och mäta avvägningen mellan brusreduktion, talförvrängning och musikaliskt brus (parametrarna α och β).
- Mål 3: Implementera samma metod i R och kontrollera att R och Python ger samma resultat.

## 2. Genomförda aktiviteter

- Skrev modulen `scripts/spektral_subtraktion.py`: egen STFT/ISTFT med weighted overlap-add, tre brusskattningar (inledning, percentil, orakel), förstärkningsfunktion med α och β samt mått på brusreduktion och musikaliskt brus.
- Skrev enhetstester, bland annat att ISTFT(STFT(y)) = y och att förstärkningen följer formeln exakt.
- Härledde att andelen kvarvarande toppar i pauserna (musikaliskt brus) är e^(−(α+1)) för vitt brus och bekräftade det med mätning.
- Varierade α och β över hela testbädden (120 blandningar).
- Jämförde tre brusskattningar med varandra och med den ideala Wiener-masken från vecka 7.
- Skrev samma spectral subtraction i R (egen STFT med `fft`, brusskattning, förstärkning och ISTFT), ritade spektrogram och beräknade konfidensintervall för resultaten.

## 3. Tekniker och verktyg

**Programmeringsspråk:**  
Python / R

**Bibliotek och verktyg:**  
NumPy (`fft.rfft`, `fft.irfft`), SciPy, Pandas, Matplotlib, egna moduler `scripts/spektral_subtraktion.py` och `scripts/utvardering.py`, R: `fft`, `Mod`, `Conj`, `image`, `qt`, ggplot2, tuneR, Jupyter Notebook, Visual Studio Code

**Versionshantering:**  
Git och GitHub (branch `vecka-08-spectral-subtraction`)

## 4. Resultat och observationer

**Musikaliskt brus:** andelen starka toppar i pauserna följde teorin e^(−(α+1)) nästan exakt: 13,7 % vid α = 1, 5,0 % vid α = 2, 1,8 % vid α = 3 och 0,7 % vid α = 4.

**Parametrar:** större α gav mer brusreduktion (från cirka 4 dB vid α = 1 till cirka 18 dB vid α = 6) och högre SI-SDR upp till α ≈ 4. Golvet β minskar brusreduktionen lite men gör kvarvarande brus jämnare. Valet blev α = 3 och β = 0,01.

![Parametrarna α och β: förbättring i SI-SDR och brusreduktion](figurer/vecka_08_parametrar.png)

**Förbättring i SI-SDR (dB), α = 3, β = 0,01:**

| Metod | vitt | rosa | babbel | alla |
|---|---|---|---|---|
| SS, brus från inledningen | 8,0 | 5,3 | 1,6 | 5,0 |
| SS, brus från tystaste ramarna | 8,8 | 3,2 | 1,8 | 4,6 |
| SS, orakel-brus | 9,2 | 6,7 | 3,3 | 6,4 |
| ideal Wiener (vecka 7) | 13,7 | 11,7 | 10,6 | 12,0 |

Spectral subtraction fungerar för stationärt brus men nästan inte för babbel, eftersom brusets medelspektrum inte stämmer i enskilda ramar. Percentil-skattningen underskattar rosa brus. Även med perfekt brusskattning ligger metoden cirka 6 dB under den ideala Wiener-masken.

![SI-SDR ut mot SNR in för spectral subtraction och ideal Wiener](figurer/vecka_08_jamforelse.png)

**R mot Python:** spectral subtraction skriven från scratch i R gav samma utsignal som Python (största skillnad cirka 5·10⁻¹³).

## 5. Utmaningar och problemlösning

Det svåraste den här veckan var de matematiska begreppen och brusskattningen, och jag visste inte riktigt var jag skulle börja. Jag hanterade det genom att ta ett steg i taget och be om förklaringar när jag körde fast.

## 6. Reflektion och lärdomar

Den viktigaste lärdomen är varför spectral subtraction fungerar bra för vitt brus men knappt för babbel. Metoden mäter brusets medelspektrum och drar bort samma mängd i varje ram. Vitt brus är ungefär likadant hela tiden, så skattningen stämmer. Babbel består av röster som ändras hela tiden och ligger i samma frekvenser som talet, så skattningen stämmer sällan i den enskilda ramen. Jag behöver öva mer på de matematiska begreppen och på brusskattning.

## 7. Planering inför nästa vecka

Vecka 9 (branch `vecka-09-wiener`): implementera Wiener-filter med decision-directed skattning av a priori-SNR och göra en A/B-jämförelse mellan spectral subtraction och Wiener-filter i testbädden.

## 8. Länkar och dokumentation

**GitHub:** [Repo](https://github.com/boskocat-blip/Signaton) · PR: [#7 Vecka 8](https://github.com/boskocat-blip/Signaton/pull/7)

**Notebooks:** [`notebooks/vecka_08_spectral_subtraction.ipynb`](../notebooks/vecka_08_spectral_subtraction.ipynb) · [`R/vecka_08_spectral_subtraction.R`](../R/vecka_08_spectral_subtraction.R) · [`scripts/spektral_subtraktion.py`](../scripts/spektral_subtraktion.py)

**Rapporter:** [`docs/vecka_08_teori.md`](../docs/vecka_08_teori.md)
