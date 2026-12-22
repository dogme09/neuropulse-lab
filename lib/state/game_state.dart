import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/clinical_models.dart';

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

  static const Duration supplyDropCooldown = Duration(hours: 4);

  SharedPreferences? _prefs;

  String _languageCode = 'en'; // English-first base architecture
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
  bool _hide1020Labels = false;
  bool _legalAccepted = false;
  bool _isMinorProtected = false;
  bool _nonPersonalizedAdsOnly = false;
  int _lastSupplyDropMs = 0;
  int _shiftsSinceInterstitial = 0;

  final Map<String, int> _moduleMastery = {
    GameModuleId.tenTwenty.storageKey: 0,
    GameModuleId.eegLab.storageKey: 0,
    GameModuleId.emgNcs.storageKey: 0,
    GameModuleId.psgSafety.storageKey: 0,
  };

  final Set<String> _unlockedBadges = {};

  String get languageCode => _languageCode;
  int get totalXp => _totalXp;
  int get hearts => _hearts;
  int get casesSolved => _casesSolved;
  int get casesCorrect => _casesCorrect;
  int get shiftsCompleted => _shiftsCompleted;
  int get bestStreak => _bestStreak;
  int get dailyStreak => _dailyStreak;
  int get bestBlitzScore => _bestBlitzScore;
  bool get isDailyCompletedToday => _lastDailyDate == _todayIso();
  bool get hapticsEnabled => _hapticsEnabled;
  bool get hide1020Labels => _hide1020Labels;
  bool get legalAccepted => _legalAccepted;
  bool get isMinorProtected => _isMinorProtected;
  bool get nonPersonalizedAdsOnly => _isMinorProtected || _nonPersonalizedAdsOnly;
  bool get canClaimSupplyDrop {
    if (_lastSupplyDropMs == 0) return true;
    final elapsed = DateTime.now().millisecondsSinceEpoch - _lastSupplyDropMs;
    return elapsed >= supplyDropCooldown.inMilliseconds;
  }

  Set<String> get unlockedBadges => Set.unmodifiable(_unlockedBadges);

  static String _dateIso(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static String _todayIso([DateTime? now]) => _dateIso(now ?? DateTime.now());

  double get overallAccuracy =>
      _casesSolved == 0 ? 0.0 : (_casesCorrect / _casesSolved) * 100.0;

  int masteryFor(GameModuleId module) =>
      _moduleMastery[module.storageKey] ?? 0;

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
    _hide1020Labels = _prefs?.getBool(_kHide1020) ?? false;
    _legalAccepted = _prefs?.getBool(_kLegalAccepted) ?? false;
    _isMinorProtected = _prefs?.getBool(_kMinorProtected) ?? false;
    _nonPersonalizedAdsOnly = _prefs?.getBool(_kNonPersonalizedAds) ?? false;
    _lastSupplyDropMs = _prefs?.getInt(_kLastSupplyDrop) ?? 0;

    for (final key in _moduleMastery.keys) {
      _moduleMastery[key] = _prefs?.getInt('$_kMasteryPrefix$key') ?? 0;
    }

    final savedBadges = _prefs?.getStringList(_kBadges) ?? [];
    _unlockedBadges
      ..clear()
      ..addAll(savedBadges);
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
    _lastSupplyDropMs = DateTime.now().millisecondsSinceEpoch;
    _totalXp += 100;
    _hearts = maxHearts;
    await _prefs?.setInt(_kLastSupplyDrop, _lastSupplyDropMs);
    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kHearts, _hearts);
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    if (_languageCode == code) return;
    _languageCode = code;
    await _prefs?.setString(_kLang, code);
    notifyListeners();
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    await _prefs?.setBool(_kHaptics, value);
    notifyListeners();
  }

  Future<void> setHide1020Labels(bool value) async {
    _hide1020Labels = value;
    await _prefs?.setBool(_kHide1020, value);
    notifyListeners();
  }

  Future<void> spendHeart() async {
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
    notifyListeners();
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
    _totalXp += earnedXp;
    _casesSolved += totalQuestions;
    _casesCorrect += correctAnswers;
    _shiftsCompleted += 1;
    _bestStreak = max(_bestStreak, sessionBestStreak);

    // Handle Daily Clinical Shift streak & +100 XP bonus
    if (module == GameModuleId.dailyChallenge) {
      final now = nowOverride ?? DateTime.now();
      final today = _todayIso(now);
      final yesterday = _dateIso(now.subtract(const Duration(days: 1)));
      if (_lastDailyDate != today) {
        _dailyStreak = (_lastDailyDate == yesterday) ? _dailyStreak + 1 : 1;
        _lastDailyDate = today;
        _totalXp += 100;
        await _prefs?.setInt(_kDailyStreak, _dailyStreak);
        await _prefs?.setString(_kLastDailyDate, today);
      }
    }

    final accuracyPct = totalQuestions == 0
        ? 0
        : ((correctAnswers / totalQuestions) * 100).round();

    if (module != GameModuleId.examShift &&
        module != GameModuleId.dailyChallenge) {
      final prev = _moduleMastery[module.storageKey] ?? 0;
      final blended = max(prev, ((prev * 0.35) + (accuracyPct * 0.65)).round())
          .clamp(0, 100);
      _moduleMastery[module.storageKey] = max(prev, max(accuracyPct, blended));
      await _prefs?.setInt(
        '$_kMasteryPrefix${module.storageKey}',
        _moduleMastery[module.storageKey]!,
      );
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

    // Soft heart recovery (+1 heart) when completing a shift with >= 70%
    if (accuracyPct >= 70 && _hearts < maxHearts) {
      _hearts = min(maxHearts, _hearts + 1);
    }

    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kHearts, _hearts);
    await _prefs?.setInt(_kSolved, _casesSolved);
    await _prefs?.setInt(_kCorrect, _casesCorrect);
    await _prefs?.setInt(_kShifts, _shiftsCompleted);
    await _prefs?.setInt(_kBestStreak, _bestStreak);
    await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());

    _shiftsSinceInterstitial++;
    final shouldShowInterstitial = _shiftsSinceInterstitial >= 2;
    if (shouldShowInterstitial) {
      _shiftsSinceInterstitial = 0;
    }

    notifyListeners();
    return shouldShowInterstitial;
  }

  Future<void> recordBlitzResult({
    required int score,
    required int solved,
    required int correct,
    required int bestSessionStreak,
  }) async {
    _bestBlitzScore = max(_bestBlitzScore, score);
    _totalXp += max(20, score ~/ 2);
    _casesSolved += solved;
    _casesCorrect += correct;
    _shiftsCompleted += 1;
    _bestStreak = max(_bestStreak, bestSessionStreak);
    _unlockedBadges.add('badge_first_shift');
    if (score >= 250) {
      _unlockedBadges.add('badge_blitz');
    }
    await _prefs?.setInt(_kBestBlitzScore, _bestBlitzScore);
    await _prefs?.setInt(_kXp, _totalXp);
    await _prefs?.setInt(_kSolved, _casesSolved);
    await _prefs?.setInt(_kCorrect, _casesCorrect);
    await _prefs?.setInt(_kShifts, _shiftsCompleted);
    await _prefs?.setInt(_kBestStreak, _bestStreak);
    await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
    notifyListeners();
  }

  Future<void> unlockBadge(String badgeId) async {
    if (_unlockedBadges.add(badgeId)) {
      await _prefs?.setStringList(_kBadges, _unlockedBadges.toList());
      notifyListeners();
    }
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
    _unlockedBadges.clear();
    for (final key in _moduleMastery.keys) {
      _moduleMastery[key] = 0;
      await _prefs?.remove('$_kMasteryPrefix$key');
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
    await _prefs?.remove(_kBadges);
    notifyListeners();
  }
}
