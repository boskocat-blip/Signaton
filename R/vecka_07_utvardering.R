# Signaton LIA - Vecka 7
# Analys av testbäddens resultat + oberoende kontroll av SNR, segSNR och SI-SDR i R
#
# Kör först notebooks/vecka_07_landskap_testbadd.ipynb. Den skapar
#   data/vecka_07/ren.wav, data/vecka_07/brusig_*_0dB.wav   (lyssningsfiler)
#   outputs/vecka_07_resultat.csv   (120 blandningar x 5 metoder, metriker)
#   outputs/vecka_07_kontroll.csv   (Pythons metriker för WAV-filerna)
# Kör sedan från projektroten: source("R/vecka_07_utvardering.R")
# Kräver ggplot2 och tuneR.

library(ggplot2)
library(tuneR)

csv_path <- file.path("outputs", "vecka_07_resultat.csv")
if (!file.exists(csv_path)) {
  stop("Hittar inte ", csv_path, ". Kör vecka 7-notebooken först och kör skriptet från projektroten.")
}
res <- read.csv(csv_path)
metoder <- c("brusig", "bandpass", "IBM", "IRM", "Wiener (ideal)")
res$metod <- factor(res$metod, levels = metoder)
res$brustyp <- factor(res$brustyp, levels = c("vitt", "rosa", "babbel"))
cat("Läste", nrow(res), "rader från", csv_path, "\n")

# ---------------------------------------------------------------
# 1. Medelförbättring i SI-SDR per metod med 95 % konfidensintervall
# ---------------------------------------------------------------
# KI = medel ± t(0,975; n − 1) · s / √n
ki <- function(x) {
  n <- length(x)
  m <- mean(x)
  h <- qt(0.975, n - 1) * sd(x) / sqrt(n)
  c(medel = m, nedre = m - h, ovre = m + h, n = n)
}
sammanfattning <- do.call(rbind, lapply(split(res$si_sdr_forbattring, res$metod), ki))
cat("\n--- Förbättring i SI-SDR (dB) per metod, alla brustyper och SNR ---\n")
print(round(sammanfattning, 2))

cat("\n--- Medelförbättring (dB) per metod och brustyp ---\n")
per_typ <- tapply(res$si_sdr_forbattring, list(res$metod, res$brustyp), mean)
print(round(per_typ, 1))

# ---------------------------------------------------------------
# 2. Figurer
# ---------------------------------------------------------------
medel <- aggregate(si_sdr ~ metod + brustyp + snr_in, data = res, FUN = mean)
print(
  ggplot(medel, aes(snr_in, si_sdr, colour = metod)) +
    geom_line() +
    geom_point() +
    facet_wrap(~brustyp) +
    labs(title = "SI-SDR ut mot SNR in (medel av 10 signaler)",
         x = "SNR in (dB)", y = "SI-SDR ut (dB)", colour = NULL) +
    theme_minimal()
)

print(
  ggplot(subset(res, metod != "brusig"), aes(metod, si_sdr_forbattring, fill = metod)) +
    geom_boxplot(show.legend = FALSE) +
    geom_hline(yintercept = 0, linetype = "dashed") +
    facet_wrap(~brustyp) +
    labs(title = "Förbättring i SI-SDR per metod och brustyp", x = NULL, y = "förbättring (dB)") +
    theme_minimal() +
    theme(axis.text.x = element_text(angle = 30, hjust = 1))
)

# ---------------------------------------------------------------
# 3. Oberoende kontroll: metrikerna räknade i R
# ---------------------------------------------------------------
las_wav <- function(fil) {
  w <- readWave(file.path("data", "vecka_07", fil))
  w@left / 32768
}

snr_r <- function(s, est) 10 * log10(sum(s^2) / (sum((s - est)^2) + 1e-12))

si_sdr_r <- function(s, est) {
  s <- s - mean(s)
  est <- est - mean(est)
  alfa <- sum(est * s) / (sum(s^2) + 1e-12)   # optimal skalning av facit
  mal <- alfa * s
  fel <- est - mal
  10 * log10(sum(mal^2) / (sum(fel^2) + 1e-12))
}

seg_snr_r <- function(s, est, ram = 400, hopp = 160, gr = c(-10, 35)) {
  antal <- 1 + (length(s) - ram) %/% hopp
  varden <- numeric(antal)
  p_s <- numeric(antal)
  for (m in seq_len(antal)) {
    i <- (m - 1) * hopp + seq_len(ram)
    p_s[m] <- sum(s[i]^2)
    varden[m] <- 10 * log10(p_s[m] / (sum((s[i] - est[i])^2) + 1e-12) + 1e-12)
  }
  varden <- pmin(pmax(varden, gr[1]), gr[2])
  mean(varden[p_s > 1e-4 * max(p_s)])           # bara ramar med tal
}

kontroll <- read.csv(file.path("outputs", "vecka_07_kontroll.csv"))
s <- las_wav("ren.wav")
r_varden <- t(sapply(kontroll$fil, function(f) {
  y <- las_wav(f)
  c(snr = snr_r(s, y), seg_snr = seg_snr_r(s, y), si_sdr = si_sdr_r(s, y))
}))
jamforelse <- data.frame(fil = kontroll$fil,
                         si_sdr_python = round(kontroll$si_sdr, 4),
                         si_sdr_r = round(r_varden[, "si_sdr"], 4))
cat("\n--- SI-SDR för WAV-filerna: Python mot R ---\n")
print(jamforelse, row.names = FALSE)

diff <- abs(as.matrix(kontroll[, c("snr", "seg_snr", "si_sdr")]) - r_varden)
cat("Största skillnad (alla tre metriker):", signif(max(diff), 3), "dB\n")
stopifnot(max(diff) < 1e-6)
cat("R och Python ger samma metriker.\n")
