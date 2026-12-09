# Signaton LIA - Vecka 6
# Analys av features från Python-pipelinen + oberoende kontroll av RMS, ZCR och MFCC i R
#
# Kör först notebooks/vecka_06_pipeline.ipynb. Den skapar
#   data/vecka_06/*.wav             (syntetisk datamängd)
#   outputs/vecka_06_features.csv   (en rad per fil, 32 features)
# Kör sedan från projektroten: source("R/vecka_06_features.R")
# Kräver ggplot2 och tuneR.

library(ggplot2)
library(tuneR)

csv_path <- file.path("outputs", "vecka_06_features.csv")
if (!file.exists(csv_path)) {
  stop("Hittar inte ", csv_path, ". Kör vecka 6-notebooken först och kör skriptet från projektroten.")
}
tabell <- read.csv(csv_path)
tabell$klass <- factor(tabell$klass)
cat("Läste", nrow(tabell), "filer och", ncol(tabell) - 2, "features från", csv_path, "\n")

# ---------------------------------------------------------------
# 1. Beskrivande statistik per klass
# ---------------------------------------------------------------
cat("\n--- Medelvärde per klass ---\n")
klassmedel <- aggregate(cbind(rms_db_medel, zcr_medel, mfcc_0_medel, mfcc_1_medel, mfcc_2_medel) ~ klass,
                        data = tabell, FUN = mean)
klassmedel[, -1] <- round(klassmedel[, -1], 2)
print(klassmedel, row.names = FALSE)

# Låda-diagram (boxplot) för RMS och ZCR per klass
lang <- rbind(
  data.frame(klass = tabell$klass, feature = "RMS (dBFS)", varde = tabell$rms_db_medel),
  data.frame(klass = tabell$klass, feature = "ZCR", varde = tabell$zcr_medel)
)
print(
  ggplot(lang, aes(klass, varde, fill = klass)) +
    geom_boxplot(show.legend = FALSE) +
    geom_point(show.legend = FALSE, size = 1) +
    facet_wrap(~feature, scales = "free_y") +
    labs(title = "RMS och ZCR per klass (medel per fil)", x = NULL, y = NULL) +
    theme_minimal()
)

# ---------------------------------------------------------------
# 2. PCA med prcomp
# ---------------------------------------------------------------
features_alla <- c("rms_db_medel", "zcr_medel", paste0("mfcc_", 0:12, "_medel"))
pca <- prcomp(tabell[, features_alla], scale. = TRUE)
forklarad <- pca$sdev^2 / sum(pca$sdev^2)
cat("\n--- PCA ---\nFörklarad varians, de fem första komponenterna:", round(forklarad[1:5], 3), "\n")

pca_df <- data.frame(PC1 = pca$x[, 1], PC2 = pca$x[, 2], klass = tabell$klass)
print(
  ggplot(pca_df, aes(PC1, PC2, colour = klass)) +
    geom_point(size = 3) +
    labs(title = sprintf("PCA av 15 features (PC1 %.0f %%, PC2 %.0f %%)", 100 * forklarad[1], 100 * forklarad[2])) +
    theme_minimal()
)

# ---------------------------------------------------------------
# 3. Närmaste centroid med leave-one-out
# ---------------------------------------------------------------
leave_one_out <- function(kolumner) {
  X <- scale(as.matrix(tabell[, kolumner]))
  y <- as.character(tabell$klass)
  gissning <- sapply(seq_along(y), function(j) {
    klasser <- unique(y)
    avstand <- sapply(klasser, function(k) {
      centroid <- colMeans(X[-j, , drop = FALSE][y[-j] == k, , drop = FALSE])
      sum((X[j, ] - centroid)^2)
    })
    klasser[which.min(avstand)]
  })
  sum(gissning == y)
}

cat("\n--- Närmaste centroid, leave-one-out (rätt av", nrow(tabell), ") ---\n")
print(data.frame(
  features = c("Bara MFCC 1-12", "Bara RMS + ZCR", "Alla 15"),
  ratt = c(leave_one_out(paste0("mfcc_", 1:12, "_medel")),
           leave_one_out(c("rms_db_medel", "zcr_medel")),
           leave_one_out(features_alla))
), row.names = FALSE)

# ---------------------------------------------------------------
# 4. Oberoende kontroll: RMS, ZCR och MFCC beräknade i R
# ---------------------------------------------------------------
fs <- 16000; ram <- 400; hopp <- 160; nfft <- 512; n_mels <- 40; n_mfcc <- 13; alfa <- 0.97; eps <- 1e-10

dela_i_ramar <- function(x) {
  antal <- 1 + (length(x) - ram) %/% hopp
  t(sapply(0:(antal - 1), function(m) x[(m * hopp + 1):(m * hopp + ram)]))
}
hann <- function(n) 0.5 - 0.5 * cos(2 * pi * (0:(n - 1)) / n)
hz_till_mel <- function(f) 2595 * log10(1 + f / 700)
mel_till_hz <- function(m) 700 * (10^(m / 2595) - 1)
mel_filterbank <- function() {
  punkter <- mel_till_hz(seq(0, hz_till_mel(fs / 2), length.out = n_mels + 2))
  f_bin <- (0:(nfft / 2)) * fs / nfft
  t(sapply(1:n_mels, function(i) {
    pmax(0, pmin((f_bin - punkter[i]) / (punkter[i + 1] - punkter[i]),
                 (punkter[i + 2] - f_bin) / (punkter[i + 2] - punkter[i + 1])))
  }))
}
# DCT-II, ortonormal: D[k, n] = s_k * cos(pi * k * (2n + 1) / (2N))
dct_matris <- function(N, K) {
  D <- outer(0:(K - 1), 0:(N - 1), function(k, n) cos(pi * k * (2 * n + 1) / (2 * N)))
  D * ifelse(0:(K - 1) == 0, sqrt(1 / N), sqrt(2 / N))
}

wav_path <- file.path("data", "vecka_06", "vokalA_1.wav")
x <- readWave(wav_path)@left / 32768
ramar <- dela_i_ramar(x)
rms_db <- 20 * log10(sqrt(rowMeans(ramar^2)) + eps)
zcr <- rowMeans((ramar[, -1] < 0) != (ramar[, -ncol(ramar)] < 0))

xf <- c(x[1], x[-1] - alfa * x[-length(x)])            # förbetoning
ramar_f <- dela_i_ramar(xf)
effekt <- t(apply(ramar_f, 1, function(r) Mod(fft(c(r * hann(ram), rep(0, nfft - ram))))[1:(nfft / 2 + 1)]^2))
logmel <- 10 * log10(effekt %*% t(mel_filterbank()) + eps)
mfcc <- logmel %*% t(dct_matris(n_mels, n_mfcc))

python <- tabell[tabell$fil == "vokalA_1.wav", ]
jamfor <- data.frame(
  feature = c("rms_db_medel", "zcr_medel", "mfcc_0_medel", "mfcc_1_medel", "mfcc_2_medel", "mfcc_12_medel"),
  R = c(mean(rms_db), mean(zcr), mean(mfcc[, 1]), mean(mfcc[, 2]), mean(mfcc[, 3]), mean(mfcc[, 13])),
  Python = c(python$rms_db_medel, python$zcr_medel, python$mfcc_0_medel, python$mfcc_1_medel,
             python$mfcc_2_medel, python$mfcc_12_medel)
)
jamfor$skillnad <- signif(jamfor$R - jamfor$Python, 3)
jamfor$R <- round(jamfor$R, 4)
jamfor$Python <- round(jamfor$Python, 4)
cat("\n--- R mot Python för", basename(wav_path), "---\n")
print(jamfor, row.names = FALSE)
stopifnot(max(abs(jamfor$skillnad)) < 1e-6)
cat("R och Python ger samma features.\n")
