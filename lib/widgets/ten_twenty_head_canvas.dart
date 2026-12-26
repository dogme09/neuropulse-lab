import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../theme/app_theme.dart';

/// Interactive International 10-20 Scalp Electrode Diagram inspired by
/// MNE-Python `plot_topomap()` and EEGLAB 2D scalp topography.
class TenTwentyHeadMap extends StatelessWidget {
  final List<ElectrodeNode> electrodes;
  final bool showLabels;
  final String? selectedId;
  final String? revealedTargetId;
  final bool locked;
  final ValueChanged<ElectrodeNode> onElectrodeTap;

  const TenTwentyHeadMap({
    super.key,
    required this.electrodes,
    required this.showLabels,
    required this.onElectrodeTap,
    this.selectedId,
    this.revealedTargetId,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = min(constraints.maxWidth, constraints.maxHeight);
        final safeMax = side.isFinite && side > 0 ? min(side, 370.0) : 240.0;
        final safeMin = min(240.0, safeMax);
        final mapSize = side.clamp(safeMin, safeMax);

        return Center(
          child: SizedBox(
            width: mapSize,
            height: mapSize,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: locked
                  ? null
                  : (details) => _handleTap(details.localPosition, mapSize),
              child: CustomPaint(
                size: Size(mapSize, mapSize),
                painter: _TenTwentyHeadPainter(
                  electrodes: electrodes,
                  showLabels: showLabels,
                  selectedId: selectedId,
                  revealedTargetId: revealedTargetId,
                  nasionLabel: l10n.tr('game_nasion'),
                  inionLabel: l10n.tr('game_inion'),
                  leftLabel: l10n.tr('game_left_ear'),
                  rightLabel: l10n.tr('game_right_ear'),
                  textDirection: Directionality.of(context),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleTap(Offset pos, double side) {
    final center = Offset(side / 2, side / 2);
    final radius = side * 0.36;

    ElectrodeNode? nearest;
    double bestDist = double.infinity;

    for (final node in electrodes) {
      final nodePos = Offset(
        center.dx + node.nx * radius,
        center.dy + node.ny * radius,
      );
      final d = (pos - nodePos).distance;
      if (d < bestDist) {
        bestDist = d;
        nearest = node;
      }
    }

    if (nearest != null && bestDist <= radius * 0.30) {
      onElectrodeTap(nearest);
    }
  }
}

class _TenTwentyHeadPainter extends CustomPainter {
  final List<ElectrodeNode> electrodes;
  final bool showLabels;
  final String? selectedId;
  final String? revealedTargetId;
  final String nasionLabel;
  final String inionLabel;
  final String leftLabel;
  final String rightLabel;
  final TextDirection textDirection;

  _TenTwentyHeadPainter({
    required this.electrodes,
    required this.showLabels,
    required this.selectedId,
    required this.revealedTargetId,
    required this.nasionLabel,
    required this.inionLabel,
    required this.leftLabel,
    required this.rightLabel,
    required this.textDirection,
  });

  static const List<List<String>> _bipolarChains = [
    ['Fp1', 'F3', 'C3', 'P3', 'O1'],
    ['Fp2', 'F4', 'C4', 'P4', 'O2'],
    ['Fp1', 'F7', 'T3', 'T5', 'O1'],
    ['Fp2', 'F8', 'T4', 'T6', 'O2'],
    ['Fz', 'Cz', 'Pz'],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.36;
    final headRect = Rect.fromCircle(center: center, radius: radius);

    // Outer ambient diagnostic halo
    canvas.drawCircle(
      center,
      radius + 5,
      Paint()
        ..color = AppColors.teal.withValues(alpha: 0.08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Anatomical outer ears (A1 / A2 pinnae)
    final earFill = Paint()
      ..color = const Color(0xFF14243A)
      ..style = PaintingStyle.fill;
    final earStroke = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    _drawAnatomicalEar(canvas, center, radius, isLeft: true, fill: earFill, stroke: earStroke);
    _drawAnatomicalEar(canvas, center, radius, isLeft: false, fill: earFill, stroke: earStroke);

    // Smooth curved Nasion nose pointer (MNE-Python topomap style)
    final nosePath = Path()
      ..moveTo(center.dx - 16, center.dy - radius + 4)
      ..quadraticBezierTo(
        center.dx - 7,
        center.dy - radius - 14,
        center.dx,
        center.dy - radius - 20,
      )
      ..quadraticBezierTo(
        center.dx + 7,
        center.dy - radius - 14,
        center.dx + 16,
        center.dy - radius + 4,
      )
      ..close();
    canvas.drawPath(nosePath, earFill);
    canvas.drawPath(nosePath, earStroke);

    // Clip interior of scalp circle for cortical lobes + MNE topomap field
    canvas.save();
    canvas.clipPath(Path()..addOval(headRect));

    // Base radial depth gradient
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF13253D), Color(0xFF0A1424)],
          radius: 0.92,
        ).createShader(headRect),
    );

    // Subtle anatomical cortical lobe zones (Frontal, Temporal, Parietal, Occipital)
    _drawCorticalLobes(canvas, center, radius);

    // MNE-Python / EEGLAB radial topographic voltage heatmap on revealed target or wrong tap
    final nodeMap = {for (final n in electrodes) n.id: n};
    if (revealedTargetId != null && nodeMap.containsKey(revealedTargetId)) {
      final tNode = nodeMap[revealedTargetId]!;
      final tPos = Offset(
        center.dx + tNode.nx * radius,
        center.dy + tNode.ny * radius,
      );
      _drawTopomapField(canvas, tPos, radius * 0.56, AppColors.phosphorGreen);
    }
    if (selectedId != null &&
        revealedTargetId != null &&
        selectedId != revealedTargetId &&
        nodeMap.containsKey(selectedId)) {
      final wNode = nodeMap[selectedId]!;
      final wPos = Offset(
        center.dx + wNode.nx * radius,
        center.dy + wNode.ny * radius,
      );
      _drawTopomapField(canvas, wPos, radius * 0.42, AppColors.coral);
    }

    // 10-20 Measurement arcs & concentric rings
    final guidePaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95;

    // Midline sagittal (Nasion-Inion) & Coronal (A1-A2)
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      guidePaint,
    );
    canvas.drawLine(
      Offset(center.dx - radius, center.dy),
      Offset(center.dx + radius, center.dy),
      guidePaint,
    );

    // 10-20 sagittal measurement ticks (Fpz / Oz 10% marks & 20% interval annotations)
    final tickPaint = Paint()
      ..color = AppColors.cyan.withValues(alpha: 0.45)
      ..strokeWidth = 1.1;
    for (final ny in const [-0.82, 0.82]) {
      final ty = center.dy + ny * radius;
      canvas.drawLine(
        Offset(center.dx - 4.5, ty),
        Offset(center.dx + 4.5, ty),
        tickPaint,
      );
    }
    final rulerColor = AppColors.textMuted.withValues(alpha: 0.72);
    const sagittalMarks = [
      (-0.90, '10%'),
      (-0.64, '20%'),
      (-0.22, '20%'),
      (0.22, '20%'),
      (0.64, '20%'),
      (0.90, '10%'),
    ];
    for (final mark in sagittalMarks) {
      _drawLabel(
        canvas,
        mark.$2,
        Offset(center.dx + 12.5, center.dy + mark.$1 * radius),
        rulerColor,
        7.0,
      );
    }

    canvas.drawCircle(center, radius * 0.43, guidePaint);
    canvas.drawCircle(
      center,
      radius * 0.84,
      Paint()
        ..color = AppColors.border.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // Double Banana longitudinal montage chains connecting adjacent electrodes
    final chainPaint = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15;
    for (final chain in _bipolarChains) {
      final path = Path();
      bool started = false;
      for (final id in chain) {
        final n = nodeMap[id];
        if (n == null) continue;
        final p = Offset(center.dx + n.nx * radius, center.dy + n.ny * radius);
        if (!started) {
          path.moveTo(p.dx, p.dy);
          started = true;
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      if (started) {
        canvas.drawPath(path, chainPaint);
      }
    }

    canvas.restore();

    // Crisp outer scalp boundary ring
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.teal.withValues(alpha: 0.62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1,
    );

    // Anatomical landmark annotations + A1 / A2 auricular reference labels
    _drawLabel(
      canvas,
      nasionLabel,
      Offset(center.dx, center.dy - radius - 30),
      AppColors.cyan,
      9.5,
      bold: true,
      localized: true,
    );
    _drawLabel(
      canvas,
      inionLabel,
      Offset(center.dx, center.dy + radius + 16),
      AppColors.textSecondary,
      9.5,
      localized: true,
    );
    _drawLabel(
      canvas,
      leftLabel,
      Offset(center.dx - radius - 24, center.dy - radius * 0.30),
      AppColors.textSecondary,
      8.8,
      localized: true,
    );
    _drawLabel(
      canvas,
      rightLabel,
      Offset(center.dx + radius + 24, center.dy - radius * 0.30),
      AppColors.textSecondary,
      8.8,
      localized: true,
    );
    _drawLabel(
      canvas,
      'A1',
      Offset(center.dx - radius - 9.5, center.dy),
      AppColors.cyan.withValues(alpha: 0.90),
      7.6,
      bold: true,
    );
    _drawLabel(
      canvas,
      'A2',
      Offset(center.dx + radius + 9.5, center.dy),
      AppColors.cyan.withValues(alpha: 0.90),
      7.6,
      bold: true,
    );

    // Draw 19 scalp electrodes with clinical metallic bezel styling
    final nodeRadius = (size.width * 0.056).clamp(13.0, 20.0);
    for (final node in electrodes) {
      final pos = Offset(
        center.dx + node.nx * radius,
        center.dy + node.ny * radius,
      );

      final isTarget = revealedTargetId == node.id;
      final isSelected = selectedId == node.id;
      final isCorrectHit = isTarget && isSelected;
      final isWrongHit = isSelected && revealedTargetId != null && !isTarget;

      Color fill = const Color(0xFF15243A);
      Color border = AppColors.border;
      Color textColor = AppColors.textPrimary;

      if (isCorrectHit || isTarget) {
        fill = AppColors.phosphorGreen.withValues(alpha: 0.28);
        border = AppColors.phosphorGreen;
        textColor = AppColors.phosphorGreen;
      } else if (isWrongHit) {
        fill = AppColors.coral.withValues(alpha: 0.28);
        border = AppColors.coral;
        textColor = AppColors.coral;
      } else if (node.nx == 0) {
        border = AppColors.cyan.withValues(alpha: 0.62);
      } else if (node.nx < 0) {
        border = AppColors.teal.withValues(alpha: 0.42);
      } else {
        border = const Color(0xFF60A5FA).withValues(alpha: 0.42);
      }

      if (isTarget || isWrongHit) {
        final auraColor = isTarget ? AppColors.phosphorGreen : AppColors.coral;
        canvas.drawCircle(
          pos,
          nodeRadius + 6,
          Paint()
            ..color = auraColor.withValues(alpha: 0.26)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }

      canvas.drawCircle(pos, nodeRadius, Paint()..color = fill);
      canvas.drawCircle(
        pos,
        nodeRadius,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = (isTarget || isSelected) ? 2.3 : 1.35,
      );

      final shouldShowText = showLabels || isTarget || isSelected;
      if (shouldShowText) {
        _drawLabel(
          canvas,
          node.label,
          pos,
          textColor,
          nodeRadius * 0.56,
          bold: true,
        );
      } else {
        canvas.drawCircle(
          pos,
          3.4,
          Paint()..color = border.withValues(alpha: 0.85),
        );
      }
    }
  }

  void _drawAnatomicalEar(
    Canvas canvas,
    Offset center,
    double radius, {
    required bool isLeft,
    required Paint fill,
    required Paint stroke,
  }) {
    final sign = isLeft ? -1.0 : 1.0;
    final earX = center.dx + sign * (radius + 3);
    final earPath = Path()
      ..moveTo(earX, center.dy - radius * 0.16)
      ..cubicTo(
        earX + sign * 15,
        center.dy - radius * 0.20,
        earX + sign * 17,
        center.dy + radius * 0.18,
        earX,
        center.dy + radius * 0.16,
      )
      ..close();
    canvas.drawPath(earPath, fill);
    canvas.drawPath(earPath, stroke);
  }

  void _drawCorticalLobes(Canvas canvas, Offset center, double radius) {
    // Frontal (anterior) subtle teal glow
    canvas.drawCircle(
      Offset(center.dx, center.dy - radius * 0.48),
      radius * 0.55,
      Paint()..color = AppColors.teal.withValues(alpha: 0.06),
    );
    // Left & Right Temporal subtle cyan tint
    canvas.drawCircle(
      Offset(center.dx - radius * 0.68, center.dy + radius * 0.04),
      radius * 0.36,
      Paint()..color = AppColors.cyan.withValues(alpha: 0.06),
    );
    canvas.drawCircle(
      Offset(center.dx + radius * 0.68, center.dy + radius * 0.04),
      radius * 0.36,
      Paint()..color = AppColors.cyan.withValues(alpha: 0.06),
    );
    // Occipital (posterior) subtle phosphor green tint
    canvas.drawCircle(
      Offset(center.dx, center.dy + radius * 0.62),
      radius * 0.42,
      Paint()..color = AppColors.phosphorGreen.withValues(alpha: 0.06),
    );
  }

  void _drawTopomapField(
    Canvas canvas,
    Offset focus,
    double fieldRadius,
    Color color,
  ) {
    final rect = Rect.fromCircle(center: focus, radius: fieldRadius);
    // Smooth radial dipole heatmap
    canvas.drawCircle(
      focus,
      fieldRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.42),
            color.withValues(alpha: 0.18),
            color.withValues(alpha: 0.04),
            Colors.transparent,
          ],
          stops: const [0.0, 0.42, 0.76, 1.0],
        ).createShader(rect),
    );
    // Concentric MNE-style isopotential contour rings
    for (final factor in const [0.35, 0.62, 0.88]) {
      canvas.drawCircle(
        focus,
        fieldRadius * factor,
        Paint()
          ..color = color.withValues(alpha: 0.24 * (1.1 - factor))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset center,
    Color color,
    double fontSize, {
    bool bold = false,
    bool localized = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      textDirection: localized ? textDirection : TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    tp.paint(
      canvas,
      Offset(center.dx - tp.width / 2, center.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _TenTwentyHeadPainter oldDelegate) {
    return oldDelegate.showLabels != showLabels ||
        oldDelegate.selectedId != selectedId ||
        oldDelegate.revealedTargetId != revealedTargetId ||
        oldDelegate.textDirection != textDirection ||
        oldDelegate.nasionLabel != nasionLabel ||
        oldDelegate.inionLabel != inionLabel ||
        oldDelegate.leftLabel != leftLabel ||
        oldDelegate.rightLabel != rightLabel;
  }
}
