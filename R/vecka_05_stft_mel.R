# Signaton LIA - Vecka 5
# STFT, spektrogram, mel-filterbank och cepstrum i R
#
# Samma signaler och experiment som notebooks/vecka_05_stft_mel_cepstrum.ipynb och docs/vecka_05_teori.md.
# Allt byggs med base R (fft) så att varje steg syns; graferna ritas med ggplot2.
# Kör från projektroten: source("R/vecka_05_stft_mel.R")

library(ggplot2)

fs <- 16000
t <- (0:(fs - 1)) / fs

# ---------------------------------------------------------------
# 0. Signaler (samma som i notebooken, helt deterministiska)
# ---------------------------------------------------------------
f_start <- 100
k_svep <- 3900                                   # Hz per sekund
chirp <- 0.8 * sin(2 * pi * (f_start * t + k_svep * t^2 / 2))

vokal <- function(formanter, bandbredder, f0 = 160, langd = 0.5) {
  n <- round(langd * fs)
  x <- numeric(n)
  x[seq(1, n, by = fs / f0)] <- 1                # pulståg, en puls var 100:e sampel
  for (i in seq_along(formanter)) {
    r <- exp(-pi * bandbredder[i] / fs)
    theta <- 2 * pi * formanter[i] / fs
    # y[n] = (1 - r) x[n] + 2 r cos(theta) y[n-1] - r^2 y[n-2]
    x <- as.numeric(stats::filter((1 - r) * x, c(2 * r * cos(theta), -r^2), method = "recursive"))
  }
  x
}
formanter_a <- c(700, 1220, 2600)
formanter_i <- c(270, 2290, 3010)
vokal_ai <- c(vokal(formanter_a, c(80, 90, 120)), vokal(formanter_i, c(60, 100, 120)))
vokal_ai <- 0.8 * vokal_ai / max(abs(vokal_ai))

# ---------------------------------------------------------------
# 1. STFT (egen implementation)
# ---------------------------------------------------------------
hann <- function(n) 0.5 - 0.5 * cos(2 * pi * (0:(n - 1)) / n)   # periodisk, som scipy

stft <- function(x, n = 512, hopp = 128, nfft = n) {
  w <- hann(n)
  starter <- seq(1, length(x) - n + 1, by = hopp)
  X <- sapply(starter, function(s) {
    ram <- c(x[s:(s + n - 1)] * w, rep(0, nfft - n))
    fft(ram)[1:(nfft / 2 + 1)]
  })
  list(X = X, f = (0:(nfft / 2)) * fs / nfft, tid = (starter - 1 + n / 2) / fs)
}

s <- stft(chirp)
f_topp <- s$f[apply(Mod(s$X), 2, which.max)]
f_sann <- f_start + k_svep * s$tid
inre <- s$tid > 0.05 & s$tid < 0.95
cat("--- STFT av chirp (N = 512, hopp = 128) ---\n")
cat("Ramar:", ncol(s$X), "| frekvensbinar:", nrow(s$X), "| df =", fs / 512, "Hz | dt =", 1000 * 128 / fs, "ms\n")
cat("RMS-fel för toppfrekvensen:", round(sqrt(mean((f_topp[inre] - f_sann[inre])^2)), 1), "Hz\n")

# COLA: Hann med 75 % överlapp summerar till en konstant
w <- hann(512)
summa <- numeric(512 * 5)
for (s0 in seq(1, 512 * 4 + 1, by = 128)) summa[s0:(s0 + 511)] <- summa[s0:(s0 + 511)] + w
mitten <- summa[1024:2048]
cat("COLA: fönstersumman i mitten varierar mellan", round(min(mitten), 6), "och", round(max(mitten), 6), "\n")

spektrogram_df <- function(s, fmax = 5000) {
  db <- 20 * log10(Mod(s$X) + 1e-10)
  db <- db - max(db)
  df <- expand.grid(f = s$f, tid = s$tid)
  df$db <- as.vector(db)
  df[df$f <= fmax, ]
}

print(
  ggplot(spektrogram_df(s), aes(tid, f, fill = pmax(db, -80))) +
    geom_raster() +
    scale_fill_viridis_c(option = "magma", name = "dB") +
    geom_line(data = data.frame(tid = s$tid, f = f_sann), aes(tid, f), inherit.aes = FALSE,
              colour = "cyan", linetype = "dashed") +
    labs(title = "Spektrogram av chirp (Hann, N = 512)", x = "Tid (s)", y = "Frekvens (Hz)") +
    theme_minimal()
)

# Avvägning tid-frekvens: -6 dB-bredd av toppen för olika ramlängder
avvagning <- do.call(rbind, lapply(c(128, 256, 512, 1024, 2048), function(n) {
  sn <- stft(chirp, n = n, hopp = n / 4, nfft = 8192)
  A <- Mod(sn$X)
  valda <- which(sn$tid > 0.2 & sn$tid < 0.8)
  bredd <- sapply(valda, function(j) {
    over <- which(A[, j] >= max(A[, j]) / 2)
    sn$f[max(over)] - sn$f[min(over)]
  })
  data.frame(N = n, ram_ms = 1000 * n / fs, fonsterbredd_hz = 2 * fs / n,
             svep_hz = round(k_svep * n / fs / 2, 1), uppmatt_bredd_hz = round(mean(bredd), 1))
}))
cat("\n--- Avvägning tid-frekvens ---\n")
print(avvagning, row.names = FALSE)
cat("Teoretiskt optimum N = 2*fs/sqrt(k) =", round(2 * fs / sqrt(k_svep)), "\n")

# ---------------------------------------------------------------
# 2. Spektrogram av den syntetiska vokalen
# ---------------------------------------------------------------
sv <- stft(vokal_ai)
print(
  ggplot(spektrogram_df(sv, fmax = 4000), aes(tid, f, fill = pmax(db, -70))) +
    geom_raster() +
    scale_fill_viridis_c(option = "magma", name = "dB") +
    labs(title = 'Syntetisk vokal: "a" (0-0,5 s) och "i" (0,5-1 s)', x = "Tid (s)", y = "Frekvens (Hz)") +
    theme_minimal()
)

# ---------------------------------------------------------------
# 3. Mel-skala och mel-filterbank
# ---------------------------------------------------------------
hz_till_mel <- function(f) 2595 * log10(1 + f / 700)
mel_till_hz <- function(m) 700 * (10^(m / 2595) - 1)

mel_filterbank <- function(n_mels, n_fft, f_max = fs / 2) {
  punkter <- mel_till_hz(seq(0, hz_till_mel(f_max), length.out = n_mels + 2))
  f_bin <- (0:(n_fft / 2)) * fs / n_fft
  t(sapply(1:n_mels, function(i) {
    upp <- (f_bin - punkter[i]) / (punkter[i + 1] - punkter[i])
    ner <- (punkter[i + 2] - f_bin) / (punkter[i + 2] - punkter[i + 1])
    pmax(0, pmin(upp, ner))
  }))
}

cat("\n--- Mel-skala ---\n")
print(data.frame(frekvens_hz = c(100, 500, 1000, 2000, 4000, 8000),
                 mel = round(hz_till_mel(c(100, 500, 1000, 2000, 4000, 8000)), 1)), row.names = FALSE)

bank <- mel_filterbank(40, 512)
logmel <- 10 * log10(bank %*% Mod(sv$X)^2 + 1e-12)
logmel <- logmel - max(logmel)
cat("Log-mel-spektrogram:", nrow(logmel), "mel-band x", ncol(logmel), "ramar\n")

mel_df <- expand.grid(band = 1:40, tid = sv$tid)
mel_df$db <- as.vector(logmel)
print(
  ggplot(mel_df, aes(tid, band, fill = pmax(db, -70))) +
    geom_raster() +
    scale_fill_viridis_c(option = "magma", name = "dB") +
    labs(title = "Log-mel-spektrogram av vokalen (40 band)", x = "Tid (s)", y = "Mel-band") +
    theme_minimal()
)

# ---------------------------------------------------------------
# 4. Cepstrum: grundton och formanter
# ---------------------------------------------------------------
ram_n <- 1024
nfft <- 4096
L <- round(0.0025 * fs)                           # lifter: behåll q < 2,5 ms

analysera <- function(start) {
  ram <- c(vokal_ai[start:(start + ram_n - 1)] * hann(ram_n), rep(0, nfft - ram_n))
  log_spek <- log(Mod(fft(ram)) + 1e-12)
  c_q <- Re(fft(log_spek, inverse = TRUE)) / nfft  # reellt cepstrum
  q_ms <- 1000 * (0:(nfft - 1)) / fs
  sok <- which(q_ms > 2 & q_ms < 20)
  q_topp <- q_ms[sok[which.max(c_q[sok])]]
  c_lift <- c_q
  c_lift[(L + 1):(nfft - L)] <- 0
  holje <- Re(fft(c_lift))[1:(nfft / 2 + 1)]
  f_spek <- (0:(nfft / 2)) * fs / nfft
  toppar <- which(diff(sign(diff(holje))) == -2) + 1
  list(q_topp = q_topp, formanter = round(f_spek[toppar][1:3]))
}

res_a <- analysera(2001)
res_i <- analysera(8000 + 2001)
cat("\n--- Cepstrum ---\n")
cat('"a": kvefrens-topp', res_a$q_topp, "ms -> f0 =", round(1000 / res_a$q_topp, 1), "Hz | formanter",
    res_a$formanter, "(sanna", formanter_a, ")\n")
cat('"i": kvefrens-topp', res_i$q_topp, "ms -> f0 =", round(1000 / res_i$q_topp, 1), "Hz | formanter",
    res_i$formanter, "(sanna", formanter_i, ")\n")
stopifnot(abs(1000 / res_a$q_topp - 160) < 1, abs(1000 / res_i$q_topp - 160) < 1)
