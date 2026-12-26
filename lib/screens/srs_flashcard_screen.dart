import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner_slot.dart';
import '../widgets/neuro_waveform_canvas.dart';

/// Anki / Open-Spaced-Repetition (FSRS) inspired clinical active-recall
/// flashcard deck covering all 61 electroneurophysiology cases with live
/// phosphor waveform monitors and real FSRS Stability/Difficulty scheduling.
class SrsFlashcardScreen extends StatefulWidget {
  final GameState gameState;

  const SrsFlashcardScreen({super.key, required this.gameState});

  @override
  State<SrsFlashcardScreen> createState() => _SrsFlashcardScreenState();
}

class _SrsFlashcardScreenState extends State<SrsFlashcardScreen> {
  late List<ClinicalQuestion> _queue;
  int _completedCount = 0;
  int _sessionXp = 0;
  int _sessionCoins = 0;
  int _againRequeues = 0;
  bool _revealed = false;
  bool _finished = false;
  bool _isRating = false;
  bool _doubledReward = false;
  bool _loadingAd = false;

  @override
  void initState() {
    super.initState();
    _loadDeck();
  }

  void _loadDeck() {
    _queue = widget.gameState.buildDueSrsDeck(limit: 12);
    _completedCount = 0;
    _sessionXp = 0;
    _sessionCoins = 0;
    _againRequeues = 0;
    _revealed = false;
    _finished = _queue.isEmpty;
    _isRating = false;
    _doubledReward = false;
    _loadingAd = false;
  }

  ClinicalQuestion get _current => _queue.first;

  String _moduleShortKey(GameModuleId module) {
    switch (module) {
      case GameModuleId.eegLab:
        return 'mod_eeg_short';
      case GameModuleId.emgNcs:
        return 'mod_emg_short';
      case GameModuleId.psgSafety:
        return 'mod_psg_short';
      case GameModuleId.epIonm:
        return 'mod_ep_short';
      case GameModuleId.tenTwenty:
        return 'mod_ten_twenty_short';
      default:
        return 'mod_eeg_short';
    }
  }

  String _formatInterval(AppLocalizations l10n, int days) {
    if (days <= 0) return l10n.tr('srs_interval_min');
    return l10n.tr('srs_interval_days', {'d': '$days'});
  }

  void _reveal() {
    if (_revealed) return;
    SoundService.instance.playClick();
    if (widget.gameState.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    setState(() => _revealed = true);
  }

  Future<void> _doubleDeckRewards() async {
    if (_doubledReward || _loadingAd || (_sessionXp <= 0 && _sessionCoins <= 0)) {
      return;
    }
    final xpBonus = _sessionXp;
    final coinBonus = _sessionCoins;
    setState(() => _loadingAd = true);
    try {
      final earned = await AdService.instance.showRewardedAd(context);
      if (earned && mounted && _finished) {
        await widget.gameState.addBonusXp(xpBonus);
        await widget.gameState.addBonusCoins(coinBonus);
        if (mounted && _finished) {
          SoundService.instance.playCoin();
          setState(() => _doubledReward = true);
        }
      }
    } finally {
      if (mounted) {
        setState(() => _loadingAd = false);
      } else {
        _loadingAd = false;
      }
    }
  }

  Future<void> _rate(SrsRating rating) async {
    if (_isRating || _finished || _queue.isEmpty) return;
    _isRating = true;
    final card = _current;
    bool finishedNow = false;
    try {
      await widget.gameState.recordSrsReview(cardId: card.id, rating: rating);

      switch (rating) {
        case SrsRating.again:
          SoundService.instance.playWrong();
          if (widget.gameState.hapticsEnabled) HapticFeedback.heavyImpact();
          break;
        case SrsRating.hard:
          SoundService.instance.playClick();
          if (widget.gameState.hapticsEnabled) HapticFeedback.lightImpact();
          break;
        case SrsRating.good:
          SoundService.instance.playCorrect();
          if (widget.gameState.hapticsEnabled) HapticFeedback.lightImpact();
          break;
        case SrsRating.easy:
          SoundService.instance.playCorrect(fever: true);
          if (widget.gameState.hapticsEnabled) HapticFeedback.mediumImpact();
          break;
      }

      if (!mounted) return;
      setState(() {
        if (_queue.isNotEmpty) {
          _queue.removeAt(0);
        }
        if (rating == SrsRating.again) {
          // Anki-style in-session relearning step: re-insert card back into queue
          _againRequeues++;
          final insertIdx = _queue.length >= 2 ? 2 : _queue.length;
          _queue.insert(insertIdx, card);
        } else {
          _completedCount++;
          _sessionXp += 15;
          _sessionCoins += 5;
        }
        _revealed = false;
        if (_queue.isEmpty) {
          _finished = true;
          finishedNow = true;
          SoundService.instance.playVictory();
        }
      });

      if (finishedNow && mounted) {
        await AdService.instance.showInterstitialIfEligible();
      }
    } finally {
      _isRating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('srs_title')),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.cyan.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cyan.withValues(alpha: 0.45)),
            ),
            child: Center(
              child: Text(
                'FSRS • ${_finished ? _completedCount : _queue.length}',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.cyan,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _finished ? _buildSummary(l10n) : _buildCardView(l10n),
      bottomNavigationBar: const SafeArea(top: false, child: AdBannerSlot()),
    );
  }

  Widget _buildCardView(AppLocalizations l10n) {
    final q = _current;
    final cardState = widget.gameState.srsStateFor(q.id);
    final total = _completedCount + _queue.length;
    final progress = total == 0 ? 0.0 : (_completedCount / total).clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        // Top FSRS Telemetry Strip (Anki / Open Spaced Repetition style)
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: AppColors.surface,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.teal),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '$_completedCount / $total',
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _MetaChip(
              label: l10n.tr(_moduleShortKey(q.module)),
              color: AppColors.teal,
            ),
            _MetaChip(
              label: cardState.isNew
                  ? l10n.tr('srs_state_new')
                  : 'S: ${l10n.tr('srs_interval_days', {'d': cardState.stability.toStringAsFixed(1)})} • D: ${cardState.difficulty.toStringAsFixed(1)}',
              color: cardState.isNew ? AppColors.cyan : AppColors.amber,
            ),
            _MetaChip(
              label: l10n.tr('srs_mastered_chip', {
                'n': '${widget.gameState.srsMasteredCount}',
              }),
              color: AppColors.phosphorGreen,
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Flashcard Front (Waveform + Clinical Cue)
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _revealed
                  ? AppColors.teal.withValues(alpha: 0.65)
                  : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.style_rounded,
                      size: 16, color: AppColors.cyan),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.tr('srs_front_label'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.cyan,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              NeuroWaveformMonitor(
                key: ValueKey('srs_wave_${q.id}'),
                visual: q.visual,
                height: 175,
              ),
              const SizedBox(height: 12),
              Text(
                q.resolveText(l10n, q.promptKey),
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (!_revealed)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: const Key('srs_reveal_btn'),
              onPressed: _reveal,
              icon: const Icon(Icons.visibility_rounded, size: 20),
              label: Text(l10n.tr('srs_reveal_btn')),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          )
        else ...[
          // Flashcard Back (Confirmed Diagnosis + Clinical Pearl)
          Container(
            key: const Key('srs_answer_panel'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.phosphorGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.phosphorGreen.withValues(alpha: 0.55),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.verified_rounded,
                        size: 18, color: AppColors.phosphorGreen),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l10n.tr('srs_back_label'),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.phosphorGreen,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  q.resolveText(l10n, q.optionKeys[q.correctOptionIndex]),
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  q.resolveText(l10n, q.explanationKey),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.42,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          Text(
            l10n.tr('srs_rate_prompt'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),

          // Anki / FSRS 4-Button Self-Rating Row
          Row(
            children: [
              Expanded(
                child: _SrsRatingButton(
                  key: const Key('srs_rate_again'),
                  label: l10n.tr('srs_btn_again'),
                  interval: _formatInterval(
                    l10n,
                    cardState.previewIntervalDays(SrsRating.again),
                  ),
                  color: AppColors.coral,
                  onTap: () => _rate(SrsRating.again),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _SrsRatingButton(
                  key: const Key('srs_rate_hard'),
                  label: l10n.tr('srs_btn_hard'),
                  interval: _formatInterval(
                    l10n,
                    cardState.previewIntervalDays(SrsRating.hard),
                  ),
                  color: AppColors.amber,
                  onTap: () => _rate(SrsRating.hard),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _SrsRatingButton(
                  key: const Key('srs_rate_good'),
                  label: l10n.tr('srs_btn_good'),
                  interval: _formatInterval(
                    l10n,
                    cardState.previewIntervalDays(SrsRating.good),
                  ),
                  color: AppColors.teal,
                  onTap: () => _rate(SrsRating.good),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _SrsRatingButton(
                  key: const Key('srs_rate_easy'),
                  label: l10n.tr('srs_btn_easy'),
                  interval: _formatInterval(
                    l10n,
                    cardState.previewIntervalDays(SrsRating.easy),
                  ),
                  color: AppColors.phosphorGreen,
                  onTap: () => _rate(SrsRating.easy),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSummary(AppLocalizations l10n) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.teal.withValues(alpha: 0.5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.psychology_rounded,
                  size: 54, color: AppColors.teal),
              const SizedBox(height: 12),
              Text(
                l10n.tr('srs_done_title'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.tr('srs_done_desc', {
                  'count': '$_completedCount',
                  'requeues': '$_againRequeues',
                }),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _MetaChip(
                    label: '+${_doubledReward ? _sessionXp * 2 : _sessionXp} XP',
                    color: AppColors.teal,
                  ),
                  _MetaChip(
                    label:
                        '+${_doubledReward ? _sessionCoins * 2 : _sessionCoins} NP',
                    color: AppColors.gold,
                  ),
                  _MetaChip(
                    label: l10n.tr('srs_mastered_chip', {
                      'n': '${widget.gameState.srsMasteredCount}',
                    }),
                    color: AppColors.phosphorGreen,
                  ),
                ],
              ),
              if (!_doubledReward && _sessionXp > 0) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('srs_double_reward_btn'),
                    onPressed: _loadingAd ? null : _doubleDeckRewards,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.gold,
                      side: const BorderSide(color: AppColors.gold),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    icon: const Icon(Icons.play_circle_fill, size: 18),
                    label: Text(l10n.tr('srs_double_ad_btn')),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.tr('summary_back_home')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _loadingAd
                          ? null
                          : () {
                              SoundService.instance.playClick();
                              setState(_loadDeck);
                            },
                      child: Text(l10n.tr('srs_next_deck')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String label;
  final Color color;

  const _MetaChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _SrsRatingButton extends StatelessWidget {
  final String label;
  final String interval;
  final Color color;
  final VoidCallback onTap;

  const _SrsRatingButton({
    super.key,
    required this.label,
    required this.interval,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: color.withValues(alpha: 0.6)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                interval,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
