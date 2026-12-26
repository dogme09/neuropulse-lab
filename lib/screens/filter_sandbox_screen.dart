import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner_slot.dart';

/// Interactive EEG Amplifier, Filter, Sensitivity & Electrode Impedance Simulator.
/// Lets ENP technicians experiment live with LFF, HFF, Notch, µV/mm, and kΩ.
class FilterSandboxScreen extends StatefulWidget {
  const FilterSandboxScreen({super.key});

  @override
  State<FilterSandboxScreen> createState() => _FilterSandboxScreenState();
}

class _FilterSandboxScreenState extends State<FilterSandboxScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const List<double> _lffOptions = [0.1, 0.5, 1.0, 5.0];
  static const List<int> _hffOptions = [15, 35, 70];
  static const List<int> _sensOptions = [5, 7, 10, 15, 30];

  double _lffHz = 1.0;
  int _hffHz = 70;
  int _sensitivityUvMm = 7;
  double _impedanceKOhm = 3.0;
  bool _notchOn = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _resetStandard() {
    setState(() {
      _lffHz = 1.0;
      _hffHz = 70;
      _sensitivityUvMm = 7;
      _impedanceKOhm = 3.0;
      _notchOn = false;
    });
  }

  (String key, Color color, IconData icon) _evaluateStatus() {
    if (_hffHz <= 15) {
      return ('sandbox_status_hff_warn', AppColors.coral, Icons.warning_amber_rounded);
    }
    if (_lffHz >= 5.0) {
      return ('sandbox_status_lff_warn', AppColors.amber, Icons.warning_amber_rounded);
    }
    if (_impedanceKOhm > 5.0 && !_notchOn) {
      return ('sandbox_status_imp_warn', AppColors.coral, Icons.bolt_rounded);
    }
    if (_impedanceKOhm > 5.0 && _notchOn) {
      return ('sandbox_status_notch_mask', AppColors.amber, Icons.info_outline);
    }
    return ('sandbox_status_optimal', AppColors.phosphorGreen, Icons.verified);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = _evaluateStatus();

    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: AdBannerSlot()),
      appBar: AppBar(
        title: Text(l10n.tr('sandbox_title')),
        actions: [
          IconButton(
            onPressed: _resetStandard,
            tooltip: l10n.tr('sandbox_reset'),
            icon: const Icon(Icons.restart_alt_rounded, color: AppColors.teal),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            // Live 2-channel raw vs filtered monitor
            Container(
              height: 210,
              decoration: BoxDecoration(
                color: const Color(0xFF070E18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border, width: 1.2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Stack(
                  children: [
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        return CustomPaint(
                          size: Size.infinite,
                          painter: _FilterSandboxPainter(
                            phase: _controller.value,
                            lffHz: _lffHz,
                            hffHz: _hffHz,
                            sensitivityUvMm: _sensitivityUvMm,
                            impedanceKOhm: _impedanceKOhm,
                            notchOn: _notchOn,
                          ),
                        );
                      },
                    ),
                    Positioned(
                      top: 8,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xCC0B1320),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          'LFF ${_lffHz}Hz • HFF ${_hffHz}Hz • $_sensitivityUvMmµV • ${_impedanceKOhm.round()}kΩ',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.cyan,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Live Bandpass & Notch Filter Frequency Response Curve (Bode Plot)
            Container(
              height: 78,
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
              decoration: BoxDecoration(
                color: const Color(0xFF060D18),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: CustomPaint(
                size: Size.infinite,
                painter: _FilterBodePainter(
                  lffHz: _lffHz,
                  hffHz: _hffHz,
                  notchOn: _notchOn,
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Live clinical telemetry verdict banner
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: status.$2.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: status.$2.withValues(alpha: 0.6)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(status.$3, color: status.$2, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.tr(status.$1),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: status.$2,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // LFF Selector
            _ControlCard(
              title: l10n.tr('sandbox_lff'),
              valueBadge: '$_lffHz Hz',
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _lffOptions.map((hz) {
                  final selected = _lffHz == hz;
                  final accent = hz >= 5.0 ? AppColors.amber : AppColors.teal;
                  return ChoiceChip(
                    label: Text('$hz Hz'),
                    selected: selected,
                    selectedColor: accent.withValues(alpha: 0.22),
                    backgroundColor: AppColors.bg,
                    checkmarkColor: accent,
                    side: BorderSide(
                      color: selected ? accent : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? accent : AppColors.textPrimary,
                    ),
                    onSelected: (_) => setState(() => _lffHz = hz),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),

            // HFF Selector
            _ControlCard(
              title: l10n.tr('sandbox_hff'),
              valueBadge: '$_hffHz Hz',
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _hffOptions.map((hz) {
                  final selected = _hffHz == hz;
                  final accent = hz <= 15 ? AppColors.coral : AppColors.teal;
                  return ChoiceChip(
                    label: Text('$hz Hz'),
                    selected: selected,
                    selectedColor: accent.withValues(alpha: 0.22),
                    backgroundColor: AppColors.bg,
                    checkmarkColor: accent,
                    side: BorderSide(
                      color: selected ? accent : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? accent : AppColors.textPrimary,
                    ),
                    onSelected: (_) => setState(() => _hffHz = hz),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),

            // Sensitivity Selector
            _ControlCard(
              title: l10n.tr('sandbox_sensitivity'),
              valueBadge: '$_sensitivityUvMm µV/mm',
              footer: l10n.tr('sandbox_sens_note'),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _sensOptions.map((uv) {
                  final selected = _sensitivityUvMm == uv;
                  return ChoiceChip(
                    label: Text('$uv µV'),
                    selected: selected,
                    selectedColor: AppColors.cyan.withValues(alpha: 0.22),
                    backgroundColor: AppColors.bg,
                    checkmarkColor: AppColors.cyan,
                    side: BorderSide(
                      color: selected ? AppColors.cyan : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? AppColors.cyan : AppColors.textPrimary,
                    ),
                    onSelected: (_) => setState(() => _sensitivityUvMm = uv),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),

            // Electrode Impedance Slider + Notch Toggle
            _ControlCard(
              title: l10n.tr('sandbox_impedance'),
              valueBadge: '${_impedanceKOhm.round()} kΩ',
              valueColor: _impedanceKOhm > 5.0
                  ? AppColors.coral
                  : AppColors.phosphorGreen,
              child: Column(
                children: [
                  Slider(
                    value: _impedanceKOhm,
                    min: 2,
                    max: 30,
                    divisions: 28,
                    activeColor: _impedanceKOhm > 5.0
                        ? AppColors.coral
                        : AppColors.phosphorGreen,
                    onChanged: (v) => setState(() => _impedanceKOhm = v),
                  ),
                  Material(
                    color: Colors.transparent,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _notchOn,
                      activeThumbColor: AppColors.amber,
                      onChanged: (v) => setState(() => _notchOn = v),
                      title: Text(
                        l10n.tr('sandbox_notch'),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ControlCard extends StatelessWidget {
  final String title;
  final String valueBadge;
  final Color valueColor;
  final String? footer;
  final Widget child;

  const _ControlCard({
    required this.title,
    required this.valueBadge,
    this.valueColor = AppColors.teal,
    this.footer,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                valueBadge,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: valueColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
          if (footer != null) ...[
            const SizedBox(height: 6),
            Text(
              footer!,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterSandboxPainter extends CustomPainter {
  final double phase;
  final double lffHz;
  final int hffHz;
  final int sensitivityUvMm;
  final double impedanceKOhm;
  final bool notchOn;

  _FilterSandboxPainter({
    required this.phase,
    required this.lffHz,
    required this.hffHz,
    required this.sensitivityUvMm,
    required this.impedanceKOhm,
    required this.notchOn,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 200ms minor / 1s major medical EEG grid
    final minorPaint = Paint()
      ..color = const Color(0xFF0E1D30)
      ..strokeWidth = 0.55;
    final majorPaint = Paint()
      ..color = const Color(0xFF19324F)
      ..strokeWidth = 0.95;
    for (int i = 0; i <= 20; i++) {
      final x = (size.width / 20) * i;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % 5 == 0 ? majorPaint : minorPaint,
      );
    }
    for (int j = 0; j <= 6; j++) {
      final y = (size.height / 6) * j;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        j % 2 == 0 ? majorPaint : minorPaint,
      );
    }

    const leftPad = 60.0;
    final traceWidth = size.width - leftPad - 10;
    final rawCy = size.height * 0.34;
    final outCy = size.height * 0.72;
    final ampScale = size.height * 0.16;

    _drawTag(canvas, 'TRUE\nCORTEX', Offset(6, rawCy - 12), AppColors.cyan);
    _drawTag(canvas, 'AMP\nOUTPUT', Offset(6, outCy - 12), AppColors.phosphorGreen);

    final rawPath = Path();
    final outPath = Path();

    // True 1st-order analog high-pass & low-pass magnitude transfer functions
    double hpMag(double f) => (f / lffHz) / sqrt(1.0 + pow(f / lffHz, 2));
    double lpMag(double f) => 1.0 / sqrt(1.0 + pow(f / hffHz, 2));

    // Gain factor: 7 µV/mm is 1.0x reference. Lower µV/mm => taller!
    final gain = (7.0 / sensitivityUvMm).clamp(0.25, 1.55);
    final deltaAtten = hpMag(1.4) * lpMag(1.4);
    final alphaAtten = hpMag(10.0) * lpMag(10.0);
    // HFF attenuates & widens sharp cortical spike (~30–50 Hz spectral energy)
    final spikeAmp = hffHz <= 15 ? 0.30 : (hffHz <= 35 ? 0.72 : 1.0);
    final spikeWidth = hffHz <= 15 ? 0.085 : (hffHz <= 35 ? 0.042 : 0.024);
    // Mains 60 Hz intrusion when impedance > 5 kΩ (attenuated by HFF & Notch, scaled by gain)
    final rawMains = impedanceKOhm <= 5.0
        ? 0.0
        : ((impedanceKOhm - 5.0) / 25.0).clamp(0.0, 1.0) * 0.75;
    final mainsHffAtten = lpMag(60.0);
    final filteredMains =
        rawMains * mainsHffAtten * (notchOn ? 0.08 : 1.0);

    const samples = 720; // 180 Hz sampling across 4s -> 90 Hz Nyquist (no 60 Hz aliasing)
    const twoPi = 2 * pi;

    for (int i = 0; i <= samples; i++) {
      final u = i / samples;
      final t = (u + phase) * 4.0;
      final x = leftPad + u * traceWidth;

      final local = t % 1.6;
      final delta = 0.42 * sin(twoPi * 1.4 * t);
      final alpha = 0.25 * sin(twoPi * 10.0 * t);
      final trueSpike = exp(-pow((local - 0.75) / 0.024, 2)) * 1.05;
      final filteredSpike =
          exp(-pow((local - 0.75) / spikeWidth, 2)) * 1.05 * spikeAmp;
      final mains = sin(twoPi * 60.0 * t);

      final rawVal = (delta + alpha + trueSpike) * 0.68;
      final outVal = ((delta * deltaAtten +
                      alpha * alphaAtten +
                      filteredSpike +
                      mains * filteredMains) *
                  gain)
              .clamp(-1.45, 1.45) *
          0.68;

      final ry = rawCy - rawVal * ampScale;
      final oy = outCy - outVal * ampScale;
      if (i == 0) {
        rawPath.moveTo(x, ry);
        outPath.moveTo(x, oy);
      } else {
        rawPath.lineTo(x, ry);
        outPath.lineTo(x, oy);
      }
    }

    final outColor = (hffHz <= 15 || (impedanceKOhm > 5.0 && !notchOn))
        ? AppColors.amber
        : AppColors.phosphorGreen;

    // Phosphor glow passes
    canvas.drawPath(
      rawPath,
      Paint()
        ..color = AppColors.cyan.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
    );
    canvas.drawPath(
      rawPath,
      Paint()
        ..color = AppColors.cyan.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.5,
    );

    canvas.drawPath(
      outPath,
      Paint()
        ..color = outColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.4
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.6),
    );
    canvas.drawPath(
      outPath,
      Paint()
        ..color = outColor
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.9,
    );

    // Dynamic calibration bracket reacting to sensitivity setting
    final bx = size.width - 12;
    final by = size.height - 9;
    final calH = (12.0 * gain).clamp(5.0, 22.0);
    final calPaint = Paint()
      ..color = AppColors.textMuted.withValues(alpha: 0.8)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(bx - 26, by), Offset(bx, by), calPaint);
    canvas.drawLine(Offset(bx, by), Offset(bx, by - calH), calPaint);
    _drawTag(
      canvas,
      '50 µV @ $sensitivityUvMm µV/mm',
      Offset(bx - 126, by - 10),
      AppColors.textMuted,
    );
  }

  void _drawTag(Canvas canvas, String text, Offset offset, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 8.8,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _FilterSandboxPainter old) => true;
}

/// Real-time logarithmic Bandpass + Notch filter transfer curve (Bode magnitude plot).
class _FilterBodePainter extends CustomPainter {
  final double lffHz;
  final int hffHz;
  final bool notchOn;

  const _FilterBodePainter({
    required this.lffHz,
    required this.hffHz,
    required this.notchOn,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 32.0;
    const rightPad = 6.0;
    const topPad = 12.0;
    const bottomPad = 14.0;
    final plotW = max(40.0, size.width - leftPad - rightPad);
    final plotH = max(20.0, size.height - topPad - bottomPad);

    // Log frequency domain: 0.08 Hz -> 120 Hz (displays 0.1 Hz LFF cutoff cleanly)
    final logMin = log(0.08);
    final logMax = log(120.0);

    double freqToX(double f) {
      final u = ((log(f) - logMin) / (logMax - logMin)).clamp(0.0, 1.0);
      return leftPad + u * plotW;
    }

    // Header label
    _paintText(
      canvas,
      'BANDPASS RESPONSE (Hz)',
      const Offset(2, 0),
      AppColors.textMuted,
      8.0,
    );

    // -3 dB (70.7% cutoff) horizontal guide line
    final cutoffY = topPad + plotH * (1.0 - 0.707);
    canvas.drawLine(
      Offset(leftPad, cutoffY),
      Offset(leftPad + plotW, cutoffY),
      Paint()
        ..color = AppColors.amber.withValues(alpha: 0.35)
        ..strokeWidth = 0.8,
    );
    _paintText(
      canvas,
      '-3dB',
      Offset(2, cutoffY - 5),
      AppColors.amber.withValues(alpha: 0.75),
      7.8,
    );

    // Reference frequency ticks
    for (final f in const [0.1, 0.5, 1.0, 5.0, 15.0, 35.0, 60.0, 100.0]) {
      final x = freqToX(f);
      canvas.drawLine(
        Offset(x, topPad),
        Offset(x, topPad + plotH),
        Paint()
          ..color = const Color(0xFF13263E)
          ..strokeWidth = 0.7,
      );
      final lbl = f < 1 ? f.toStringAsFixed(1) : '${f.round()}';
      _paintText(
        canvas,
        lbl,
        Offset(x - 7, topPad + plotH + 2),
        (f == 60.0 && notchOn) ? AppColors.amber : AppColors.textMuted,
        7.8,
      );
    }

    // Transfer magnitude H(f) = HP(f, lff) * LP(f, hff) * Notch(f, 60Hz)
    final curvePath = Path();
    final fillPath = Path();
    const steps = 160;
    for (int i = 0; i <= steps; i++) {
      final u = i / steps;
      final f = exp(logMin + u * (logMax - logMin));
      // 1st-order high-pass & low-pass magnitude
      final hp = (f / lffHz) / sqrt(1.0 + pow(f / lffHz, 2));
      final lp = 1.0 / sqrt(1.0 + pow(f / hffHz, 2));
      double notch = 1.0;
      if (notchOn) {
        final dist = (f - 60.0) / 4.5;
        notch = 1.0 - 0.90 * exp(-dist * dist);
      }
      final mag = (hp * lp * notch).clamp(0.0, 1.0);
      final x = leftPad + u * plotW;
      final y = topPad + plotH * (1.0 - mag);
      if (i == 0) {
        curvePath.moveTo(x, y);
        fillPath.moveTo(x, topPad + plotH);
        fillPath.lineTo(x, y);
      } else {
        curvePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(leftPad + plotW, topPad + plotH);
    fillPath.close();

    final curveColor = hffHz <= 15 ? AppColors.amber : AppColors.teal;
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            curveColor.withValues(alpha: 0.28),
            curveColor.withValues(alpha: 0.02),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(leftPad, topPad, plotW, plotH)),
    );
    canvas.drawPath(
      curvePath,
      Paint()
        ..color = curveColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
    );
    canvas.drawPath(
      curvePath,
      Paint()
        ..color = curveColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset offset,
    Color color,
    double size,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _FilterBodePainter old) =>
      old.lffHz != lffHz || old.hffHz != hffHz || old.notchOn != notchOn;
}
