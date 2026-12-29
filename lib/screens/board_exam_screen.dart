import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../services/firebase_cloud_service.dart';
import '../services/sound_service.dart';
import '../state/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/neuro_waveform_canvas.dart';

enum _BoardExamPhase { setup, active, report }

/// Full-length timed ABRET R. EEG T. / ENF Board Mock Exam simulator.
/// Pulls balanced domain questions across EEG, EMG/NCS, PSG/Safety, and EP/IONM
/// from the 501+ catalog & procedural generator, hides answers until submission,
/// supports Flag-for-Review & question grid navigation, and generates a 4-domain
/// clinical score report & digital certificate on >=70% pass.
class BoardExamScreen extends StatefulWidget {
  final GameState gameState;

  /// Optional override for deterministic/fast widget tests (defaults to 30 or 50).
  final int? initialQuestionCount;

  const BoardExamScreen({
    super.key,
    required this.gameState,
    this.initialQuestionCount,
  });

  @override
  State<BoardExamScreen> createState() => _BoardExamScreenState();
}

class _BoardExamScreenState extends State<BoardExamScreen> {
  _BoardExamPhase _phase = _BoardExamPhase.setup;
  int _selectedCount = 30;
  List<ShuffledQuestion> _items = const [];
  final Map<int, int> _answers = {};
  final Set<int> _flagged = {};
  int _currentIndex = 0;
  int _secondsLeft = 25 * 60;
  Timer? _timer;

  // Report state
  int _finalCorrect = 0;
  int _finalPct = 0;
  bool _finalPassed = false;
  int _xpAwarded = 0;
  int _coinsAwarded = 0;
  Map<GameModuleId, ({int correct, int total})> _domainScores = const {};

  @override
  void initState() {
    super.initState();
    if (widget.initialQuestionCount != null) {
      _selectedCount = widget.initialQuestionCount!;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  List<ShuffledQuestion> _buildBalancedExam(int total) {
    final rng = Random();
    final modules = const [
      GameModuleId.eegLab,
      GameModuleId.emgNcs,
      GameModuleId.psgSafety,
      GameModuleId.epIonm,
    ];
    final basePerModule = total ~/ modules.length;
    var rem = total % modules.length;
    final combined = <ShuffledQuestion>[];
    for (final mod in modules) {
      final take = basePerModule + (rem > 0 ? 1 : 0);
      if (rem > 0) rem--;
      combined.addAll(
        ClinicalDataBank.buildShift(
          mod,
          count: take,
          rng: rng,
          includeDynamic: true,
        ),
      );
    }
    combined.shuffle(rng);
    return combined.take(total).toList();
  }

  void _startExam() {
    final count = _selectedCount;
    final minutes = count >= 50 ? 40 : (count >= 30 ? 25 : max(5, count));
    _items = _buildBalancedExam(count);
    _answers.clear();
    _flagged.clear();
    _currentIndex = 0;
    _secondsLeft = minutes * 60;

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        _finishExam();
      } else {
        setState(() => _secondsLeft--);
      }
    });

    SoundService.instance.playClick();
    setState(() => _phase = _BoardExamPhase.active);
  }

  Future<void> _confirmSubmit() async {
    final l10n = AppLocalizations.of(context);
    final unanswered = _items.length - _answers.length;
    final flaggedCount = _flagged.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(l10n.tr('board_submit_title')),
        content: Text(
          l10n.tr('board_submit_desc', {
            'answered': '${_answers.length}',
            'total': '${_items.length}',
            'unanswered': '$unanswered',
            'flagged': '$flaggedCount',
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.tr('settings_cancel')),
          ),
          ElevatedButton(
            key: const Key('board_exam_confirm_submit_btn'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.tr('board_submit_btn')),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await _finishExam();
    }
  }

  Future<void> _finishExam() async {
    _timer?.cancel();
    if (_phase == _BoardExamPhase.report) return;

    int correct = 0;
    final domainMap = <GameModuleId, ({int correct, int total})>{
      GameModuleId.eegLab: (correct: 0, total: 0),
      GameModuleId.emgNcs: (correct: 0, total: 0),
      GameModuleId.psgSafety: (correct: 0, total: 0),
      GameModuleId.epIonm: (correct: 0, total: 0),
    };

    for (int i = 0; i < _items.length; i++) {
      final item = _items[i];
      final chosen = _answers[i];
      final isRight = chosen != null && chosen == item.correctShuffledIndex;
      if (isRight) correct++;
      final mod = item.question.module;
      final prev = domainMap[mod] ?? (correct: 0, total: 0);
      domainMap[mod] = (
        correct: prev.correct + (isRight ? 1 : 0),
        total: prev.total + 1,
      );
    }

    final result = await widget.gameState.recordBoardExamResult(
      totalQuestions: _items.length,
      correctAnswers: correct,
      domainScores: domainMap,
    );

    if (result.passed) {
      SoundService.instance.playVictory();
    } else {
      SoundService.instance.playClick();
    }

    if (!mounted) return;
    setState(() {
      _finalCorrect = correct;
      _finalPct = result.accuracyPct;
      _finalPassed = result.passed;
      _xpAwarded = result.xpAwarded;
      _coinsAwarded = result.coinsAwarded;
      _domainScores = domainMap;
      _phase = _BoardExamPhase.report;
    });
  }

  void _openNavigatorSheet() {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.tr('board_nav_title'),
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  itemCount: _items.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.15,
                  ),
                  itemBuilder: (_, idx) {
                    final answered = _answers.containsKey(idx);
                    final flagged = _flagged.contains(idx);
                    final isCurrent = idx == _currentIndex;
                    final bg = isCurrent
                        ? AppColors.teal
                        : flagged
                            ? AppColors.amber.withValues(alpha: 0.25)
                            : answered
                                ? AppColors.cyan.withValues(alpha: 0.22)
                                : AppColors.bg;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        setState(() => _currentIndex = idx);
                        Navigator.of(ctx).pop();
                      },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: flagged
                                ? AppColors.amber
                                : isCurrent
                                    ? AppColors.teal
                                    : AppColors.border,
                          ),
                        ),
                        child: Text(
                          '${idx + 1}',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: isCurrent
                                ? AppColors.bg
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimer(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    switch (_phase) {
      case _BoardExamPhase.setup:
        return _buildSetup(l10n);
      case _BoardExamPhase.active:
        return _buildActiveExam(l10n);
      case _BoardExamPhase.report:
        return _buildReport(l10n);
    }
  }

  Widget _buildSetup(AppLocalizations l10n) {
    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('board_title'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.surface,
                    AppColors.cyan.withValues(alpha: 0.14),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.cyan.withValues(alpha: 0.55),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.assignment_turned_in_rounded,
                          color: AppColors.cyan, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.tr('board_subtitle'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.tr('board_rules_desc'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  if (widget.gameState.bestBoardExamPct > 0) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _InfoPill(
                          label: l10n.tr('board_best_score', {
                            'pct': '${widget.gameState.bestBoardExamPct}',
                          }),
                          color: AppColors.phosphorGreen,
                        ),
                        _InfoPill(
                          label: l10n.tr('board_passed_count', {
                            'n': '${widget.gameState.boardExamsPassed}',
                          }),
                          color: AppColors.gold,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.tr('board_format_label'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _ExamFormatCard(
                    key: const Key('board_format_30'),
                    title: l10n.tr('board_format_30_t'),
                    subtitle: l10n.tr('board_format_30_d'),
                    selected: _selectedCount == 30,
                    accent: AppColors.teal,
                    onTap: () => setState(() => _selectedCount = 30),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ExamFormatCard(
                    key: const Key('board_format_50'),
                    title: l10n.tr('board_format_50_t'),
                    subtitle: l10n.tr('board_format_50_d'),
                    selected: _selectedCount == 50,
                    accent: AppColors.gold,
                    onTap: () => setState(() => _selectedCount = 50),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              key: const Key('board_exam_start_btn'),
              onPressed: _startExam,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(l10n.tr('board_start_btn')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveExam(AppLocalizations l10n) {
    final item = _items[_currentIndex];
    final q = item.question;
    final chosenIdx = _answers[_currentIndex];
    final isFlagged = _flagged.contains(_currentIndex);
    final timerColor = _secondsLeft < 60
        ? AppColors.coral
        : _secondsLeft < 300
            ? AppColors.amber
            : AppColors.teal;

    return Scaffold(
      appBar: AppBar(
        title: Text('${_currentIndex + 1} / ${_items.length}'),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: timerColor.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: timerColor.withValues(alpha: 0.6)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timer_outlined, size: 15, color: timerColor),
                const SizedBox(width: 4),
                Text(
                  _formatTimer(_secondsLeft),
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    color: timerColor,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('board_exam_flag_btn'),
            tooltip: l10n.tr('board_flag_tooltip'),
            onPressed: () {
              setState(() {
                if (isFlagged) {
                  _flagged.remove(_currentIndex);
                } else {
                  _flagged.add(_currentIndex);
                }
              });
            },
            icon: Icon(
              isFlagged ? Icons.flag_rounded : Icons.outlined_flag_rounded,
              color: isFlagged ? AppColors.amber : AppColors.textSecondary,
            ),
          ),
          IconButton(
            tooltip: l10n.tr('board_nav_title'),
            onPressed: _openNavigatorSheet,
            icon: const Icon(Icons.grid_view_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: _answers.length / max(1, _items.length),
              backgroundColor: AppColors.surface,
              color: AppColors.cyan,
              minHeight: 4,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                children: [
                  Row(
                    children: [
                      _InfoPill(
                        label: q.module.storageKey.toUpperCase(),
                        color: AppColors.cyan,
                      ),
                      const SizedBox(width: 8),
                      if (isFlagged)
                        _InfoPill(
                          label: l10n.tr('board_flagged_badge'),
                          color: AppColors.amber,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  NeuroWaveformMonitor(
                    visual: q.visual,
                    height: 124,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    q.resolveText(l10n, q.promptKey),
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (int i = 0; i < item.shuffledOptionKeys.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        key: Key('board_opt_$i'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          SoundService.instance.playClick();
                          setState(() => _answers[_currentIndex] = i);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            color: chosenIdx == i
                                ? AppColors.cyan.withValues(alpha: 0.16)
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: chosenIdx == i
                                  ? AppColors.cyan
                                  : AppColors.border,
                              width: chosenIdx == i ? 1.8 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: chosenIdx == i
                                      ? AppColors.cyan
                                      : AppColors.bg,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  String.fromCharCode(65 + i),
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: chosenIdx == i
                                        ? AppColors.bg
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  q.resolveText(
                                    l10n,
                                    item.shuffledOptionKeys[i],
                                  ),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  OutlinedButton(
                    onPressed: _currentIndex > 0
                        ? () => setState(() => _currentIndex--)
                        : null,
                    child: const Icon(Icons.chevron_left_rounded),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      key: const Key('board_exam_submit_btn'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _currentIndex == _items.length - 1
                            ? AppColors.phosphorGreen
                            : AppColors.cyan,
                        foregroundColor: AppColors.bg,
                      ),
                      onPressed: _confirmSubmit,
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: Text(l10n.tr('board_submit_btn')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _currentIndex < _items.length - 1
                        ? () => setState(() => _currentIndex++)
                        : null,
                    child: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReport(AppLocalizations l10n) {
    final accent = _finalPassed ? AppColors.phosphorGreen : AppColors.amber;
    final techName = widget.gameState.hasCustomNickname
        ? widget.gameState.customNickname
        : FirebaseCloudService.instance.technicianDisplayName;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tr('board_report_title'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            // Digital Certificate / Official Score Card
            Container(
              key: const Key('board_exam_certificate_card'),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.surface,
                    accent.withValues(alpha: 0.16),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: accent, width: 1.6),
              ),
              child: Column(
                children: [
                  Icon(
                    _finalPassed
                        ? Icons.workspace_premium_rounded
                        : Icons.fact_check_rounded,
                    color: accent,
                    size: 46,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _finalPassed
                        ? l10n.tr('board_pass_banner')
                        : l10n.tr('board_fail_banner'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$techName • NeuroPulse Lab — Kuralgames',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '$_finalPct%',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
                  ),
                  Text(
                    '$_finalCorrect / ${_items.length}  •  +$_xpAwarded XP  •  +$_coinsAwarded NP',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.5,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 4-Domain Score Breakdown
            Text(
              l10n.tr('board_domain_breakdown'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            for (final entry in _domainScores.entries)
              if (entry.value.total > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _DomainScoreBar(
                    label: l10n.tr(_domainTitleKey(entry.key)),
                    correct: entry.value.correct,
                    total: entry.value.total,
                  ),
                ),

            const SizedBox(height: 16),
            Text(
              l10n.tr('review_section_title'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < _items.length; i++)
              Builder(
                builder: (context) {
                  final item = _items[i];
                  final q = item.question;
                  final chosen = _answers[i];
                  final isRight =
                      chosen != null && chosen == item.correctShuffledIndex;
                  final color =
                      isRight ? AppColors.phosphorGreen : AppColors.coral;
                  final chosenText = chosen == null
                      ? '—'
                      : q.resolveText(l10n, item.shuffledOptionKeys[chosen]);
                  final correctText = q.resolveText(
                    l10n,
                    item.shuffledOptionKeys[item.correctShuffledIndex],
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: AppColors.surface,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: color.withValues(alpha: 0.45)),
                      ),
                      child: Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          leading: Icon(
                            isRight ? Icons.check_circle : Icons.cancel,
                            color: color,
                            size: 20,
                          ),
                          title: Text(
                            '${i + 1}. ${q.resolveText(l10n, q.promptKey)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          childrenPadding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${l10n.tr('review_your_answer')}: $chosenText',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: color,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (!isRight)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '${l10n.tr('review_correct_answer')}: $correctText',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.phosphorGreen,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                q.resolveText(l10n, q.explanationKey),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 14),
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
                    onPressed: () =>
                        setState(() => _phase = _BoardExamPhase.setup),
                    child: Text(l10n.tr('summary_play_again')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _domainTitleKey(GameModuleId mod) {
    switch (mod) {
      case GameModuleId.eegLab:
        return 'mod_eeg_title';
      case GameModuleId.emgNcs:
        return 'mod_emg_title';
      case GameModuleId.psgSafety:
        return 'mod_psg_title';
      case GameModuleId.epIonm:
        return 'mod_ep_title';
      default:
        return 'mod_exam_title';
    }
  }
}

class _ExamFormatCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  const _ExamFormatCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.16) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? accent : AppColors.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
                color: selected ? accent : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DomainScoreBar extends StatelessWidget {
  final String label;
  final int correct;
  final int total;

  const _DomainScoreBar({
    required this.label,
    required this.correct,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : ((correct / total) * 100).round();
    final color = pct >= 70 ? AppColors.phosphorGreen : AppColors.amber;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$correct/$total ($pct%)',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct / 100.0,
              minHeight: 7,
              backgroundColor: AppColors.bg,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String label;
  final Color color;

  const _InfoPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.5)),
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
