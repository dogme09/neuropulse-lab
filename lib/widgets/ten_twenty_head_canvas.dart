import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../theme/app_theme.dart';

/// Interactive International 10-20 Scalp Electrode Diagram with hit-testing.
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
        final mapSize = side.clamp(240.0, 360.0);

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

  _TenTwentyHeadPainter({
    required this.electrodes,
    required this.showLabels,
    required this.selectedId,
    required this.revealedTargetId,
    required this.nasionLabel,
    required this.inionLabel,
    required this.leftLabel,
    required this.rightLabel,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.36;

    // Ears (A1 / A2 landmarks)
    final earPaint = Paint()
      ..color = AppColors.surfaceElevated
      ..style = PaintingStyle.fill;
    final earStroke = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final leftEar = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx - radius - 8, center.dy),
        width: 16,
        height: radius * 0.34,
      ),
      const Radius.circular(8),
    );
    final rightEar = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx + radius + 8, center.dy),
        width: 16,
        height: radius * 0.34,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(leftEar, earPaint);
    canvas.drawRRect(leftEar, earStroke);
    canvas.drawRRect(rightEar, earPaint);
    canvas.drawRRect(rightEar, earStroke);

    // Nose (Nasion pointer at top)
    final nosePath = Path()
      ..moveTo(center.dx - 15, center.dy - radius + 3)
      ..lineTo(center.dx, center.dy - radius - 18)
      ..lineTo(center.dx + 15, center.dy - radius + 3)
      ..close();
    canvas.drawPath(nosePath, earPaint);
    canvas.drawPath(nosePath, earStroke);

    // Head circle background
    final headPaint = Paint()
      ..color = const Color(0xFF0E1A2B)
      ..style = PaintingStyle.fill;
    final headBorder = Paint()
      ..color = AppColors.teal.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius, headPaint);
    canvas.drawCircle(center, radius, headBorder);

    // 10-20 Anatomical measurement guide lines
    final guidePaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Midline sagittal (Nasion - Inion) & Coronal (A1 - A2)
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
    // Concentric 20% inner reference ring
    canvas.drawCircle(center, radius * 0.43, guidePaint);
    canvas.drawCircle(center, radius * 0.84, guidePaint..color = AppColors.border.withValues(alpha: 0.35));

    // Landmark annotations
    _drawLabel(
      canvas,
      nasionLabel,
      Offset(center.dx, center.dy - radius - 29),
      AppColors.cyan,
      9.5,
    );
    _drawLabel(
      canvas,
      inionLabel,
      Offset(center.dx, center.dy + radius + 16),
      AppColors.textSecondary,
      9.5,
    );
    _drawLabel(
      canvas,
      leftLabel,
      Offset(center.dx - radius - 22, center.dy - radius * 0.28),
      AppColors.textSecondary,
      9.0,
    );
    _drawLabel(
      canvas,
      rightLabel,
      Offset(center.dx + radius + 22, center.dy - radius * 0.28),
      AppColors.textSecondary,
      9.0,
    );

    // Draw electrodes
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

      Color fill = AppColors.surfaceElevated;
      Color border = AppColors.border;
      Color textColor = AppColors.textPrimary;

      if (isCorrectHit || isTarget) {
        fill = AppColors.phosphorGreen.withValues(alpha: 0.25);
        border = AppColors.phosphorGreen;
        textColor = AppColors.phosphorGreen;
      } else if (isWrongHit) {
        fill = AppColors.coral.withValues(alpha: 0.25);
        border = AppColors.coral;
        textColor = AppColors.coral;
      } else if (node.nx == 0) {
        border = AppColors.cyan.withValues(alpha: 0.55);
      }

      if (isTarget) {
        canvas.drawCircle(
          pos,
          nodeRadius + 5,
          Paint()
            ..color = AppColors.phosphorGreen.withValues(alpha: 0.22)
            ..style = PaintingStyle.fill,
        );
      }

      canvas.drawCircle(pos, nodeRadius, Paint()..color = fill);
      canvas.drawCircle(
        pos,
        nodeRadius,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = (isTarget || isSelected) ? 2.2 : 1.3,
      );

      final shouldShowText = showLabels || isTarget || isSelected;
      if (shouldShowText) {
        _drawLabel(
          canvas,
          node.label,
          pos,
          textColor,
          nodeRadius * 0.58,
          bold: true,
        );
      } else {
        canvas.drawCircle(
          pos,
          3.2,
          Paint()..color = AppColors.textMuted,
        );
      }
    }
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset center,
    Color color,
    double fontSize, {
    bool bold = false,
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
      textDirection: TextDirection.ltr,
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
        oldDelegate.revealedTargetId != revealedTargetId;
  }
}
