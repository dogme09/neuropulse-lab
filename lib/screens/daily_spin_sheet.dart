import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';

class _WheelSlice {
  final String label;
  final Color color;
  final int xp;
  final int coins;
  final int streakFreezes;
  final int xpBoosters;
  final int fiftyFiftyKits;
  final bool refillHearts;

  const _WheelSlice({
    required this.label,
    required this.color,
    this.xp = 0,
    this.coins = 0,
    this.streakFreezes = 0,
    this.xpBoosters = 0,
    this.fiftyFiftyKits = 0,
    this.refillHearts = false,
  });
}

/// High-engagement Daily Clinical Bonus Wheel (1 free spin + up to 3 opt-in
/// Rewarded Ad spins per day) — 100% Google AdMob & COPPA/GDPR/KVKK compliant.
class DailySpinSheet extends StatefulWidget {
  final GameState gameState;

  const DailySpinSheet({super.key, required this.gameState});

  static Future<void> open(BuildContext context, GameState gameState) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DailySpinSheet(gameState: gameState),
    );
  }

  @override
  State<DailySpinSheet> createState() => _DailySpinSheetState();
}

class _DailySpinSheetState extends State<DailySpinSheet>
    with SingleTickerProviderStateMixin {
  static const List<_WheelSlice> _slices = [
    _WheelSlice(label: '+50 NP', color: AppColors.gold, coins: 50),
    _WheelSlice(label: '+100 XP', color: AppColors.teal, xp: 100),
    _WheelSlice(
      label: '2× XP',
      color: AppColors.phosphorGreen,
      xpBoosters: 1,
      coins: 15,
    ),
    _WheelSlice(label: '2× 50:50', color: AppColors.amber, fiftyFiftyKits: 2),
    _WheelSlice(label: '+80 NP', color: AppColors.gold, coins: 80),
    _WheelSlice(
      label: 'FREEZE',
      color: AppColors.cyan,
      streakFreezes: 1,
      coins: 10,
    ),
    _WheelSlice(label: '+150 XP', color: AppColors.teal, xp: 150),
    _WheelSlice(
      label: '5♥ +30',
      color: AppColors.coral,
      refillHearts: true,
      coins: 30,
    ),
  ];

  late final AnimationController _controller;
  Animation<double>? _angleAnim;
  final Random _rng = Random();

  double _currentAngle = 0.0;
  bool _spinning = false;
  bool _loadingAd = false;
  _WheelSlice? _lastWon;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _spin({required bool viaAd}) async {
    if (_spinning || _loadingAd) return;
    if (viaAd) {
      if (widget.gameState.adSpinsRemainingToday <= 0) return;
      setState(() => _loadingAd = true);
      bool earned = false;
      try {
        earned = await AdService.instance.showRewardedAd(context);
      } finally {
        if (mounted) {
          setState(() => _loadingAd = false);
        } else {
          _loadingAd = false;
        }
      }
      if (!earned || !mounted) return;
    } else if (!widget.gameState.canFreeSpinToday) {
      return;
    }

    final targetIndex = _rng.nextInt(_slices.length);
    final won = _slices[targetIndex];
    // Commit the reward immediately after ad verification / slice pick so swiping
    // down the bottom sheet mid-spin can never forfeit an earned Rewarded Ad prize.
    final claimed = await widget.gameState.claimWheelReward(
      xp: won.xp,
      coins: won.coins,
      streakFreezes: won.streakFreezes,
      xpBoosters: won.xpBoosters,
      fiftyFiftyKits: won.fiftyFiftyKits,
      refillHearts: won.refillHearts,
      viaAd: viaAd,
    );
    if (!claimed || !mounted) return;

    final sliceAngle = (2 * pi) / _slices.length;
    // Pointer sits at top (-pi/2). Align targetIndex wedge center under top pointer.
    final desiredMod = (-pi / 2) - (targetIndex + 0.5) * sliceAngle;
    final currentMod = _currentAngle % (2 * pi);
    double delta = (desiredMod - currentMod) % (2 * pi);
    if (delta < 0) delta += 2 * pi;
    final targetAngle = _currentAngle + (4 * 2 * pi) + delta;

    SoundService.instance.playClick();
    if (widget.gameState.hapticsEnabled) HapticFeedback.lightImpact();

    setState(() {
      _spinning = true;
      _lastWon = null;
      _angleAnim = Tween<double>(begin: _currentAngle, end: targetAngle)
          .animate(CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ));
    });

    _controller.reset();
    try {
      await _controller.forward().orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;

    _currentAngle = targetAngle % (2 * pi);
    if (won.coins >= 50 || won.xp >= 150) {
      SoundService.instance.playVictory();
    } else {
      SoundService.instance.playCoin();
    }
    if (widget.gameState.hapticsEnabled) HapticFeedback.mediumImpact();

    if (mounted) {
      setState(() {
        _spinning = false;
        _lastWon = won;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.gameState,
      builder: (context, _) {
        final gs = widget.gameState;
        final freeReady = gs.canFreeSpinToday;
        final adLeft = gs.adSpinsRemainingToday;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.casino_rounded,
                          color: AppColors.gold, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.tr('spin_title'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.gold.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          '${gs.clinicalCoins} NP',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: AppColors.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      l10n.tr('spin_subtitle'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Animated 8-Wedge Clinical Bonus Wheel with Top Pointer
                  SizedBox(
                    width: 236,
                    height: 248,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: AnimatedBuilder(
                            animation: _controller,
                            builder: (_, _) {
                              final angle = _angleAnim?.value ?? _currentAngle;
                              return CustomPaint(
                                key: const Key('daily_spin_wheel_canvas'),
                                size: const Size(226, 226),
                                painter: _BonusWheelPainter(
                                  slices: _slices,
                                  rotationAngle: angle,
                                ),
                              );
                            },
                          ),
                        ),
                        const Positioned(
                          top: 0,
                          child: Icon(
                            Icons.arrow_drop_down_rounded,
                            size: 38,
                            color: AppColors.gold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (_lastWon != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      key: const Key('spin_won_banner'),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppColors.phosphorGreen.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.phosphorGreen.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.celebration_rounded,
                              size: 18, color: AppColors.phosphorGreen),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              l10n.tr(
                                  'spin_won_msg', {'prize': _lastWon!.label}),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.phosphorGreen,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Primary CTA: Free Daily Spin first, then Opt-In Rewarded Ad Spins (up to 3/day)
                  SizedBox(
                    width: double.infinity,
                    child: freeReady
                        ? ElevatedButton.icon(
                            key: const Key('spin_free_btn'),
                            onPressed: (_spinning || _loadingAd)
                                ? null
                                : () => _spin(viaAd: false),
                            icon: const Icon(Icons.auto_awesome_rounded,
                                size: 20),
                            label: Text(l10n.tr('spin_free_btn')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.teal,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              textStyle: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          )
                        : ElevatedButton.icon(
                            key: const Key('spin_ad_btn'),
                            onPressed: (_spinning || _loadingAd || adLeft <= 0)
                                ? null
                                : () => _spin(viaAd: true),
                            icon: Icon(
                              adLeft > 0
                                  ? Icons.play_circle_filled
                                  : Icons.check_circle_outline,
                              size: 20,
                            ),
                            label: Text(
                              adLeft > 0
                                  ? l10n.tr('spin_ad_btn', {'left': '$adLeft'})
                                  : l10n.tr('spin_all_done'),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.gold,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              textStyle: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BonusWheelPainter extends CustomPainter {
  final List<_WheelSlice> slices;
  final double rotationAngle;

  const _BonusWheelPainter({
    required this.slices,
    required this.rotationAngle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 4;
    final sweep = (2 * pi) / slices.length;

    // Outer metallic ring glow
    canvas.drawCircle(
      center,
      radius + 3,
      Paint()
        ..color = AppColors.gold.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    final rect = Rect.fromCircle(center: center, radius: radius);

    for (int i = 0; i < slices.length; i++) {
      final start = rotationAngle + i * sweep;
      final slice = slices[i];

      // Wedge fill
      canvas.drawArc(
        rect,
        start,
        sweep,
        true,
        Paint()
          ..color = slice.color.withValues(alpha: i.isEven ? 0.28 : 0.16)
          ..style = PaintingStyle.fill,
      );

      // Wedge border
      canvas.drawArc(
        rect,
        start,
        sweep,
        true,
        Paint()
          ..color = slice.color.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      // Label rotated along wedge bisector
      final mid = start + sweep / 2;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(mid);
      final tp = TextPainter(
        text: TextSpan(
          text: slice.label,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
            color: slice.color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(radius * 0.36, -tp.height / 2));
      canvas.restore();
    }

    // Center hub cap
    canvas.drawCircle(center, 20, Paint()..color = const Color(0xFF0A1424));
    canvas.drawCircle(
      center,
      20,
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    final hub = TextPainter(
      text: const TextSpan(
        text: 'NP',
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: AppColors.gold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    hub.paint(canvas, Offset(center.dx - hub.width / 2, center.dy - hub.height / 2));
  }

  @override
  bool shouldRepaint(covariant _BonusWheelPainter old) =>
      old.rotationAngle != rotationAngle;
}
