import 'dart:math';

/// Physiological & pathological cortical states inspired by open-source
/// neurophysiology simulators (MNE-Python, EEG-DB/eeg-simulator, and
/// briantlord/eeg-state-simulator).
enum QeegCorticalPreset {
  eyesClosedAlpha,
  eyesOpenBeta,
  deepSleepN3,
  leftTemporalFocus,
  absence3Hz,
  rightMcaIschemia,
}

/// Real FFT spectral analysis result computed by [EegDspEngine].
class SpectralAnalysis {
  /// Frequency bin centers in Hz (0 .. Nyquist).
  final List<double> freqsHz;

  /// Normalized power spectral density magnitudes in [0.0 .. 1.0].
  final List<double> normalizedPsd;

  /// Relative EEG band powers summing to ~100%.
  final double deltaPct; // 0.5 - 4 Hz
  final double thetaPct; // 4 - 8 Hz
  final double alphaPct; // 8 - 13 Hz
  final double betaPct; // 13 - 30 Hz
  final double gammaPct; // 30 - 45 Hz

  /// Dominant frequency peak (Hz) within 0.5 - 45 Hz.
  final double peakFreqHz;

  /// Alpha / Delta power ratio (key ICU qEEG ischemia biomarker).
  final double alphaDeltaRatio;

  /// Spectral Edge Frequency 95% (Hz): frequency below which 95% of power lies.
  final double sef95Hz;

  const SpectralAnalysis({
    required this.freqsHz,
    required this.normalizedPsd,
    required this.deltaPct,
    required this.thetaPct,
    required this.alphaPct,
    required this.betaPct,
    required this.gammaPct,
    required this.peakFreqHz,
    required this.alphaDeltaRatio,
    required this.sef95Hz,
  });
}

/// 2D normalized scalp electrode coordinate (unit head circle: x,y in [-1, 1]).
class TopomapElectrode {
  final String label;
  final double x;
  final double y;

  const TopomapElectrode(this.label, this.x, this.y);
}

/// Pure-Dart Biomedical DSP & 10-20 Topographic Interpolation Engine.
/// Implements:
/// - In-place iterative Cooley-Tukey Radix-2 FFT with Hann windowing
/// - EEG 5-band relative power (Delta/Theta/Alpha/Beta/Gamma), SEF95 & ADR
/// - Forward-model spatial projection across all 19 standard 10-20 electrodes
/// - Inverse-Distance-Weighted (IDW) 2D scalp topomap voltage/power field
class EegDspEngine {
  EegDspEngine._();

  static const double sampleRateHz = 128.0;
  static const int fftSize = 256; // 2-second window -> 0.5 Hz bin resolution

  /// Standard 19-channel International 10-20 scalp positions (top-down view,
  /// nose at y = -1, inion at y = +1, left ear at x = -1, right ear at x = +1).
  static const List<TopomapElectrode> electrodes19 = [
    TopomapElectrode('Fp1', -0.31, -0.82),
    TopomapElectrode('Fp2', 0.31, -0.82),
    TopomapElectrode('F7', -0.68, -0.52),
    TopomapElectrode('F3', -0.34, -0.44),
    TopomapElectrode('Fz', 0.0, -0.44),
    TopomapElectrode('F4', 0.34, -0.44),
    TopomapElectrode('F8', 0.68, -0.52),
    TopomapElectrode('T3', -0.84, 0.0),
    TopomapElectrode('C3', -0.42, 0.0),
    TopomapElectrode('Cz', 0.0, 0.0),
    TopomapElectrode('C4', 0.42, 0.0),
    TopomapElectrode('T4', 0.84, 0.0),
    TopomapElectrode('T5', -0.68, 0.52),
    TopomapElectrode('P3', -0.34, 0.44),
    TopomapElectrode('Pz', 0.0, 0.44),
    TopomapElectrode('P4', 0.34, 0.44),
    TopomapElectrode('T6', 0.68, 0.52),
    TopomapElectrode('O1', -0.31, 0.82),
    TopomapElectrode('O2', 0.31, 0.82),
  ];

  /// Generates a realistic 2-second (256-sample @ 128 Hz) single-channel EEG
  /// epoch for the selected [preset], optionally injecting 50 Hz mains noise.
  static List<double> synthesizeEpoch(
    QeegCorticalPreset preset, {
    bool injectMains50Hz = false,
    double phaseOffset = 0.0,
  }) {
    final samples = List<double>.filled(fftSize, 0.0);
    for (int i = 0; i < fftSize; i++) {
      final t = i / sampleRateHz + phaseOffset;
      double v = 0.0;
      switch (preset) {
        case QeegCorticalPreset.eyesClosedAlpha:
          // Dominant 10 Hz occipital PDR + gentle beta/theta harmonics
          v = 48.0 * sin(2 * pi * 10.0 * t) +
              12.0 * sin(2 * pi * 10.5 * t + 0.6) +
              7.0 * sin(2 * pi * 18.0 * t + 1.1) +
              5.0 * sin(2 * pi * 6.0 * t);
          break;
        case QeegCorticalPreset.eyesOpenBeta:
          // Berger effect: attenuated alpha + dominant 18-24 Hz fast beta
          v = 24.0 * sin(2 * pi * 19.5 * t) +
              18.0 * sin(2 * pi * 23.0 * t + 0.7) +
              9.0 * sin(2 * pi * 14.5 * t + 1.3) +
              6.0 * sin(2 * pi * 10.0 * t);
          break;
        case QeegCorticalPreset.deepSleepN3:
          // High-voltage 1.5 - 2.5 Hz slow-wave delta
          v = 72.0 * sin(2 * pi * 1.5 * t) +
              36.0 * sin(2 * pi * 2.5 * t + 0.9) +
              10.0 * sin(2 * pi * 5.0 * t);
          break;
        case QeegCorticalPreset.leftTemporalFocus:
          // Background alpha/theta + repetitive sharp temporal spikes (~1.5 Hz + harmonics)
          final spikePhase = (t * 1.5) % 1.0;
          final spike = spikePhase < 0.07
              ? -85.0 * sin((spikePhase / 0.07) * pi)
              : (spikePhase < 0.28
                  ? 38.0 * sin(((spikePhase - 0.07) / 0.21) * pi)
                  : 0.0);
          v = spike +
              18.0 * sin(2 * pi * 9.5 * t) +
              15.0 * sin(2 * pi * 5.5 * t + 0.4);
          break;
        case QeegCorticalPreset.absence3Hz:
          // Classic generalized 3 Hz spike-and-slow-wave discharge
          final cyc = (t * 3.0) % 1.0;
          final spikeWave = cyc < 0.14
              ? -92.0 * sin((cyc / 0.14) * pi)
              : 62.0 * sin(((cyc - 0.14) / 0.86) * pi);
          v = spikeWave + 8.0 * sin(2 * pi * 9.0 * t);
          break;
        case QeegCorticalPreset.rightMcaIschemia:
          // Asymmetric slowing over right hemisphere: heavy 2 Hz delta + depressed alpha
          v = 58.0 * sin(2 * pi * 2.0 * t) +
              26.0 * sin(2 * pi * 3.5 * t + 0.5) +
              12.0 * sin(2 * pi * 5.5 * t) +
              4.0 * sin(2 * pi * 10.0 * t);
          break;
      }

      if (injectMains50Hz) {
        v += 34.0 * sin(2 * pi * 50.0 * t);
      }
      samples[i] = v;
    }
    return samples;
  }

  /// Computes exact Radix-2 Cooley-Tukey FFT with Hann windowing and extracts
  /// clinical qEEG metrics (Delta/Theta/Alpha/Beta/Gamma %, Peak Hz, ADR, SEF95).
  static SpectralAnalysis computePowerSpectrum(
    List<double> input, {
    double sampleRate = sampleRateHz,
  }) {
    final n = input.length;
    assert(n > 0 && (n & (n - 1)) == 0, 'FFT length must be a power of 2');

    final re = List<double>.filled(n, 0.0);
    final im = List<double>.filled(n, 0.0);

    // Remove DC mean & apply Hann window to prevent spectral leakage
    double mean = 0.0;
    for (int i = 0; i < n; i++) {
      mean += input[i];
    }
    mean /= n;

    for (int i = 0; i < n; i++) {
      final w = 0.5 * (1.0 - cos(2.0 * pi * i / (n - 1)));
      re[i] = (input[i] - mean) * w;
    }

    // Bit-reversal permutation
    int j = 0;
    for (int i = 1; i < n; i++) {
      int bit = n >> 1;
      while ((j & bit) != 0) {
        j ^= bit;
        bit >>= 1;
      }
      j ^= bit;
      if (i < j) {
        final tr = re[i];
        re[i] = re[j];
        re[j] = tr;
      }
    }

    // Iterative Cooley-Tukey butterfly stages
    for (int len = 2; len <= n; len <<= 1) {
      final half = len >> 1;
      final angleStep = -2.0 * pi / len;
      final wLenR = cos(angleStep);
      final wLenI = sin(angleStep);
      for (int i = 0; i < n; i += len) {
        double wR = 1.0;
        double wI = 0.0;
        for (int k = 0; k < half; k++) {
          final uR = re[i + k];
          final uI = im[i + k];
          final vR = re[i + k + half] * wR - im[i + k + half] * wI;
          final vI = re[i + k + half] * wI + im[i + k + half] * wR;
          re[i + k] = uR + vR;
          im[i + k] = uI + vI;
          re[i + k + half] = uR - vR;
          im[i + k + half] = uI - vI;
          final nextWR = wR * wLenR - wI * wLenI;
          wI = wR * wLenI + wI * wLenR;
          wR = nextWR;
        }
      }
    }

    final halfN = n ~/ 2;
    final freqs = <double>[];
    final power = <double>[];
    double maxPower = 1e-9;
    double deltaP = 0, thetaP = 0, alphaP = 0, betaP = 0, gammaP = 0;
    double peakFreq = 10.0;
    double peakVal = -1.0;

    for (int k = 0; k <= halfN; k++) {
      final f = k * sampleRate / n;
      final p = (re[k] * re[k] + im[k] * im[k]) / (n * n);
      freqs.add(f);
      power.add(p);
      if (f >= 0.5 && f <= 55.0) {
        if (p > maxPower) maxPower = p;
      }
      if (f >= 0.5 && f < 4.0) {
        deltaP += p;
      } else if (f >= 4.0 && f < 8.0) {
        thetaP += p;
      } else if (f >= 8.0 && f <= 13.0) {
        alphaP += p;
      } else if (f > 13.0 && f <= 30.0) {
        betaP += p;
      } else if (f > 30.0 && f <= 45.0) {
        gammaP += p;
      }
      if (f >= 0.5 && f <= 45.0 && p > peakVal) {
        peakVal = p;
        peakFreq = f;
      }
    }

    final totalBand = max(1e-9, deltaP + thetaP + alphaP + betaP + gammaP);

    // Compute SEF95 (95% cumulative power frequency in 0.5 .. 45 Hz)
    double cum = 0.0;
    double sef95 = 25.0;
    for (int k = 0; k <= halfN; k++) {
      final f = freqs[k];
      if (f < 0.5 || f > 45.0) continue;
      cum += power[k];
      if (cum >= 0.95 * totalBand) {
        sef95 = f;
        break;
      }
    }

    final normalized = power.map((p) => (p / maxPower).clamp(0.0, 1.0)).toList();

    return SpectralAnalysis(
      freqsHz: freqs,
      normalizedPsd: normalized,
      deltaPct: (deltaP / totalBand) * 100.0,
      thetaPct: (thetaP / totalBand) * 100.0,
      alphaPct: (alphaP / totalBand) * 100.0,
      betaPct: (betaP / totalBand) * 100.0,
      gammaPct: (gammaP / totalBand) * 100.0,
      peakFreqHz: peakFreq,
      alphaDeltaRatio: alphaP / max(1e-6, deltaP),
      sef95Hz: sef95,
    );
  }

  /// Generates normalized spatial scalp potentials in [-1.0 .. +1.0] across
  /// all 19 10-20 electrodes via a Gaussian cortical forward-projection model.
  /// [phaseRad] animates physiological oscillation cleanly on the 2D Topomap.
  static Map<String, double> scalpFieldForPreset(
    QeegCorticalPreset preset, {
    double phaseRad = 0.0,
    bool injectMains50Hz = false,
  }) {
    final map = <String, double>{};
    final osc = 0.85 + 0.15 * sin(phaseRad);

    for (final e in electrodes19) {
      double val = 0.0;
      switch (preset) {
        case QeegCorticalPreset.eyesClosedAlpha:
          // Bilateral occipital hotspot (O1/O2, spreading to P3/P4/T5/T6)
          val = _gauss2d(e.x, e.y, -0.31, 0.78, 0.42) * 0.95 +
              _gauss2d(e.x, e.y, 0.31, 0.78, 0.42) * 0.95 -
              0.22;
          break;
        case QeegCorticalPreset.eyesOpenBeta:
          // Mild fronto-central desynchronized beta; occipital alpha attenuated
          val = _gauss2d(e.x, e.y, 0.0, -0.25, 0.55) * 0.65 - 0.15;
          break;
        case QeegCorticalPreset.deepSleepN3:
          // Diffuse high-amplitude frontal-central slow-wave delta
          val = _gauss2d(e.x, e.y, 0.0, -0.28, 0.72) * 1.05 - 0.10;
          break;
        case QeegCorticalPreset.leftTemporalFocus:
          // Strong focal negative dipole over Left Anterior/Mid Temporal (T3/F7)
          val = -1.05 * _gauss2d(e.x, e.y, -0.74, -0.22, 0.38) +
              0.38 * _gauss2d(e.x, e.y, 0.25, 0.25, 0.55);
          break;
        case QeegCorticalPreset.absence3Hz:
          // Symmetric frontal-maximal bilateral 3 Hz spike-wave field
          val = -1.05 * _gauss2d(e.x, e.y, 0.0, -0.52, 0.52) +
              0.25 * _gauss2d(e.x, e.y, 0.0, 0.65, 0.50);
          break;
        case QeegCorticalPreset.rightMcaIschemia:
          // Prominent right fronto-centro-temporal delta power asymmetry
          val = 1.05 * _gauss2d(e.x, e.y, 0.55, -0.05, 0.48) -
              0.35 * _gauss2d(e.x, e.y, -0.45, 0.55, 0.45);
          break;
      }

      if (injectMains50Hz) {
        val += 0.22 * sin(phaseRad * 5.0 + e.x * 4.0);
      }
      map[e.label] = (val * osc).clamp(-1.0, 1.0);
    }
    return map;
  }

  /// Inverse-Distance-Weighted (IDW) interpolation of the 19-electrode field
  /// at arbitrary unit-circle scalp point `(px, py)`.
  static double interpolateScalpValue(
    double px,
    double py,
    Map<String, double> electrodeValues,
  ) {
    double weightedSum = 0.0;
    double weightTotal = 0.0;
    for (final e in electrodes19) {
      final v = electrodeValues[e.label] ?? 0.0;
      final dx = px - e.x;
      final dy = py - e.y;
      final distSq = dx * dx + dy * dy;
      if (distSq < 1e-5) return v;
      // Power p=3 produces smooth MNE-like topographic contours
      final w = 1.0 / (distSq * sqrt(distSq));
      weightedSum += w * v;
      weightTotal += w;
    }
    return weightTotal == 0.0 ? 0.0 : (weightedSum / weightTotal).clamp(-1.0, 1.0);
  }

  static double _gauss2d(
    double x,
    double y,
    double cx,
    double cy,
    double sigma,
  ) {
    final dx = x - cx;
    final dy = y - cy;
    return exp(-(dx * dx + dy * dy) / (2.0 * sigma * sigma));
  }
}
