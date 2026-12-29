import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner_slot.dart';
import 'clinical_quiz_screen.dart';
import 'ten_twenty_game_screen.dart';

class ShiftReviewItem {
  final String title;
  final String userAnswer;
  final String correctAnswer;
  final String explanation;
  final bool isCorrect;

  const ShiftReviewItem({
    required this.title,
    required this.userAnswer,
    required this.correctAnswer,
    required this.explanation,
    required this.isCorrect,
  });
}

class ShiftSummaryScreen extends StatefulWidget {
  final GameState gameState;
  final GameModuleId module;
  final int totalQuestions;
  final int correctAnswers;
  final int earnedXp;
  final int bestStreak;
  final List<ShiftReviewItem> reviewItems;
  final WidgetBuilder? replayBuilder;
  final bool requiresHearts;

  const ShiftSummaryScreen({
    super.key,
    required this.gameState,
    required this.module,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.earnedXp,
    required this.bestStreak,
    this.reviewItems = const [],
    this.replayBuilder,
    this.requiresHearts = true,
  });

  @override
  State<ShiftSummaryScreen> createState() => _ShiftSummaryScreenState();
}

class _ShiftSummaryScreenState extends State<ShiftSummaryScreen> {
  bool _doubleXpClaimed = false;
  late int _displayedXp;

  @override
  void initState() {
    super.initState();
    _displayedXp = widget.earnedXp;
    SoundService.instance.playVictory();
  }

  double get _accuracyPct => widget.totalQuestions == 0
      ? 0
      : (widget.correctAnswers / widget.totalQuestions) * 100;

  String get _grade {
    if (_accuracyPct >= 95) return 'A+';
    if (_accuracyPct >= 85) return 'A';
    if (_accuracyPct >= 70) return 'B';
    return 'C';
  }

  Color get _gradeColor {
    if (_accuracyPct >= 85) return AppColors.phosphorGreen;
    if (_accuracyPct >= 70) return AppColors.cyan;
    return AppColors.amber;
  }

  bool _busy = false;

  Future<void> _watchAdForDoubleXp() async {
    if (_doubleXpClaimed || _busy || widget.earnedXp <= 0) return;
    setState(() => _busy = true);
    try {
      final rewarded = await AdService.instance.showRewardedAd(context);
      if (rewarded && mounted) {
        await widget.gameState.addBonusXp(widget.earnedXp);
        if (mounted) {
          SoundService.instance.playCoin();
          setState(() {
            _doubleXpClaimed = true;
            _displayedXp = widget.earnedXp * 2;
          });
        }
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      } else {
        _busy = false;
      }
    }
  }

  Future<void> _playAgain() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (widget.requiresHearts &&
          !widget.gameState.hasUnlimitedHearts &&
          widget.gameState.hearts == 0) {
        final refilled = await AdService.instance.showRewardedAd(context);
        if (!refilled || !mounted) return;
        await widget.gameState.refillHearts();
        if (!mounted) return;
      }
      final builder = widget.replayBuilder ??
          (_) => widget.module == GameModuleId.tenTwenty
              ? TenTwentyGameScreen(gameState: widget.gameState)
              : ClinicalQuizScreen(
                  gameState: widget.gameState,
                  module: widget.module,
                );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: builder),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      } else {
        _busy = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: AdBannerSlot()),
      appBar: AppBar(
        title: Text(l10n.tr('summary_title')),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Grade Circle Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: _gradeColor.withValues(alpha: 0.6),
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _gradeColor.withValues(alpha: 0.14),
                      border: Border.all(color: _gradeColor, width: 3),
                    ),
                    child: Text(
                      _grade,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: _gradeColor,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.tr('summary_xp_gained', {'xp': '$_displayedXp'}),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.teal,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.tr('summary_correct_count', {
                      'correct': '${widget.correctAnswers}',
                      'total': '${widget.totalQuestions}',
                    }),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _StatBox(
                          label: l10n.tr('summary_accuracy'),
                          value: '${_accuracyPct.round()}%',
                          color: AppColors.cyan,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatBox(
                          label: l10n.tr('summary_best_combo'),
                          value: '${widget.bestStreak}',
                          color: AppColors.amber,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Opt-in Rewarded Ad for 2x XP
            if (widget.earnedXp > 0)
              Material(
                color: AppColors.surfaceElevated,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: _doubleXpClaimed
                        ? AppColors.phosphorGreen
                        : AppColors.amber.withValues(alpha: 0.65),
                  ),
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Icon(
                    _doubleXpClaimed
                        ? Icons.verified
                        : Icons.play_circle_filled,
                    color: _doubleXpClaimed
                        ? AppColors.phosphorGreen
                        : AppColors.amber,
                    size: 32,
                  ),
                  title: Text(
                    _doubleXpClaimed
                        ? l10n.tr('summary_double_xp_claimed')
                        : l10n.tr('summary_double_xp',
                            {'bonus': '${widget.earnedXp}'}),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: _doubleXpClaimed
                          ? AppColors.phosphorGreen
                          : AppColors.textPrimary,
                    ),
                  ),
                  onTap:
                      (_doubleXpClaimed || _busy) ? null : _watchAdForDoubleXp,
                ),
              ),
            if (widget.gameState.shouldPromptAppReview) ...[
              const SizedBox(height: 14),
              Container(
                key: const Key('smart_review_prompt_card'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.65),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            color: AppColors.gold, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.tr('review_prompt_title'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.tr('review_prompt_desc'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              await widget.gameState.markReviewPromptHandled();
                              if (mounted) setState(() {});
                            },
                            child: Text(l10n.tr('review_prompt_later')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            key: const Key('smart_review_rate_btn'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.gold,
                              foregroundColor: AppColors.bg,
                            ),
                            onPressed: () async {
                              await widget.gameState.markReviewPromptHandled();
                              if (!context.mounted) return;
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(l10n.tr('review_prompt_thanks')),
                                ),
                              );
                            },
                            icon: const Icon(Icons.thumb_up_alt_rounded,
                                size: 16),
                            label: Text(l10n.tr('review_prompt_cta')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (widget.reviewItems.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                l10n.tr('review_section_title'),
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ...widget.reviewItems.map((item) {
                final accent =
                    item.isCorrect ? AppColors.phosphorGreen : AppColors.coral;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: AppColors.surface,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: accent.withValues(alpha: 0.45)),
                    ),
                    child: Theme(
                      data: Theme.of(context)
                          .copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        leading: Icon(
                          item.isCorrect ? Icons.check_circle : Icons.cancel,
                          color: accent,
                          size: 20,
                        ),
                        title: Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        childrenPadding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!item.isCorrect)
                                  Text(
                                    l10n.tr('review_your_answer',
                                        {'ans': item.userAnswer}),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.coral,
                                    ),
                                  ),
                                Text(
                                  l10n.tr('review_correct_answer',
                                      {'ans': item.correctAnswer}),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.phosphorGreen,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.explanation,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _busy ? null : _playAgain,
                icon: const Icon(Icons.replay_rounded),
                label: Text(l10n.tr('summary_play_again')),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                child: Text(l10n.tr('summary_back_home')),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Text(
                l10n.tr('developed_by'),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
