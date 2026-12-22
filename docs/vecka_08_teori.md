# Vecka 8 — Teori och förväntade resultat: spectral subtraction

Teorin hör ihop med `scripts/spektral_subtraktion.py`, `notebooks/vecka_08_spectral_subtraction.ipynb` och `R/vecka_08_spectral_subtraction.R`. Testbädden (rent tal, tre brustyper, SNR −5 till 10 dB, SI-SDR) kommer från vecka 7. fs = 16 000 Hz.

## 1. Signalmodell

```
y[n] = s[n] + b[n]        →        Y(t, f) = S(t, f) + B(t, f)        (STFT är linjär)
```

Effekten i en tid–frekvenspunkt:

```
|Y|² = |S|² + |B|² + 2·Re(S·B*)
```

Om tal och brus är oberoende är korstermen noll i medel, så **E[|Y|²] = |S|² + P_b**, där P_b = E[|B|²] är brusets effektspektrum. Det är den statistiska modellen bakom spectral subtraction.

## 2. Metoden (Boll 1979, Berouti m.fl. 1979)

1. STFT av den brusiga signalen.
2. Skatta brusets effektspektrum P̂_b(f) under pauser.
3. Dra bort det, med översubtraktion α och spektralgolv β:

```
|Ŝ|² = max( |Y|² − α·P̂_b ,  β·P̂_b )
G    = min( √( |Ŝ|² / |Y|² ), 1 )
Ŝ    = G · Y                (den brusiga fasen behålls)
```

4. ISTFT tillbaka till tidsdomänen.

| Parameter | Effekt när den ökar | Värde här |
|---|---|---|
| α (översubtraktion) | mer brusreduktion, mindre musikaliskt brus, mer talförvrängning | 3 |
| β (spektralgolv) | mer kvarvarande brus, men jämnare och mindre "toner" | 0,01 |

## 3. Egen STFT/ISTFT med weighted overlap-add

Hann-fönster 512 sampel (32 ms), hopp 128 (8 ms), 256 nollor i båda ändar.

```
X[m, k] = Σ_n x[n + m·H − N/2] · w[n] · e^(−j2πkn/N)
x̂[n]   = Σ_m w[n − m·H] · irfft(X[m])[n − m·H]  /  Σ_m w²[n − m·H]
```

Divisionen med Σ w² gör att ISTFT(STFT(x)) = x exakt (maxfel cirka 1e-16). Samma kod skrivs i R, så att Python och R kan jämföras sampel för sampel.

## 4. Brusskattning

| Skattning | P̂_b(f) = medel av \|Y\|² över … | Antagande | Problem |
|---|---|---|---|
| inledning | ramarna inom de första 0,1 s | talet börjar med en paus | fungerar inte om talet börjar direkt |
| percentil (enkel VAD) | de 20 % tystaste ramarna | det finns pauser | underskattar brus vars nivå varierar (rosa, babbel) |
| orakel | det sanna bruset | facit | bara för jämförelse |

Endast ramar som ligger helt inne i signalen används, så att utfyllnadens nollor inte drar ned skattningen.

## 5. Musikaliskt brus

I en paus är Y = B. För vitt gaussiskt brus är |B|² i varje punkt **exponentialfördelat** med medelvärde P_b (periodogrammet, vecka 3):

```
P( |B|² > c·P_b ) = e^(−c)
```

Metoden drar bara bort **medelvärdet** α·P_b. Punkter där bruset råkar vara starkare släpps igenom som isolerade toppar, som hörs som korta toner som hoppar i tid och frekvens: **musikaliskt brus**.

En topp minst lika stark som brusets medelvärde, |Ŝ|² > P_b, uppstår när |Y|² − α·P_b > P_b:

```
andel = P( |Y|² > (α + 1)·P_b ) = e^(−(α + 1))          (β < 1)
```

| α | teori | uppmätt (vitt brus, 0 dB) |
|---|---|---|
| 1 | 13,5 % | 13,7 % |
| 2 | 5,0 % | 5,0 % |
| 3 | 1,8 % | 1,8 % |
| 4 | 0,7 % | 0,7 % |

β ändrar inte antalet toppar, men golvet gör att de inte sticker ut mot total tystnad och därför hörs mindre.

## 6. Förväntade resultat

**Ett exempel** (vitt brus 0 dB, orakel-brusskattning):

| Variant | SI-SDR (dB) | Brusreduktion i pauser (dB) |
|---|---|---|
| brusig | −0,1 | 0 |
| α = 1, β = 0 | 4,2 | 5,2 |
| α = 3, β = 0 | 9,9 | 16,0 |
| α = 3, β = 0,01 | 9,4 | 14,0 |

**Parametrar** (120 blandningar, orakel, β = 0,01): förbättringen i SI-SDR ökar från cirka 3 dB (α = 1) till cirka 7 dB (α = 4) och planar sedan ut. Brusreduktionen ökar från cirka 4 dB till cirka 18 dB (α = 6).

**Huvudexperiment** (α = 3, β = 0,01), förbättring i SI-SDR (dB):

| Metod | vitt | rosa | babbel | alla |
|---|---|---|---|---|
| SS inledning | 8,0 | 5,3 | 1,6 | 5,0 |
| SS percentil | 8,8 | 3,2 | 1,8 | 4,6 |
| SS orakel | 9,2 | 6,7 | 3,3 | 6,4 |
| Wiener (ideal, v. 7) | 13,7 | 11,7 | 10,6 | 12,0 |

- Spectral subtraction når ungefär halva vägen till den ideala Wiener-masken.
- Babbel är svårast, eftersom bruset inte är stationärt och medelspektrumet inte stämmer i enskilda ramar.
- Percentil-skattningen underskattar rosa brus, vars nivå vid låga frekvenser varierar mellan ramarna.

**R mot Python:** samma STFT, brusskattning och förstärkning i R ger samma utsignal (maxfel cirka 5e-13).

## 7. Koppling till nästa vecka

Även med perfekt brusskattning (orakel) ligger spectral subtraction cirka 6 dB under den ideala Wiener-masken. Skälet är att metoden bara använder brusets **medelspektrum** och drar bort det rakt av. Wiener-filtret i vecka 9 väger i stället varje punkt efter dess skattade SNR, G = ξ / (1 + ξ), och jämnar ut skattningen över tid (decision-directed), vilket också minskar det musikaliska bruset.

## Källor

- S. Boll, "Suppression of acoustic noise in speech using spectral subtraction", IEEE Trans. ASSP, 1979.
- M. Berouti, R. Schwartz, J. Makhoul, "Enhancement of speech corrupted by acoustic noise", ICASSP 1979.
- P. C. Loizou, *Speech Enhancement: Theory and Practice*, 2:a uppl., CRC Press, 2013, kapitel 5.
