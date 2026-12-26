import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../models/clinical_models.dart';
import '../theme/app_theme.dart';

/// Live animated multi-channel neurodiagnostic monitor (EEG, EMG/NCS, EP & PSG)
/// inspired by OpenBCI GUI, MNE-Python, and clinical oscilloscope monitors.
/// Supports Freeze/Resume, Gain toggle (5/7/10 µV/mm), and drag-to-measure
/// Clinical Caliper (`Δt ms` & `Hz`).
class NeuroWaveformMonitor extends StatefulWidget {
  static final ValueNotifier<bool> highContrastGridNotifier =
      ValueNotifier<bool>(false);

  final WaveformVisualType visual;
  final String? readoutTag;
  final double height;
  final bool? showSpectrumBar;
  final bool? enableControls;

  const NeuroWaveformMonitor({
    super.key,
    required this.visual,
    this.readoutTag,
    this.height = 196,
    this.showSpectrumBar,
    this.enableControls,
  });

  @override
  State<NeuroWaveformMonitor> createState() => _NeuroWaveformMonitorState();
}

class _NeuroWaveformMonitorState extends State<NeuroWaveformMonitor>
    with SingleTickerProviderStateMixin {
  static const List<int> _gainSteps = [5, 7, 10];

  late final AnimationController _controller;
  bool _isPaused = false;
  int _gainIndex = 1; // default 7 µV/mm (1.0x reference)
  double? _caliperStartU;
  double? _caliperEndU;

  int get _sensitivityUvMm => _gainSteps[_gainIndex];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant NeuroWaveformMonitor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visual != widget.visual) {
      _caliperStartU = null;
      _caliperEndU = null;
      if (_isPaused) {
        _isPaused = false;
        _controller.repeat();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePause() {
    setState(() {
      _isPaused = !_isPaused;
      if (_isPaused) {
        _controller.stop();
      } else {
        _controller.repeat();
      }
    });
  }

  void _cycleGain() {
    setState(() {
      _gainIndex = (_gainIndex + 1) % _gainSteps.length;
    });
  }

  void _clearCaliper() {
    if (_caliperStartU == null && _caliperEndU == null) return;
    setState(() {
      _caliperStartU = null;
      _caliperEndU = null;
    });
  }

  double _xToTraceU(double localX, double totalWidth) {
    const leftLabelWidth = 58.0;
    final traceWidth = max(40.0, totalWidth - leftLabelWidth - 10);
    return ((localX - leftLabelWidth) / traceWidth).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final displayFft = widget.showSpectrumBar ?? (widget.height >= 150);
    final interactive = widget.enableControls ?? (widget.height >= 165);
    final gainMultiplier = 7.0 / _sensitivityUvMm;

    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF050B14), Color(0xFF091423)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (_isPaused ? AppColors.amber : AppColors.teal)
              .withValues(alpha: 0.42),
          width: 1.25,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.teal.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onDoubleTap: interactive ? _clearCaliper : null,
                  onHorizontalDragStart: interactive
                      ? (d) {
                          final u =
                              _xToTraceU(d.localPosition.dx, constraints.maxWidth);
                          setState(() {
                            _caliperStartU = u;
                            _caliperEndU = u;
                          });
                        }
                      : null,
                  onHorizontalDragUpdate: interactive
                      ? (d) {
                          final u =
                              _xToTraceU(d.localPosition.dx, constraints.maxWidth);
                          setState(() {
                            _caliperEndU = u;
                          });
                        }
                      : null,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([
                      _controller,
                      NeuroWaveformMonitor.highContrastGridNotifier,
                    ]),
                    builder: (context, _) {
                      return CustomPaint(
                        size: Size.infinite,
                        painter: _NeuroWaveformPainter(
                          visual: widget.visual,
                          phase: _controller.value,
                          showSpectrumBar: displayFft,
                          gainMultiplier: gainMultiplier,
                          sensitivityUvMm: _sensitivityUvMm,
                          caliperStartU: _caliperStartU,
                          caliperEndU: _caliperEndU,
                          isPaused: _isPaused,
                          highContrastGrid:
                              NeuroWaveformMonitor.highContrastGridNotifier.value,
                        ),
                      );
                    },
                  ),
                ),

                // Top overlay bar: interactive LIVE/PAUSE + Gain controls & readout tag (never overlaps)
                Positioned(
                  top: 7,
                  left: 9,
                  right: 9,
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: interactive ? _togglePause : null,
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (_, _) {
                            final pulse = _isPaused
                                ? 1.0
                                : (0.55 +
                                    0.45 * sin(_controller.value * 2 * pi * 2));
                            final ledColor = _isPaused
                                ? AppColors.amber
                                : AppColors.phosphorGreen;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xD907101C),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: ledColor.withValues(alpha: 0.48),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: ledColor.withValues(alpha: pulse),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: ledColor
                                              .withValues(alpha: 0.65 * pulse),
                                          blurRadius: 5,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _isPaused ? 'FREEZE' : 'LIVE',
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 9.2,
                                      fontWeight: FontWeight.w800,
                                      color: ledColor,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  if (interactive) ...[
                                    const SizedBox(width: 3),
                                    Icon(
                                      _isPaused
                                          ? Icons.play_arrow_rounded
                                          : Icons.pause_rounded,
                                      size: 11,
                                      color: ledColor,
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      if (interactive) ...[
                        const SizedBox(width: 5),
                        GestureDetector(
                          onTap: _cycleGain,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xD907101C),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.teal.withValues(alpha: 0.42),
                              ),
                            ),
                            child: Text(
                              '$_sensitivityUvMmµV',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 9.0,
                                fontWeight: FontWeight.w800,
                                color: AppColors.teal,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (_caliperStartU != null && _caliperEndU != null) ...[
                        const SizedBox(width: 5),
                        GestureDetector(
                          onTap: _clearCaliper,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.cyan.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: AppColors.cyan.withValues(alpha: 0.65),
                              ),
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 11,
                              color: AppColors.cyan,
                            ),
                          ),
                        ),
                      ],
                      if (widget.readoutTag != null) ...[
                        const SizedBox(width: 6),
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xD907101C),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppColors.cyan.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                widget.readoutTag!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 9.2,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.cyan,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NeuroWaveformPainter extends CustomPainter {
  final WaveformVisualType visual;
  final double phase;
  final bool showSpectrumBar;
  final double gainMultiplier;
  final int sensitivityUvMm;
  final double? caliperStartU;
  final double? caliperEndU;
  final bool isPaused;
  final bool highContrastGrid;

  _NeuroWaveformPainter({
    required this.visual,
    required this.phase,
    required this.showSpectrumBar,
    required this.gainMultiplier,
    required this.sensitivityUvMm,
    this.caliperStartU,
    this.caliperEndU,
    this.isPaused = false,
    this.highContrastGrid = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fftBarHeight = showSpectrumBar ? 24.0 : 0.0;
    final traceAreaHeight = size.height - fftBarHeight;

    _drawMedicalGrid(canvas, Size(size.width, traceAreaHeight));

    final channelLabels = _channelLabelsFor(visual);
    final channelCount = channelLabels.length;
    const topPad = 30.0;
    const bottomPad = 14.0;
    const leftLabelWidth = 58.0;
    final usableHeight = max(24.0, traceAreaHeight - topPad - bottomPad);
    final traceWidth = max(40.0, size.width - leftLabelWidth - 10);

    // Subtle OpenBCI-style vertical sweep scanline (hidden while frozen)
    if (!isPaused) {
      final sweepX = leftLabelWidth + ((phase * 1.0) % 1.0) * traceWidth;
      final sweepRect =
          Rect.fromLTWH(sweepX - 18, topPad - 4, 22, usableHeight + 6);
      canvas.drawRect(
        sweepRect,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Colors.transparent,
              AppColors.teal.withValues(alpha: 0.09),
              AppColors.cyan.withValues(alpha: 0.16),
            ],
          ).createShader(sweepRect),
      );
    }

    for (int ch = 0; ch < channelCount; ch++) {
      final cy = topPad + (usableHeight / channelCount) * (ch + 0.5);
      final channelHeight = (usableHeight / channelCount) * 0.42;
      final traceColor = _channelColor(visual, ch);

      // Left channel badge pill with OpenBCI-style colored accent stripe
      final badgeRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(leftLabelWidth / 2 - 1, cy),
          width: leftLabelWidth - 8,
          height: 15,
        ),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        badgeRect,
        Paint()..color = const Color(0xB30B1626),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(4, cy - 6.5, 2.5, 13),
          const Radius.circular(2),
        ),
        Paint()..color = traceColor,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: channelLabels[ch],
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 8.8,
            fontWeight: FontWeight.w800,
            color: traceColor.withValues(alpha: 0.95),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: leftLabelWidth - 12);
      tp.paint(canvas, Offset(9, cy - tp.height / 2));

      // Subtle zero baseline
      canvas.drawLine(
        Offset(leftLabelWidth, cy),
        Offset(size.width - 8, cy),
        Paint()
          ..color = const Color(0xFF172840)
          ..strokeWidth = 0.65,
      );

      // Synthesize clinically styled signal (180 Hz sampling across 4s window -> 90 Hz Nyquist)
      final path = Path();
      const samples = 720;
      double lastX = leftLabelWidth;
      double lastY = cy;
      for (int i = 0; i <= samples; i++) {
        final u = i / samples; // 0.0 -> 1.0 across screen (approx 4 seconds)
        final x = leftLabelWidth + u * traceWidth;
        final yNorm =
            (_sampleSignal(visual, ch, u, phase) * gainMultiplier).clamp(-1.45, 1.45);
        final y = cy - yNorm * channelHeight;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
        lastX = x;
        lastY = y;
      }

      // Pass 1: Phosphor CRT outer bloom glow
      canvas.drawPath(
        path,
        Paint()
          ..color = traceColor.withValues(alpha: 0.34)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.6),
      );

      // Pass 2: Crisp bright oscilloscope trace core
      canvas.drawPath(
        path,
        Paint()
          ..color = traceColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..isAntiAlias = true,
      );

      // Live trace terminal phosphor dot
      canvas.drawCircle(
        Offset(lastX, lastY),
        2.3,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }

    // Interactive Clinical Caliper Measurement Overlay (Δt ms & Hz)
    if (caliperStartU != null && caliperEndU != null) {
      _drawClinicalCaliper(
        canvas,
        leftLabelWidth,
        traceWidth,
        topPad - 2,
        traceAreaHeight - 10,
      );
    }

    // Clinical calibration bracket (MNE-Python / EDFbrowser 50 µV × 1 s)
    _drawCalibrationBracket(
        canvas, size, traceAreaHeight, leftLabelWidth, traceWidth);

    // Optional live 5-band FFT Power Spectral Density strip (OpenBCI / PiEEG style)
    if (showSpectrumBar) {
      _drawSpectrumStrip(canvas, size, traceAreaHeight, fftBarHeight);
    }
  }

  void _drawClinicalCaliper(
    Canvas canvas,
    double leftLabelWidth,
    double traceWidth,
    double topY,
    double bottomY,
  ) {
    final u0 = min(caliperStartU!, caliperEndU!);
    final u1 = max(caliperStartU!, caliperEndU!);
    final x0 = leftLabelWidth + u0 * traceWidth;
    final x1 = leftLabelWidth + u1 * traceWidth;

    final spanRect = Rect.fromLTRB(x0, topY, x1, bottomY);
    canvas.drawRect(
      spanRect,
      Paint()..color = AppColors.cyan.withValues(alpha: 0.14),
    );

    final cursorPaint = Paint()
      ..color = AppColors.cyan
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(x0, topY), Offset(x0, bottomY), cursorPaint);
    canvas.drawLine(Offset(x1, topY), Offset(x1, bottomY), cursorPaint);

    final du = (u1 - u0).abs();
    if (du < 0.008) return;

    final isNcs = _isEvokedOrNcs(visual);
    final windowMs = isNcs
        ? (visual == WaveformVisualType.epVepP100Delayed ? 250.0 : 20.0)
        : 4000.0;
    final deltaMs = du * windowMs;
    final label = isNcs
        ? 'Δt ${deltaMs.toStringAsFixed(1)} ms'
        : 'Δt ${deltaMs.round()} ms • ${(1000.0 / deltaMs).toStringAsFixed(1)} Hz';

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 9.2,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final pillW = tp.width + 12;
    final pillH = tp.height + 6;
    final minX = leftLabelWidth + 2;
    final maxX = max(minX, leftLabelWidth + traceWidth - pillW - 2);
    final midX = ((x0 + x1) / 2 - pillW / 2).clamp(minX, maxX);
    final pillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(midX, topY + 2, pillW, pillH),
      const Radius.circular(6),
    );
    canvas.drawRRect(pillRect, Paint()..color = const Color(0xEB0A1829));
    canvas.drawRRect(
      pillRect,
      Paint()
        ..color = AppColors.cyan
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    tp.paint(canvas, Offset(midX + 6, topY + 5));
  }

  void _drawMedicalGrid(Canvas canvas, Size size) {
    final highContrast = highContrastGrid;
    final minorPaint = Paint()
      ..color = highContrast
          ? const Color(0xFF1A3656)
          : const Color(0xFF0E1D30)
      ..strokeWidth = highContrast ? 0.75 : 0.55;
    final majorPaint = Paint()
      ..color = highContrast
          ? const Color(0xFF2B5B8A)
          : const Color(0xFF19324F)
      ..strokeWidth = highContrast ? 1.25 : 0.95;

    // 20 vertical divisions (4 major 1-second bands × 5 minor 200ms ticks)
    const cols = 20;
    for (int i = 0; i <= cols; i++) {
      final x = (size.width / cols) * i;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % 5 == 0 ? majorPaint : minorPaint,
      );
    }

    const rows = 8;
    for (int j = 0; j <= rows; j++) {
      final y = (size.height / rows) * j;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        j % 2 == 0 ? majorPaint : minorPaint,
      );
    }
  }

  void _drawCalibrationBracket(
    Canvas canvas,
    Size size,
    double traceAreaHeight,
    double leftLabelWidth,
    double traceWidth,
  ) {
    final isNcsOrEp = _isEvokedOrNcs(visual);
    final calLabel =
        isNcsOrEp ? '5 mV • 5 ms' : '50 µV • $sensitivityUvMm µV/mm';
    final bx = size.width - 14;
    final by = traceAreaHeight - 10;
    const bw = 28.0;
    final bh = (12.0 * gainMultiplier).clamp(6.0, 22.0);

    final calPaint = Paint()
      ..color = AppColors.textMuted.withValues(alpha: 0.75)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(bx - bw, by), Offset(bx, by), calPaint);
    canvas.drawLine(Offset(bx, by), Offset(bx, by - bh), calPaint);

    final tp = TextPainter(
      text: TextSpan(
        text: calLabel,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 8.2,
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted.withValues(alpha: 0.85),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(bx - bw - tp.width - 5, by - tp.height + 2));

    // Bottom subtle time ticks (0s..4s) on EEG/PSG traces
    if (!isNcsOrEp) {
      for (int s = 0; s <= 4; s++) {
        final tx = leftLabelWidth + (traceWidth / 4) * s;
        if (tx > bx - bw - tp.width - 14) continue;
        final stp = TextPainter(
          text: TextSpan(
            text: '${s}s',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 7.8,
              color: AppColors.textMuted.withValues(alpha: 0.65),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        stp.paint(canvas, Offset(tx + 2, traceAreaHeight - stp.height - 2));
      }
    }
  }

  void _drawSpectrumStrip(
    Canvas canvas,
    Size size,
    double topY,
    double barH,
  ) {
    // Dark recessed spectral analyzer bar
    canvas.drawRect(
      Rect.fromLTWH(0, topY, size.width, barH),
      Paint()..color = const Color(0xFF060C16),
    );
    canvas.drawLine(
      Offset(0, topY),
      Offset(size.width, topY),
      Paint()
        ..color = AppColors.border.withValues(alpha: 0.7)
        ..strokeWidth = 0.8,
    );

    const bands = ['δ', 'θ', 'α', 'β', 'γ/EMG'];
    const bandColors = [
      Color(0xFF818CF8), // Delta indigo
      AppColors.cyan, // Theta cyan
      AppColors.phosphorGreen, // Alpha green
      AppColors.amber, // Beta amber
      AppColors.coral, // Gamma/EMG coral
    ];
    final powers = _bandPowerProfile(visual);

    final labelTp = TextPainter(
      text: const TextSpan(
        text: 'FFT',
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
          color: AppColors.textMuted,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    labelTp.paint(canvas, Offset(8, topY + (barH - labelTp.height) / 2));

    const startX = 34.0;
    final slotW = (size.width - startX - 8) / bands.length;

    for (int i = 0; i < bands.length; i++) {
      final sx = startX + i * slotW;
      // Subtle live shimmer modulation matching trace phase
      final shimmer =
          0.92 + 0.08 * sin(phase * 2 * pi * (2 + i) + i * 1.1);
      final p = (powers[i] * shimmer).clamp(0.06, 1.0);

      final btp = TextPainter(
        text: TextSpan(
          text: bands[i],
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 8.5,
            fontWeight: FontWeight.w800,
            color: bandColors[i],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      btp.paint(canvas, Offset(sx, topY + (barH - btp.height) / 2));

      final barStartX = sx + btp.width + 4;
      final maxBarW = max(10.0, slotW - btp.width - 10);
      final barY = topY + (barH - 6) / 2;

      // Track
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(barStartX, barY, maxBarW, 6),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF122033),
      );
      // Active power fill
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(barStartX, barY, maxBarW * p, 6),
          const Radius.circular(3),
        ),
        Paint()..color = bandColors[i].withValues(alpha: 0.9),
      );
    }
  }

  bool _isEvokedOrNcs(WaveformVisualType v) {
    switch (v) {
      case WaveformVisualType.ncsMedianNormalCalc:
      case WaveformVisualType.ncsCarpalTunnel:
      case WaveformVisualType.ncsUlnarConductionBlock:
      case WaveformVisualType.ncsHReflex:
      case WaveformVisualType.epVepP100Delayed:
      case WaveformVisualType.epBaepWaves:
      case WaveformVisualType.ncsRnsDecrement:
      case WaveformVisualType.ncsLemsIncrement:
      case WaveformVisualType.epSsepN20:
      case WaveformVisualType.ncsAxonalLowAmp:
      case WaveformVisualType.ncsFwaveProlonged:
      case WaveformVisualType.epBaepRetrocochlear:
      case WaveformVisualType.epBaepClickPolarity:
      case WaveformVisualType.epFlashErg:
      case WaveformVisualType.epSsepAveragingSnr:
      case WaveformVisualType.ionmTcMepTiva:
      case WaveformVisualType.ionmPedicleTemg:
      case WaveformVisualType.ionmCentralSulcusPr:
      case WaveformVisualType.reflexBlinkR1R2:
      case WaveformVisualType.emgSingleFiberJitter:
      case WaveformVisualType.tmsCmctMotor:
        return true;
      default:
        return false;
    }
  }

  /// Returns relative [Delta, Theta, Alpha, Beta, Gamma/EMG] spectral power (0..1)
  /// mirroring OpenBCI GUI / MNE-Python PSD profiles for each clinical pattern.
  List<double> _bandPowerProfile(WaveformVisualType v) {
    switch (v) {
      case WaveformVisualType.eegAlpha:
      case WaveformVisualType.eegMuRhythm:
        return const [0.16, 0.22, 0.96, 0.24, 0.10];
      case WaveformVisualType.eegBeta:
        return const [0.12, 0.18, 0.28, 0.95, 0.34];
      case WaveformVisualType.eegTheta:
        return const [0.28, 0.94, 0.25, 0.16, 0.10];
      case WaveformVisualType.eegDelta:
      case WaveformVisualType.psgN3SlowWave:
      case WaveformVisualType.eegHyperventilationSlowing:
      case WaveformVisualType.eegTriphasic:
      case WaveformVisualType.autoSsrSudomotor:
      case WaveformVisualType.autoRrivVagal:
      case WaveformVisualType.eegNeonatalTraceAlternant:
        return const [0.97, 0.38, 0.14, 0.10, 0.08];
      case WaveformVisualType.eegSpikeWave3Hz:
      case WaveformVisualType.eegHypsarrhythmia:
      case WaveformVisualType.eegPhotoparoxysmal:
      case WaveformVisualType.eegRolandicSpikes:
      case WaveformVisualType.eegLpdPled:
      case WaveformVisualType.eegPhaseReversalF3:
        return const [0.82, 0.68, 0.32, 0.45, 0.28];
      case WaveformVisualType.eegSpindleKComplex:
        return const [0.55, 0.48, 0.78, 0.64, 0.12];
      case WaveformVisualType.eegMains60Hz:
      case WaveformVisualType.eegEmgMuscle:
      case WaveformVisualType.eegHighImpedanceO1:
      case WaveformVisualType.emgFibrillations:
      case WaveformVisualType.emgMyopathicMuap:
      case WaveformVisualType.emgMyotonicDischarge:
      case WaveformVisualType.psgRbdNoAtonia:
      case WaveformVisualType.ionmCn7ATrain:
      case WaveformVisualType.ionmPedicleTemg:
      case WaveformVisualType.emgSingleFiberJitter:
        return const [0.18, 0.22, 0.24, 0.56, 0.98];
      case WaveformVisualType.eegBurstSuppression:
      case WaveformVisualType.eegBrainDeathEci:
        return const [0.14, 0.12, 0.09, 0.08, 0.07];
      case WaveformVisualType.psgRemStage:
      case WaveformVisualType.psgMsltSoremp:
        return const [0.26, 0.72, 0.36, 0.44, 0.09];
      case WaveformVisualType.eegHffFilterDistortion:
        return const [0.42, 0.58, 0.62, 0.14, 0.05];
      default:
        return const [0.44, 0.48, 0.52, 0.42, 0.26];
    }
  }

  List<String> _channelLabelsFor(WaveformVisualType v) {
    switch (v) {
      case WaveformVisualType.eegEkgArtifact:
        return ['Fp1-A1', 'T3-A1', 'O1-A1', 'EKG'];
      case WaveformVisualType.eegMains60Hz:
        return ['Fp1-F7', 'F7-T3', 'T3-T5', 'T5-O1'];
      case WaveformVisualType.eegEmgMuscle:
        return ['F7-T3', 'F8-T4', 'C3-P3', 'O1-O2'];
      case WaveformVisualType.eegElectrodePop:
        return ['F4-C4', 'C4-P4', 'F3-C3', 'C3-P3'];
      case WaveformVisualType.eegPhaseReversalF3:
        return ['Fp1-F3', 'F3-C3', 'C3-P3', 'P3-O1'];
      case WaveformVisualType.eegHffFilterDistortion:
        return ['HFF 70', 'HFF 15'];
      case WaveformVisualType.eegHighImpedanceO1:
        return ['C3-P3', 'P3-O1', 'P4-O2'];
      case WaveformVisualType.ncsMedianNormalCalc:
      case WaveformVisualType.ncsCarpalTunnel:
      case WaveformVisualType.ncsUlnarConductionBlock:
        return ['DISTAL', 'PROX'];
      case WaveformVisualType.emgFibrillations:
      case WaveformVisualType.emgMyopathicMuap:
        return ['NEEDLE', 'AUDIO'];
      case WaveformVisualType.epVepP100Delayed:
        return ['OS (L)', 'OD (R)'];
      case WaveformVisualType.ncsHReflex:
        return ['SOLEUS'];
      case WaveformVisualType.epBaepWaves:
        return ['Cz-Ai'];
      case WaveformVisualType.psgRemStage:
      case WaveformVisualType.psgN3SlowWave:
      case WaveformVisualType.psgRbdNoAtonia:
      case WaveformVisualType.psgMsltSoremp:
        return ['C4-M1', 'EOG-L', 'CHIN'];
      case WaveformVisualType.psgObstructiveApnea:
      case WaveformVisualType.psgCentralApnea:
      case WaveformVisualType.psgCheyneStokes:
        return ['FLOW', 'THORAX', 'ABDOM'];
      case WaveformVisualType.psgPlms:
        return ['C4-M1', 'LAT-EMG', 'RAT-EMG'];
      case WaveformVisualType.eegPhotoparoxysmal:
        return ['Fp1-F3', 'P3-O1', 'PHOTIC'];
      case WaveformVisualType.ncsRnsDecrement:
        return ['3Hz RNS'];
      case WaveformVisualType.ncsLemsIncrement:
        return ['REST', 'POST-EX'];
      case WaveformVisualType.epSsepN20:
        return ['CPc-Fz', 'C5S-Fz'];
      case WaveformVisualType.ncsAxonalLowAmp:
        return ['NORMAL', 'PATIENT'];
      case WaveformVisualType.emgMyotonicDischarge:
        return ['NEEDLE', 'AUDIO'];
      case WaveformVisualType.ncsFwaveProlonged:
        return ['M-WAVE', 'F-WAVE'];
      case WaveformVisualType.eegRolandicSpikes:
        return ['F3-C3', 'C3-P3', 'F7-T3', 'T3-T5'];
      case WaveformVisualType.eegLpdPled:
        return ['Fp1-F7', 'F7-T3', 'Fp2-F8', 'F8-T4'];
      case WaveformVisualType.eegBrainDeathEci:
        return ['Fp1-C3', 'C3-O1', 'Fp2-C4', 'EKG'];
      case WaveformVisualType.safetyGroundLoop:
        return ['GND-1', 'LEAK µA'];
      case WaveformVisualType.epBaepRetrocochlear:
        return ['BAEP-L', 'BAEP-R'];
      case WaveformVisualType.epBaepClickPolarity:
        return ['RAREF', 'CONDEN', 'ALTERN'];
      case WaveformVisualType.epFlashErg:
        return ['ERG-OD', 'ERG-OS'];
      case WaveformVisualType.epSsepAveragingSnr:
        return ['N=500', 'N=2000'];
      case WaveformVisualType.ionmTcMepTiva:
        return ['TIVA', 'SEVO 1%'];
      case WaveformVisualType.ionmPedicleTemg:
        return ['12 mA', '5 mA !'];
      case WaveformVisualType.ionmCentralSulcusPr:
        return ['C1-S1', 'C2-S1', 'C3-M1', 'C4-M1'];
      case WaveformVisualType.ionmCn7ATrain:
        return ['ORBIC', 'MENTAL'];
      case WaveformVisualType.reflexBlinkR1R2:
        return ['IPSI-L', 'CNTR-R'];
      case WaveformVisualType.autoSsrSudomotor:
        return ['PALM', 'SOLE'];
      case WaveformVisualType.autoRrivVagal:
        return ['NORM', 'DAN'];
      case WaveformVisualType.vngCaloricCows:
        return ['H-EOG', 'SPV'];
      case WaveformVisualType.emgSingleFiberJitter:
        return ['FIB-1', 'FIB-2'];
      case WaveformVisualType.tmsCmctMotor:
        return ['CORTEX', 'C7-ROOT'];
      case WaveformVisualType.eegNeonatalTraceAlternant:
        return ['Fp1-C3', 'C3-O1', 'Fp2-C4', 'C4-O2'];
      case WaveformVisualType.eegEyeBlink:
        return ['Fp1-F3', 'Fp2-F4', 'C3-P3', 'P3-O1'];
      default:
        return ['Fp1-F3', 'F3-C3', 'C3-P3', 'P3-O1'];
    }
  }

  Color _channelColor(WaveformVisualType v, int ch) {
    if ((v == WaveformVisualType.eegEkgArtifact ||
            v == WaveformVisualType.eegBrainDeathEci) &&
        ch == 3) {
      return AppColors.coral;
    }
    if (v == WaveformVisualType.eegLpdPled && ch <= 1) {
      return AppColors.coral;
    }
    if (v == WaveformVisualType.psgRbdNoAtonia && ch == 2) {
      return AppColors.coral;
    }
    if ((v == WaveformVisualType.epBaepRetrocochlear ||
            v == WaveformVisualType.ionmTcMepTiva ||
            v == WaveformVisualType.ionmPedicleTemg ||
            v == WaveformVisualType.autoRrivVagal) &&
        ch == 1) {
      return AppColors.coral;
    }
    if (v == WaveformVisualType.ionmCn7ATrain && ch == 0) {
      return AppColors.coral;
    }
    if (v == WaveformVisualType.ionmCentralSulcusPr) {
      return ch <= 1 ? AppColors.phosphorGreen : AppColors.amber;
    }
    if (v == WaveformVisualType.epBaepClickPolarity) {
      return [AppColors.cyan, AppColors.amber, AppColors.phosphorGreen][ch % 3];
    }
    if (v == WaveformVisualType.eegPhotoparoxysmal && ch == 2) {
      return AppColors.amber;
    }
    if (v == WaveformVisualType.psgPlms && ch >= 1) {
      return AppColors.amber;
    }
    if (v == WaveformVisualType.eegMains60Hz && (ch == 1 || ch == 2)) {
      return AppColors.amber;
    }
    if (v == WaveformVisualType.eegHighImpedanceO1 && ch == 1) {
      return AppColors.amber;
    }
    if (v == WaveformVisualType.eegHffFilterDistortion && ch == 1) {
      return AppColors.coral;
    }
    if (v == WaveformVisualType.epVepP100Delayed && ch == 1) {
      return AppColors.amber;
    }
    if (v == WaveformVisualType.psgObstructiveApnea ||
        v == WaveformVisualType.psgCentralApnea ||
        v == WaveformVisualType.psgCheyneStokes) {
      return ch == 0 ? AppColors.coral : AppColors.cyan;
    }
    if (v == WaveformVisualType.psgRemStage ||
        v == WaveformVisualType.psgN3SlowWave ||
        v == WaveformVisualType.psgRbdNoAtonia ||
        v == WaveformVisualType.psgMsltSoremp) {
      return [AppColors.phosphorGreen, AppColors.cyan, AppColors.amber][ch % 3];
    }
    if (_isEvokedOrNcs(v) ||
        v == WaveformVisualType.autoSsrSudomotor ||
        v == WaveformVisualType.vngCaloricCows) {
      return ch == 0 ? AppColors.teal : AppColors.cyan;
    }
    return ch.isEven ? AppColors.phosphorGreen : AppColors.teal;
  }

  double _sampleSignal(
      WaveformVisualType v, int ch, double u, double phaseVal) {
    // 4-second scrolling window for continuous traces
    final t = (u + phaseVal) * 4.0;
    const twoPi = 2 * pi;

    switch (v) {
      case WaveformVisualType.eegAlpha:
        final env = 0.65 + 0.35 * sin(twoPi * 0.45 * t + ch);
        final gain = ch >= 2 ? 0.95 : 0.28;
        return gain * env * sin(twoPi * 10.0 * t + ch * 0.4);

      case WaveformVisualType.eegBeta:
        final gain = ch <= 1 ? 0.65 : 0.3;
        return gain *
            (0.6 * sin(twoPi * 22.0 * t + ch) +
                0.4 * sin(twoPi * 17.5 * t + ch * 1.7));

      case WaveformVisualType.eegTheta:
        return 0.72 * sin(twoPi * 5.5 * t + ch * 0.5) +
            0.2 * sin(twoPi * 3.8 * t);

      case WaveformVisualType.eegDelta:
        return 0.92 * sin(twoPi * 1.6 * t + ch * 0.35) +
            0.22 * sin(twoPi * 2.4 * t + ch);

      case WaveformVisualType.eegSpikeWave3Hz:
        final cyc = (t * 3.0) % 1.0;
        final spike = cyc < 0.14 ? sin(cyc / 0.14 * pi) * 1.15 : 0.0;
        final wave = cyc >= 0.14 ? sin((cyc - 0.14) / 0.86 * pi) * 0.85 : 0.0;
        return (spike + wave - 0.25) * 0.95;

      case WaveformVisualType.eegSpindleKComplex:
        final local = (t % 2.0);
        // K-complex around 0.45s
        final kc = exp(-pow((local - 0.42) / 0.07, 2)) * 1.05 -
            exp(-pow((local - 0.62) / 0.11, 2)) * 0.85;
        // 13 Hz sleep spindle around 1.2s
        final spEnv = exp(-pow((local - 1.25) / 0.24, 2));
        final spindle = spEnv * 0.75 * sin(twoPi * 13.0 * t);
        final bg = 0.16 * sin(twoPi * 4.5 * t + ch);
        return (ch <= 1 ? (kc + spindle) : (kc * 0.4 + spindle * 0.3)) + bg;

      case WaveformVisualType.eegEyeBlink:
        final bg = 0.22 * sin(twoPi * 9.5 * t + ch);
        if (ch <= 1) {
          final blinkPos = (t % 1.6);
          final blink = -exp(-pow((blinkPos - 0.75) / 0.12, 2)) * 1.15;
          return blink + bg * 0.4;
        }
        return bg;

      case WaveformVisualType.eegMains60Hz:
        if (ch == 1 || ch == 2) {
          return 0.85 * sin(twoPi * 52.0 * u * 4.0 + phaseVal * 40);
        }
        return 0.35 * sin(twoPi * 9.5 * t + ch);

      case WaveformVisualType.eegEmgMuscle:
        if (ch <= 1) {
          final burst = 0.45 + 0.55 * sin(twoPi * 0.6 * t).abs();
          final jitter = sin(twoPi * 63.0 * t + ch) * 0.55 +
              sin(twoPi * 97.0 * t + ch * 2) * 0.45;
          return burst * jitter;
        }
        return 0.32 * sin(twoPi * 9.5 * t + ch);

      case WaveformVisualType.eegEkgArtifact:
        final beat = (t % 0.85);
        final qrs = exp(-pow((beat - 0.3) / 0.018, 2)) * 1.05 -
            exp(-pow((beat - 0.33) / 0.015, 2)) * 0.45;
        if (ch == 3) {
          final pWave = exp(-pow((beat - 0.2) / 0.03, 2)) * 0.22;
          final tWave = exp(-pow((beat - 0.5) / 0.055, 2)) * 0.3;
          return pWave + qrs + tWave;
        }
        return 0.55 * qrs + 0.22 * sin(twoPi * 9.5 * t + ch);

      case WaveformVisualType.eegElectrodePop:
        final popTime = (t % 1.8);
        final pop = popTime > 0.7
            ? exp(-(popTime - 0.7) * 5.2) * 1.05
            : 0.0;
        final bg = 0.22 * sin(twoPi * 9.0 * t + ch);
        if (ch == 0) return -pop + bg; // F4-C4 mirror
        if (ch == 1) return pop + bg; // C4-P4 mirror
        return bg;

      case WaveformVisualType.ncsMedianNormalCalc:
        return _cmapWave(u, ch == 0 ? 0.26 : 0.52, 0.95);

      case WaveformVisualType.ncsCarpalTunnel:
        return _cmapWave(u, ch == 0 ? 0.48 : 0.74, 0.78);

      case WaveformVisualType.ncsUlnarConductionBlock:
        return _cmapWave(u, ch == 0 ? 0.24 : 0.60, ch == 0 ? 1.0 : 0.36);

      case WaveformVisualType.emgFibrillations:
        final beat = (t * 2.2) % 1.0;
        final fib = -exp(-pow((beat - 0.25) / 0.02, 2)) * 0.95 +
            exp(-pow((beat - 0.30) / 0.025, 2)) * 0.65;
        return ch == 0 ? fib : fib * 0.5;

      case WaveformVisualType.emgMyopathicMuap:
        return 0.32 * sin(twoPi * 36.0 * t + ch) +
            0.25 * sin(twoPi * 58.0 * t) +
            0.18 * sin(twoPi * 23.0 * t);

      case WaveformVisualType.epVepP100Delayed:
        // P100 is downward positive peak in standard VEP display
        final peakPos = ch == 0 ? 0.42 : 0.64; // OS 102ms vs OD 138ms
        final n75 = exp(-pow((u - (peakPos - 0.08)) / 0.04, 2)) * 0.45;
        final p100 = -exp(-pow((u - peakPos) / 0.055, 2)) * 0.98;
        final n145 = exp(-pow((u - (peakPos + 0.11)) / 0.06, 2)) * 0.42;
        return n75 + p100 + n145;

      case WaveformVisualType.ncsHReflex:
        final mWave = _cmapWave(u, 0.18, 0.45);
        final hWave = _cmapWave(u, 0.65, 0.95);
        return mWave + hWave;

      case WaveformVisualType.epBaepWaves:
        double val = 0;
        const centers = [0.16, 0.29, 0.42, 0.56, 0.66];
        const amps = [0.7, 0.45, 0.78, 0.62, 0.98];
        for (int i = 0; i < 5; i++) {
          val += exp(-pow((u - centers[i]) / 0.028, 2)) * amps[i];
        }
        return val - 0.25;

      case WaveformVisualType.psgRemStage:
      case WaveformVisualType.psgMsltSoremp:
        if (ch == 0) {
          // Sawtooth mixed frequency EEG
          return 0.45 * ((t * 3.5) % 1.0 - 0.5) * 1.4 +
              0.2 * sin(twoPi * 6.0 * t);
        }
        if (ch == 1) {
          // Sharp rapid eye movements
          final r = (t % 1.1);
          return exp(-pow((r - 0.4) / 0.06, 2)) * 0.95 -
              exp(-pow((r - 0.7) / 0.06, 2)) * 0.85;
        }
        // Flat chin EMG atonia
        return 0.05 * sin(twoPi * 30.0 * t);

      case WaveformVisualType.psgObstructiveApnea:
        if (ch == 0) {
          // Absent airflow in middle 60% of window
          final active = (u < 0.18 || u > 0.82) ? 0.85 : 0.04;
          return active * sin(twoPi * 1.2 * t);
        }
        // Continued paradoxical effort
        return 0.82 * sin(twoPi * 1.2 * t + (ch == 2 ? pi : 0.0));

      case WaveformVisualType.psgCentralApnea:
        final active = (u < 0.18 || u > 0.82) ? 0.85 : 0.03;
        return active * sin(twoPi * 1.2 * t);

      case WaveformVisualType.eegPhaseReversalF3:
        final local = (t % 1.3);
        final spike = exp(-pow((local - 0.55) / 0.035, 2)) * 1.05;
        final bg = 0.18 * sin(twoPi * 8.5 * t + ch);
        if (ch == 0) return -spike + bg; // Fp1-F3 downward
        if (ch == 1) return spike + bg; // F3-C3 upward (phase reversal!)
        return bg;

      case WaveformVisualType.eegHffFilterDistortion:
        final local = (t % 1.1);
        if (ch == 0) {
          // True sharp spike at HFF 70 Hz
          return exp(-pow((local - 0.5) / 0.025, 2)) * 1.05 +
              0.15 * sin(twoPi * 9.0 * t);
        }
        // Blunted attenuated bump at HFF 15 Hz
        return exp(-pow((local - 0.53) / 0.085, 2)) * 0.42 +
            0.12 * sin(twoPi * 9.0 * t);

      case WaveformVisualType.safetyGroundLoop:
        if (ch == 0) return 0.72 * sin(twoPi * 18.0 * t);
        return 0.85 * sin(twoPi * 18.0 * t + 0.5);

      case WaveformVisualType.psgN3SlowWave:
        if (ch == 0) {
          return 0.98 * sin(twoPi * 1.2 * t) + 0.15 * sin(twoPi * 2.1 * t);
        }
        if (ch == 1) return 0.08 * sin(twoPi * 0.6 * t);
        return 0.25 * sin(twoPi * 28.0 * t);

      case WaveformVisualType.eegHighImpedanceO1:
        if (ch == 1) {
          return 0.88 * sin(twoPi * 48.0 * u * 4.0 + phaseVal * 35);
        }
        return 0.42 * sin(twoPi * 10.0 * t + ch);

      case WaveformVisualType.eegHypsarrhythmia:
        // Chaotic high-amplitude asynchronous slow waves + multifocal sharp spikes
        final slow = 0.72 * sin(twoPi * (1.1 + ch * 0.37) * t + ch * 1.9) +
            0.48 * sin(twoPi * (2.3 + ch * 0.29) * t + ch * 0.7);
        final spikePos = (t + ch * 0.43) % 0.95;
        final spike = exp(-pow((spikePos - 0.35) / 0.025, 2)) * 1.1;
        return (slow + (ch.isEven ? spike : -spike)).clamp(-1.3, 1.3);

      case WaveformVisualType.eegBurstSuppression:
        // 1.1s high-amplitude burst alternating with 2.4s near-flat suppression
        final cyc = t % 3.5;
        if (cyc < 1.1) {
          final env = sin((cyc / 1.1) * pi);
          return env *
              (0.75 * sin(twoPi * 7.5 * t + ch) +
                  0.55 * sin(twoPi * 18.0 * t + ch * 2));
        }
        return 0.03 * sin(twoPi * 12.0 * t + ch);

      case WaveformVisualType.eegTriphasic:
        // Generalized 2 Hz blunted 3-phase wave (small neg -> large pos -> neg) with A-P lag
        final lag = ch * 0.035;
        final cyc = ((t - lag) % 0.55);
        final p1 = exp(-pow((cyc - 0.14) / 0.028, 2)) * 0.42;
        final p2 = -exp(-pow((cyc - 0.24) / 0.045, 2)) * 1.05;
        final p3 = exp(-pow((cyc - 0.37) / 0.065, 2)) * 0.52;
        final gain = ch <= 1 ? 1.0 : 0.62;
        return gain * (p1 + p2 + p3);

      case WaveformVisualType.eegMuRhythm:
        // Arch-shaped 9 Hz comb/wicket rhythm maximal in central channels (ch 1 & 2)
        final raw = sin(twoPi * 9.0 * t + ch * 0.3);
        final arch = raw.abs() * 1.35 - 0.65;
        return (ch == 1 || ch == 2) ? arch * 0.85 : 0.2 * sin(twoPi * 9.0 * t);

      case WaveformVisualType.ncsRnsDecrement:
        // 5-stimulus 3 Hz RNS train showing U-shaped 24% decrement (1 -> 4)
        double val = 0;
        const centers = [0.14, 0.32, 0.50, 0.68, 0.86];
        const amps = [1.0, 0.86, 0.78, 0.75, 0.79];
        for (int i = 0; i < 5; i++) {
          val += _cmapWave(u, centers[i] - 0.06, amps[i]);
        }
        return val.clamp(-1.1, 1.15);

      case WaveformVisualType.ncsLemsIncrement:
        // Tiny resting CMAP (ch 0) vs dramatic +220% post-exercise CMAP (ch 1)
        return _cmapWave(u, 0.30, ch == 0 ? 0.28 : 0.98);

      case WaveformVisualType.epSsepN20:
        // Cortical N20 (upward negative peak at ~0.55) vs cervical N13 (at ~0.36)
        final peak = ch == 0 ? 0.55 : 0.36;
        final nPeak = exp(-pow((u - peak) / 0.042, 2)) * 0.98;
        final pTrough = -exp(-pow((u - (peak + 0.09)) / 0.055, 2)) * 0.55;
        return nPeak + pTrough;

      case WaveformVisualType.ncsAxonalLowAmp:
        // Same onset latency (preserved NCV) but 75% lower amplitude in patient (ch 1)
        return _cmapWave(u, 0.32, ch == 0 ? 1.0 : 0.25);

      case WaveformVisualType.psgPlms:
        if (ch == 0) return 0.32 * sin(twoPi * 5.0 * t) + 0.2 * sin(twoPi * 12.5 * t);
        final burstPos = t % 1.4;
        if (burstPos > 0.45 && burstPos < 0.75) {
          return 0.85 * sin(twoPi * 58.0 * t + ch) * sin(((burstPos - 0.45) / 0.30) * pi);
        }
        return 0.06 * sin(twoPi * 25.0 * t);

      case WaveformVisualType.psgCheyneStokes:
        // Crescendo-decrescendo breathing envelope separated by central apnea
        final env = sin(pi * u).clamp(0.0, 1.0);
        final apneaGap = (u < 0.14 || u > 0.86) ? 0.03 : pow(env, 1.4).toDouble();
        return apneaGap * 0.95 * sin(twoPi * 1.8 * t);

      case WaveformVisualType.eegPhotoparoxysmal:
        if (ch == 2) {
          // 15 Hz strobe flash markers
          final f = (t * 6.0) % 1.0;
          return f < 0.12 ? 0.95 : -0.1;
        }
        // Generalized spike-and-wave burst during & after flash
        final cyc = (t * 3.5) % 1.0;
        final sp = cyc < 0.16 ? sin(cyc / 0.16 * pi) * 1.15 : 0.0;
        final wv = cyc >= 0.16 ? sin((cyc - 0.16) / 0.84 * pi) * 0.72 : 0.0;
        return (sp + wv - 0.25) * 0.9;

      case WaveformVisualType.eegHyperventilationSlowing:
        // High-amplitude rhythmic 2.5 Hz hyperventilation buildup slowing
        final buildup = (0.35 + 0.65 * u);
        return buildup * 0.95 * sin(twoPi * 2.5 * t + ch * 0.25);

      case WaveformVisualType.eegRolandicSpikes:
        // Diphasic centrotemporal (C3/T3) spikes with phase reversal in F3-C3/C3-P3 & F7-T3/T3-T5
        final cyc = t % 1.05;
        final diphasic = exp(-pow((cyc - 0.45) / 0.028, 2)) * 1.15 -
            exp(-pow((cyc - 0.54) / 0.045, 2)) * 0.65;
        final bg = 0.16 * sin(twoPi * 5.0 * t + ch);
        final sign = (ch == 0 || ch == 2) ? -1.0 : 1.0;
        return sign * diphasic + bg;

      case WaveformVisualType.eegLpdPled:
        // Periodic 1 Hz lateralized sharp waves strictly in left temporal channels (ch 0 & 1)
        final bg = 0.18 * sin(twoPi * 6.5 * t + ch);
        if (ch <= 1) {
          final cyc = t % 1.0;
          final sharp = exp(-pow((cyc - 0.35) / 0.035, 2)) * 1.05 -
              exp(-pow((cyc - 0.48) / 0.06, 2)) * 0.45;
          return sharp + bg;
        }
        return bg;

      case WaveformVisualType.emgMyotonicDischarge:
        // Classic waxing-and-waning frequency & amplitude "dive-bomber" myotonic run
        final env = 0.28 + 0.72 * sin(pi * u).abs();
        final instFreq = 26.0 + 38.0 * pow(sin(pi * u), 2);
        return env * (0.75 * sin(twoPi * instFreq * u * 1.8 + phaseVal * 28) +
            0.25 * sin(twoPi * instFreq * 0.5 * u));

      case WaveformVisualType.ncsFwaveProlonged:
        // Normal early M-wave (ch 0) + severely delayed late F-wave at ~0.78 (ch 1)
        if (ch == 0) {
          return _cmapWave(u, 0.18, 0.98);
        }
        return _cmapWave(u, 0.18, 0.95) + _cmapWave(u, 0.72, 0.28);

      case WaveformVisualType.psgRbdNoAtonia:
        if (ch == 0) {
          // Sawtooth mixed-frequency REM EEG
          return 0.45 * ((t * 3.5) % 1.0 - 0.5) * 1.4 +
              0.2 * sin(twoPi * 6.0 * t);
        }
        if (ch == 1) {
          // Conjugate rapid eye movements
          final r = (t % 1.05);
          return exp(-pow((r - 0.35) / 0.055, 2)) * 0.95 -
              exp(-pow((r - 0.68) / 0.055, 2)) * 0.88;
        }
        // ABNORMAL elevated tonic + phasic chin EMG (REM WITHOUT ATONIA!)
        final phasic = 0.55 + 0.45 * sin(twoPi * 1.4 * t).abs();
        return phasic *
            (0.65 * sin(twoPi * 58.0 * t) + 0.35 * sin(twoPi * 89.0 * t));

      case WaveformVisualType.eegBrainDeathEci:
        // Near-isoelectric EEG (<2 µV) at 2 µV/mm sensitivity + visible EKG channel (ch 3)
        if (ch == 3) {
          final beat = (t % 0.9);
          return exp(-pow((beat - 0.35) / 0.02, 2)) * 1.05 -
              exp(-pow((beat - 0.39) / 0.02, 2)) * 0.4;
        }
        return 0.025 * sin(twoPi * 11.0 * t + ch);

      case WaveformVisualType.epBaepRetrocochlear:
        // Left normal I-V vs Right normal Wave I (0.16) + severely prolonged I-III IPL (Wave III at 0.56, V at 0.78)
        double val = 0;
        final centers = ch == 0
            ? const [0.16, 0.29, 0.42, 0.56, 0.66]
            : const [0.16, 0.35, 0.58, 0.72, 0.84];
        final amps = ch == 0
            ? const [0.72, 0.45, 0.78, 0.60, 0.98]
            : const [0.72, 0.32, 0.64, 0.44, 0.72];
        for (int i = 0; i < 5; i++) {
          val += exp(-pow((u - centers[i]) / 0.027, 2)) * amps[i];
        }
        return val - 0.22;

      case WaveformVisualType.epBaepClickPolarity:
        // Early cochlear microphonic (CM) inverts between Rarefaction (ch 0) & Condensation (ch 1), cancels in Alternating (ch 2)
        final cmEnv = exp(-pow((u - 0.14) / 0.06, 2));
        final cmSign = ch == 0 ? 1.0 : (ch == 1 ? -1.0 : 0.0);
        final cm = cmSign * cmEnv * 0.85 * sin(twoPi * 26.0 * u);
        final wV = exp(-pow((u - 0.64) / 0.032, 2)) * 0.95;
        final wIII = exp(-pow((u - 0.42) / 0.028, 2)) * 0.65;
        return cm + wIII + wV - 0.15;

      case WaveformVisualType.epFlashErg:
        // Flash ERG: sharp downward a-wave (photoreceptors) followed by large upward b-wave (bipolar/Müller)
        final aWave = -exp(-pow((u - 0.26) / 0.03, 2)) * 0.68;
        final bAmp = ch == 0 ? 1.08 : 0.42; // OS electronegative ERG (reduced b-wave)
        final bWave = exp(-pow((u - 0.42) / 0.065, 2)) * bAmp;
        return aWave + bWave;

      case WaveformVisualType.epSsepAveragingSnr:
        // N=100 noisy average (ch 0) vs N=1600 clean 4x SNR cortical N20 (ch 1)
        final n20 = exp(-pow((u - 0.52) / 0.042, 2)) * 0.95 -
            exp(-pow((u - 0.61) / 0.055, 2)) * 0.48;
        final noise = 0.45 * sin(twoPi * 47.0 * u + phaseVal * 20) +
            0.35 * sin(twoPi * 73.0 * u + phaseVal * 13);
        return ch == 0 ? (n20 * 0.55 + noise) : (n20 + noise * 0.08);

      case WaveformVisualType.ionmTcMepTiva:
        // Robust polyphasic TcMEP under TIVA (ch 0) vs severely suppressed MEP under 1% Sevoflurane (ch 1)
        final env = exp(-pow((u - 0.46) / 0.12, 2));
        final poly = env * (0.95 * sin(twoPi * 16.0 * u) + 0.45 * sin(twoPi * 29.0 * u));
        final stim = exp(-pow((u - 0.08) / 0.012, 2)) * 0.65;
        return stim + (ch == 0 ? poly : poly * 0.14);

      case WaveformVisualType.ionmPedicleTemg:
        // Quiet safe pedicle at 12 mA (ch 0) vs low-threshold 5 mA triggered CMAP breach alert (ch 1)
        final stim = exp(-pow((u - 0.08) / 0.01, 2)) * 0.55;
        if (ch == 0) {
          return stim + 0.04 * sin(twoPi * 22.0 * u);
        }
        return _cmapWave(u, 0.28, 0.98);

      case WaveformVisualType.ionmCentralSulcusPr:
        // Cortical strip crossing Central Sulcus: C1/C2 postcentral N20 (upward) vs C3/C4 precentral P20 (downward flip!)
        final peak = exp(-pow((u - 0.48) / 0.042, 2)) * 0.95 -
            exp(-pow((u - 0.58) / 0.055, 2)) * 0.42;
        return ch <= 1 ? peak : -peak;

      case WaveformVisualType.ionmCn7ATrain:
        // Sudden high-frequency neurotonic A-train burst on CN VII Orbicularis (ch 0)
        if (ch == 0) {
          final env = (u > 0.22 && u < 0.82) ? 0.95 : 0.08;
          return env *
              (0.72 * sin(twoPi * 68.0 * u * 3.0 + phaseVal * 45) +
                  0.32 * sin(twoPi * 112.0 * u * 2.0));
        }
        return 0.07 * sin(twoPi * 24.0 * t);

      case WaveformVisualType.reflexBlinkR1R2:
        // Ipsilateral channel shows early R1 (0.26) + late polyphasic R2 (0.64); contralateral shows ONLY late R2 (0.66)
        final stim = exp(-pow((u - 0.06) / 0.009, 2)) * 0.5;
        final r1 = ch == 0
            ? exp(-pow((u - 0.26) / 0.022, 2)) * 0.95 -
                exp(-pow((u - 0.30) / 0.022, 2)) * 0.6
            : 0.0;
        final r2Env = exp(-pow((u - (ch == 0 ? 0.64 : 0.67)) / 0.075, 2));
        final r2 = r2Env * 0.85 * sin(twoPi * 24.0 * u);
        return stim + r1 + r2;

      case WaveformVisualType.autoSsrSudomotor:
        // Classic slow autonomic sudomotor wave (Palm latency earlier than Sole)
        final lat = ch == 0 ? 0.36 : 0.52;
        final neg = exp(-pow((u - lat) / 0.075, 2)) * 0.72;
        final pos = -exp(-pow((u - (lat + 0.14)) / 0.10, 2)) * 0.95;
        return neg + pos;

      case WaveformVisualType.autoRrivVagal:
        // Deep breathing R-R interval modulation (normal strong sinus arrhythmia vs flat diabetic autonomic neuropathy)
        if (ch == 0) {
          return 0.85 * sin(twoPi * 0.45 * t) + 0.12 * sin(twoPi * 3.2 * t);
        }
        return 0.09 * sin(twoPi * 0.45 * t) + 0.06 * sin(twoPi * 3.2 * t);

      case WaveformVisualType.vngCaloricCows:
        // Sawtooth caloric vestibular nystagmus: linear slow-phase drift + sharp fast corrective beat
        if (ch == 0) {
          final cyc = (t * 2.2) % 1.0;
          return (cyc < 0.82 ? (cyc / 0.82) * 1.7 - 0.85 : 0.85 - ((cyc - 0.82) / 0.18) * 1.7);
        }
        // Slow-phase velocity (SPV) envelope
        return 0.55 * sin(pi * u) + 0.18;

      case WaveformVisualType.emgSingleFiberJitter:
        // Triggered fiber 1 locked at u=0.26; fiber 2 shows variable MCD jitter & occasional blocking
        final f1 = exp(-pow((u - 0.26) / 0.016, 2)) * 0.95 -
            exp(-pow((u - 0.29) / 0.016, 2)) * 0.65;
        if (ch == 0) return f1;
        final jitterShift = 0.055 * sin(phaseVal * twoPi * 3.0);
        final blocked = sin(phaseVal * twoPi * 2.0) > 0.75 ? 0.0 : 1.0;
        final f2Center = 0.58 + jitterShift;
        final f2 = blocked *
            (exp(-pow((u - f2Center) / 0.017, 2)) * 0.92 -
                exp(-pow((u - (f2Center + 0.03)) / 0.017, 2)) * 0.6);
        return f1 * 0.35 + f2;

      case WaveformVisualType.tmsCmctMotor:
        // Delayed cortical TMS MEP (0.64) vs normal cervical C7 root MEP (0.32) -> prolonged CMCT
        return _cmapWave(u, ch == 0 ? 0.60 : 0.28, ch == 0 ? 0.72 : 0.98);

      case WaveformVisualType.eegNeonatalTraceAlternant:
        // Term neonatal quiet sleep Tracé Alternant: synchronous 1.6s bursts alternating with attenuated (>25µV) interburst
        final cyc = t % 3.4;
        if (cyc < 1.6) {
          final env = sin((cyc / 1.6) * pi);
          return env *
              (0.75 * sin(twoPi * 2.2 * t + ch * 0.3) +
                  0.45 * sin(twoPi * 5.8 * t + ch) +
                  0.22 * sin(twoPi * 16.0 * t));
        }
        // Interburst retains low-amplitude mixed theta (distinct from flat burst-suppression!)
        return 0.22 * sin(twoPi * 4.2 * t + ch * 0.6);
    }
  }

  double _cmapWave(double u, double onset, double amp) {
    // Classic biphasic CMAP (negative upward peak, positive trough)
    final neg = exp(-pow((u - (onset + 0.055)) / 0.032, 2)) * 1.05;
    final pos = -exp(-pow((u - (onset + 0.125)) / 0.045, 2)) * 0.52;
    final stimArt = exp(-pow((u - 0.06) / 0.008, 2)) * 0.5;
    return stimArt + (neg + pos) * amp;
  }

  @override
  bool shouldRepaint(covariant _NeuroWaveformPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.visual != visual ||
      oldDelegate.showSpectrumBar != showSpectrumBar ||
      oldDelegate.gainMultiplier != gainMultiplier ||
      oldDelegate.sensitivityUvMm != sensitivityUvMm ||
      oldDelegate.caliperStartU != caliperStartU ||
      oldDelegate.caliperEndU != caliperEndU ||
      oldDelegate.isPaused != isPaused ||
      oldDelegate.highContrastGrid != highContrastGrid;
}
