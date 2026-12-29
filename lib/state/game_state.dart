import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';
import '../models/clinical_models.dart';
import '../models/training_curriculum.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/neuro_waveform_canvas.dart';

/// Anki / FSRS-inspired recall rating scale for clinical active-recall flashcards.
enum SrsRating { again, hard, good, easy }

/// Persisted FSRS-style memory state (Stability, Difficulty, Reps, Lapses, Due)
/// for a single electroneurophysiology flashcard.
class SrsCardState {
  final String cardId;
  final double stability; // days
  final double difficulty; // 1.0 (easiest) .. 10.0 (hardest)
  final int reps;
  final int lapses;
  final int dueEpochMs;

  const SrsCardState({
    required this.cardId,
    this.stability = 0.0,
    this.difficulty = 5.0,
    this.reps = 0,
    this.lapses = 0,
    this.dueEpochMs = 0,
  });

  bool isDue(DateTime now) => dueEpochMs <= now.millisecondsSinceEpoch;
  bool get isNew => reps == 0 && lapses == 0 && dueEpochMs == 0;
  bool get isMastered => reps >= 1 && stability >= 7.0;

  /// Computes next interval in days (`0` means immediate 1-minute relearning step).
  int previewIntervalDays(SrsRating rating) {
    switch (rating) {
      case SrsRating.again:
        return 0;
      case SrsRating.hard:
        if (reps == 0) return 1;
        return max(stability.ceil() + 1, (stability * 1.2).round())
            .clamp(1, 180);
      case SrsRating.good:
        if (reps == 0) return 3;
        final factor = (2.6 - difficulty * 0.1).clamp(1.3, 2.5);
        return max(3, (stability * factor).round()).clamp(1, 365);
      case SrsRating.easy:
        if (reps == 0) return 7;
        final factor = (3.4 - difficulty * 0.1).clamp(1.8, 3.2);
        return max(7, (stability * factor).round()).clamp(1, 365);
    }
  }

  SrsCardState schedule(SrsRating rating, {DateTime? now}) {
    final ts = now ?? DateTime.now();
    final nextDays = previewIntervalDays(rating);
    switch (rating) {
      case SrsRating.again:
        return SrsCardState(
          cardId: cardId,
          stability: max(0.5, stability * 0.4),
          difficulty: (difficulty + 1.1).clamp(1.0, 10.0),
          reps: 0,
          lapses: lapses + 1,
          dueEpochMs: ts.add(const Duration(minutes: 1)).millisecondsSinceEpoch,
        );
      case SrsRating.hard:
        return SrsCardState(
          cardId: cardId,
          stability: nextDays.toDouble(),
          difficulty: (difficulty + 0.45).clamp(1.0, 10.0),
          reps: reps + 1,
          lapses: lapses,
          dueEpochMs: ts.add(Duration(days: nextDays)).millisecondsSinceEpoch,
        );
      case SrsRating.good:
        return SrsCardState(
          cardId: cardId,
          stability: nextDays.toDouble(),
          difficulty: (difficulty - 0.15).clamp(1.0, 10.0),
          reps: reps + 1,
          lapses: lapses,
          dueEpochMs: ts.add(Duration(days: nextDays)).millisecondsSinceEpoch,
        );
      case SrsRating.easy:
        return SrsCardState(
          cardId: cardId,
          stability: nextDays.toDouble(),
          difficulty: (difficulty - 0.6).clamp(1.0, 10.0),
          reps: reps + 1,
          lapses: lapses,
          dueEpochMs: ts.add(Duration(days: nextDays)).millisecondsSinceEpoch,
        );
    }
  }

  Map<String, dynamic> toJson() => {
        's': stability,
        'd': difficulty,
        'r': reps,
        'l': lapses,
        'due': dueEpochMs,
      };

  static SrsCardState fromJson(String cardId, Map<String, dynamic> raw) {
    return SrsCardState(
      cardId: cardId,
      stability: (raw['s'] as num?)?.toDouble() ?? 0.0,
      difficulty: (raw['d'] as num?)?.toDouble() ?? 5.0,
      reps: (raw['r'] as num?)?.toInt() ?? 0,
      lapses: (raw['l'] as num?)?.toInt() ?? 0,
      dueEpochMs: (raw['due'] as num?)?.toInt() ?? 0,
    );
  }
}

class GameState extends ChangeNotifier {
  static const int maxHearts = 5;

  static const _kLang = 'np_lang';
  static const _kXp = 'np_xp';
  static const _kHearts = 'np_hearts';
  static const _kSolved = 'np_solved';
  static const _kCorrect = 'np_correct';
  static const _kShifts = 'np_shifts';
  static const _kBestStreak = 'np_best_streak';
  static const _kHaptics = 'np_haptics';
  static const _kSound = 'np_sound';
  static const _kHide1020 = 'np_hide_1020';
  static const _kBadges = 'np_badges';
  static const _kMasteryPrefix = 'np_mastery_';
  static const _kDailyStreak = 'np_daily_streak';
  static const _kLastDailyDate = 'np_last_daily_date';
  static const _kBestBlitzScore = 'np_best_blitz';
  static const _kLegalAccepted = 'np_legal_accepted';
  static const _kMinorProtected = 'np_minor_protected';
  static const _kNonPersonalizedAds = 'np_non_personalized_ads';
  static const _kLastSupplyDrop = 'np_last_supply_drop_ms';
  static const _kQuestsDate = 'np_quests_date';
  static const _kQuestShiftDone = 'np_q_shift';
  static const _kQuestHighAccDone = 'np_q_acc';
  static const _kQuestLabDone = 'np_q_lab';
  static const _kQuestBonusClaimed = 'np_q_claimed';
  static const _kMistakes = 'np_mistakes';
  static const _kMistakesCleared = 'np_mistakes_cleared';
  static const _kCoins = 'np_coins';
  static const _kStreakFreezes = 'np_streak_freezes';
  static const _kXpBoostShifts = 'np_xp_boost_shifts';
  static const _kFiftyFifty = 'np_fifty_fifty';
  static const _kCaseStarPrefix = 'np_case_star_';
  static const _kSrsCards = 'np_srs_cards';
  static const _kSrsReviews = 'np_srs_reviews';
  static const _kActivityLog = 'np_activity_log';
  static const _kSpinDate = 'np_spin_date';
  static const _kFreeSpinUsed = 'np_spin_free_used';
  static const _kAdSpinsUsed = 'np_spin_ad_used';
  static const _kAdChestDate = 'np_ad_chest_date';
  static const _kAdChestSteps = 'np_ad_chest_steps';
  static const _kAdChestMegaClaimed = 'np_ad_chest_mega';
  static const _kHasRemoveAds = 'np_iap_remove_ads';
  static const _kIsProSubscriber = 'np_iap_pro_active';
  static const _kProPlanId = 'np_iap_pro_plan_id';
  static const _kProcessedTxIds = 'np_iap_processed_tx_ids';
  static const _kSoundVolume = 'np_sound_volume';
  static const _kTextScale = 'np_text_scale';
  static const _kDailyGoal = 'np_daily_goal';
  static const _kHighContrastGrid = 'np_high_contrast_grid';
  static const _kCompletedLessons = 'np_completed_lessons';
  static const _kNickname = 'np_nickname';
  static const _kLoginDay = 'np_login_day';
  static const _kLoginDate = 'np_login_date';
  static const _kBestBoardPct = 'np_best_board_pct';
  static const _kBoardPassed = 'np_board_passed';
  static const _kArtifactsCleaned = 'np_artifacts_cleaned';
  static const _kReviewPrompted = 'np_review_prompted';
  static const _kThemeMode = 'np_theme_mode';

  static const int maxStreakFreezes = 3;
  static const int costStreakFreeze = 50;
  static const int costXpBooster = 40;
  static const int costFiftyFiftyPack = 45;
  static const int costHeartRefill = 35;
  static const int costDirectFiftyFifty = 25;
  static const int adCoinChestReward = 50;
  static const int maxDailyAdSpins = 3;
  static const int adMilestoneTarget = 3;

  static const List<
      ({
        int coins,
        int xp,
        int fiftyFifty,
        int streakFreeze,
        int xpBoost,
      })> dailyLoginRewards = [
    (coins: 30, xp: 40, fiftyFifty: 0, streakFreeze: 0, xpBoost: 0),
    (coins: 40, xp: 60, fiftyFifty: 0, streakFreeze: 0, xpBoost: 0),
    (coins: 40, xp: 60, fiftyFifty: 1, streakFreeze: 0, xpBoost: 0),
    (coins: 50, xp: 100, fiftyFifty: 0, streakFreeze: 0, xpBoost: 0),
    (coins: 50, xp: 80, fiftyFifty: 0, streakFreeze: 1, xpBoost: 0),
    (coins: 60, xp: 100, fiftyFifty: 0, streakFreeze: 0, xpBoost: 1),
    (coins: 150, xp: 200, fiftyFifty: 2, streakFreeze: 1, xpBoost: 1),
  ];

  static const List<String> patientCaseIds = [
    'pcase_1',
    'pcase_2',
    'pcase_3',
    'pcase_4',
    'pcase_5',
    'pcase_6',
    'pcase_7',
    'pcase_8',
    'pcase_9',
    'pcase_10',
  ];

  static const Duration supplyDropCooldown = Duration(hours: 4);

  SharedPreferences? _prefs;

  String _languageCode = 'en'; // English-first base architecture
  String _customNickname = '';
  int _totalXp = 0;
  int _hearts = maxHearts;
  int _casesSolved = 0;
  int _casesCorrect = 0;
  int _shiftsCompleted = 0;
  int _bestStreak = 0;
  int _dailyStreak = 0;
  int _bestBlitzScore = 0;
  String? _lastDailyDate;
  bool _hapticsEnabled = true;
  bool _soundEnabled = true;
  double _soundVolume = 1.0;
  double _textScale = 1.0;
  int _dailyCaseGoal = 10;
  bool _highContrastGrid = false;
  bool _hide1020Labels = false;
  bool _legalAccepted = false;
  bool _isMinorProtected = false;
  bool _nonPersonalizedAdsOnly = false;
  int _lastSupplyDropMs = 0;
  int _shiftsSinceInterstitial = 0;
  String? _questsDate;
  bool _questShiftDone = false;
  bool _questHighAccDone = false;
  bool _questLabDone = false;
  bool _questBonusClaimed = false;
  int _mistakesClearedCount = 0;
  int _clinicalCoins = 60; // Welcome starter coins for 50:50 & Lab Shop
  int _streakFreezes = 0;
  int _xpBoostShiftsLeft = 0;
  int _fiftyFiftyCount = 2; // 2 free starter 50:50 lifeline kits
  int _srsTotalReviews = 0;
  String? _spinDate;
  bool _freeSpinUsed = false;
  int _adSpinsUsed = 0;
  String? _adChestDate;
  int _adChestSteps = 0;
  bool _adChestMegaClaimed = false;
  bool _hasRemoveAds = false;
  bool _isProSubscriber = false;
  String? _proPlanId;
  int _loginCalendarDay = 0;
  String? _lastLoginRewardDate;
  int _bestBoardExamPct = 0;
  int _boardExamsPassed = 0;
  int _artifactsCleaned = 0;
  bool _reviewPromptHandled = false;
  NeuroThemeMode _themeMode = NeuroThemeMode.icuDark;
  final Set<String> _processedTxIds = {};

  final Map<String, int> _moduleMastery = {
    GameModuleId.tenTwenty.storageKey: 0,
    GameModuleId.eegLab.storageKey: 0,
    GameModuleId.emgNcs.storageKey: 0,
    GameModuleId.psgSafety.storageKey: 0,
    GameModuleId.epIonm.storageKey: 0,
  };

  final Map<String, int> _caseStars = {
    for (final id in patientCaseIds) id: 0,
  };

  final Map<String, SrsCardState> _srsCards = {};
  final Map<String, int> _activityLog = {};

  final Set<String> _unlockedBadges = {};
  final Set<String> _mistakeIds = {};
  final Set<String> _completedLessons = {};
  final Set<String> _doubledLessons = {};

  Set<String> get completedLessons => Set.unmodifiable(_completedLessons);
  int get completedLessonsCount => _completedLessons.length;
  int get totalTrainingLessons => TrainingCurriculum.lessons.length;
  bool isLessonCompleted(String lessonId) => _completedLessons.contains(lessonId);
  TrainingLesson get nextRecommendedLesson {
    for (final lesson in TrainingCurriculum.lessons) {
      if (!_completedLessons.contains(lesson.id)) return lesson;
    }
    return TrainingCurriculum.lessons.first;
  }

  String get customNickname => _customNickname;
  bool get hasCustomNickname => _customNickname.isNotEmpty;
  int get bestBoardExamPct => _bestBoardExamPct;
  int get boardExamsPassed => _boardExamsPassed;
  int get artifactsCleaned => _artifactsCleaned;
  bool get reviewPromptHandled => _reviewPromptHandled;
  NeuroThemeMode get themeMode => _themeMode;
  bool get shouldPromptAppReview =>
      !_reviewPromptHandled && _shiftsCompleted >= 2 && overallAccuracy >= 80.0;

  bool get canClaimDailyLoginReward =>
      !_isSameOrAfter(_lastLoginRewardDate, _todayIso());
  int get claimedLoginDaysCount =>
      (_loginCalendarDay >= 7 && canClaimDailyLoginReward)
          ? 0
          : _loginCalendarDay.clamp(0, 7);
  int get nextLoginRewardDayIndex =>
      (_loginCalendarDay >= 7 && canClaimDailyLoginReward)
          ? 0
          : _loginCalendarDay.clamp(0, 6);

  /// Optional callback fired after meaningful progress changes (e.g. for Firebase cloud sync).
  VoidCallback? onProgressChanged;

  /// Optional callback fired for granular PII-free activity events (e.g. Firestore `activity_logs`).
  void Function(
    String eventType,
    String module, {
    String detail,
    int score,
    int total,
    int xpEarned,
  })? onActivityEvent;

  String get languageCode => _languageCode;
  int get totalXp => _totalXp;
  int get hearts => _hearts;
  int get casesSolved => _casesSolved;
  int get casesCorrect => _casesCorrect;
  int get shiftsCompleted => _shiftsCompleted;
  int get bestStreak => _bestStreak;
  int get dailyStreak => _dailyStreak;
  int get bestBlitzScore => _bestBlitzScore;
  static bool _isSameOrAfter(String? storedIso, String todayIso) =>
      storedIso != null && storedIso.compareTo(todayIso) >= 0;

  bool get isDailyCompletedToday => _isSameOrAfter(_lastDailyDate, _todayIso());
  bool get hapticsEnabled => _hapticsEnabled;
  bool get soundEnabled => _soundEnabled;
  double get soundVolume => _soundVolume;
  double get textScale => _textScale;
  int get dailyCaseGoal => _dailyCaseGoal;
  bool get highContrastGrid => _highContrastGrid;
  int get todayActivityCount => activityCountForDate(DateTime.now());
  bool get hide1020Labels => _hide1020Labels;
  bool get legalAccepted => _legalAccepted;
  bool get isMinorProtected => _isMinorProtected;
  bool get nonPersonalizedAdsOnly => _isMinorProtected || _nonPersonalizedAdsOnly;
  bool get canClaimSupplyDrop {
    if (_lastSupplyDropMs == 0) return true;
    final elapsed = DateTime.now().millisecondsSinceEpoch - _lastSupplyDropMs;
    return elapsed >= supplyDropCooldown.inMilliseconds;
  }

  bool get canFreeSpinToday =>
      !_isSameOrAfter(_spinDate, _todayIso()) || !_freeSpinUsed;
  int get adSpinsRemainingToday {
    if (!_isSameOrAfter(_spinDate, _todayIso())) return maxDailyAdSpins;
    return (maxDailyAdSpins - _adSpinsUsed).clamp(0, maxDailyAdSpins);
  }

  bool get canSpinWheelToday => canFreeSpinToday || adSpinsRemainingToday > 0;

  int get dailyAdMilestoneCount {
    if (!_isSameOrAfter(_adChestDate, _todayIso())) return 0;
    return _adChestSteps.clamp(0, adMilestoneTarget);
  }

  bool get dailyMegaChestClaimed =>
      _isSameOrAfter(_adChestDate, _todayIso()) && _adChestMegaClaimed;

  bool get canClaimDailyMegaChest {
    final today = _todayIso();
    return _isSameOrAfter(_adChestDate, today) &&
        _adChestSteps >= adMilestoneTarget &&
        !_adChestMegaClaimed;
  }

  bool get hasRemoveAds => _hasRemoveAds;
  bool get isProSubscriber => _isProSubscriber;
  String? get proPlanId => _proPlanId;
  bool get isAdFree => _hasRemoveAds || _isProSubscriber;
  bool get hasUnlimitedHearts => _isProSubscriber;

  bool get questShiftDone =>
      _isSameOrAfter(_questsDate, _todayIso()) && _questShiftDone;
  bool get questHighAccDone =>
      _isSameOrAfter(_questsDate, _todayIso()) && _questHighAccDone;
  bool get questLabDone =>
      _isSameOrAfter(_questsDate, _todayIso()) && _questLabDone;
  bool get questBonusClaimed =>
      _isSameOrAfter(_questsDate, _todayIso()) && _questBonusClaimed;
  int get dailyQuestsCompletedCount {
    final today = _todayIso();
    if (!_isSameOrAfter(_questsDate, today)) return 0;
    return (_questShiftDone ? 1 : 0) +
        (_questHighAccDone ? 1 : 0) +
        (_questLabDone ? 1 : 0);
  }

  bool get canClaimDailyQuestBonus {
    final today = _todayIso();
    return _isSameOrAfter(_questsDate, today) &&
        _questShiftDone &&
        _questHighAccDone &&
        _questLabDone &&
        !_questBonusClaimed;
  }

  Set<String> get unlockedBadges => Set.unmodifiable(_unlockedBadges);
  List<String> get mistakeQuestionIds => List.unmodifiable(_mistakeIds);
  int get mistakesClearedCount => _mistakesClearedCount;
  int get clinicalCoins => _clinicalCoins;
  int get streakFreezes => _streakFreezes;
  int get xpBoostShiftsLeft => _xpBoostShiftsLeft;
  bool get hasActiveXpBooster => _xpBoostShiftsLeft > 0;
  int get fiftyFiftyCount => _fiftyFiftyCount;
  int caseStarsFor(String caseId) => _caseStars[caseId] ?? 0;
  int get totalCaseStars =>
      _caseStars.values.fold<int>(0, (sum, s) => sum + s);
  int get maxTotalCaseStars => patientCaseIds.length * 3;
  int get srsTotalReviews => _srsTotalReviews;
  int get srsMasteredCount =>
      _srsCards.values.where((c) => c.isMastered).length;
  Map<String, int> get activityLog => Map.unmodifiable(_activityLog);

  SrsCardState srsStateFor(String cardId) =>
      _srsCards[cardId] ?? SrsCardState(cardId: cardId);

  int srsDueCount([DateTime? now]) {
    final ts = now ?? DateTime.now();
    int overdue = 0;
    int unseen = 0;
    for (final q in ClinicalDataBank.allQuestions) {
      final card = _srsCards[q.id];
      if (card == null) {
        unseen++;
      } else if (card.isDue(ts) || (card.lapses > 0 && card.reps == 0)) {
        overdue++;
      }
    }
    return min(12, overdue + unseen);
  }

  List<ClinicalQuestion> buildDueSrsDeck({int limit = 12, DateTime? now}) {
    final ts = now ?? DateTime.now();
    final overdue = <ClinicalQuestion>[];
    final unseen = <ClinicalQuestion>[];
    final upcoming = <ClinicalQuestion>[];
    for (final q in ClinicalDataBank.allQuestions) {
      final card = _srsCards[q.id];
      if (card == null) {
        unseen.add(q);
      } else if (card.isDue(ts) || (card.lapses > 0 && card.reps == 0)) {
        overdue.add(q);
      } else {
        upcoming.add(q);
      }
    }
    overdue.sort((a, b) =>
        _srsCards[a.id]!.dueEpochMs.compareTo(_srsCards[b.id]!.dueEpochMs));
    upcoming.sort((a, b) =>
        _srsCards[a.id]!.dueEpochMs.compareTo(_srsCards[b.id]!.dueEpochMs));
    final deck = <ClinicalQuestion>[
      ...overdue,
      ...unseen,
      if (overdue.isEmpty && unseen.isEmpty) ...upcoming,
    ];
    return deck.take(limit).toList();
  }

  int activityCountForDate(DateTime date) => _activityLog[_dateIso(date)] ?? 0;

  /// Calendar-date arithmetic (`DateTime(y, m, d - offset)`) avoids DST 23h/25h drift.
  static DateTime _subtractCalendarDays(DateTime dt, int days) =>
      DateTime(dt.year, dt.month, dt.day - days);

  int totalActiveDays({int days = 84, DateTime? now}) {
    final today = now ?? DateTime.now();
    int active = 0;
    for (int i = 0; i < days; i++) {
      final key = _dateIso(_subtractCalendarDays(today, i));
      if ((_activityLog[key] ?? 0) > 0) active++;
    }
    return active;
  }

  int totalActivities({int days = 84, DateTime? now}) {
    final today = now ?? DateTime.now();
    int total = 0;
    for (int i = 0; i < days; i++) {
      final key = _dateIso(_subtractCalendarDays(today, i));
      total += _activityLog[key] ?? 0;
    }
    return total;
  }

  static String _dateIso(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static String _todayIso([DateTime? now]) => _dateIso(now ?? DateTime.now());

  double get overallAccuracy =>
      _casesSolved == 0 ? 0.0 : (_casesCorrect / _casesSolved) * 100.0;

  int masteryFor(GameModuleId module) =>
      _moduleMastery[module.storageKey] ?? 0;

  /// Returns the core diagnostic module with the lowest mastery percentage.
  GameModuleId get weakestModule {
    const coreModules = [
      GameModuleId.tenTwenty,
      GameModuleId.eegLab,
      GameModuleId.emgNcs,
      GameModuleId.psgSafety,
      GameModuleId.epIonm,
    ];
    GameModuleId weakest = coreModules.first;
    int lowestPct = masteryFor(weakest);
    for (final m in coreModules.skip(1)) {
      final pct = masteryFor(m);
      if (pct < lowestPct) {
        lowestPct = pct;
        weakest = m;
      }
    }
    return weakest;
  }

  /// Rank levels: 1 (0), 2 (250), 3 (600), 4 (1200), 5 (2500)
  static const List<int> rankThresholds = [0, 250, 600, 1200, 2500];

  int get rankIndex {
    for (int i = rankThresholds.length - 1; i >= 0; i--) {
      if (_totalXp >= rankThresholds[i]) return i;
    }
    return 0;
  }

  String get rankTitleKey => 'rank_${rankIndex + 1}';

  int? get xpToNextRank {
    if (rankIndex >= rankThresholds.length - 1) return null;
    return rankThresholds[rankIndex + 1] - _totalXp;
  }

  double get rankProgress {
    if (rankIndex >= rankThresholds.length - 1) return 1.0;
    final start = rankThresholds[rankIndex];
    final end = rankThresholds[rankIndex + 1];
    return ((_totalXp - start) / (end - start)).clamp(0.0, 1.0);
  }

  /// Competitive ENP League Tiers (Duolingo-inspired): Bronze → Silver → Gold → Platinum → Diamond
  static const List<int> leagueThresholds = [0, 400, 1000, 2200, 4500];

  int get leagueIndex {
    for (int i = leagueThresholds.length - 1; i >= 0; i--) {
      if (_totalXp >= leagueThresholds[i]) return i;
    }
    return 0;
  }

  String get leagueTitleKey => 'league_${leagueIndex + 1}';

  int? get xpToNextLeague {
    if (leagueIndex >= leagueThresholds.length - 1) return null;
    return leagueThresholds[leagueIndex + 1] - _totalXp;
  }

  double get leagueProgress {
    if (leagueIndex >= leagueThresholds.length - 1) return 1.0;
    final start = leagueThresholds[leagueIndex];
    final end = leagueThresholds[leagueIndex + 1];
    return ((_totalXp - start) / (end - start)).clamp(0.0, 1.0);
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _languageCode = _prefs?.getString(_kLang) ?? 'en';
    _totalXp = _prefs?.getInt(_kXp) ?? 0;
    _hearts = (_prefs?.getInt(_kHearts) ?? maxHearts).clamp(0, maxHearts);
    _casesSolved = _prefs?.getInt(_kSolved) ?? 0;
    _casesCorrect = _prefs?.getInt(_kCorrect) ?? 0;
    _shiftsCompleted = _prefs?.getInt(_kShifts) ?? 0;
    _bestStreak = _prefs?.getInt(_kBestStreak) ?? 0;
    _dailyStreak = _prefs?.getInt(_kDailyStreak) ?? 0;
    _bestBlitzScore = _prefs?.getInt(_kBestBlitzScore) ?? 0;
    _lastDailyDate = _prefs?.getString(_kLastDailyDate);
    _hapticsEnabled = _prefs?.getBool(_kHaptics) ?? true;
    _soundEnabled = _prefs?.getBool(_kSound) ?? true;
    _soundVolume = (_prefs?.getDouble(_kSoundVolume) ?? 1.0).clamp(0.2, 1.0);
    _textScale = (_prefs?.getDouble(_kTextScale) ?? 1.0).clamp(1.0, 1.25);
    _dailyCaseGoal = (_prefs?.getInt(_kDailyGoal) ?? 10).clamp(5, 20);
    _highContrastGrid = _prefs?.getBool(_kHighContrastGrid) ?? false;
    SoundService.instance.setEnabled(_soundEnabled);
    SoundService.instance.setVolume(_soundVolume);
    NeuroWaveformMonitor.highContrastGridNotifier.value = _highContrastGrid;
    _hide1020Labels = _prefs?.getBool(_kHide1020) ?? false;
    _legalAccepted = _prefs?.getBool(_kLegalAccepted) ?? false;
    _isMinorProtected = _prefs?.getBool(_kMinorProtected) ?? false;
    _nonPersonalizedAdsOnly = _prefs?.getBool(_kNonPersonalizedAds) ?? false;
    _lastSupplyDropMs = _prefs?.getInt(_kLastSupplyDrop) ?? 0;
    _questsDate = _prefs?.getString(_kQuestsDate);
    _questShiftDone = _prefs?.getBool(_kQuestShiftDone) ?? false;
    _questHighAccDone = _prefs?.getBool(_kQuestHighAccDone) ?? false;
    _questLabDone = _prefs?.getBool(_kQuestLabDone) ?? false;
    _questBonusClaimed = _prefs?.getBool(_kQuestBonusClaimed) ?? false;
    _mistakesClearedCount = _prefs?.getInt(_kMistakesCleared) ?? 0;
    _clinicalCoins = _prefs?.getInt(_kCoins) ?? 60;
    _streakFreezes =
        (_prefs?.getInt(_kStreakFreezes) ?? 0).clamp(0, maxStreakFreezes);
    _xpBoostShiftsLeft = (_prefs?.getInt(_kXpBoostShifts) ?? 0).clamp(0, 5);
    _fiftyFiftyCount = (_prefs?.getInt(_kFiftyFifty) ?? 2).clamp(0, 99);
    _srsTotalReviews = _prefs?.getInt(_kSrsReviews) ?? 0;
    _spinDate = _prefs?.getString(_kSpinDate);
    _freeSpinUsed = _prefs?.getBool(_kFreeSpinUsed) ?? false;
    _adSpinsUsed = (_prefs?.getInt(_kAdSpinsUsed) ?? 0).clamp(0, maxDailyAdSpins);
    _adChestDate = _prefs?.getString(_kAdChestDate);
    _adChestSteps =
        (_prefs?.getInt(_kAdChestSteps) ?? 0).clamp(0, adMilestoneTarget);
    _adChestMegaClaimed = _prefs?.getBool(_kAdChestMegaClaimed) ?? false;
    _hasRemoveAds = _prefs?.getBool(_kHasRemoveAds) ?? false;
    _isProSubscriber = _prefs?.getBool(_kIsProSubscriber) ?? false;
    _proPlanId = _prefs?.getString(_kProPlanId);
    _processedTxIds
      ..clear()
      ..addAll(_prefs?.getStringList(_kProcessedTxIds) ?? const []);
    _completedLessons
      ..clear()
      ..addAll(_prefs?.getStringList(_kCompletedLessons) ?? const []);
    _customNickname = (_prefs?.getString(_kNickname) ?? '').trim();
    _loginCalendarDay = (_prefs?.getInt(_kLoginDay) ?? 0).clamp(0, 7);
    _lastLoginRewardDate = _prefs?.getString(_kLoginDate);
    _bestBoardExamPct = (_prefs?.getInt(_kBestBoardPct) ?? 0).clamp(0, 100);
    _boardExamsPassed = (_prefs?.getInt(_kBoardPassed) ?? 0).clamp(0, 10000);
    _artifactsCleaned = (_prefs?.getInt(_kArtifactsCleaned) ?? 0).clamp(0, 100000);
    _reviewPromptHandled = _prefs?.getBool(_kReviewPrompted) ?? false;
    _themeMode = NeuroThemeMode.fromKey(_prefs?.getString(_kThemeMode));
    AdService.instance.setEntitlements(
      isAdFree: isAdFree,
      isProVip: _isProSubscriber,
    );

    for (final key in _moduleMastery.keys) {
      _moduleMastery[key] = _prefs?.getInt('$_kMasteryPrefix$key') ?? 0;
    }

    for (final id in patientCaseIds) {
      _caseStars[id] = (_prefs?.getInt('$_kCaseStarPrefix$id') ?? 0).clamp(0, 3);
    }

    _srsCards.clear();
    final rawSrs = _prefs?.getString(_kSrsCards);
    if (rawSrs != null && rawSrs.isNotEmpty) {
      try {
        final decoded = json.decode(rawSrs) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is Map<String, dynamic>) {
            _srsCards[k] = SrsCardState.fromJson(k, v);
          }
        });
      } catch (_) {}
    }

    _activityLog.clear();
    final rawActivity = _prefs?.getString(_kActivityLog);
    if (rawActivity != null && rawActivity.isNotEmpty) {
      try {
        final decoded = json.decode(rawActivity) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is num && v.toInt() > 0) {
            _activityLog[k] = v.toInt();
          }
        });
      } catch (_) {}
    }

    final savedBadges = _prefs?.getStringList(_kBadges) ?? [];
    _unlockedBadges
      ..clear()
      ..addAll(savedBadges);

    final savedMistakes = _prefs?.getStringList(_kMistakes) ?? [];
    _mistakeIds
      ..clear()
      ..addAll(savedMistakes);

    // Expire stale daily streaks if the user missed beyond the Streak Freeze window
    if (_dailyStreak > 0 && _lastDailyDate != null) {
      final now = DateTime.now();
      final yesterday = _dateIso(_subtractCalendarDays(now, 1));
      final twoDaysAgo = _dateIso(_subtractCalendarDays(now, 2));
      final stale = _lastDailyDate!.compareTo(twoDaysAgo) < 0 ||
          (_lastDailyDate!.compareTo(yesterday) < 0 && _streakFreezes == 0);
      if (stale) {
        _dailyStreak = 0;
        await _prefs?.setInt(_kDailyStreak, 0);
      }
    }
    notifyListeners();
  }

  Future<void> completeLegalOnboarding({
    required bool isMinor,
    required bool nonPersonalizedAds,
  }) async {
    _legalAccepted = true;
    _isMinorProtected = isMinor;
    _nonPersonalizedAdsOnly = isMinor ? true : nonPersonalizedAds;
    await _prefs?.setBool(_kLegalAccepted, true);
    await _prefs?.setBool(_kMinorProtected, _isMinorProtected);
    await _prefs?.setBool(_kNonPersonalizedAds, _nonPersonalizedAdsOnly);
    notifyListeners();
  }

  Future<void> setNonPersonalizedAds(bool value) async {
    // Minor-protected users are always locked to non-personalized ads (COPPA/GDPR Art. 8)
    _nonPersonalizedAdsOnly = _isMinorProtected ? true : value;
    await _prefs?.setBool(_kNonPersonalizedAds, _nonPersonalizedAdsOnly);
    notifyListeners();
  }

  Future<void> claimSupplyDrop() async {
    if (!canClaimSupplyDrop) return;
    _lastSupplyDropMs = DateTime.now().millisecondsSinceEpoch;
    _totalXp += 100;
    _clinicalCoins += 50;
    _hearts = maxHearts;
    await _prefs?.setInt(_kLastSupplyDrop, _lastSupplyDropMs);
    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kHearts, _hearts);
    notifyListeners();
    onProgressChanged?.call();
  }

  Future<void> setLanguage(String code) async {
    if (_languageCode == code) return;
    _languageCode = code;
    await _prefs?.setString(_kLang, code);
    notifyListeners();
  }

  /// Matches device system language code against [SupportedLanguage.all] (fallback: 'en').
  Future<SupportedLanguage> matchSystemLanguage(String deviceLanguageCode) async {
    final normalized = deviceLanguageCode.toLowerCase().split(RegExp(r'[-_]')).first;
    final matched = SupportedLanguage.all.firstWhere(
      (lang) => lang.code == normalized,
      orElse: () => SupportedLanguage.english,
    );
    await setLanguage(matched.code);
    return matched;
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    await _prefs?.setBool(_kHaptics, value);
    notifyListeners();
  }

  Future<void> setSoundEnabled(bool value) async {
    _soundEnabled = value;
    SoundService.instance.setEnabled(value);
    await _prefs?.setBool(_kSound, value);
    if (value) {
      SoundService.instance.playCorrect();
    }
    notifyListeners();
  }

  Future<void> setSoundVolume(double value) async {
    final clamped = value.clamp(0.2, 1.0);
    _soundVolume = clamped;
    SoundService.instance.setVolume(clamped);
    await _prefs?.setDouble(_kSoundVolume, clamped);
    notifyListeners();
  }

  Future<void> setTextScale(double scale) async {
    final clamped = scale.clamp(1.0, 1.25);
    if (_textScale == clamped) return;
    _textScale = clamped;
    await _prefs?.setDouble(_kTextScale, clamped);
    notifyListeners();
  }

  Future<void> setDailyCaseGoal(int goal) async {
    final clamped = goal.clamp(5, 20);
    if (_dailyCaseGoal == clamped) return;
    _dailyCaseGoal = clamped;
    await _prefs?.setInt(_kDailyGoal, clamped);
    notifyListeners();
  }

  Future<void> setHighContrastGrid(bool value) async {
    if (_highContrastGrid == value) return;
    _highContrastGrid = value;
    NeuroWaveformMonitor.highContrastGridNotifier.value = value;
    await _prefs?.setBool(_kHighContrastGrid, value);
    notifyListeners();
  }

  Future<void> setHide1020Labels(bool value) async {
    _hide1020Labels = value;
    await _prefs?.setBool(_kHide1020, value);
    notifyListeners();
  }

  Future<void> spendHeart() async {
    if (_isProSubscriber) return; // NeuroPulse Pro: Unlimited Clinical Hearts
    if (_hearts > 0) {
      _hearts--;
      await _prefs?.setInt(_kHearts, _hearts);
      notifyListeners();
    }
  }

  Future<void> refillHearts() async {
    _hearts = maxHearts;
    await _prefs?.setInt(_kHearts, _hearts);
    notifyListeners();
  }

  Future<void> addBonusXp(int bonusXp) async {
    if (bonusXp <= 0) return;
    _totalXp += bonusXp;
    await _prefs?.setInt(_kXp, _totalXp);
    await _recordDailyActivity(delta: 1);
    notifyListeners();
    onProgressChanged?.call();
  }

  /// Records a completed shift and returns true if an interstitial ad is due.
  Future<bool> recordShiftResult({
    required GameModuleId module,
    required int totalQuestions,
    required int correctAnswers,
    required int earnedXp,
    required int sessionBestStreak,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    int effectiveXp = earnedXp;
    bool usedXpBoost = false;
    if (_xpBoostShiftsLeft > 0) {
      effectiveXp = earnedXp * 2;
      _xpBoostShiftsLeft = max(0, _xpBoostShiftsLeft - 1);
      usedXpBoost = true;
    }
    if (_isProSubscriber && effectiveXp > 0) {
      effectiveXp = (effectiveXp * 1.5).round();
    }

    final earnedCoins = (correctAnswers * 5) + (totalQuestions > 0 ? 15 : 0);
    _totalXp += effectiveXp;
    _clinicalCoins += earnedCoins;
    _casesSolved += totalQuestions;
    _casesCorrect += correctAnswers;
    _shiftsCompleted += 1;
    _bestStreak = max(_bestStreak, sessionBestStreak);

    // Handle Daily Clinical Shift streak, auto Streak Freeze shield & +100 XP bonus
    bool dailyUpdated = false;
    bool freezeUsed = false;
    if (module == GameModuleId.dailyChallenge) {
      final today = _todayIso(now);
      final yesterday = _dateIso(_subtractCalendarDays(now, 1));
      final twoDaysAgo = _dateIso(_subtractCalendarDays(now, 2));
      if (!_isSameOrAfter(_lastDailyDate, today)) {
        if (_lastDailyDate == yesterday ||
            (_lastDailyDate == null && _dailyStreak > 0)) {
          _dailyStreak += 1;
        } else if (_lastDailyDate == twoDaysAgo && _streakFreezes > 0) {
          // Duolingo-style Streak Freeze automatically saves a 1-day gap!
          _streakFreezes -= 1;
          _dailyStreak += 1;
          freezeUsed = true;
        } else {
          _dailyStreak = 1;
        }
        _lastDailyDate = today;
        _totalXp += 100;
        _clinicalCoins += 25;
        dailyUpdated = true;
      }
    }

    final accuracyPct = totalQuestions <= 0
        ? 0
        : ((correctAnswers / totalQuestions) * 100).round().clamp(0, 100);

    bool masteryUpdated = false;
    if (module != GameModuleId.examShift &&
        module != GameModuleId.dailyChallenge) {
      final prev = _moduleMastery[module.storageKey] ?? 0;
      _moduleMastery[module.storageKey] = max(prev, accuracyPct).clamp(0, 100);
      masteryUpdated = true;
    }

    // Unlock clinical badges
    _unlockedBadges.add('badge_first_shift');
    if (totalQuestions > 0 && correctAnswers == totalQuestions) {
      _unlockedBadges.add('badge_perfect');
    }
    if (masteryFor(GameModuleId.tenTwenty) >= 80) {
      _unlockedBadges.add('badge_1020');
    }
    if (masteryFor(GameModuleId.eegLab) >= 80) {
      _unlockedBadges.add('badge_eeg');
    }
    if (masteryFor(GameModuleId.emgNcs) >= 80) {
      _unlockedBadges.add('badge_emg');
    }
    if (masteryFor(GameModuleId.psgSafety) >= 80) {
      _unlockedBadges.add('badge_psg');
    }
    if (masteryFor(GameModuleId.epIonm) >= 80) {
      _unlockedBadges.add('badge_ionm');
    }

    // Soft heart recovery (+1 heart) when completing a shift with >= 70%
    if (accuracyPct >= 70 && _hearts < maxHearts) {
      _hearts = min(maxHearts, _hearts + 1);
    }

    // Progress Daily Clinical Quests synchronously before async persistence
    _rolloverQuestsIfNeeded(now);
    _questShiftDone = true;
    if (accuracyPct >= 80) {
      _questHighAccDone = true;
    }

    _shiftsSinceInterstitial++;
    final shouldShowInterstitial = !isAdFree && _shiftsSinceInterstitial >= 2;
    if (shouldShowInterstitial) {
      _shiftsSinceInterstitial = 0;
    }

    if (usedXpBoost) {
      await _prefs?.setInt(_kXpBoostShifts, _xpBoostShiftsLeft);
    }
    if (freezeUsed) {
      await _prefs?.setInt(_kStreakFreezes, _streakFreezes);
    }
    if (dailyUpdated) {
      await _prefs?.setInt(_kDailyStreak, _dailyStreak);
      await _prefs?.setString(_kLastDailyDate, _lastDailyDate!);
    }
    if (masteryUpdated) {
      await _prefs?.setInt(
        '$_kMasteryPrefix${module.storageKey}',
        _moduleMastery[module.storageKey]!,
      );
    }
    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kHearts, _hearts);
    await _prefs?.setInt(_kSolved, _casesSolved);
    await _prefs?.setInt(_kCorrect, _casesCorrect);
    await _prefs?.setInt(_kShifts, _shiftsCompleted);
    await _prefs?.setInt(_kBestStreak, _bestStreak);
    await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
    await _persistQuests();
    await _recordDailyActivity(delta: max(1, correctAnswers), now: now);

    notifyListeners();
    onProgressChanged?.call();
    onActivityEvent?.call(
      'shift_complete',
      module.storageKey,
      detail: 'streak:$sessionBestStreak',
      score: correctAnswers,
      total: totalQuestions,
      xpEarned: effectiveXp,
    );
    return shouldShowInterstitial;
  }

  /// Records a completed 90-second ICU Stat Blitz and returns true if an interstitial ad is due.
  Future<bool> recordBlitzResult({
    required int score,
    required int solved,
    required int correct,
    required int bestSessionStreak,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    int effectiveXp = max(20, score ~/ 2);
    if (_isProSubscriber && effectiveXp > 0) {
      effectiveXp = (effectiveXp * 1.5).round();
    }

    _bestBlitzScore = max(_bestBlitzScore, score);
    _totalXp += effectiveXp;
    _clinicalCoins += max(10, (correct * 4) + (score >= 250 ? 20 : 0));
    _casesSolved += solved;
    _casesCorrect += correct;
    _shiftsCompleted += 1;
    _bestStreak = max(_bestStreak, bestSessionStreak);
    _unlockedBadges.add('badge_first_shift');
    if (score >= 250) {
      _unlockedBadges.add('badge_blitz');
    }

    _rolloverQuestsIfNeeded(now);
    _questShiftDone = true;
    if (solved > 0 && ((correct / solved) * 100) >= 80) {
      _questHighAccDone = true;
    }

    _shiftsSinceInterstitial++;
    final shouldShowInterstitial = !isAdFree && _shiftsSinceInterstitial >= 2;
    if (shouldShowInterstitial) {
      _shiftsSinceInterstitial = 0;
    }

    await _prefs?.setInt(_kBestBlitzScore, _bestBlitzScore);
    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kSolved, _casesSolved);
    await _prefs?.setInt(_kCorrect, _casesCorrect);
    await _prefs?.setInt(_kShifts, _shiftsCompleted);
    await _prefs?.setInt(_kBestStreak, _bestStreak);
    await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
    await _persistQuests();
    await _recordDailyActivity(delta: max(1, solved), now: now);

    notifyListeners();
    onProgressChanged?.call();
    onActivityEvent?.call(
      'blitz_complete',
      'icu_blitz',
      detail: 'score:$score',
      score: correct,
      total: solved,
      xpEarned: effectiveXp,
    );
    return shouldShowInterstitial;
  }

  void _rolloverQuestsIfNeeded([DateTime? now]) {
    final today = _todayIso(now);
    if (!_isSameOrAfter(_questsDate, today)) {
      _questsDate = today;
      _questShiftDone = false;
      _questHighAccDone = false;
      _questLabDone = false;
      _questBonusClaimed = false;
    }
  }

  Future<void> _persistQuests() async {
    if (_questsDate != null) {
      await _prefs?.setString(_kQuestsDate, _questsDate!);
    }
    await _prefs?.setBool(_kQuestShiftDone, _questShiftDone);
    await _prefs?.setBool(_kQuestHighAccDone, _questHighAccDone);
    await _prefs?.setBool(_kQuestLabDone, _questLabDone);
    await _prefs?.setBool(_kQuestBonusClaimed, _questBonusClaimed);
  }

  Future<void> markLabSessionCompleted([DateTime? nowOverride]) async {
    final now = nowOverride ?? DateTime.now();
    _rolloverQuestsIfNeeded(now);
    _questLabDone = true;
    await _persistQuests();
    await _recordDailyActivity(delta: 2, now: now);
    notifyListeners();
    onProgressChanged?.call();
    onActivityEvent?.call('lab_complete', 'waveform_lab');
  }

  Future<int> claimDailyQuestBonus({bool doubled = false}) async {
    final today = _todayIso();
    if (!_isSameOrAfter(_questsDate, today) ||
        !_questShiftDone ||
        !_questHighAccDone ||
        !_questLabDone ||
        _questBonusClaimed) {
      return 0;
    }
    final bonus = doubled ? 200 : 100;
    _questBonusClaimed = true;
    _totalXp += bonus;
    await _persistQuests();
    await _prefs?.setInt(_kXp, _totalXp);
    notifyListeners();
    onProgressChanged?.call();
    onActivityEvent?.call(
      'quest_claim',
      'daily_quests',
      detail: doubled ? 'doubled' : 'standard',
      xpEarned: bonus,
    );
    return bonus;
  }

  Future<void> unlockBadge(String badgeId) async {
    if (_unlockedBadges.add(badgeId)) {
      await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
      notifyListeners();
      onProgressChanged?.call();
    }
  }

  /// Builds the exact schema-compliant Firestore document for `technicians/{uid}`.
  Map<String, dynamic> toTechnicianCloudPayload({
    required String uid,
    required String displayName,
    required Object updatedAtValue,
  }) {
    final solved = _casesSolved.clamp(0, 1000000);
    final correct = _casesCorrect.clamp(0, solved);
    final safeLang = RegExp(r'^[a-z]{2,5}$').hasMatch(_languageCode)
        ? _languageCode
        : 'en';
    final badges = _unlockedBadges
        .where((b) => b.isNotEmpty)
        .toSet()
        .take(20)
        .toList();

    return {
      'uid': uid,
      'displayName': displayName,
      'totalXp': _totalXp.clamp(0, 10000000),
      'casesSolved': solved,
      'casesCorrect': correct,
      'shiftsCompleted': _shiftsCompleted.clamp(0, 100000),
      'bestStreak': _bestStreak.clamp(0, 10000),
      'dailyStreak': _dailyStreak.clamp(0, 10000),
      'bestBlitzScore': _bestBlitzScore.clamp(0, 100000),
      'moduleMastery': {
        'ten_twenty': (_moduleMastery['ten_twenty'] ?? 0).clamp(0, 100),
        'eeg_lab': (_moduleMastery['eeg_lab'] ?? 0).clamp(0, 100),
        'emg_ncs': (_moduleMastery['emg_ncs'] ?? 0).clamp(0, 100),
        'psg_safety': (_moduleMastery['psg_safety'] ?? 0).clamp(0, 100),
      },
      'unlockedBadges': badges,
      'languageCode': safeLang,
      'updatedAt': updatedAtValue,
    };
  }

  /// Builds the exact PII-free Firestore document for `leaderboard/{uid}`.
  Map<String, dynamic> toLeaderboardCloudPayload({
    required String uid,
    required String displayName,
    required Object updatedAtValue,
  }) {
    return {
      'uid': uid,
      'displayName': displayName,
      'rankIndex': rankIndex.clamp(0, 4),
      'totalXp': _totalXp.clamp(0, 10000000),
      'bestBlitzScore': _bestBlitzScore.clamp(0, 100000),
      'accuracyPct': overallAccuracy.round().clamp(0, 100),
      'updatedAt': updatedAtValue,
    };
  }

  /// Merges higher progress from a Firestore `technicians/{uid}` snapshot
  /// without ever discarding offline progress on the current device.
  Future<void> mergeFromCloud(Map<String, dynamic> data) async {
    int readInt(String key, int minVal, int maxVal) {
      final raw = data[key];
      if (raw is num) {
        return raw.toInt().clamp(minVal, maxVal);
      }
      return 0;
    }

    _totalXp = max(_totalXp, readInt('totalXp', 0, 10000000));
    final cloudSolved = readInt('casesSolved', 0, 1000000);
    final cloudCorrect = readInt('casesCorrect', 0, cloudSolved);
    if (cloudSolved > _casesSolved) {
      _casesSolved = cloudSolved;
      _casesCorrect = max(_casesCorrect, cloudCorrect).clamp(0, _casesSolved);
    } else if (cloudSolved == _casesSolved) {
      _casesCorrect = max(_casesCorrect, cloudCorrect).clamp(0, _casesSolved);
    }

    _shiftsCompleted = max(_shiftsCompleted, readInt('shiftsCompleted', 0, 100000));
    _bestStreak = max(_bestStreak, readInt('bestStreak', 0, 10000));
    _dailyStreak = max(_dailyStreak, readInt('dailyStreak', 0, 10000));
    _bestBlitzScore = max(_bestBlitzScore, readInt('bestBlitzScore', 0, 100000));

    final updatedMasteryKeys = <String>[];
    final rawMastery = data['moduleMastery'];
    if (rawMastery is Map) {
      for (final key in _moduleMastery.keys) {
        final v = rawMastery[key];
        if (v is num) {
          _moduleMastery[key] =
              max(_moduleMastery[key] ?? 0, v.toInt().clamp(0, 100));
          updatedMasteryKeys.add(key);
        }
      }
    }

    final rawBadges = data['unlockedBadges'];
    if (rawBadges is List) {
      for (final item in rawBadges) {
        if (item is String && item.isNotEmpty && _unlockedBadges.length < 20) {
          _unlockedBadges.add(item);
        }
      }
    }

    for (final key in updatedMasteryKeys) {
      await _prefs?.setInt('$_kMasteryPrefix$key', _moduleMastery[key]!);
    }
    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kSolved, _casesSolved);
    await _prefs?.setInt(_kCorrect, _casesCorrect);
    await _prefs?.setInt(_kShifts, _shiftsCompleted);
    await _prefs?.setInt(_kBestStreak, _bestStreak);
    await _prefs?.setInt(_kDailyStreak, _dailyStreak);
    await _prefs?.setInt(_kBestBlitzScore, _bestBlitzScore);
    await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
    notifyListeners();
  }

  Future<void> recordMissedQuestion(String questionId) async {
    if (questionId.isEmpty || questionId.startsWith('dyn_')) return;
    if (_mistakeIds.add(questionId)) {
      await _prefs?.setStringList(_kMistakes, _mistakeIds.toList());
      notifyListeners();
    }
  }

  Future<void> clearMissedQuestion(String questionId) async {
    if (_mistakeIds.remove(questionId)) {
      _mistakesClearedCount += 1;
      await _prefs?.setStringList(_kMistakes, _mistakeIds.toList());
      await _prefs?.setInt(_kMistakesCleared, _mistakesClearedCount);
      if (_mistakesClearedCount >= 5) {
        _unlockedBadges.add('badge_error_crusher');
        await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
      }
      notifyListeners();
      onProgressChanged?.call();
    }
  }

  Future<bool> buyStreakFreeze() async {
    if (_clinicalCoins < costStreakFreeze ||
        _streakFreezes >= maxStreakFreezes) {
      return false;
    }
    _clinicalCoins -= costStreakFreeze;
    _streakFreezes += 1;
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kStreakFreezes, _streakFreezes);
    notifyListeners();
    return true;
  }

  Future<bool> buyXpBooster() async {
    if (_clinicalCoins < costXpBooster || _xpBoostShiftsLeft >= 5) {
      return false;
    }
    _clinicalCoins -= costXpBooster;
    _xpBoostShiftsLeft += 1;
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kXpBoostShifts, _xpBoostShiftsLeft);
    notifyListeners();
    return true;
  }

  Future<bool> buyFiftyFiftyPack() async {
    if (_clinicalCoins < costFiftyFiftyPack || _fiftyFiftyCount >= 99) {
      return false;
    }
    _clinicalCoins -= costFiftyFiftyPack;
    _fiftyFiftyCount = min(99, _fiftyFiftyCount + 3);
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kFiftyFifty, _fiftyFiftyCount);
    notifyListeners();
    return true;
  }

  Future<bool> buyHeartRefillWithCoins() async {
    if (_clinicalCoins < costHeartRefill || _hearts >= maxHearts) {
      return false;
    }
    _clinicalCoins -= costHeartRefill;
    _hearts = maxHearts;
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kHearts, _hearts);
    notifyListeners();
    return true;
  }

  Future<void> addBonusCoins(int coins) async {
    if (coins <= 0) return;
    _clinicalCoins += coins;
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    notifyListeners();
  }

  /// Grants +50 NP Coins from an opt-in Shop Rewarded Ad (capped at 3/day) and
  /// advances the 3-step Daily Ad Milestone track toward the Mega Clinical Chest.
  Future<bool> grantCoinChestFromAd([DateTime? now]) async {
    final today = _todayIso(now);
    if (!_isSameOrAfter(_adChestDate, today)) {
      _adChestDate = today;
      _adChestSteps = 0;
      _adChestMegaClaimed = false;
    }
    if (_adChestSteps >= adMilestoneTarget) {
      return false;
    }
    _clinicalCoins += adCoinChestReward;
    _adChestSteps += 1;
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setString(_kAdChestDate, _adChestDate!);
    await _prefs?.setInt(_kAdChestSteps, _adChestSteps);
    await _prefs?.setBool(_kAdChestMegaClaimed, _adChestMegaClaimed);
    notifyListeners();
    onProgressChanged?.call();
    return true;
  }

  /// Claims the 3/3 Daily Ad Milestone Mega Chest (+150 NP Coins, +1 Streak Freeze, +1 2× XP Booster).
  Future<bool> claimDailyMegaChest([DateTime? now]) async {
    final today = _todayIso(now);
    if (!_isSameOrAfter(_adChestDate, today) ||
        _adChestSteps < adMilestoneTarget ||
        _adChestMegaClaimed) {
      return false;
    }
    _adChestMegaClaimed = true;
    _clinicalCoins += 150;
    _streakFreezes = min(maxStreakFreezes, _streakFreezes + 1);
    _xpBoostShiftsLeft = min(5, _xpBoostShiftsLeft + 1);
    await _prefs?.setBool(_kAdChestMegaClaimed, true);
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kStreakFreezes, _streakFreezes);
    await _prefs?.setInt(_kXpBoostShifts, _xpBoostShiftsLeft);
    notifyListeners();
    onProgressChanged?.call();
    return true;
  }

  /// Applies a won slice from the Daily Clinical Bonus Wheel (1 free spin + up to 3 opt-in Ad spins/day).
  Future<bool> claimWheelReward({
    int xp = 0,
    int coins = 0,
    int streakFreezes = 0,
    int xpBoosters = 0,
    int fiftyFiftyKits = 0,
    bool refillHearts = false,
    required bool viaAd,
    DateTime? now,
  }) async {
    final ts = now ?? DateTime.now();
    final today = _todayIso(ts);
    if (!_isSameOrAfter(_spinDate, today)) {
      _spinDate = today;
      _freeSpinUsed = false;
      _adSpinsUsed = 0;
    }

    if (viaAd) {
      if (_adSpinsUsed >= maxDailyAdSpins) return false;
      _adSpinsUsed += 1;
    } else {
      if (_freeSpinUsed) return false;
      _freeSpinUsed = true;
    }

    if (xp > 0) _totalXp += xp;
    if (coins > 0) _clinicalCoins += coins;
    if (streakFreezes > 0) {
      _streakFreezes = min(maxStreakFreezes, _streakFreezes + streakFreezes);
    }
    if (xpBoosters > 0) {
      _xpBoostShiftsLeft = min(5, _xpBoostShiftsLeft + xpBoosters);
    }
    if (fiftyFiftyKits > 0) {
      _fiftyFiftyCount = min(99, _fiftyFiftyCount + fiftyFiftyKits);
    }
    if (refillHearts) {
      _hearts = maxHearts;
    }

    await _prefs?.setString(_kSpinDate, _spinDate!);
    await _prefs?.setBool(_kFreeSpinUsed, _freeSpinUsed);
    await _prefs?.setInt(_kAdSpinsUsed, _adSpinsUsed);
    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kStreakFreezes, _streakFreezes);
    await _prefs?.setInt(_kXpBoostShifts, _xpBoostShiftsLeft);
    await _prefs?.setInt(_kFiftyFifty, _fiftyFiftyCount);
    await _prefs?.setInt(_kHearts, _hearts);
    await _recordDailyActivity(delta: 1, now: ts);

    notifyListeners();
    onProgressChanged?.call();
    onActivityEvent?.call(
      'daily_spin',
      'bonus_wheel',
      detail: viaAd ? 'ad_spin' : 'free_spin',
      xpEarned: xp,
    );
    return true;
  }

  /// Uses 1 stored 50:50 lifeline kit, or spends 25 Coins if no kits remain.
  Future<bool> consumeFiftyFifty() async {
    if (_fiftyFiftyCount > 0) {
      _fiftyFiftyCount -= 1;
      await _prefs?.setInt(_kFiftyFifty, _fiftyFiftyCount);
      notifyListeners();
      return true;
    }
    if (_clinicalCoins >= costDirectFiftyFifty) {
      _clinicalCoins -= costDirectFiftyFifty;
      await _prefs?.setInt(_kCoins, _clinicalCoins);
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Records a completed 3-stage Patient Case Simulator workup with 1-3 stars.
  Future<void> recordPatientCaseResult({
    required String caseId,
    required int stars,
    required int earnedXp,
    required int earnedCoins,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final clampedStars = stars.clamp(1, 3);
    final prev = _caseStars[caseId] ?? 0;
    final starImproved = clampedStars > prev;
    if (starImproved) {
      _caseStars[caseId] = clampedStars;
    }

    int effectiveXp = earnedXp;
    bool usedXpBoost = false;
    if (_xpBoostShiftsLeft > 0) {
      effectiveXp = earnedXp * 2;
      _xpBoostShiftsLeft = max(0, _xpBoostShiftsLeft - 1);
      usedXpBoost = true;
    }

    _totalXp += effectiveXp;
    _clinicalCoins += earnedCoins;
    _shiftsCompleted += 1;
    _unlockedBadges.add('badge_first_shift');
    if (totalCaseStars >= 9) {
      _unlockedBadges.add('badge_case_master');
    }

    _rolloverQuestsIfNeeded(now);
    _questShiftDone = true;
    _questLabDone = true;
    if (clampedStars >= 2) {
      _questHighAccDone = true;
    }

    if (starImproved) {
      await _prefs?.setInt('$_kCaseStarPrefix$caseId', clampedStars);
    }
    if (usedXpBoost) {
      await _prefs?.setInt(_kXpBoostShifts, _xpBoostShiftsLeft);
    }
    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kShifts, _shiftsCompleted);
    await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
    await _persistQuests();
    await _recordDailyActivity(delta: 3, now: now);

    notifyListeners();
    onProgressChanged?.call();
    onActivityEvent?.call(
      'case_complete',
      'patient_cases',
      detail: '$caseId:${clampedStars}star',
      score: clampedStars,
      total: 3,
      xpEarned: effectiveXp,
    );
  }

  /// Schedules a clinical flashcard using the FSRS-inspired algorithm (Anki style),
  /// awards XP & NP Coins for successful recall, logs heatmap activity, and unlocks
  /// `badge_srs_master` once 10 reviews are completed.
  Future<SrsCardState> recordSrsReview({
    required String cardId,
    required SrsRating rating,
    DateTime? now,
  }) async {
    final ts = now ?? DateTime.now();
    final prev = srsStateFor(cardId);
    final updated = prev.schedule(rating, now: ts);
    _srsCards[cardId] = updated;
    _srsTotalReviews += 1;

    if (rating != SrsRating.again) {
      _totalXp += 15;
      _clinicalCoins += 5;
      await _prefs?.setInt(_kXp, _totalXp);
      await _prefs?.setInt(_kCoins, _clinicalCoins);
    }

    if (_srsTotalReviews >= 10 || srsMasteredCount >= 5) {
      _unlockedBadges.add('badge_srs_master');
      await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
    }

    await _prefs?.setInt(_kSrsReviews, _srsTotalReviews);
    await _prefs?.setString(
      _kSrsCards,
      json.encode({
        for (final entry in _srsCards.entries) entry.key: entry.value.toJson(),
      }),
    );

    _rolloverQuestsIfNeeded(ts);
    _questLabDone = true;
    await _persistQuests();
    await _recordDailyActivity(delta: 1, now: ts);

    notifyListeners();
    onProgressChanged?.call();
    onActivityEvent?.call(
      'srs_review',
      'srs_flashcards',
      detail: '$cardId:${rating.name}',
      score: rating == SrsRating.again ? 0 : 1,
      total: 1,
      xpEarned: rating == SrsRating.again ? 0 : 15,
    );
    return updated;
  }

  Future<void> _recordDailyActivity({int delta = 1, DateTime? now}) async {
    final ts = now ?? DateTime.now();
    final key = _dateIso(ts);
    _activityLog[key] = (_activityLog[key] ?? 0) + max(1, delta);

    // Prune entries older than 120 calendar days to keep SharedPreferences compact
    final cutoff = _dateIso(_subtractCalendarDays(ts, 120));
    _activityLog.removeWhere((k, _) => k.compareTo(cutoff) < 0);

    await _prefs?.setString(_kActivityLog, json.encode(_activityLog));
  }

  Future<void> applyRemoveAdsEntitlement() async {
    _hasRemoveAds = true;
    await _prefs?.setBool(_kHasRemoveAds, true);
    AdService.instance.setEntitlements(
      isAdFree: isAdFree,
      isProVip: _isProSubscriber,
    );
    notifyListeners();
  }

  Future<void> applyProSubscriptionEntitlement(String planId) async {
    _isProSubscriber = true;
    _proPlanId = planId;
    _hearts = maxHearts;
    await _prefs?.setBool(_kIsProSubscriber, true);
    await _prefs?.setString(_kProPlanId, planId);
    await _prefs?.setInt(_kHearts, _hearts);
    AdService.instance.setEntitlements(
      isAdFree: isAdFree,
      isProVip: true,
    );
    notifyListeners();
  }

  Future<void> revokeProSubscriptionEntitlement() async {
    _isProSubscriber = false;
    _proPlanId = null;
    await _prefs?.setBool(_kIsProSubscriber, false);
    await _prefs?.remove(_kProPlanId);
    AdService.instance.setEntitlements(
      isAdFree: isAdFree,
      isProVip: false,
    );
    notifyListeners();
  }

  /// Idempotently delivers consumable NP Coin packs from Google Play Billing.
  Future<bool> grantPurchasedCoinPack({
    required String productId,
    required int coins,
    String? transactionId,
  }) async {
    if (coins <= 0) return false;
    final txKey = (transactionId != null && transactionId.isNotEmpty)
        ? '$productId::$transactionId'
        : null;
    if (txKey != null && _processedTxIds.contains(txKey)) {
      return false;
    }
    // Mutate synchronously BEFORE any await to close concurrent double-credit races.
    if (txKey != null) {
      _processedTxIds.add(txKey);
      // Keep bounded to the most recent 60 purchase IDs
      final list = _processedTxIds.toList();
      if (list.length > 60) {
        list.removeRange(0, list.length - 60);
        _processedTxIds
          ..clear()
          ..addAll(list);
      }
    }
    _clinicalCoins += coins;
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    if (txKey != null) {
      await _prefs?.setStringList(_kProcessedTxIds, _processedTxIds.toList());
    }
    notifyListeners();
    onProgressChanged?.call();
    return true;
  }

  /// Completes a structured ENP Training Academy lesson. First completion awards
  /// XP (with Pro VIP +50% bonus) and NP Coins, logs study heatmap activity, marks
  /// the daily lab quest done, and unlocks `badge_academy` when all lessons finish.
  /// Re-taking an already completed lesson is free and idempotent.
  Future<({int xpAwarded, int coinsAwarded, bool isFirstCompletion})>
      completeTrainingLesson({
    required String lessonId,
    int xpReward = 60,
    int coinReward = 25,
    bool doubled = false,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final isFirst = !_completedLessons.contains(lessonId);

    var xpAwarded = 0;
    var coinsAwarded = 0;
    if (isFirst) {
      _completedLessons.add(lessonId);
      final baseXp = _isProSubscriber ? (xpReward * 1.5).round() : xpReward;
      xpAwarded = doubled ? baseXp * 2 : baseXp;
      coinsAwarded = doubled ? coinReward * 2 : coinReward;
      if (doubled) _doubledLessons.add(lessonId);
      _totalXp += xpAwarded;
      _clinicalCoins += coinsAwarded;
      if (_completedLessons.length >= TrainingCurriculum.lessons.length) {
        _unlockedBadges.add('badge_academy');
      }
    } else if (doubled && !_doubledLessons.contains(lessonId)) {
      _doubledLessons.add(lessonId);
      final baseXp = _isProSubscriber ? (xpReward * 1.5).round() : xpReward;
      xpAwarded = baseXp;
      coinsAwarded = coinReward;
      _totalXp += xpAwarded;
      _clinicalCoins += coinsAwarded;
    }

    _rolloverQuestsIfNeeded(now);
    _questLabDone = true;

    await _prefs?.setStringList(_kCompletedLessons, _completedLessons.toList());
    if (xpAwarded > 0) {
      await _prefs?.setInt(_kXp, _totalXp);
    }
    if (coinsAwarded > 0) {
      await _prefs?.setInt(_kCoins, _clinicalCoins);
    }
    if (_unlockedBadges.contains('badge_academy')) {
      await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
    }
    await _persistQuests();
    await _recordDailyActivity(delta: isFirst ? 2 : 1, now: now);

    notifyListeners();
    onProgressChanged?.call();
    onActivityEvent?.call(
      'lesson_complete',
      'training_academy',
      detail: lessonId,
      score: 1,
      total: 1,
      xpEarned: xpAwarded,
    );
    return (
      xpAwarded: xpAwarded,
      coinsAwarded: coinsAwarded,
      isFirstCompletion: isFirst,
    );
  }

  /// Sets a sanitized, strictly PII-free technician callsign (max 24 chars,
  /// raw email domains stripped) synced to Cloud Firestore & Global Leaderboard.
  Future<void> setCustomNickname(String raw) async {
    var clean = raw.trim();
    if (clean.contains('@')) {
      clean = clean.split('@').first.trim();
    }
    clean = clean.replaceAll(RegExp(r'\s+'), ' ');
    final runes = clean.runes;
    if (runes.length > 24) {
      clean = String.fromCharCodes(runes.take(24)).trim();
    }
    if (_customNickname == clean) return;
    _customNickname = clean;
    if (clean.isEmpty) {
      await _prefs?.remove(_kNickname);
    } else {
      await _prefs?.setString(_kNickname, clean);
    }
    notifyListeners();
    onProgressChanged?.call();
  }

  /// Claims today's escalating 7-Day Clinical Login Calendar reward (idempotent
  /// once per calendar day; optionally doubled via opt-in Rewarded Ad).
  Future<bool> claimDailyLoginReward({
    bool doubled = false,
    DateTime? now,
  }) async {
    final ts = now ?? DateTime.now();
    final today = _todayIso(ts);
    if (_isSameOrAfter(_lastLoginRewardDate, today)) {
      return false;
    }
    final dayIdx = _loginCalendarDay >= 7 ? 0 : _loginCalendarDay.clamp(0, 6);
    final reward = dailyLoginRewards[dayIdx];
    final mult = doubled ? 2 : 1;
    final xpGain = reward.xp * mult;
    final coinGain = reward.coins * mult;

    _lastLoginRewardDate = today;
    _loginCalendarDay = dayIdx + 1;
    _totalXp += xpGain;
    _clinicalCoins += coinGain;
    if (reward.fiftyFifty > 0) {
      _fiftyFiftyCount = min(99, _fiftyFiftyCount + reward.fiftyFifty);
    }
    if (reward.streakFreeze > 0) {
      _streakFreezes =
          min(maxStreakFreezes, _streakFreezes + reward.streakFreeze);
    }
    if (reward.xpBoost > 0) {
      _xpBoostShiftsLeft = min(5, _xpBoostShiftsLeft + reward.xpBoost);
    }

    await _prefs?.setString(_kLoginDate, today);
    await _prefs?.setInt(_kLoginDay, _loginCalendarDay);
    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kFiftyFifty, _fiftyFiftyCount);
    await _prefs?.setInt(_kStreakFreezes, _streakFreezes);
    await _prefs?.setInt(_kXpBoostShifts, _xpBoostShiftsLeft);
    await _recordDailyActivity(delta: 1, now: ts);

    notifyListeners();
    onProgressChanged?.call();
    onActivityEvent?.call(
      'login_calendar',
      'daily_rewards',
      detail: 'day_${dayIdx + 1}${doubled ? '_2x' : ''}',
      score: dayIdx + 1,
      total: 7,
      xpEarned: xpGain,
    );
    return true;
  }

  /// Records a completed timed ABRET/ENF Board Mock Exam (30 or 50 questions),
  /// updates per-domain mastery, awards XP/Coins, and unlocks `badge_board_certified`
  /// on passing (>= 70%).
  Future<({int accuracyPct, bool passed, int xpAwarded, int coinsAwarded})>
      recordBoardExamResult({
    required int totalQuestions,
    required int correctAnswers,
    required Map<GameModuleId, ({int correct, int total})> domainScores,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final safeTotal = max(1, totalQuestions);
    final safeCorrect = correctAnswers.clamp(0, safeTotal);
    final pct = ((safeCorrect / safeTotal) * 100).round().clamp(0, 100);
    final passed = pct >= 70;

    var xpAwarded = max(50, safeCorrect * 15 + (passed ? 150 : 0));
    if (_isProSubscriber) {
      xpAwarded = (xpAwarded * 1.5).round();
    }
    final coinsAwarded = safeCorrect * 4 + (passed ? 60 : 15);

    _totalXp += xpAwarded;
    _clinicalCoins += coinsAwarded;
    _casesSolved += safeTotal;
    _casesCorrect += safeCorrect;
    _shiftsCompleted += 1;
    _bestBoardExamPct = max(_bestBoardExamPct, pct);
    if (passed) {
      _boardExamsPassed += 1;
      _unlockedBadges.add('badge_board_certified');
    }
    _unlockedBadges.add('badge_first_shift');

    for (final entry in domainScores.entries) {
      if (entry.value.total <= 0) continue;
      final domainPct =
          ((entry.value.correct / entry.value.total) * 100).round().clamp(0, 100);
      final key = entry.key.storageKey;
      final prev = _moduleMastery[key] ?? 0;
      if (domainPct > prev) {
        _moduleMastery[key] = domainPct;
        await _prefs?.setInt('$_kMasteryPrefix$key', domainPct);
      }
    }

    _rolloverQuestsIfNeeded(now);
    _questShiftDone = true;
    if (pct >= 80) {
      _questHighAccDone = true;
    }

    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kSolved, _casesSolved);
    await _prefs?.setInt(_kCorrect, _casesCorrect);
    await _prefs?.setInt(_kShifts, _shiftsCompleted);
    await _prefs?.setInt(_kBestBoardPct, _bestBoardExamPct);
    await _prefs?.setInt(_kBoardPassed, _boardExamsPassed);
    await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
    await _persistQuests();
    await _recordDailyActivity(delta: max(3, safeCorrect ~/ 3), now: now);

    notifyListeners();
    onProgressChanged?.call();
    onActivityEvent?.call(
      'board_exam_complete',
      'board_exam',
      detail: passed ? 'PASS:$pct%' : 'REVIEW:$pct%',
      score: safeCorrect,
      total: safeTotal,
      xpEarned: xpAwarded,
    );
    return (
      accuracyPct: pct,
      passed: passed,
      xpAwarded: xpAwarded,
      coinsAwarded: coinsAwarded,
    );
  }

  /// Records a completed EEG Artifact Hunter Lab troubleshooting session and
  /// unlocks `badge_artifact_hunter` once >= 5 signals are cleaned.
  Future<({int xpAwarded, int coinsAwarded})> recordArtifactLabResult({
    required int cleanedCount,
    required int totalCases,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final safeTotal = max(1, totalCases);
    final safeCleaned = cleanedCount.clamp(0, safeTotal);

    var xpAwarded = max(30, safeCleaned * 25);
    if (_isProSubscriber) {
      xpAwarded = (xpAwarded * 1.5).round();
    }
    final coinsAwarded = safeCleaned * 10 + (safeCleaned == safeTotal ? 25 : 0);

    _totalXp += xpAwarded;
    _clinicalCoins += coinsAwarded;
    _artifactsCleaned += safeCleaned;
    if (safeCleaned >= 5 || _artifactsCleaned >= 6) {
      _unlockedBadges.add('badge_artifact_hunter');
    }

    _rolloverQuestsIfNeeded(now);
    _questLabDone = true;

    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setInt(_kArtifactsCleaned, _artifactsCleaned);
    await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
    await _persistQuests();
    await _recordDailyActivity(delta: max(2, safeCleaned), now: now);

    notifyListeners();
    onProgressChanged?.call();
    onActivityEvent?.call(
      'artifact_lab_complete',
      'artifact_hunter',
      detail: 'cleaned:$safeCleaned/$safeTotal',
      score: safeCleaned,
      total: safeTotal,
      xpEarned: xpAwarded,
    );
    return (xpAwarded: xpAwarded, coinsAwarded: coinsAwarded);
  }

  /// Records a completed Topomap & FFT qEEG Lab challenge session and unlocks
  /// `badge_qeeg_analyst` on scoring >= 5 correct diagnoses.
  Future<({int xpAwarded, int coinsAwarded})> recordQeegLabResult({
    required int correctCount,
    required int totalCases,
    DateTime? nowOverride,
  }) async {
    final now = nowOverride ?? DateTime.now();
    final safeTotal = max(1, totalCases);
    final safeCorrect = correctCount.clamp(0, safeTotal);

    var xpAwarded = max(35, safeCorrect * 25);
    if (_isProSubscriber) {
      xpAwarded = (xpAwarded * 1.5).round();
    }
    final coinsAwarded = safeCorrect * 10 + (safeCorrect == safeTotal ? 30 : 0);

    _totalXp += xpAwarded;
    _clinicalCoins += coinsAwarded;
    if (safeCorrect >= 5) {
      _unlockedBadges.add('badge_qeeg_analyst');
    }

    _rolloverQuestsIfNeeded(now);
    _questLabDone = true;

    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kCoins, _clinicalCoins);
    await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
    await _persistQuests();
    await _recordDailyActivity(delta: max(2, safeCorrect), now: now);

    notifyListeners();
    onProgressChanged?.call();
    onActivityEvent?.call(
      'qeeg_lab_complete',
      'qeeg_topomap',
      detail: 'score:$safeCorrect/$safeTotal',
      score: safeCorrect,
      total: safeTotal,
      xpEarned: xpAwarded,
    );
    return (xpAwarded: xpAwarded, coinsAwarded: coinsAwarded);
  }

  Future<void> markReviewPromptHandled() async {
    if (_reviewPromptHandled) return;
    _reviewPromptHandled = true;
    await _prefs?.setBool(_kReviewPrompted, true);
    notifyListeners();
  }

  Future<void> setThemeMode(NeuroThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    await _prefs?.setString(_kThemeMode, mode.storageKey);
    notifyListeners();
  }

  Future<void> cycleThemeMode() async {
    final modes = NeuroThemeMode.values;
    final next = modes[(_themeMode.index + 1) % modes.length];
    await setThemeMode(next);
  }

  Future<void> resetAllProgress() async {
    _totalXp = 0;
    _hearts = maxHearts;
    _casesSolved = 0;
    _casesCorrect = 0;
    _shiftsCompleted = 0;
    _bestStreak = 0;
    _dailyStreak = 0;
    _bestBlitzScore = 0;
    _lastDailyDate = null;
    _lastSupplyDropMs = 0;
    _shiftsSinceInterstitial = 0;
    _questsDate = null;
    _questShiftDone = false;
    _questHighAccDone = false;
    _questLabDone = false;
    _questBonusClaimed = false;
    _mistakesClearedCount = 0;
    _clinicalCoins = 60;
    _streakFreezes = 0;
    _xpBoostShiftsLeft = 0;
    _fiftyFiftyCount = 2;
    _srsTotalReviews = 0;
    _spinDate = null;
    _freeSpinUsed = false;
    _adSpinsUsed = 0;
    _adChestDate = null;
    _adChestSteps = 0;
    _adChestMegaClaimed = false;
    _loginCalendarDay = 0;
    _lastLoginRewardDate = null;
    _bestBoardExamPct = 0;
    _boardExamsPassed = 0;
    _artifactsCleaned = 0;
    _srsCards.clear();
    _activityLog.clear();
    _unlockedBadges.clear();
    _mistakeIds.clear();
    _completedLessons.clear();
    _doubledLessons.clear();
    for (final key in _moduleMastery.keys) {
      _moduleMastery[key] = 0;
      await _prefs?.remove('$_kMasteryPrefix$key');
    }
    for (final id in patientCaseIds) {
      _caseStars[id] = 0;
      await _prefs?.remove('$_kCaseStarPrefix$id');
    }
    await _prefs?.remove(_kXp);
    await _prefs?.remove(_kHearts);
    await _prefs?.remove(_kSolved);
    await _prefs?.remove(_kCorrect);
    await _prefs?.remove(_kShifts);
    await _prefs?.remove(_kBestStreak);
    await _prefs?.remove(_kDailyStreak);
    await _prefs?.remove(_kBestBlitzScore);
    await _prefs?.remove(_kLastDailyDate);
    await _prefs?.remove(_kLastSupplyDrop);
    await _prefs?.remove(_kQuestsDate);
    await _prefs?.remove(_kQuestShiftDone);
    await _prefs?.remove(_kQuestHighAccDone);
    await _prefs?.remove(_kQuestLabDone);
    await _prefs?.remove(_kQuestBonusClaimed);
    await _prefs?.remove(_kBadges);
    await _prefs?.remove(_kMistakes);
    await _prefs?.remove(_kMistakesCleared);
    await _prefs?.remove(_kCoins);
    await _prefs?.remove(_kStreakFreezes);
    await _prefs?.remove(_kXpBoostShifts);
    await _prefs?.remove(_kFiftyFifty);
    await _prefs?.remove(_kSrsCards);
    await _prefs?.remove(_kSrsReviews);
    await _prefs?.remove(_kActivityLog);
    await _prefs?.remove(_kSpinDate);
    await _prefs?.remove(_kFreeSpinUsed);
    await _prefs?.remove(_kAdSpinsUsed);
    await _prefs?.remove(_kAdChestDate);
    await _prefs?.remove(_kAdChestSteps);
    await _prefs?.remove(_kAdChestMegaClaimed);
    await _prefs?.remove(_kCompletedLessons);
    await _prefs?.remove(_kLoginDay);
    await _prefs?.remove(_kLoginDate);
    await _prefs?.remove(_kBestBoardPct);
    await _prefs?.remove(_kBoardPassed);
    await _prefs?.remove(_kArtifactsCleaned);
    notifyListeners();
  }
}
