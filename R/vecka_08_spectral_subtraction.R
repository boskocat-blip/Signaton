# Signaton LIA - Vecka 8
# Spectral subtraction från scratch i R + analys av testbäddens resultat
#
# Kör först notebooks/vecka_08_spectral_subtraction.ipynb. Den skapar
#   data/vecka_08/ren.wav, data/vecka_08/brusig_vitt_0dB.wav
#   outputs/vecka_08_resultat.csv   (120 blandningar x 5 metoder)
#   outputs/vecka_08_kontroll.csv   (Pythons utsignal för brusig_vitt_0dB.wav)
# Kör sedan från projektroten: source("R/vecka_08_spectral_subtraction.R")
# Kräver ggplot2 och tuneR.

library(ggplot2)
library(tuneR)

if (!file.exists(file.path("outputs", "vecka_08_resultat.csv"))) {
  stop("Hittar inte outputs/vecka_08_resultat.csv. Kör vecka 8-notebooken först och kör skriptet från projektroten.")
}

NFFT <- 512
HOPP <- 128
FS <- 16000

# ---------------------------------------------------------------
# 1. Egen STFT och ISTFT (samma som scripts/spektral_subtraktion.py)
# ---------------------------------------------------------------
hann <- function(n) 0.5 - 0.5 * cos(2 * pi * (0:(n - 1)) / n)   # periodiskt Hann

antal_ramar <- function(n) ceiling(n / HOPP) + 1   # = ceil((n + 2·pad − NFFT) / HOPP) + 1, pad = NFFT/2

stft_r <- function(x) {
  pad <- NFFT / 2
  M <- antal_ramar(length(x))
  xp <- numeric((M - 1) * HOPP + NFFT)
  xp[pad + seq_along(x)] <- x
  w <- hann(NFFT)
  X <- matrix(0 + 0i, M, NFFT / 2 + 1)
  for (m in 1:M) {
    ram <- xp[(m - 1) * HOPP + 1:NFFT] * w
    X[m, ] <- fft(ram)[1:(NFFT / 2 + 1)]        # bara positiva frekvenser
  }
  X
}

istft_r <- function(X, n) {
  pad <- NFFT / 2
  M <- nrow(X)
  w <- hann(NFFT)
  y <- numeric((M - 1) * HOPP + NFFT)
  norm <- numeric(length(y))
  for (m in 1:M) {
    halva <- X[m, ]
    hel <- c(halva, Conj(rev(halva[2:(NFFT / 2)])))  # bygg hela spektrumet (konjugatsymmetri)
    ram <- Re(fft(hel, inverse = TRUE)) / NFFT * w
    i <- (m - 1) * HOPP + 1:NFFT
    y[i] <- y[i] + ram
    norm[i] <- norm[i] + w^2
  }
  (y / pmax(norm, 1e-12))[pad + 1:n]
}

# Ramar som ligger helt inne i de första `slut` samplen
hela_ramar <- function(n, slut = n) {
  start <- (0:(antal_ramar(n) - 1)) * HOPP - NFFT / 2
  which(start >= 0 & start + NFFT <= min(slut, n))
}

# ---------------------------------------------------------------
# 2. Spectral subtraction (inledning, alfa = 3, beta = 0,01)
# ---------------------------------------------------------------
spektral_subtraktion_r <- function(y, alfa = 3, beta = 0.01, langd_s = 0.1) {
  Y <- stft_r(y)
  P_y <- Mod(Y)^2
  m <- hela_ramar(length(y), slut = langd_s * FS)
  P_b <- colMeans(P_y[m, , drop = FALSE])               # brusets effektspektrum
  P_b_mat <- matrix(P_b, nrow(Y), ncol(Y), byrow = TRUE)
  P_s <- pmax(P_y - alfa * P_b_mat, beta * P_b_mat)     # subtraktion med golv
  G <- pmin(sqrt(P_s / (P_y + 1e-12)), 1)
  list(est = istft_r(G * Y, length(y)), G = G, Y = Y)
}

si_sdr_r <- function(s, est) {
  s <- s - mean(s)
  est <- est - mean(est)
  alfa <- sum(est * s) / (sum(s^2) + 1e-12)
  10 * log10(sum((alfa * s)^2) / (sum((est - alfa * s)^2) + 1e-12))
}

las_wav <- function(fil) readWave(file.path("data", "vecka_08", fil))@left / 32768

s <- las_wav("ren.wav")
y <- las_wav("brusig_vitt_0dB.wav")

cat("Kontroll: ISTFT(STFT(y)) - y, maxfel =", signif(max(abs(istft_r(stft_r(y), length(y)) - y)), 3), "\n")

ss <- spektral_subtraktion_r(y)
cat("SI-SDR brusig:", round(si_sdr_r(s, y), 3), "dB -> efter spectral subtraction i R:",
    round(si_sdr_r(s, ss$est), 3), "dB\n")

# Spektrogram före och efter (bildens färg = nivå i dB)
op <- par(mfrow = c(2, 1), mar = c(4, 4, 2, 1))
tid <- (seq_len(nrow(ss$Y)) - 1) * HOPP / FS
frekv <- (seq_len(ncol(ss$Y)) - 1) * FS / NFFT / 1000
image(tid, frekv, 20 * log10(Mod(ss$Y) + 1e-6), zlim = c(-60, 20), col = hcl.colors(64, "Inferno"),
      main = "Brusigt (vitt brus, 0 dB)", xlab = "tid (s)", ylab = "kHz")
image(tid, frekv, 20 * log10(Mod(ss$G * ss$Y) + 1e-6), zlim = c(-60, 20), col = hcl.colors(64, "Inferno"),
      main = "Efter spectral subtraction (alfa = 3, beta = 0,01)", xlab = "tid (s)", ylab = "kHz")
par(op)

# ---------------------------------------------------------------
# 3. Jämförelse med Python
# ---------------------------------------------------------------
kontroll <- read.csv(file.path("outputs", "vecka_08_kontroll.csv"))
diff <- max(abs(kontroll$est - ss$est))
cat("Största skillnad mellan R:s och Pythons utsignal:", signif(diff, 3), "\n")
stopifnot(diff < 1e-8)
cat("R och Python ger samma spectral subtraction.\n")

# ---------------------------------------------------------------
# 4. Testbäddens resultat: medel och 95 % konfidensintervall
# ---------------------------------------------------------------
res <- read.csv(file.path("outputs", "vecka_08_resultat.csv"))
metoder <- c("SS inledning", "SS percentil", "SS orakel", "Wiener (ideal, v. 7)")
res <- subset(res, metod %in% metoder)
res$metod <- factor(res$metod, levels = metoder)
res$brustyp <- factor(res$brustyp, levels = c("vitt", "rosa", "babbel"))

ki <- function(x) {
  n <- length(x)
  h <- qt(0.975, n - 1) * sd(x) / sqrt(n)
  c(medel = mean(x), nedre = mean(x) - h, ovre = mean(x) + h)
}
cat("\n--- Förbättring i SI-SDR (dB), alla 120 blandningar ---\n")
print(round(do.call(rbind, lapply(split(res$si_sdr_forbattring, res$metod), ki)), 2))

cat("\n--- Medelförbättring (dB) per metod och brustyp ---\n")
print(round(tapply(res$si_sdr_forbattring, list(res$metod, res$brustyp), mean), 1))

print(
  ggplot(res, aes(metod, si_sdr_forbattring, fill = metod)) +
    geom_boxplot(show.legend = FALSE) +
    geom_hline(yintercept = 0, linetype = "dashed") +
    facet_wrap(~brustyp) +
    labs(title = "Förbättring i SI-SDR: spectral subtraction mot ideal Wiener",
         x = NULL, y = "förbättring (dB)") +
    theme_minimal() +
    theme(axis.text.x = element_text(angle = 30, hjust = 1))
)
