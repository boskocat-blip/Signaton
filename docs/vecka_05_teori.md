# Vecka 5 — Teori och förväntade resultat: STFT, mel-spektrogram och cepstrum

Teorin hör ihop med `notebooks/vecka_05_stft_mel_cepstrum.ipynb` och `R/vecka_05_stft_mel.R`. fs = 16 000 Hz. Alla signaler är syntetiska.

## Varför STFT

En FFT av hela signalen (vecka 3) visar vilka frekvenser som finns, men inte **när**. Tal och ljud ändras hela tiden, så vi analyserar korta ramar där signalen är ungefär oförändrad.

## STFT

```
X[m, k] = Σ_{n=0}^{N−1} x[n + m·H] · w[n] · e^(−j2πkn/N)
```

- N = ramlängd (här 512 sampel = 32 ms), H = hopp (128 sampel = 8 ms), w = fönster (Hann).
- **Spektrogram** = |X[m, k]|² i dB, med tid på x-axeln och frekvens på y-axeln.
- **Tidssteg** Δt = H/fs = 8 ms. **Frekvensupplösning** Δf = fs/N = 31,25 Hz.

### COLA och invers STFT

Om de förskjutna fönstren summerar till en konstant (Constant Overlap-Add, COLA) kan signalen återskapas exakt med invers STFT (overlap-add). Hann med 50 % eller 75 % överlapp uppfyller COLA. Förväntat: rekonstruktionsfel cirka 10⁻¹⁶, alltså bara avrundningsfel.

### Avvägning mellan tid och frekvens

- Kort ram → bra tidsupplösning, men bred topp i frekvens (Hann: −6 dB-bredd ≈ 2·fs/N).
- Lång ram → smal topp, men en signal som ändras hinner ändras under ramen.

För en chirp med svephastighet k (Hz/s) sveper frekvensen ungefär k·T/2 under en Hann-ram av längd T = N/fs. Den totala bredden är minst när bidragen är lika:

```
2·fs/N = k·N/(2·fs)  →  N_opt = 2·fs/√k
```

Chirp 100 → 4 000 Hz på 1 s: k = 3 900 Hz/s, N_opt = 32 000/√3 900 ≈ 512.

| N | Ram | 2·fs/N | k·T/2 | Förväntad toppbredd |
|---|---|---|---|---|
| 128 | 8 ms | 250 Hz | 16 Hz | ≈ 250 Hz |
| 512 | 32 ms | 62,5 Hz | 62 Hz | ≈ 75 Hz (minst) |
| 2 048 | 128 ms | 15,6 Hz | 250 Hz | ≈ 250 Hz |

Detta förklarar varför tal ofta analyseras med ramar på 20–40 ms.

## Källa-filter-modellen för tal

- **Källa:** stämbanden öppnas och stängs periodiskt och ger ett pulståg med grundtonen f0 (här 160 Hz). Spektrumet har övertoner vid f0, 2·f0, 3·f0, …
- **Filter:** svalget och munnen bildar resonanser, **formanter** (F1, F2, F3), som avgör vilken vokal vi hör.

| Vokal | F1 | F2 | F3 |
|---|---|---|---|
| "a" | 700 Hz | 1 220 Hz | 2 600 Hz |
| "i" | 270 Hz | 2 290 Hz | 3 010 Hz |

I den syntetiska vokalen är varje formant en IIR-resonator av ordning 2 (vecka 4) med poler i r·e^(±jθ), där θ = 2πF/fs och r = e^(−πB/fs) (B = bandbredd).

## Mel-skalan

```
m = 2595 · log10(1 + f/700),     f = 700 · (10^(m/2595) − 1)
```

Ungefär linjär under 1 000 Hz och logaritmisk över. 1 000 Hz ≈ 1 000 mel, 4 000 Hz ≈ 2 146 mel, 8 000 Hz ≈ 2 840 mel.

**Mel-filterbank:** M triangulära filter (här 40) med mittfrekvenser jämnt fördelade i mel. Filter i går från punkt i−1 till i+1 med toppen i punkt i. Varje mel-band = Σ vikt · |X|². **Log-mel** = 10·log10 av mel-banden. Det minskar 257 frekvensbinar till 40 band och liknar hur örat delar in frekvenser.

## Cepstrum

Spektrumet för tal är en produkt av källa och filter. Logaritmen gör produkten till en summa:

```
log|X(f)| = log|Källa(f)| + log|Filter(f)|
c[q] = IFFT( log|X(f)| )
```

q kallas **kvefrens** och har enheten tid.

- Filtret (höljet) varierar långsamt med frekvensen och hamnar vid små q.
- Övertonerna upprepas var f0:e Hz och ger en topp vid q = 1/f0, samt svagare toppar vid 2/f0 och 3/f0.

**Förväntat för f0 = 160 Hz:** topp vid q = 6,25 ms (100 sampel), och svagare vid 12,5 och 18,75 ms.

**Liftering:** behåll bara q < 2,5 ms och gör en FFT tillbaka. Resultatet är det spektrala höljet, och dess toppar ligger nära formanterna (± cirka 30 Hz eftersom övertonerna ligger med 160 Hz mellanrum).

## Koppling till projektet

- Log-mel-spektrogram är standardindata till wake word-modeller (fas 3).
- STFT och invers STFT är grunden för spectral subtraction och Wiener-filter (fas 2).
- Nästa vecka: MFCC = DCT av log-mel, plus RMS och ZCR i en feature-pipeline.
