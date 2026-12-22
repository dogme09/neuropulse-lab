import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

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
            const SizedBox(height: 12),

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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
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
    // Grid
    final gridPaint = Paint()
      ..color = const Color(0xFF14263B)
      ..strokeWidth = 0.8;
    for (int i = 0; i <= 12; i++) {
      final x = (size.width / 12) * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (int j = 0; j <= 6; j++) {
      final y = (size.height / 6) * j;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    const leftPad = 56.0;
    final traceWidth = size.width - leftPad - 10;
    final rawCy = size.height * 0.34;
    final outCy = size.height * 0.72;
    final ampScale = size.height * 0.16;

    _drawTag(canvas, 'TRUE\nCORTEX', Offset(6, rawCy - 12), AppColors.textSecondary);
    _drawTag(canvas, 'AMP\nOUTPUT', Offset(6, outCy - 12), AppColors.phosphorGreen);

    final rawPath = Path();
    final outPath = Path();

    // Gain factor: 7 µV/mm is 1.0x reference. Lower µV/mm => taller!
    final gain = (7.0 / sensitivityUvMm).clamp(0.25, 1.55);
    // LFF attenuates 1.4 Hz Delta wave
    final deltaAtten = lffHz >= 5.0
        ? 0.18
        : (lffHz >= 1.0 ? 0.78 : 1.0);
    // HFF attenuates & widens sharp cortical spike
    final spikeAmp = hffHz <= 15 ? 0.30 : (hffHz <= 35 ? 0.72 : 1.0);
    final spikeWidth = hffHz <= 15 ? 0.085 : (hffHz <= 35 ? 0.042 : 0.024);
    // Mains 50/60 Hz intrusion when impedance > 5 kΩ
    final rawMains = impedanceKOhm <= 5.0
        ? 0.0
        : ((impedanceKOhm - 5.0) / 25.0).clamp(0.0, 1.0) * 0.75;
    final filteredMains = notchOn ? rawMains * 0.08 : rawMains;

    const samples = 240;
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
      final mains = sin(twoPi * 52.0 * u * 4.0 + phase * 38);

      final rawVal = (delta + alpha + trueSpike) * 0.68;
      final outVal =
          ((delta * deltaAtten + alpha + filteredSpike) * gain +
                  mains * filteredMains)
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

    canvas.drawPath(
      rawPath,
      Paint()
        ..color = AppColors.cyan.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawPath(
      outPath,
      Paint()
        ..color = (hffHz <= 15 || (impedanceKOhm > 5.0 && !notchOn))
            ? AppColors.amber
            : AppColors.phosphorGreen
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9,
    );
  }

  void _drawTag(Canvas canvas, String text, Offset offset, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 9,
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
