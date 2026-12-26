import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/neuro_waveform_canvas.dart';

/// Spaced-repetition Clinical Mistake Notebook & Focused Drill screen.
/// Automatically tracks missed clinical cases across all modes and clears each
/// case once the technician masters it.
class MistakeReviewScreen extends StatefulWidget {
  final GameState gameState;

  const MistakeReviewScreen({super.key, required this.gameState});

  @override
  State<MistakeReviewScreen> createState() => _MistakeReviewScreenState();
}

class _MistakeReviewScreenState extends State<MistakeReviewScreen> {
  bool _inDrill = false;
  List<ShuffledQuestion> _drillQuestions = [];
  int _drillIndex = 0;
  int? _selectedOption;
  bool _answered = false;
  int _clearedInSession = 0;

  void _startDrill() {
    final questions =
        ClinicalDataBank.buildQuestionsByIds(widget.gameState.mistakeQuestionIds);
    if (questions.isEmpty) return;
    SoundService.instance.playClick();
    setState(() {
      _drillQuestions = questions;
      _drillIndex = 0;
      _selectedOption = null;
      _answered = false;
      _clearedInSession = 0;
      _inDrill = true;
    });
  }

  Future<void> _pickOption(int idx) async {
    if (_answered) return;
    final current = _drillQuestions[_drillIndex];
    final isCorrect = idx == current.correctShuffledIndex;

    if (isCorrect) {
      SoundService.instance.playCorrect();
    } else {
      SoundService.instance.playWrong();
    }

    if (widget.gameState.hapticsEnabled) {
      isCorrect ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    }

    setState(() {
      _selectedOption = idx;
      _answered = true;
    });

    if (isCorrect) {
      _clearedInSession++;
      await widget.gameState.clearMissedQuestion(current.question.id);
      await widget.gameState.addBonusXp(25);
    }
  }

  void _nextDrillQuestion() {
    if (!_answered) return;
    if (_drillIndex + 1 < _drillQuestions.length) {
      SoundService.instance.playClick();
      setState(() {
        _drillIndex++;
        _selectedOption = null;
        _answered = false;
      });
    } else {
      final l10n = AppLocalizations.of(context);
      SoundService.instance.playVictory();
      setState(() => _inDrill = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.tr('mistakes_drill_done', {'count': '$_clearedInSession'}),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: widget.gameState,
      builder: (context, _) {
        if (_inDrill && _drillQuestions.isNotEmpty) {
          return _buildDrillView(l10n);
        }
        return _buildNotebookView(l10n);
      },
    );
  }

  Widget _buildNotebookView(AppLocalizations l10n) {
    final ids = widget.gameState.mistakeQuestionIds;
    final missedQuestions = ClinicalDataBank.allQuestions
        .where((q) => ids.contains(q.id))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tr('mistakes_title')),
      ),
      body: SafeArea(
        child: missedQuestions.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.phosphorGreen.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color:
                                AppColors.phosphorGreen.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Icon(
                            Icons.verified_rounded,
                            color: AppColors.phosphorGreen,
                            size: 34,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          l10n.tr('mistakes_empty_title'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.tr('mistakes_empty_desc'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.coral.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.auto_fix_high_rounded,
                                color: AppColors.coral),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.tr('mistakes_banner_title', {
                                  'count': '${missedQuestions.length}',
                                }),
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.tr('mistakes_banner_desc'),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _startDrill,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.coral,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(l10n.tr('mistakes_start_drill')),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...missedQuestions.map((q) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: AppColors.surface,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: Theme(
                          data: Theme.of(context)
                              .copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            leading: const Icon(Icons.bookmark_border_rounded,
                                color: AppColors.amber),
                            title: Text(
                              q.resolveText(l10n, q.promptKey),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: q.readoutTag != null
                                ? Text(
                                    q.readoutTag!,
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 11,
                                      color: AppColors.cyan,
                                    ),
                                  )
                                : null,
                            childrenPadding:
                                const EdgeInsets.fromLTRB(14, 0, 14, 14),
                            children: [
                              NeuroWaveformMonitor(
                                visual: q.visual,
                                height: 120,
                                readoutTag: q.readoutTag,
                              ),
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.phosphorGreen
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.phosphorGreen
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Text(
                                  '✓ ${q.resolveText(l10n, q.optionKeys[q.correctOptionIndex])}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.phosphorGreen,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                q.resolveText(l10n, q.explanationKey),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                  height: 1.42,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
      ),
    );
  }

  Widget _buildDrillView(AppLocalizations l10n) {
    final current = _drillQuestions[_drillIndex];
    final isCorrect =
        _answered && _selectedOption == current.correctShuffledIndex;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => setState(() => _inDrill = false),
        ),
        title: Text(l10n.tr('mistakes_drill_title')),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 14),
              child: Text(
                '${_drillIndex + 1}/${_drillQuestions.length}',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.coral,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: [
            NeuroWaveformMonitor(
              visual: current.question.visual,
              height: 168,
              readoutTag: current.question.readoutTag,
            ),
            const SizedBox(height: 14),
            Text(
              current.question.resolveText(l10n, current.question.promptKey),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                height: 1.38,
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(current.shuffledOptionKeys.length, (i) {
              final isSelected = _selectedOption == i;
              final isRight = i == current.correctShuffledIndex;
              Color border = AppColors.border;
              Color bg = AppColors.surface;
              if (_answered) {
                if (isRight) {
                  border = AppColors.phosphorGreen;
                  bg = AppColors.phosphorGreen.withValues(alpha: 0.14);
                } else if (isSelected) {
                  border = AppColors.coral;
                  bg = AppColors.coral.withValues(alpha: 0.14);
                }
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: InkWell(
                  onTap: _answered ? null : () => _pickOption(i),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: border, width: 1.25),
                    ),
                    child: Text(
                      current.question.resolveText(l10n, current.shuffledOptionKeys[i]),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              );
            }),
            if (_answered) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: (isCorrect ? AppColors.phosphorGreen : AppColors.coral)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isCorrect ? AppColors.phosphorGreen : AppColors.coral,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCorrect
                          ? l10n.tr('mistakes_cleared_case')
                          : l10n.tr('game_wrong'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: isCorrect
                            ? AppColors.phosphorGreen
                            : AppColors.coral,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      current.question.resolveText(l10n, current.question.explanationKey),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textPrimary,
                        height: 1.42,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _nextDrillQuestion,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    _drillIndex + 1 < _drillQuestions.length
                        ? l10n.tr('game_next_case')
                        : l10n.tr('game_finish_shift'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
