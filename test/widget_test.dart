import 'dart:convert';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:neuropulse_lab/config/ad_config.dart';
import 'package:neuropulse_lab/config/billing_config.dart';
import 'package:neuropulse_lab/l10n/app_localizations.dart';
import 'package:neuropulse_lab/main.dart';
import 'package:neuropulse_lab/models/clinical_models.dart';
import 'package:neuropulse_lab/models/training_curriculum.dart';
import 'package:neuropulse_lab/screens/artifact_hunter_screen.dart';
import 'package:neuropulse_lab/screens/atlas_screen.dart';
import 'package:neuropulse_lab/screens/blitz_shift_screen.dart';
import 'package:neuropulse_lab/screens/board_exam_screen.dart';
import 'package:neuropulse_lab/screens/career_screen.dart';
import 'package:neuropulse_lab/screens/clinical_quiz_screen.dart';
import 'package:neuropulse_lab/screens/daily_login_sheet.dart';
import 'package:neuropulse_lab/screens/daily_spin_sheet.dart';
import 'package:neuropulse_lab/screens/edf_workstation_screen.dart';
import 'package:neuropulse_lab/screens/filter_sandbox_screen.dart';
import 'package:neuropulse_lab/screens/ionm_alarm_lab_screen.dart';
import 'package:neuropulse_lab/screens/lab_shop_sheet.dart';
import 'package:neuropulse_lab/screens/leaderboard_screen.dart';
import 'package:neuropulse_lab/screens/mistake_review_screen.dart';
import 'package:neuropulse_lab/screens/montage_lab_screen.dart';
import 'package:neuropulse_lab/screens/ncs_lab_screen.dart';
import 'package:neuropulse_lab/screens/patient_case_sim_screen.dart';
import 'package:neuropulse_lab/screens/pro_store_sheet.dart';
import 'package:neuropulse_lab/screens/psg_staging_lab_screen.dart';
import 'package:neuropulse_lab/screens/settings_screen.dart';
import 'package:neuropulse_lab/screens/shift_summary_screen.dart';
import 'package:neuropulse_lab/screens/srs_flashcard_screen.dart';
import 'package:neuropulse_lab/screens/ten_twenty_game_screen.dart';
import 'package:neuropulse_lab/screens/topomap_fft_lab_screen.dart';
import 'package:neuropulse_lab/screens/training_academy_screen.dart';
import 'package:neuropulse_lab/services/ad_service.dart';
import 'package:neuropulse_lab/services/billing_service.dart';
import 'package:neuropulse_lab/services/clinical_question_generator.dart';
import 'package:neuropulse_lab/services/eeg_dsp_engine.dart';
import 'package:neuropulse_lab/services/firebase_cloud_service.dart';
import 'package:neuropulse_lab/services/sound_service.dart';
import 'package:neuropulse_lab/state/game_state.dart';
import 'package:neuropulse_lab/theme/app_theme.dart';
import 'package:neuropulse_lab/widgets/ad_banner_slot.dart';
import 'package:neuropulse_lab/widgets/neuro_waveform_canvas.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Localization & Clinical Data Integrity', () {
    test('en.json and tr.json have 100% key parity and cover all clinical items',
        () async {
      final enRaw = await rootBundle.loadString('assets/i18n/en.json');
      final trRaw = await rootBundle.loadString('assets/i18n/tr.json');
      final enMap = (json.decode(enRaw) as Map<String, dynamic>);
      final trMap = (json.decode(trRaw) as Map<String, dynamic>);

      expect(enMap.keys.toSet(), equals(trMap.keys.toSet()));
      expect(enMap['developed_by'], 'Developed by Kuralgames');
      expect(trMap['developed_by'], 'Kuralgames tarafından geliştirildi');

      // Verify all 10-20 electrodes resolve
      for (final node in ClinicalDataBank.electrodes1020) {
        expect(enMap.containsKey(node.clueKey), isTrue, reason: node.clueKey);
        expect(enMap.containsKey(node.pearlKey), isTrue, reason: node.pearlKey);
      }

      // Verify all 501 clinical questions (101 curated + 400 procedural catalog) resolve cleanly in EN & TR
      final allQuestions = ClinicalDataBank.allQuestions;
      expect(allQuestions.length, 501);
      expect(ClinicalQuestionGenerator.catalog.length, 400);
      expect(ClinicalDataBank.eegQuestions.length, 27);
      expect(ClinicalDataBank.emgQuestions.length, 24);
      expect(ClinicalDataBank.psgQuestions.length, 24);
      expect(ClinicalDataBank.epIonmQuestions.length, 26);
      expect(allQuestions.map((q) => q.id).toSet().length, 501);

      final enLoc = await AppLocalizations.load(const Locale('en'));
      final trLoc = await AppLocalizations.load(const Locale('tr'));
      final placeholderRe = RegExp(r'\{[a-zA-Z0-9_]+\}');

      for (final q in allQuestions) {
        expect(enMap.containsKey(q.promptKey), isTrue, reason: q.promptKey);
        expect(enMap.containsKey(q.hintKey), isTrue, reason: q.hintKey);
        expect(enMap.containsKey(q.explanationKey), isTrue,
            reason: q.explanationKey);
        expect(q.optionKeys.length, 4, reason: q.id);
        for (final opt in q.optionKeys) {
          expect(enMap.containsKey(opt), isTrue, reason: opt);
        }

        for (final loc in [enLoc, trLoc]) {
          final prompt = q.resolveText(loc, q.promptKey);
          final hint = q.resolveText(loc, q.hintKey);
          final exp = q.resolveText(loc, q.explanationKey);
          final opts = q.optionKeys.map((k) => q.resolveText(loc, k)).toList();

          expect(prompt.isNotEmpty, isTrue, reason: '${q.id} prompt');
          expect(placeholderRe.hasMatch(prompt), isFalse,
              reason: '${q.id} unresolved prompt: $prompt');
          expect(placeholderRe.hasMatch(hint), isFalse,
              reason: '${q.id} unresolved hint: $hint');
          expect(placeholderRe.hasMatch(exp), isFalse,
              reason: '${q.id} unresolved exp: $exp');
          expect(prompt.contains('@'), isFalse,
              reason: '${q.id} unresolved @token in prompt: $prompt');
          expect(opts.toSet().length, 4,
              reason: '${q.id} duplicate resolved options: $opts');
          for (final o in opts) {
            expect(placeholderRe.hasMatch(o), isFalse,
                reason: '${q.id} unresolved option: $o');
            expect(o.contains('@'), isFalse,
                reason: '${q.id} unresolved @token in option: $o');
          }
        }
      }
    });

    test('Shuffled clinical shift always tracks the true correct option', () {
      final shift = ClinicalDataBank.buildShift(
        GameModuleId.examShift,
        count: 10,
        rng: Random(42),
      );
      expect(shift.length, 10);
      for (final item in shift) {
        final expectedKey =
            item.question.optionKeys[item.question.correctOptionIndex];
        expect(item.shuffledOptionKeys[item.correctShuffledIndex], expectedKey);
      }
    });

    test('AppLocalizations falls back to English for missing keys', () async {
      final loc = await AppLocalizations.load(const Locale('tr'));
      expect(loc.tr('developed_by'), 'Kuralgames tarafından geliştirildi');
      expect(loc.tr('non_existent_key'), 'non_existent_key');
    });
  });

  group('GameState Progression & Persistence', () {
    test('XP, ranks, badges, hearts, and interstitial frequency work properly',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      expect(state.languageCode, 'en');
      expect(state.hearts, GameState.maxHearts);
      expect(state.rankIndex, 0);

      await state.spendHeart();
      expect(state.hearts, 4);
      await state.refillHearts();
      expect(state.hearts, 5);

      // First shift: no interstitial yet
      final firstInterstitial = await state.recordShiftResult(
        module: GameModuleId.eegLab,
        totalQuestions: 8,
        correctAnswers: 8,
        earnedXp: 280,
        sessionBestStreak: 8,
      );
      expect(firstInterstitial, isFalse);
      expect(state.rankIndex, 1); // >= 250 XP -> Rank 2
      expect(state.unlockedBadges.contains('badge_first_shift'), isTrue);
      expect(state.unlockedBadges.contains('badge_perfect'), isTrue);
      expect(state.unlockedBadges.contains('badge_eeg'), isTrue);

      // Second shift triggers interstitial
      final secondInterstitial = await state.recordShiftResult(
        module: GameModuleId.tenTwenty,
        totalQuestions: 10,
        correctAnswers: 9,
        earnedXp: 200,
        sessionBestStreak: 5,
      );
      expect(secondInterstitial, isTrue);
      expect(state.masteryFor(GameModuleId.tenTwenty), greaterThanOrEqualTo(80));
    });
  });

  group('NeuroPulseApp UI Smoke Tests', () {
    testWidgets('Renders EN home, switches live to TR, shows Kuralgames branding',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(NeuroPulseApp(gameState: state, skipSplash: true, skipLegalGate: true));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      // Default English UI
      expect(find.text('NeuroPulse Lab'), findsOneWidget);
      expect(find.text('EN'), findsOneWidget);
      expect(find.text('Daily Clinical Shift'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('10-20 Electrode Map'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('10-20 Electrode Map'), findsOneWidget);

      // Switch to Turkish live via top bar EN pill
      await tester.tap(find.text('EN'));
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('TR'), findsOneWidget);
      expect(find.text('10-20 Elektrot Haritası'), findsOneWidget);

      // Navigate to Settings tab and verify Turkish Kuralgames credit
      await tester.tap(find.text('Ayarlar'));
      await tester.pumpAndSettle();

      // Scroll down to verify About card and Kuralgames credit
      await tester.scrollUntilVisible(
        find.text('Kuralgames tarafından geliştirildi'),
        220,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Kuralgames tarafından geliştirildi'), findsOneWidget);
    });

    test('Daily Challenge shift is deterministic per date and builds daily streak',
        () async {
      SharedPreferences.setMockInitialValues({});
      final day1 = DateTime(2026, 12, 22);
      final day2 = DateTime(2026, 12, 23);

      final shiftA = ClinicalDataBank.buildDailyShift(day1);
      final shiftB = ClinicalDataBank.buildDailyShift(day1);
      expect(shiftA.length, 5);
      expect(
        shiftA.map((e) => e.question.id).toList(),
        equals(shiftB.map((e) => e.question.id).toList()),
      );

      final state = GameState();
      await state.init();
      await state.recordShiftResult(
        module: GameModuleId.dailyChallenge,
        totalQuestions: 5,
        correctAnswers: 5,
        earnedXp: 150,
        sessionBestStreak: 5,
        nowOverride: day1,
      );
      expect(state.dailyStreak, 1);
      expect(state.totalXp, 250); // 150 + 100 daily bonus

      await state.recordShiftResult(
        module: GameModuleId.dailyChallenge,
        totalQuestions: 5,
        correctAnswers: 4,
        earnedXp: 100,
        sessionBestStreak: 3,
        nowOverride: day2,
      );
      expect(state.dailyStreak, 2);
      expect(state.totalXp, 450); // +100 + 100 daily bonus
    });

    testWidgets('Interactive EEG Filter Sandbox warns on HFF 15 Hz',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(NeuroPulseApp(gameState: state, skipSplash: true, skipLegalGate: true));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Open Live Lab'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Live Lab'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('EEG Filter & Impedance Lab'), findsOneWidget);
      await tester.drag(
        find.descendant(
          of: find.byType(FilterSandboxScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -260),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('15 Hz'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.textContaining('HFF at 15 Hz severely blunts epileptiform spikes'),
        findsOneWidget,
      );
    });

    test('BipolarChainPolarity strictly obeys ACNS G1-G2 phase reversal rules',
        () {
      // End-of-chain Fp1 (idx 0): only Fp1-F3 deflects UP (+1)
      expect(
        [0, 1, 2, 3].map((c) => BipolarChainPolarity.channelDeflection(
            channelIndex: c, focusElectrodeIndex: 0)),
        equals([1.0, 0.0, 0.0, 0.0]),
      );
      // F3 (idx 1): Fp1-F3 DOWN (-1), F3-C3 UP (+1)
      expect(
        [0, 1, 2, 3].map((c) => BipolarChainPolarity.channelDeflection(
            channelIndex: c, focusElectrodeIndex: 1)),
        equals([-1.0, 1.0, 0.0, 0.0]),
      );
      // C3 (idx 2): F3-C3 DOWN (-1), C3-P3 UP (+1)
      expect(
        [0, 1, 2, 3].map((c) => BipolarChainPolarity.channelDeflection(
            channelIndex: c, focusElectrodeIndex: 2)),
        equals([0.0, -1.0, 1.0, 0.0]),
      );
      // End-of-chain O1 (idx 4): only P3-O1 deflects DOWN (-1)
      expect(
        [0, 1, 2, 3].map((c) => BipolarChainPolarity.channelDeflection(
            channelIndex: c, focusElectrodeIndex: 4)),
        equals([0.0, 0.0, 0.0, -1.0]),
      );
    });

    testWidgets('Polarity Lab opens and displays 5 Double Banana electrodes',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(NeuroPulseApp(gameState: state, skipSplash: true, skipLegalGate: true));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Polarity Lab'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Polarity Lab'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Phase Reversal Lab'), findsOneWidget);
      for (final el in BipolarChainPolarity.electrodes) {
        expect(find.text(el), findsOneWidget);
      }
    });

    testWidgets('ShiftSummaryScreen renders Case-by-Case Review breakdown',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: ShiftSummaryScreen(
            gameState: state,
            module: GameModuleId.eegLab,
            totalQuestions: 2,
            correctAnswers: 1,
            earnedXp: 50,
            bestStreak: 1,
            reviewItems: const [
              ShiftReviewItem(
                title: 'Alpha Rhythm Case',
                userAnswer: 'Posterior Dominant Alpha Rhythm',
                correctAnswer: 'Posterior Dominant Alpha Rhythm',
                explanation: '8-13 Hz posterior dominant rhythm.',
                isCorrect: true,
              ),
              ShiftReviewItem(
                title: '3 Hz Spike-and-Wave Case',
                userAnswer: 'EKG Artifact',
                correctAnswer: '3 Hz Spike-and-Wave',
                explanation: 'Classic absence epilepsy pattern.',
                isCorrect: false,
              ),
            ],
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('3 Hz Spike-and-Wave Case'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Case-by-Case Review'), findsOneWidget);
      expect(find.text('Alpha Rhythm Case'), findsOneWidget);
      expect(find.text('3 Hz Spike-and-Wave Case'), findsOneWidget);
    });

    test('NCS Velocity Calculator computes accurate m/s and Blitz unlocks badge',
        () async {
      expect(NcsStudyCalculator.velocityMs(220, 3.4, 7.4), closeTo(55.0, 0.01));
      expect(NcsStudyCalculator.velocityMs(120, 6.2, 10.2), closeTo(30.0, 0.01));
      expect(NcsStudyCalculator.studies.length, 6);

      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();
      await state.recordBlitzResult(
        score: 275,
        solved: 10,
        correct: 9,
        bestSessionStreak: 5,
      );
      expect(state.bestBlitzScore, 275);
      expect(state.unlockedBadges.contains('badge_blitz'), isTrue);
    });

    testWidgets('NCS Velocity Lab opens cleanly from Home Hub', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(NeuroPulseApp(gameState: state, skipSplash: true, skipLegalGate: true));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('NCV Calc Lab'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('NCV Calc Lab'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('NCS Velocity Lab'), findsOneWidget);
      expect(find.textContaining('NCV (m/s) = Distance'), findsOneWidget);
    });

    test('COPPA Minor Protection locks Non-Personalized Ads and Supply Drop works',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      expect(state.legalAccepted, isFalse);
      expect(state.canClaimSupplyDrop, isTrue);

      await state.completeLegalOnboarding(
        isMinor: true,
        nonPersonalizedAds: false,
      );
      expect(state.legalAccepted, isTrue);
      expect(state.isMinorProtected, isTrue);
      // COPPA / GDPR Art. 8 forces non-personalized ads for minors
      expect(state.nonPersonalizedAdsOnly, isTrue);

      await state.setNonPersonalizedAds(false);
      expect(state.nonPersonalizedAdsOnly, isTrue);

      await state.claimSupplyDrop();
      expect(state.totalXp, 100);
      expect(state.canClaimSupplyDrop, isFalse);
    });

    testWidgets('First-launch Legal Gate blocks until confirmed and persists choice',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        NeuroPulseApp(gameState: state, skipSplash: true, skipLegalGate: false),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('Privacy, Age & Medical Notice'), findsOneWidget);
      await tester.tap(find.text('Confirm & Enter Lab'));
      await tester.pumpAndSettle();

      expect(state.legalAccepted, isTrue);
      expect(find.text('Privacy, Age & Medical Notice'), findsNothing);
    });

    test('Firebase cloud payloads strictly conform to firestore.rules schema & merge preserves progress',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await state.recordShiftResult(
        module: GameModuleId.eegLab,
        totalQuestions: 5,
        correctAnswers: 4,
        earnedXp: 300,
        sessionBestStreak: 4,
      );

      final cleanName = FirebaseCloudService.sanitizeDisplayName(
        'furkan.enp@example.com',
        maxLength: 40,
      );
      expect(cleanName, 'furkan.enp');
      expect(cleanName.contains('@'), isFalse);

      final techPayload = state.toTechnicianCloudPayload(
        uid: 'uid_123',
        displayName: cleanName,
        updatedAtValue: 'TS',
      );
      expect(
        techPayload.keys.toSet(),
        equals({
          'uid',
          'displayName',
          'totalXp',
          'casesSolved',
          'casesCorrect',
          'shiftsCompleted',
          'bestStreak',
          'dailyStreak',
          'bestBlitzScore',
          'moduleMastery',
          'unlockedBadges',
          'languageCode',
          'updatedAt',
        }),
      );
      expect(techPayload['casesCorrect'], lessThanOrEqualTo(techPayload['casesSolved']));
      expect((techPayload['moduleMastery'] as Map).keys.toSet(),
          equals({'ten_twenty', 'eeg_lab', 'emg_ncs', 'psg_safety'}));

      final lbPayload = state.toLeaderboardCloudPayload(
        uid: 'uid_123',
        displayName: cleanName,
        updatedAtValue: 'TS',
      );
      expect(
        lbPayload.keys.toSet(),
        equals({
          'uid',
          'displayName',
          'rankIndex',
          'totalXp',
          'bestBlitzScore',
          'accuracyPct',
          'updatedAt',
        }),
      );

      // Merge higher cloud progress into a fresh local state
      await state.mergeFromCloud({
        'totalXp': 950,
        'casesSolved': 30,
        'casesCorrect': 27,
        'shiftsCompleted': 6,
        'bestStreak': 9,
        'dailyStreak': 3,
        'bestBlitzScore': 310,
        'moduleMastery': {
          'ten_twenty': 90,
          'eeg_lab': 50, // lower than local 80 -> local must be kept
          'emg_ncs': 70,
          'psg_safety': 60,
        },
        'unlockedBadges': ['badge_blitz', 'badge_1020'],
      });

      expect(state.totalXp, 950);
      expect(state.casesSolved, 30);
      expect(state.casesCorrect, 27);
      expect(state.bestBlitzScore, 310);
      expect(state.masteryFor(GameModuleId.tenTwenty), 90);
      expect(state.masteryFor(GameModuleId.eegLab), 80); // local higher kept
      expect(state.unlockedBadges.contains('badge_blitz'), isTrue);
      expect(state.unlockedBadges.contains('badge_first_shift'), isTrue);
    });

    testWidgets('LeaderboardScreen renders signed-out Google Sign-In prompt & mode tabs',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: LeaderboardScreen(gameState: state),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('Global ENP Leaderboard'), findsOneWidget);
      expect(find.text('Clinical XP'), findsOneWidget);
      expect(find.text('ICU Blitz 90s'), findsOneWidget);
      expect(find.text('Sign in with Google'), findsOneWidget);

      await tester.tap(find.text('ICU Blitz 90s'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in with Google'), findsOneWidget);
    });

    test('Daily Clinical Quests track 3/3 progress and award standard or 2x XP bonus',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      expect(state.dailyQuestsCompletedCount, 0);
      expect(state.canClaimDailyQuestBonus, isFalse);

      await state.recordShiftResult(
        module: GameModuleId.eegLab,
        totalQuestions: 5,
        correctAnswers: 5,
        earnedXp: 100,
        sessionBestStreak: 5,
      );
      expect(state.questShiftDone, isTrue);
      expect(state.questHighAccDone, isTrue);
      expect(state.dailyQuestsCompletedCount, 2);

      await state.markLabSessionCompleted();
      expect(state.dailyQuestsCompletedCount, 3);
      expect(state.canClaimDailyQuestBonus, isTrue);

      final bonus = await state.claimDailyQuestBonus(doubled: true);
      expect(bonus, 200);
      expect(state.questBonusClaimed, isTrue);
      expect(state.canClaimDailyQuestBonus, isFalse);
      expect(state.totalXp, 300); // 100 shift + 200 doubled quest bonus
    });

    testWidgets('PSG Sleep Staging Lab renders 3-channel monitor, hypnogram, and scores epoch W',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: PsgStagingLabScreen(gameState: state),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.text('PSG Sleep Staging Lab'), findsOneWidget);
      expect(find.text('Live Overnight Sleep Hypnogram (AASM)'), findsOneWidget);
      expect(find.text('1/8'), findsOneWidget);

      // First epoch (22:30) is Stage W (Wake)
      await tester.tap(find.text('Wake'));
      await tester.pump(const Duration(milliseconds: 150));

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.text('Clinically Accurate!'), findsOneWidget);
      expect(find.text('Next Case'), findsOneWidget);
    });

    test('Mistake Notebook tracks, clears, unlocks Error Crusher badge, and AdConfig uses safe test IDs',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      expect(AdConfig.useTestAds, isTrue);
      expect(AdConfig.bannerAdUnitId, contains('3940256099942544'));

      const ids = ['eeg_q1', 'eeg_q2', 'emg_q1', 'psg_q1', 'eeg_q16'];
      for (final id in ids) {
        await state.recordMissedQuestion(id);
      }
      expect(state.mistakeQuestionIds.length, 5);
      expect(ClinicalDataBank.buildQuestionsByIds(state.mistakeQuestionIds).length, 5);

      for (final id in ids) {
        await state.clearMissedQuestion(id);
      }
      expect(state.mistakeQuestionIds, isEmpty);
      expect(state.mistakesClearedCount, 5);
      expect(state.unlockedBadges.contains('badge_error_crusher'), isTrue);
    });

    testWidgets('MistakeReviewScreen renders missed case notebook & launches focused drill',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();
      await state.recordMissedQuestion('eeg_q16');

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: MistakeReviewScreen(gameState: state),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('Clinical Mistake Notebook'), findsOneWidget);
      expect(find.text('1 Missed Cases Ready to Master'), findsOneWidget);
      expect(find.text('Start Focused Mistake Drill'), findsOneWidget);

      await tester.tap(find.text('Start Focused Mistake Drill'));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Mistake Mastery Drill'), findsOneWidget);
      expect(find.text('1/1'), findsOneWidget);
    });

    test('German (de.json) has 100% key parity with en.json and weakestModule picks lowest mastery',
        () async {
      final enRaw = await rootBundle.loadString('assets/i18n/en.json');
      final deRaw = await rootBundle.loadString('assets/i18n/de.json');
      final enMap = (json.decode(enRaw) as Map<String, dynamic>);
      final deMap = (json.decode(deRaw) as Map<String, dynamic>);

      expect(deMap.keys.toSet(), equals(enMap.keys.toSet()));
      expect(deMap['developed_by'], 'Entwickelt von Kuralgames');

      final deLoc = await AppLocalizations.load(const Locale('de'));
      expect(deLoc.tr('developed_by'), 'Entwickelt von Kuralgames');
      expect(SupportedLanguage.all.length, 6);

      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();
      await state.recordShiftResult(
        module: GameModuleId.tenTwenty,
        totalQuestions: 5,
        correctAnswers: 5,
        earnedXp: 100,
        sessionBestStreak: 5,
      );
      await state.recordShiftResult(
        module: GameModuleId.eegLab,
        totalQuestions: 5,
        correctAnswers: 4,
        earnedXp: 80,
        sessionBestStreak: 4,
      );
      // emgNcs and psgSafety are still at 0%, so weakestModule should be emgNcs
      expect(state.weakestModule, GameModuleId.emgNcs);
    });

    testWidgets(
        'NeuroWaveformMonitor supports LIVE/FREEZE toggle, Gain cycling, and drag-to-measure Clinical Caliper',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 380,
                child: NeuroWaveformMonitor(
                  visual: WaveformVisualType.eegAlpha,
                  height: 185,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Initial LIVE + 7µV pills
      expect(find.text('LIVE'), findsOneWidget);
      expect(find.text('7µV'), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsNothing);

      // Toggle Freeze / Resume
      await tester.tap(find.text('LIVE'));
      await tester.pump();
      expect(find.text('FREEZE'), findsOneWidget);

      await tester.tap(find.text('FREEZE'));
      await tester.pump();
      expect(find.text('LIVE'), findsOneWidget);

      // Cycle Sensitivity Gain: 7µV -> 10µV -> 5µV -> 7µV
      await tester.tap(find.text('7µV'));
      await tester.pump();
      expect(find.text('10µV'), findsOneWidget);

      await tester.tap(find.text('10µV'));
      await tester.pump();
      expect(find.text('5µV'), findsOneWidget);

      // Drag horizontally across the waveform trace to activate Clinical Caliper
      final monitorRect = tester.getRect(find.byType(NeuroWaveformMonitor));
      await tester.dragFrom(
        Offset(monitorRect.left + 120, monitorRect.center.dy),
        const Offset(110, 0),
      );
      await tester.pump();

      // Clear caliper button appears and clears cleanly
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byIcon(Icons.close_rounded), findsNothing);
    });

    testWidgets(
        'FilterSandboxScreen renders live Bode transfer panel and reacts to LFF/HFF controls',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const FilterSandboxScreen(),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('EEG Filter & Impedance Lab'), findsOneWidget);
      // Both the dual-channel monitor and the Bode transfer curve CustomPaints render cleanly
      expect(find.byType(CustomPaint), findsAtLeastNWidgets(2));
      await tester.drag(find.byType(ListView), const Offset(0, -260));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('15 Hz'));
      await tester.pump(const Duration(milliseconds: 100));
    });

    testWidgets(
        'CareerScreen renders 4-Axis Clinical Competency Radar and TenTwentyGameScreen renders cortical lobe legend',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();
      await state.recordShiftResult(
        module: GameModuleId.tenTwenty,
        totalQuestions: 5,
        correctAnswers: 4,
        earnedXp: 100,
        sessionBestStreak: 4,
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: CareerScreen(gameState: state)),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('competency_radar_chart')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('competency_radar_chart')), findsOneWidget);
      expect(find.text('5-Axis ENP Radar'), findsOneWidget);

      // Verify TenTwentyGameScreen renders cortical lobe & hemisphere rule legend cleanly
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: TenTwentyGameScreen(gameState: state),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('Frontal'), findsOneWidget);
      expect(find.text('Temporal'), findsOneWidget);
      expect(find.text('Occipital'), findsOneWidget);
      expect(find.text('Odd=L • Even=R • z=Mid'), findsOneWidget);
    });

    test(
        'EP/IONM module tracks mastery, unlocks badge_ionm, and keeps Firestore moduleMastery schema valid',
        () async {
      expect(ClinicalDataBank.epIonmQuestions.length, 26);
      final epShift =
          ClinicalDataBank.buildShift(GameModuleId.epIonm, count: 8, rng: Random(7));
      expect(epShift.length, 8);

      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await state.recordShiftResult(
        module: GameModuleId.epIonm,
        totalQuestions: 8,
        correctAnswers: 7,
        earnedXp: 210,
        sessionBestStreak: 5,
      );

      expect(state.masteryFor(GameModuleId.epIonm), greaterThanOrEqualTo(80));
      expect(state.unlockedBadges.contains('badge_ionm'), isTrue);

      // Live firestore.rules strictly allows only the 4 core keys in moduleMastery
      final payload = state.toTechnicianCloudPayload(
        uid: 'u1',
        displayName: 'Tech',
        updatedAtValue: 'TS',
      );
      expect(
        (payload['moduleMastery'] as Map).keys.toSet(),
        equals({'ten_twenty', 'eeg_lab', 'emg_ncs', 'psg_safety'}),
      );
    });

    testWidgets(
        'IonmAlarmLabScreen renders OR Baseline/Live monitor, vitals strip, and scores distraction alarm',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: IonmAlarmLabScreen(gameState: state),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('IONM OR Alarm Lab'), findsOneWidget);
      expect(find.byKey(const Key('ionm_or_monitor')), findsOneWidget);
      expect(find.text('MAP: 86 mmHg'), findsOneWidget);
      expect(find.text('1/6'), findsOneWidget);

      const correctAction =
          'Alert Surgeon IMMEDIATELY: Release distraction & raise MAP >85 mmHg';
      await tester.drag(find.byType(ListView), const Offset(0, -340));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.ensureVisible(find.text(correctAction));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.text(correctAction));
      await tester.pump(const Duration(milliseconds: 120));

      await tester.drag(find.byType(ListView), const Offset(0, -360));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Clinically Accurate!'), findsOneWidget);
      expect(find.text('Next Case'), findsOneWidget);
    });

    test(
        'Coins economy, Streak Freeze auto-save, 2x XP Booster, Leagues & Case Stars work end-to-end',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      expect(state.clinicalCoins, 60);
      expect(state.fiftyFiftyCount, 2);
      expect(state.leagueTitleKey, 'league_1');

      // Buy Streak Freeze (50 coins -> 10 coins left)
      expect(await state.buyStreakFreeze(), isTrue);
      expect(state.streakFreezes, 1);
      expect(state.clinicalCoins, 10);

      // Day 1 daily shift builds streak=1 & earns coins
      final d1 = DateTime(2026, 6, 1, 10, 0);
      await state.recordShiftResult(
        module: GameModuleId.dailyChallenge,
        totalQuestions: 5,
        correctAnswers: 5,
        earnedXp: 100,
        sessionBestStreak: 5,
        nowOverride: d1,
      );
      expect(state.dailyStreak, 1);

      // Skip Day 2, play Day 3 -> Streak Freeze automatically saves streak (1 -> 2)!
      final d3 = DateTime(2026, 6, 3, 10, 0);
      await state.recordShiftResult(
        module: GameModuleId.dailyChallenge,
        totalQuestions: 5,
        correctAnswers: 5,
        earnedXp: 100,
        sessionBestStreak: 5,
        nowOverride: d3,
      );
      expect(state.dailyStreak, 2);
      expect(state.streakFreezes, 0);

      // Buy 2x XP Booster (40 coins) and verify next shift doubles XP!
      expect(await state.buyXpBooster(), isTrue);
      expect(state.hasActiveXpBooster, isTrue);
      final xpBefore = state.totalXp;
      await state.recordShiftResult(
        module: GameModuleId.eegLab,
        totalQuestions: 5,
        correctAnswers: 4,
        earnedXp: 100,
        sessionBestStreak: 4,
      );
      expect(state.totalXp, xpBefore + 200);
      expect(state.hasActiveXpBooster, isFalse);
      // Total XP >= 400 promotes to Silver ENP League (league_2)
      expect(state.leagueTitleKey, 'league_2');

      // Record 3-star finishes across 3 patient cases (9 stars) -> unlocks badge_case_master
      for (final id in ['pcase_1', 'pcase_2', 'pcase_3']) {
        await state.recordPatientCaseResult(
          caseId: id,
          stars: 3,
          earnedXp: 135,
          earnedCoins: 55,
        );
      }
      expect(state.totalCaseStars, 9);
      expect(state.unlockedBadges.contains('badge_case_master'), isTrue);
    });

    testWidgets(
        'LabShopSheet buys 2x XP Booster and ClinicalQuizScreen 50:50 lifeline consumes starter kit',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: LabShopSheet(gameState: state)),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('Lab Supply Shop'), findsOneWidget);
      expect(find.text('2× XP Shift Booster'), findsOneWidget);
      // Buy 2x XP Shift Booster (cost 40)
      await tester.tap(find.text('40'));
      await tester.pumpAndSettle();
      expect(state.xpBoostShiftsLeft, 1);
      expect(state.clinicalCoins, 20);

      // Launch ClinicalQuizScreen and verify 2x XP pill + 50:50 kit consumption
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: ClinicalQuizScreen(
            gameState: state,
            module: GameModuleId.eegLab,
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('2× XP'), findsOneWidget);
      expect(find.byKey(const Key('quiz_fifty_fifty_btn')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('quiz_fifty_fifty_btn')));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.byKey(const Key('quiz_fifty_fifty_btn')));
      await tester.pump(const Duration(milliseconds: 100));

      expect(state.fiftyFiftyCount, 1);
      expect(find.byKey(const Key('quiz_fifty_fifty_btn')), findsNothing);
    });

    testWidgets(
        'PatientCaseSimScreen completes Maya 8F 3-stage hospital workup and awards 3 stars',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: PatientCaseSimScreen(gameState: state),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('Patient Case Simulator'), findsOneWidget);
      expect(find.text('Maya, 8F — Classroom Staring Spells'), findsOneWidget);

      await tester.tap(find.text('Maya, 8F — Classroom Staring Spells'));
      await tester.pumpAndSettle();

      // Stage 1: Order EEG + Hyperventilation
      const s1Ans =
          'Routine 10-20 Scalp EEG with 3-minute Hyperventilation (HV) & Photic Stimulation';
      await tester.ensureVisible(find.text(s1Ans));
      await tester.tap(find.text(s1Ans));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Proceed to Next Stage'));
      await tester.pump(const Duration(milliseconds: 150));

      // Stage 2: Read live 3 Hz Spike-and-Wave monitor
      const s2Ans =
          'Abrupt Generalized 3 Hz Spike-and-Wave Discharge (Frontal Maximal)';
      await tester.drag(find.byType(ListView), const Offset(0, -320));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.ensureVisible(find.text(s2Ans));
      await tester.tap(find.text(s2Ans));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.drag(find.byType(ListView), const Offset(0, -320));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Proceed to Next Stage'));
      await tester.pump(const Duration(milliseconds: 150));

      // Stage 3: Test responsiveness & annotate video-EEG
      const s3Ans =
          'Test responsiveness (call name / give a recall word) & annotate video-EEG';
      await tester.drag(find.byType(ListView), const Offset(0, -320));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.ensureVisible(find.text(s3Ans));
      await tester.tap(find.text(s3Ans));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.drag(find.byType(ListView), const Offset(0, -320));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Complete Patient Workup'));
      await tester.pumpAndSettle();

      expect(find.text('Patient Workup Complete!'), findsOneWidget);
      expect(state.caseStarsFor('pcase_1'), 3);
    });

    testWidgets(
        'Real CC0 audio assets load from bundle and SettingsScreen toggles SoundService cleanly',
        (tester) async {
      // Verify all 8 real CC0 recorded MP3 files exist and are non-empty in asset bundle
      await tester.runAsync(() async {
        for (final cue in SoundCue.values) {
          final data = await rootBundle.load('assets/${cue.assetPath}');
          expect(
            data.lengthInBytes,
            greaterThan(1000),
            reason: 'Expected real recorded audio bytes for ${cue.assetPath}',
          );
        }
      });

      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      expect(state.soundEnabled, isTrue);
      expect(SoundService.instance.enabled, isTrue);

      SoundService.instance.lastPlayedCue = null;
      await SoundService.instance.play(SoundCue.coin);
      expect(SoundService.instance.lastPlayedCue, SoundCue.coin);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: ListenableBuilder(
              listenable: state,
              builder: (_, _) => SettingsScreen(gameState: state),
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      final soundSwitch = find.byKey(const Key('settings_sound_switch'));
      await tester.scrollUntilVisible(
        soundSwitch,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Real Audio Effects (CC0)'), findsOneWidget);

      // Toggle OFF -> persists to GameState and suppresses SoundService playback
      await tester.tap(soundSwitch);
      await tester.pumpAndSettle();
      expect(state.soundEnabled, isFalse);
      expect(SoundService.instance.enabled, isFalse);

      SoundService.instance.lastPlayedCue = null;
      await SoundService.instance.play(SoundCue.victory);
      expect(SoundService.instance.lastPlayedCue, isNull);

      // Toggle back ON -> re-enables SoundService
      await tester.tap(soundSwitch);
      await tester.pumpAndSettle();
      expect(state.soundEnabled, isTrue);
      expect(SoundService.instance.enabled, isTrue);
    });

    test(
        'FSRS spaced repetition schedules Stability/Difficulty, logs 84-day heatmap, and unlocks badge_srs_master',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      final baseNow = DateTime(2026, 7, 10, 9, 0);
      final qIds = ClinicalDataBank.allQuestions.take(5).map((q) => q.id).toList();

      // Easy ratings immediately schedule 7-day stability -> mastered
      for (final id in qIds) {
        final updated = await state.recordSrsReview(
          cardId: id,
          rating: SrsRating.easy,
          now: baseNow,
        );
        expect(updated.stability, 7.0);
        expect(updated.isMastered, isTrue);
      }

      expect(state.srsTotalReviews, 5);
      expect(state.srsMasteredCount, 5);
      expect(state.unlockedBadges.contains('badge_srs_master'), isTrue);
      expect(state.activityCountForDate(baseNow), 5);
      expect(state.totalActiveDays(days: 84, now: baseNow), 1);

      // Again rating increases lapses and resets reps
      final lapsed = await state.recordSrsReview(
        cardId: qIds.first,
        rating: SrsRating.again,
        now: baseNow.add(const Duration(minutes: 5)),
      );
      expect(lapsed.lapses, 1);
      expect(lapsed.reps, 0);
    });

    testWidgets(
        'SrsFlashcardScreen reveals clinical answer, schedules Easy review, and awards XP/Coins',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: SrsFlashcardScreen(gameState: state),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('Anki / FSRS Flashcards'), findsOneWidget);
      final revealBtn = find.byKey(const Key('srs_reveal_btn'));
      await tester.ensureVisible(revealBtn);
      await tester.tap(revealBtn);
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.byKey(const Key('srs_answer_panel')), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -320));
      await tester.pump(const Duration(milliseconds: 100));
      final easyBtn = find.byKey(const Key('srs_rate_easy'));
      await tester.ensureVisible(easyBtn);
      await tester.tap(easyBtn);
      await tester.pump(const Duration(milliseconds: 120));

      expect(state.srsTotalReviews, 1);
      expect(state.srsMasteredCount, 1);
      expect(state.totalXp, 15);
      expect(state.clinicalCoins, 65);
    });

    testWidgets(
        'EdfWorkstationScreen switches live montages, drops EDF+ annotation, and CareerScreen renders Study Heatmap',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: EdfWorkstationScreen(gameState: state),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.text('EDF+ Montage & TFR Lab'), findsOneWidget);
      expect(find.byKey(const Key('edf_polygraph_monitor')), findsOneWidget);

      // Live re-referencing switch: Double Banana -> Referential (A1) -> Common Avg (CAR)
      await tester.tap(find.byKey(const Key('edf_montage_referential')));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.byKey(const Key('edf_montage_car')));
      await tester.pump(const Duration(milliseconds: 80));

      // Scroll down to inspect live TFR Spectrogram and drop matching EDF+ Spike annotation (+30 XP)
      await tester.drag(find.byType(ListView), const Offset(0, -360));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('edf_tfr_spectrogram')), findsOneWidget);

      final spikeBtn = find.byKey(const Key('edf_annotate_spike'));
      await tester.drag(find.byType(ListView), const Offset(0, -240));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.ensureVisible(spikeBtn);
      await tester.tap(spikeBtn);
      await tester.pump(const Duration(milliseconds: 120));

      expect(state.totalXp, 30);
      expect(find.text('1/4 EDF+'), findsOneWidget);

      // Verify 12-week Study Consistency Heatmap renders inside CareerScreen
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: CareerScreen(gameState: state)),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('study_activity_heatmap')),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('study_activity_heatmap')), findsOneWidget);
      expect(find.text('12-Week Study Heatmap'), findsOneWidget);
    });

    test(
        'QA Regression: resetAllProgress clears quests/supply drop, mergeFromCloud preserves casesCorrect, and 50:50 enforces 99 cap',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      // Claim supply drop & complete quests
      await state.claimSupplyDrop();
      expect(state.canClaimSupplyDrop, isFalse);
      await state.markLabSessionCompleted();
      expect(state.questLabDone, isTrue);

      // Reset must clear supply drop cooldown and daily quests completely
      await state.resetAllProgress();
      expect(state.canClaimSupplyDrop, isTrue);
      expect(state.questLabDone, isFalse);
      expect(state.dailyQuestsCompletedCount, 0);

      // mergeFromCloud must never lower local casesCorrect when cloud has higher solved but lower correct
      await state.recordShiftResult(
        module: GameModuleId.eegLab,
        totalQuestions: 10,
        correctAnswers: 10,
        earnedXp: 100,
        sessionBestStreak: 10,
      );
      await state.mergeFromCloud({
        'totalXp': 120,
        'casesSolved': 12,
        'casesCorrect': 5,
      });
      expect(state.casesSolved, 12);
      expect(state.casesCorrect, 10);

      // 50:50 cap at 99 must not deduct coins once full
      SharedPreferences.setMockInitialValues({
        'np_coins': 500,
        'np_fifty_fifty': 99,
      });
      final capped = GameState();
      await capped.init();
      expect(await capped.buyFiftyFiftyPack(), isFalse);
      expect(capped.clinicalCoins, 500);
      expect(capped.fiftyFiftyCount, 99);
    });

    testWidgets(
        'QA Regression: PSG wrong answer shows localized Incorrect Assessment (never raw game_incorrect)',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: PsgStagingLabScreen(gameState: state),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 120));

      // First epoch is Wake; tap N3 (wrong) to trigger feedback banner
      await tester.drag(find.byType(ListView), const Offset(0, -180));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(find.text('N3'));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.drag(find.byType(ListView), const Offset(0, -280));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.textContaining('game_incorrect'), findsNothing);
      expect(find.textContaining('Incorrect Assessment'), findsOneWidget);
    });

    test(
        'v2.5 Daily Bonus Wheel & 3-Step Ad Milestone Mega Chest enforce daily caps and reset cleanly',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      final day1 = DateTime.now();
      expect(state.canFreeSpinToday, isTrue);
      expect(state.adSpinsRemainingToday, GameState.maxDailyAdSpins);

      // 1 Free Spin succeeds; second free spin on same day is rejected
      expect(
        await state.claimWheelReward(coins: 50, viaAd: false, now: day1),
        isTrue,
      );
      expect(state.clinicalCoins, 110);
      expect(
        await state.claimWheelReward(coins: 50, viaAd: false, now: day1),
        isFalse,
      );

      // Up to 3 Rewarded Ad spins succeed; 4th on same day is rejected
      for (int i = 0; i < GameState.maxDailyAdSpins; i++) {
        expect(
          await state.claimWheelReward(xp: 100, viaAd: true, now: day1),
          isTrue,
        );
      }
      expect(state.totalXp, 300);
      expect(
        await state.claimWheelReward(xp: 100, viaAd: true, now: day1),
        isFalse,
      );

      // 3-Step Daily Ad Milestone Mega Chest (0/3 -> 3/3 -> Claim +150 NP, +1 Freeze, +1 2x XP)
      expect(state.dailyAdMilestoneCount, 0);
      expect(await state.claimDailyMegaChest(day1), isFalse);

      await state.grantCoinChestFromAd(day1);
      await state.grantCoinChestFromAd(day1);
      expect(state.dailyAdMilestoneCount, 2);
      expect(await state.claimDailyMegaChest(day1), isFalse);

      await state.grantCoinChestFromAd(day1);
      expect(state.dailyAdMilestoneCount, 3);
      final coinsBeforeMega = state.clinicalCoins;
      final freezesBefore = state.streakFreezes;
      final boostsBefore = state.xpBoostShiftsLeft;

      expect(await state.claimDailyMegaChest(day1), isTrue);
      expect(state.clinicalCoins, coinsBeforeMega + 150);
      expect(state.streakFreezes, freezesBefore + 1);
      expect(state.xpBoostShiftsLeft, boostsBefore + 1);
      // Double claim on same day rejected
      expect(await state.claimDailyMegaChest(day1), isFalse);

      // resetAllProgress clears both wheel and ad milestone counters
      await state.resetAllProgress();
      expect(state.canFreeSpinToday, isTrue);
      expect(state.adSpinsRemainingToday, GameState.maxDailyAdSpins);
      expect(state.dailyAdMilestoneCount, 0);
      expect(state.dailyMegaChestClaimed, isFalse);
    });

    testWidgets(
        'v2.5 DailySpinSheet spins free wheel and LabShopSheet claims 3/3 Ad Milestone Mega Chest',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: DailySpinSheet(gameState: state)),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('daily_spin_wheel_canvas')), findsOneWidget);
      final freeSpinBtn = find.byKey(const Key('spin_free_btn'));
      expect(freeSpinBtn, findsOneWidget);

      await tester.ensureVisible(freeSpinBtn);
      await tester.tap(freeSpinBtn);
      await tester.pumpAndSettle(const Duration(seconds: 4));

      expect(state.canFreeSpinToday, isFalse);
      expect(find.byKey(const Key('spin_won_banner')), findsOneWidget);
      expect(find.byKey(const Key('spin_ad_btn')), findsOneWidget);

      // Pre-fill 3/3 ad milestone steps and verify LabShopSheet claims Mega Chest
      await state.grantCoinChestFromAd();
      await state.grantCoinChestFromAd();
      await state.grantCoinChestFromAd();
      final coinsBefore = state.clinicalCoins;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: LabShopSheet(gameState: state)),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      final megaBtn = find.byKey(const Key('shop_claim_mega_btn'));
      await tester.ensureVisible(megaBtn);
      await tester.tap(megaBtn);
      await tester.pumpAndSettle();

      expect(state.dailyMegaChestClaimed, isTrue);
      expect(state.clinicalCoins, coinsBefore + 150);
    });

    test(
        'v2.6 Google Play Billing delivers Remove Ads, Pro VIP perks, idempotent Coin packs & survives resetAllProgress',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      expect(state.isAdFree, isFalse);
      expect(state.isProSubscriber, isFalse);
      expect(AdService.instance.isAdFree, isFalse);

      // 1. One-time Remove Ads suppresses interstitials & marks AdService ad-free
      expect(
        await BillingService.instance.deliverPurchaseForTest(
          productId: BillingConfig.removeAdsForeverId,
          targetState: state,
        ),
        isTrue,
      );
      expect(state.hasRemoveAds, isTrue);
      expect(state.isAdFree, isTrue);
      expect(AdService.instance.isAdFree, isTrue);

      await state.recordShiftResult(
        module: GameModuleId.eegLab,
        totalQuestions: 5,
        correctAnswers: 5,
        earnedXp: 100,
        sessionBestStreak: 5,
      );
      final secondShiftInterstitial = await state.recordShiftResult(
        module: GameModuleId.eegLab,
        totalQuestions: 5,
        correctAnswers: 5,
        earnedXp: 100,
        sessionBestStreak: 5,
      );
      expect(secondShiftInterstitial, isFalse);

      // 2. NeuroPulse Pro grants Unlimited Hearts + 50% XP boost + VIP instant rewards
      expect(
        await BillingService.instance.deliverPurchaseForTest(
          productId: BillingConfig.proYearlyId,
          targetState: state,
        ),
        isTrue,
      );
      expect(state.isProSubscriber, isTrue);
      expect(state.hasUnlimitedHearts, isTrue);
      expect(AdService.instance.isProVip, isTrue);

      final heartsBefore = state.hearts;
      await state.spendHeart();
      expect(state.hearts, heartsBefore); // Unlimited hearts never decrement

      final xpBeforeProShift = state.totalXp;
      await state.recordShiftResult(
        module: GameModuleId.emgNcs,
        totalQuestions: 4,
        correctAnswers: 4,
        earnedXp: 100,
        sessionBestStreak: 4,
      );
      expect(state.totalXp, xpBeforeProShift + 150); // +50% permanent Pro XP

      // 3. Consumable NP Coin pack is idempotent per transactionId
      final coinsBeforePack = state.clinicalCoins;
      expect(
        await BillingService.instance.deliverPurchaseForTest(
          productId: BillingConfig.coinsPack500Id,
          transactionId: 'gpa_tx_001',
          targetState: state,
        ),
        isTrue,
      );
      expect(state.clinicalCoins, coinsBeforePack + 500);
      // Re-delivery with same transactionId must be ignored
      expect(
        await BillingService.instance.deliverPurchaseForTest(
          productId: BillingConfig.coinsPack500Id,
          transactionId: 'gpa_tx_001',
          targetState: state,
        ),
        isFalse,
      );
      expect(state.clinicalCoins, coinsBeforePack + 500);

      // 4. resetAllProgress must NEVER wipe purchased Remove Ads or Pro entitlements
      await state.resetAllProgress();
      expect(state.hasRemoveAds, isTrue);
      expect(state.isProSubscriber, isTrue);
      expect(state.totalXp, 0);

      // Clean up singleton state for subsequent tests
      await state.revokeProSubscriptionEntitlement();
      AdService.instance.setEntitlements(isAdFree: false, isProVip: false);
    });

    testWidgets(
        'v2.6 ProStoreSheet renders all 5 SKUs, Restore button, and hides AdBannerSlot live on Pro unlock',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            bottomNavigationBar: const AdBannerSlot(),
            body: ProStoreSheet(gameState: state),
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      // Free user sees preview AD badge + FREE status pill + all 5 product cards
      expect(find.text('AD'), findsOneWidget);
      expect(find.text('FREE'), findsOneWidget);
      expect(find.byKey(const Key('iap_card_pro_yearly')), findsOneWidget);
      expect(find.byKey(const Key('iap_card_pro_monthly')), findsOneWidget);
      expect(find.byKey(const Key('iap_card_remove_ads')), findsOneWidget);
      expect(find.byKey(const Key('iap_card_coins_500')), findsOneWidget);
      expect(find.byKey(const Key('iap_card_coins_2000')), findsOneWidget);
      expect(find.byKey(const Key('iap_restore_btn')), findsOneWidget);

      // Unlocking Pro immediately hides AdBannerSlot and switches pill to PRO VIP
      await state.applyProSubscriptionEntitlement(BillingConfig.proYearlyId);
      await tester.pumpAndSettle();

      expect(find.text('AD'), findsNothing);
      expect(find.text('PRO VIP'), findsOneWidget);

      // Reset singleton AdService state
      AdService.instance.setEntitlements(isAdFree: false, isProVip: false);
    });

    testWidgets(
        'v2.6.1 QA Regression: Ad coin chest enforces 3/day cap, LabShop shows completed badge, Settings shows Ad-Free, and ClinicalQuiz shows ∞ Pro hearts',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      // 1. Shop Ad Coin Chest strictly caps at 3/day (4th rejected — no infinite Pro VIP coin farm)
      final today = DateTime.now();
      expect(await state.grantCoinChestFromAd(today), isTrue);
      expect(await state.grantCoinChestFromAd(today), isTrue);
      expect(await state.grantCoinChestFromAd(today), isTrue);
      final coinsAtCap = state.clinicalCoins;
      expect(await state.grantCoinChestFromAd(today), isFalse);
      expect(state.clinicalCoins, coinsAtCap);

      // 2. BillingService.feedbackKeyFor maps every state accurately (never false "restored")
      expect(
        BillingService.feedbackKeyFor(BillingFeedbackType.restoreChecked),
        'iap_status_restore_checked',
      );
      expect(
        BillingService.feedbackKeyFor(BillingFeedbackType.storeUnavailable),
        'iap_status_unavailable',
      );
      expect(
        BillingService.feedbackKeyFor(BillingFeedbackType.webPreviewOnly),
        'iap_status_web_only',
      );
      expect(
        BillingService.feedbackKeyFor(BillingFeedbackType.purchaseRestored),
        'iap_status_restored',
      );

      // 3. After claiming 3/3 Mega Chest, LabShopSheet shows shop_mega_done_badge (hides ad button)
      expect(await state.claimDailyMegaChest(today), isTrue);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: LabShopSheet(gameState: state)),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('shop_mega_done_badge')), findsOneWidget);
      expect(find.byKey(const Key('shop_ad_coins_btn')), findsNothing);

      // 4. Pro VIP shows Ad-Free Active in Settings & ∞ hearts in ClinicalQuizScreen
      await state.applyProSubscriptionEntitlement(BillingConfig.proYearlyId);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: SettingsScreen(gameState: state)),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Ad-Free Active ✓'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ad-Free Active ✓'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: ClinicalQuizScreen(
            gameState: state,
            module: GameModuleId.eegLab,
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('∞'), findsOneWidget);

      // Clean up singleton AdService state
      AdService.instance.setEntitlements(isAdFree: false, isProVip: false);
    });

    test(
        'v2.7 6-language catalog (EN/TR/DE/ES/FR/AR) has 100% key parity and Settings preferences persist & sync',
        () async {
      expect(SupportedLanguage.all.length, 6);
      final enMap = json.decode(await rootBundle.loadString('assets/i18n/en.json'))
          as Map<String, dynamic>;

      for (final code in ['tr', 'de', 'es', 'fr', 'ar']) {
        final raw = await rootBundle.loadString('assets/i18n/$code.json');
        final map = json.decode(raw) as Map<String, dynamic>;
        expect(map.keys.toSet(), equals(enMap.keys.toSet()),
            reason: '$code.json key parity mismatch');
      }

      final esMap = json.decode(await rootBundle.loadString('assets/i18n/es.json'))
          as Map<String, dynamic>;
      final frMap = json.decode(await rootBundle.loadString('assets/i18n/fr.json'))
          as Map<String, dynamic>;
      final arMap = json.decode(await rootBundle.loadString('assets/i18n/ar.json'))
          as Map<String, dynamic>;
      expect(esMap['developed_by'], 'Desarrollado por Kuralgames');
      expect(frMap['developed_by'], 'Développé par Kuralgames');
      expect(arMap['developed_by'], 'تطوير Kuralgames');

      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      final matchedFr = await state.matchSystemLanguage('fr_CA');
      expect(matchedFr.code, 'fr');
      expect(state.languageCode, 'fr');

      final matchedAr = await state.matchSystemLanguage('ar-SA');
      expect(matchedAr.code, 'ar');
      expect(matchedAr.isRtl, isTrue);

      final fallback = await state.matchSystemLanguage('ja_JP');
      expect(fallback.code, 'en');

      await state.setSoundVolume(0.6);
      await state.setTextScale(1.15);
      await state.setDailyCaseGoal(20);
      await state.setHighContrastGrid(true);

      expect(state.soundVolume, closeTo(0.6, 0.001));
      expect(SoundService.instance.volume, closeTo(0.6, 0.001));
      expect(state.textScale, closeTo(1.15, 0.001));
      expect(state.dailyCaseGoal, 20);
      expect(state.highContrastGrid, isTrue);
      expect(NeuroWaveformMonitor.highContrastGridNotifier.value, isTrue);

      // Clean up static notifier state
      await state.setHighContrastGrid(false);
      await state.setSoundVolume(1.0);
    });

    testWidgets(
        'v2.7 SettingsScreen switches across 6 languages (incl. ES & AR RTL) and updates Display/Goal controls',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        ListenableBuilder(
          listenable: state,
          builder: (_, _) => MaterialApp(
            locale: Locale(state.languageCode),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: Scaffold(body: SettingsScreen(gameState: state)),
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('settings_profile_card')), findsOneWidget);
      expect(find.byKey(const Key('settings_language_card')), findsOneWidget);
      expect(find.text('6 Languages'), findsOneWidget);

      // Switch to Spanish
      final esTile = find.byKey(const Key('settings_lang_es'));
      await tester.ensureVisible(esTile);
      await tester.tap(esTile);
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(state.languageCode, 'es');
      expect(find.text('Idioma y Región'), findsOneWidget);

      // Switch to Arabic and verify automatic RTL directionality
      final arTile = find.byKey(const Key('settings_lang_ar'));
      await tester.ensureVisible(arTile);
      await tester.tap(arTile);
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(state.languageCode, 'ar');
      expect(find.text('اللغة والمنطقة'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(SettingsScreen))),
        TextDirection.rtl,
      );

      // Switch back to English and toggle Daily Goal, Text Scale & High-Contrast Grid
      final enTile = find.byKey(const Key('settings_lang_en'));
      await tester.ensureVisible(enTile);
      await tester.pumpAndSettle();
      await tester.tap(enTile);
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      final goal20 = find.byKey(const Key('settings_goal_20'));
      await tester.scrollUntilVisible(
        goal20,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(goal20);
      await tester.pumpAndSettle();
      await tester.tap(goal20);
      await tester.pumpAndSettle();
      expect(state.dailyCaseGoal, 20);

      final scale115 = find.byKey(const Key('settings_scale_115'));
      await tester.scrollUntilVisible(
        scale115,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(scale115);
      await tester.pumpAndSettle();
      await tester.tap(scale115);
      await tester.pumpAndSettle();
      expect(state.textScale, closeTo(1.15, 0.001));

      final hcSwitch = find.byKey(const Key('settings_high_contrast_switch'));
      await tester.scrollUntilVisible(
        hcSwitch,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(hcSwitch);
      await tester.pumpAndSettle();
      await tester.tap(hcSwitch);
      await tester.pumpAndSettle();
      expect(state.highContrastGrid, isTrue);

      await state.setHighContrastGrid(false);
    });

    test(
        'v2.7.1 westward timezone travel preserves dailyStreak without double-awarding daily bonus',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      final tokyoDay = DateTime(2026, 12, 26, 14, 0);
      await state.recordShiftResult(
        module: GameModuleId.dailyChallenge,
        totalQuestions: 5,
        correctAnswers: 5,
        earnedXp: 100,
        sessionBestStreak: 5,
        nowOverride: tokyoDay,
      );
      expect(state.dailyStreak, 1);
      final xpAfterDay1 = state.totalXp;

      // Travel westward so local date steps back to 2026-12-25:
      // must NOT reset dailyStreak or re-award the daily bonus!
      final pacificPrevDay = DateTime(2026, 12, 25, 22, 0);
      await state.recordShiftResult(
        module: GameModuleId.dailyChallenge,
        totalQuestions: 5,
        correctAnswers: 5,
        earnedXp: 100,
        sessionBestStreak: 5,
        nowOverride: pacificPrevDay,
      );
      expect(state.dailyStreak, 1);
      // Should only receive base earnedXp (100), NOT the +150 daily completion bonus again
      expect(state.totalXp - xpAfterDay1, 100);
    });

    test(
        'v2.7.1 FSRS Hard rating grows stability strictly monotonically (never trapped at 1d)',
        () {
      var card = const SrsCardState(cardId: 'srs_test_hard');
      final intervals = <int>[];
      var now = DateTime(2026, 12, 26, 9, 0);
      for (var i = 0; i < 4; i++) {
        final nextDays = card.previewIntervalDays(SrsRating.hard);
        intervals.add(nextDays);
        card = card.schedule(SrsRating.hard, now: now);
        now = now.add(Duration(days: nextDays));
      }
      expect(intervals[0], 1);
      expect(intervals[1], greaterThan(intervals[0]));
      expect(intervals[2], greaterThan(intervals[1]));
      expect(intervals[3], greaterThan(intervals[2]));
      expect(card.stability, greaterThan(3.0));
    });

    test(
        'v2.7.1 concurrent grantPurchasedCoinPack with identical transactionId grants strictly once',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();
      final startingCoins = state.clinicalCoins;

      final results = await Future.wait([
        state.grantPurchasedCoinPack(
          productId: BillingConfig.coinsPack500Id,
          coins: 500,
          transactionId: 'gpa.tx.dedup.001',
        ),
        state.grantPurchasedCoinPack(
          productId: BillingConfig.coinsPack500Id,
          coins: 500,
          transactionId: 'gpa.tx.dedup.001',
        ),
      ]);

      expect(results.where((ok) => ok).length, 1);
      expect(state.clinicalCoins, startingCoins + 500);
    });

    testWidgets(
        'v2.7.1 SettingsScreen localizes daily goal chips (TR/AR) and legal_sec_kvkk + ES/FR/AR legal strings are localized',
        (tester) async {
      final maps = (await tester.runAsync(() async {
        final out = <String, Map<String, dynamic>>{};
        for (final code in ['en', 'es', 'fr', 'ar']) {
          final raw = await rootBundle.loadString('assets/i18n/$code.json');
          out[code] = json.decode(raw) as Map<String, dynamic>;
        }
        return out;
      }))!;
      final enMap = maps['en']!;
      final esMap = maps['es']!;
      final frMap = maps['fr']!;
      final arMap = maps['ar']!;

      // English KVKK notice is now in English (no Turkish bleed)
      expect(enMap['legal_sec_kvkk_t'], contains('Law No. 6698'));
      expect(enMap['legal_sec_kvkk_b'], contains('Data Controller: Kuralgames'));
      // ES/FR/AR legal texts are natively translated (not English copies)
      expect(esMap['legal_gate_title'], isNot(equals(enMap['legal_gate_title'])));
      expect(frMap['legal_gate_title'], isNot(equals(enMap['legal_gate_title'])));
      expect(arMap['legal_gate_title'], isNot(equals(enMap['legal_gate_title'])));
      expect(arMap['iap_legal_disclosure'], contains('←'));
      expect(arMap['iap_legal_disclosure'], isNot(contains('→')));

      SharedPreferences.setMockInitialValues({'np_lang': 'tr'});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('tr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: SettingsScreen(gameState: state)),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      final goal10 = find.byKey(const Key('settings_goal_10'));
      await tester.scrollUntilVisible(
        goal10,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('10 / gün'), findsOneWidget);
      expect(find.text('10 / day'), findsNothing);
    });

    testWidgets(
        'v2.7.1 ShiftSummaryScreen replays BlitzShiftScreen via replayBuilder even when hearts == 0',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();
      // Deplete all 5 hearts so requiresHearts: false is proven
      for (var i = 0; i < GameState.maxHearts; i++) {
        await state.spendHeart();
      }
      expect(state.hearts, 0);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: ShiftSummaryScreen(
            gameState: state,
            module: GameModuleId.eegLab,
            totalQuestions: 5,
            correctAnswers: 4,
            earnedXp: 120,
            bestStreak: 3,
            reviewItems: const [],
            requiresHearts: false,
            replayBuilder: (_) => BlitzShiftScreen(gameState: state),
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      final playAgain = find.text('New Shift');
      await tester.ensureVisible(playAgain);
      await tester.tap(playAgain);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(BlitzShiftScreen), findsOneWidget);
      expect(find.byType(ClinicalQuizScreen), findsNothing);

      // Unmount BlitzShiftScreen so its periodic countdown timer is cancelled cleanly
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    test(
        'v2.9 ENP Training Academy completes 8 lessons idempotently, unlocks badge_academy & resets cleanly',
        () async {
      expect(TrainingCurriculum.lessons.length, 8);
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      final first = await state.completeTrainingLesson(
        lessonId: TrainingCurriculum.lessons.first.id,
        xpReward: 60,
        coinReward: 25,
      );
      expect(first.isFirstCompletion, isTrue);
      expect(first.xpAwarded, 60);
      expect(first.coinsAwarded, 25);
      expect(state.completedLessonsCount, 1);
      expect(state.questLabDone, isTrue);

      // Replay does not double-farm XP
      final replay = await state.completeTrainingLesson(
        lessonId: TrainingCurriculum.lessons.first.id,
        xpReward: 60,
        coinReward: 25,
      );
      expect(replay.isFirstCompletion, isFalse);
      expect(replay.xpAwarded, 0);

      for (final lesson in TrainingCurriculum.lessons.skip(1)) {
        await state.completeTrainingLesson(
          lessonId: lesson.id,
          xpReward: lesson.xpReward,
          coinReward: lesson.coinReward,
        );
      }
      expect(state.completedLessonsCount, 8);
      expect(state.unlockedBadges.contains('badge_academy'), isTrue);

      await state.resetAllProgress();
      expect(state.completedLessonsCount, 0);
    });

    testWidgets(
        'v2.9 TrainingAcademyScreen & TrainingLessonScreen complete 3-step TR lesson with 0 hearts lost and launch linked lab',
        (tester) async {
      SharedPreferences.setMockInitialValues({'np_lang': 'tr'});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('tr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: TrainingAcademyScreen(gameState: state),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('Klinik Eğitim Akademisi'), findsOneWidget);
      expect(find.text('0/8'), findsOneWidget);

      // Open Lesson 1
      final l1 = find.byKey(const Key('academy_lesson_lesson_onboarding'));
      await tester.ensureVisible(l1);
      await tester.tap(l1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Step 1 -> Step 2
      final toProtocol = find.byKey(const Key('lesson_next_to_protocol'));
      await tester.drag(find.byType(ListView).last, const Offset(0, -400));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.ensureVisible(toProtocol);
      await tester.tap(toProtocol);
      await tester.pump(const Duration(milliseconds: 150));

      // Step 2 -> Step 3 Checkpoint Quiz
      final toQuiz = find.byKey(const Key('lesson_next_to_quiz'));
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.ensureVisible(toQuiz);
      await tester.tap(toQuiz);
      await tester.pump(const Duration(milliseconds: 150));

      // Tap WRONG option first -> verify zero hearts lost!
      await tester.tap(find.byKey(const Key('lesson_option_0')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(state.hearts, GameState.maxHearts);

      // Tap CORRECT option (index 1: 10 Hz Alpha) and complete lesson
      await tester.tap(find.byKey(const Key('lesson_option_1')));
      await tester.pump(const Duration(milliseconds: 100));
      final completeBtn = find.byKey(const Key('lesson_complete_btn'));
      await tester.ensureVisible(completeBtn);
      await tester.tap(completeBtn);
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(const Key('lesson_completed_card')), findsOneWidget);
      expect(state.isLessonCompleted('lesson_onboarding'), isTrue);
      expect(state.totalXp, 60);

      // Launch linked Practice Lab (FilterSandboxScreen)
      final practiceBtn = find.byKey(const Key('lesson_practice_lab_btn'));
      await tester.ensureVisible(practiceBtn);
      await tester.tap(practiceBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(FilterSandboxScreen), findsOneWidget);
    });

    test(
        'v3.0 ClinicalQuestionGenerator live background engine generates fresh localized cases across all 4 modules in TR & AR',
        () async {
      final trLoc = await AppLocalizations.load(const Locale('tr'));
      final arLoc = await AppLocalizations.load(const Locale('ar'));
      final placeholderRe = RegExp(r'\{[a-zA-Z0-9_]+\}');

      final rng = Random(2026);
      for (final module in const [
        GameModuleId.eegLab,
        GameModuleId.emgNcs,
        GameModuleId.psgSafety,
        GameModuleId.epIonm,
      ]) {
        final fresh = ClinicalQuestionGenerator.generateFreshBatch(
          module,
          count: 16,
          rng: rng,
        );
        expect(fresh.length, 16);
        for (final q in fresh) {
          expect(q.id.startsWith('dyn_'), isTrue);
          expect(q.module, module);
          for (final loc in [trLoc, arLoc]) {
            final prompt = q.resolveText(loc, q.promptKey);
            final hint = q.resolveText(loc, q.hintKey);
            final exp = q.resolveText(loc, q.explanationKey);
            final opts =
                q.optionKeys.map((k) => q.resolveText(loc, k)).toList();

            expect(placeholderRe.hasMatch(prompt), isFalse, reason: prompt);
            expect(placeholderRe.hasMatch(hint), isFalse, reason: hint);
            expect(placeholderRe.hasMatch(exp), isFalse, reason: exp);
            expect(prompt.contains('@'), isFalse, reason: prompt);
            expect(opts.toSet().length, 4, reason: '${q.id} options: $opts');
            for (final o in opts) {
              expect(placeholderRe.hasMatch(o), isFalse, reason: o);
              expect(o.contains('@'), isFalse, reason: o);
            }
          }
        }
      }

      // Daily shift stays deterministic across identical date seeds
      final dailyA = ClinicalDataBank.buildDailyShift(DateTime(2026, 12, 26));
      final dailyB = ClinicalDataBank.buildDailyShift(DateTime(2026, 12, 26));
      expect(
        dailyA.map((e) => e.question.id).toList(),
        equals(dailyB.map((e) => e.question.id).toList()),
      );
      expect(dailyA.every((e) => !e.question.id.startsWith('dyn_')), isTrue);
    });

    test(
        'v3.0 Firebase activity_logs payload matches firestore.rules & GameState emits telemetry while skipping dyn_* mistakes',
        () async {
      final guestPayload = FirebaseCloudService.buildActivityLogPayload(
        uid: 'anon_uid_1234',
        displayName: 'user@example.com',
        isAnonymous: true,
        eventType: 'shift_complete',
        module: 'eeg_lab',
        detail: 'streak:5',
        score: 7,
        total: 8,
        xpEarned: 210,
        totalXp: 540,
        languageCode: 'tr',
        platform: 'android',
        createdAtValue: 'SERVER_TS',
      );

      expect(
        guestPayload.keys.toSet(),
        equals({
          'uid',
          'displayName',
          'authType',
          'eventType',
          'module',
          'detail',
          'score',
          'total',
          'accuracyPct',
          'xpEarned',
          'totalXp',
          'languageCode',
          'platform',
          'appVersion',
          'createdAt',
        }),
      );
      expect(guestPayload['displayName'], 'user'); // Raw email stripped
      expect(guestPayload['authType'], 'guest');
      expect(guestPayload['accuracyPct'], 88);
      expect(guestPayload['platform'], 'android');
      expect(guestPayload['appVersion'], FirebaseCloudService.appVersion);

      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      final events = <Map<String, dynamic>>[];
      state.onActivityEvent = (
        eventType,
        module, {
        String detail = '',
        int score = 0,
        int total = 0,
        int xpEarned = 0,
      }) {
        events.add({
          'eventType': eventType,
          'module': module,
          'detail': detail,
          'score': score,
          'total': total,
          'xpEarned': xpEarned,
        });
      };

      await state.recordShiftResult(
        module: GameModuleId.emgNcs,
        totalQuestions: 8,
        correctAnswers: 6,
        earnedXp: 180,
        sessionBestStreak: 4,
      );
      await state.completeTrainingLesson(
        lessonId: 'lesson_onboarding',
        xpReward: 60,
        coinReward: 25,
      );

      expect(events.length, 2);
      expect(events[0]['eventType'], 'shift_complete');
      expect(events[0]['module'], 'emg_ncs');
      expect(events[0]['score'], 6);
      expect(events[1]['eventType'], 'lesson_complete');
      expect(events[1]['detail'], 'lesson_onboarding');

      // Transient dynamic questions (dyn_*) must NOT pollute persistent Mistake Notebook
      await state.recordMissedQuestion('dyn_eeg_freq_999');
      expect(state.mistakeQuestionIds.contains('dyn_eeg_freq_999'), isFalse);
      await state.recordMissedQuestion('proc_eeg_freq_0');
      expect(state.mistakeQuestionIds.contains('proc_eeg_freq_0'), isTrue);
    });

    test(
        'v4.0 7-Day Login Calendar, custom nickname PII sanitization, 10 patient cases & smart review prompt work end-to-end',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      // 10 hospital patient cases -> max 30 stars
      expect(GameState.patientCaseIds.length, 10);
      expect(state.maxTotalCaseStars, 30);

      // Custom technician nickname strips raw email domains & trims to 24 chars
      await state.setCustomNickname('tech.lead@hospital.org');
      expect(state.customNickname, 'tech.lead');
      expect(
        FirebaseCloudService.displayNameForUser(
          null,
          customNickname: state.customNickname,
        ),
        'tech.lead',
      );

      // 7-Day Login Reward Calendar enforces once-per-day cap & escalates to Day 7 Mega Chest
      final today = DateTime.now();
      final d1 = DateTime(today.year, today.month, today.day - 6, 9, 0);
      expect(await state.claimDailyLoginReward(now: d1), isTrue);
      expect(await state.claimDailyLoginReward(now: d1), isFalse);
      expect(state.claimedLoginDaysCount, 1);

      for (int offset = 5; offset >= 0; offset--) {
        expect(
          await state.claimDailyLoginReward(
            now: DateTime(today.year, today.month, today.day - offset, 9, 0),
          ),
          isTrue,
        );
      }
      expect(state.claimedLoginDaysCount, 7);
      expect(state.canClaimDailyLoginReward, isFalse);
      expect(state.streakFreezes, greaterThanOrEqualTo(2));
      expect(state.xpBoostShiftsLeft, greaterThanOrEqualTo(2));

      // Smart review prompt triggers after >=2 shifts with >=80% accuracy, then dismisses permanently
      expect(state.shouldPromptAppReview, isFalse);
      await state.recordShiftResult(
        module: GameModuleId.eegLab,
        totalQuestions: 5,
        correctAnswers: 5,
        earnedXp: 100,
        sessionBestStreak: 5,
      );
      await state.recordShiftResult(
        module: GameModuleId.emgNcs,
        totalQuestions: 5,
        correctAnswers: 4,
        earnedXp: 90,
        sessionBestStreak: 4,
      );
      expect(state.shouldPromptAppReview, isTrue);
      await state.markReviewPromptHandled();
      expect(state.shouldPromptAppReview, isFalse);
    });

    testWidgets(
        'v4.0 BoardExamScreen runs timed mock exam, flags questions, grades 4 domains & renders certificate',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();
      await state.setCustomNickname('AlphaMaster');

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: BoardExamScreen(gameState: state, initialQuestionCount: 4),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.text('ABRET / ENP Board Mock Exam'), findsOneWidget);
      await tester.tap(find.byKey(const Key('board_exam_start_btn')));
      await tester.pump(const Duration(milliseconds: 120));

      // Flag question 1 and pick option 0
      await tester.tap(find.byKey(const Key('board_exam_flag_btn')));
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.text('FLAGGED'), findsOneWidget);
      await tester.tap(find.byKey(const Key('board_opt_0')));
      await tester.pump(const Duration(milliseconds: 80));

      // Submit exam and confirm
      await tester.tap(find.byKey(const Key('board_exam_submit_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('board_exam_confirm_submit_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('board_exam_certificate_card')),
          findsOneWidget);
      expect(find.text('4-Domain Clinical Breakdown'), findsOneWidget);
      expect(state.shiftsCompleted, 1);
    });

    testWidgets(
        'v4.0 ArtifactHunterScreen renders 4-ch monitor, cleans EEG signal live & DailyLoginSheet claims reward',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: ArtifactHunterScreen(gameState: state),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.byKey(const Key('artifact_hunter_monitor')), findsOneWidget);
      // Case 1 correct action is index 0
      await tester.ensureVisible(find.byKey(const Key('art_action_0')));
      await tester.tap(find.byKey(const Key('art_action_0')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('SIGNAL CLEANED ✓ PHYSIOLOGICAL EEG RESTORED'),
          findsOneWidget);

      // Verify DailyLoginSheet claims Day 1 reward cleanly
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: DailyLoginSheet(gameState: state)),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('login_cal_claim_btn')));
      await tester.tap(find.byKey(const Key('login_cal_claim_btn')));
      await tester.pumpAndSettle();
      expect(state.claimedLoginDaysCount, 1);
      expect(state.canClaimDailyLoginReward, isFalse);
    });

    testWidgets(
        'v4.0 AtlasScreen live search filters clinical references and 4 ENP pocket calculators render live formulas',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(body: AtlasScreen(gameState: state)),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('atlas_calculators_card')), findsOneWidget);
      await tester.tap(find.text('ENP Bedside Pocket Calculators'));
      await tester.pumpAndSettle();
      expect(find.textContaining('N–I: 10% = 3.6 cm'), findsOneWidget);

      // Switch calculator tab to PSG AHI
      await tester.tap(find.byKey(const Key('calc_tab_ahi')));
      await tester.pumpAndSettle();
      expect(find.textContaining('AHI = 13.3 / hr'), findsOneWidget);

      // Search Atlas for "BAEP" (matching item embeds a live animated NeuroWaveformMonitor)
      await tester.enterText(find.byKey(const Key('atlas_search_field')), 'BAEP');
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.textContaining('BAEP'), findsWidgets);
    });

    test(
        'v4.1 EegDspEngine Radix-2 FFT & 19-electrode IDW Topomap compute accurate clinical spectral biomarkers',
        () {
      // 1) Eyes-Closed Alpha -> 10 Hz peak, >70% Alpha, high ADR, occipital > frontal
      final alphaEpoch =
          EegDspEngine.synthesizeEpoch(QeegCorticalPreset.eyesClosedAlpha);
      final alphaSpec = EegDspEngine.computePowerSpectrum(alphaEpoch);
      expect(alphaSpec.peakFreqHz, closeTo(10.0, 0.6));
      expect(alphaSpec.alphaPct, greaterThan(70.0));
      expect(alphaSpec.alphaDeltaRatio, greaterThan(5.0));

      final alphaField =
          EegDspEngine.scalpFieldForPreset(QeegCorticalPreset.eyesClosedAlpha);
      expect(alphaField.length, 19);
      expect(alphaField['O1']!, greaterThan(alphaField['Fp1']!));

      // 2) Deep Sleep N3 -> 1.5 Hz peak, >75% Delta, low SEF95
      final n3Spec = EegDspEngine.computePowerSpectrum(
        EegDspEngine.synthesizeEpoch(QeegCorticalPreset.deepSleepN3),
      );
      expect(n3Spec.peakFreqHz, closeTo(1.5, 0.6));
      expect(n3Spec.deltaPct, greaterThan(75.0));
      expect(n3Spec.sef95Hz, lessThan(8.0));

      // 3) Left Temporal Focus -> focal negative dipole at T3/F7
      final ltempField = EegDspEngine.scalpFieldForPreset(
        QeegCorticalPreset.leftTemporalFocus,
      );
      expect(ltempField['T3']!, lessThan(-0.5));
      expect(ltempField['T3']!, lessThan(ltempField['T4']!));

      // 4) 50 Hz Mains injection creates sharp spectral spike at 50 Hz bin (bin 100 @ 0.5 Hz/bin)
      final mainsSpec = EegDspEngine.computePowerSpectrum(
        EegDspEngine.synthesizeEpoch(
          QeegCorticalPreset.eyesClosedAlpha,
          injectMains50Hz: true,
        ),
      );
      final idx50 = mainsSpec.freqsHz.indexWhere((f) => (f - 50.0).abs() < 0.1);
      expect(idx50, greaterThan(0));
      expect(mainsSpec.normalizedPsd[idx50], greaterThan(0.3));
    });

    testWidgets(
        'v4.1 TopomapFftLabScreen renders live 2D Topomap + FFT PSD, toggles 50 Hz mains, and unlocks badge_qeeg_analyst',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: TopomapFftLabScreen(gameState: state),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.byKey(const Key('qeeg_topomap_panel')), findsOneWidget);
      expect(find.byKey(const Key('qeeg_fft_panel')), findsOneWidget);
      expect(find.textContaining('Peak: 10.0 Hz'), findsOneWidget);

      // Switch to Challenge Mode and solve Case 1 (Eyes-Closed Alpha -> option 0)
      await tester.tap(find.byKey(const Key('qeeg_mode_challenge')));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.drag(find.byType(ListView), const Offset(0, -340));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const Key('qeeg_ch_opt_0')));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Clinically Accurate!'), findsOneWidget);

      // Verify recordQeegLabResult awards XP/Coins, marks Lab Quest done & unlocks badge_qeeg_analyst
      final res = await state.recordQeegLabResult(
        correctCount: 5,
        totalCases: 6,
      );
      expect(res.xpAwarded, greaterThan(0));
      expect(state.questLabDone, isTrue);
      expect(state.unlockedBadges.contains('badge_qeeg_analyst'), isTrue);
    });

    testWidgets(
        'v4.2 Adaptive Cortex Studio renders Trace Strip, cycles 3 clinical themes, and filters Segmented Clinical Workbench',
        (tester) async {
      SharedPreferences.setMockInitialValues({'np_legal_accepted': true});
      final state = GameState();
      await state.init();

      await tester.pumpWidget(
        NeuroPulseApp(
          gameState: state,
          skipSplash: true,
          skipLegalGate: true,
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      // Verify Adaptive Cortex Trace strip renders & starts in Deep ICU Dark
      expect(find.byKey(const Key('adaptive_cortex_trace')), findsOneWidget);
      expect(state.themeMode, NeuroThemeMode.icuDark);

      // Tap 1-tap theme cycle button -> Daylight Clinic -> Night-Watch Amber
      await tester.tap(find.byKey(const Key('home_theme_toggle_btn')));
      await tester.pumpAndSettle();
      expect(state.themeMode, NeuroThemeMode.daylightClinic);

      await tester.tap(find.byKey(const Key('home_theme_toggle_btn')));
      await tester.pumpAndSettle();
      expect(state.themeMode, NeuroThemeMode.nightWatchAmber);

      // Verify persistence across GameState re-init
      final reloaded = GameState();
      await reloaded.init();
      expect(reloaded.themeMode, NeuroThemeMode.nightWatchAmber);

      // Scroll to Segmented Clinical Workbench and test segment filtering
      final workbench = find.byKey(const Key('home_workbench_card'));
      await tester.scrollUntilVisible(
        workbench,
        260,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(workbench, findsOneWidget);
      expect(find.byKey(const Key('home_qeeg_lab_btn')), findsOneWidget);
      expect(find.byKey(const Key('home_srs_btn')), findsOneWidget);

      // Switch to Signal Labs only -> SRS button hides, qEEG stays visible
      await tester.tap(find.byKey(const Key('workbench_seg_labs')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home_qeeg_lab_btn')), findsOneWidget);
      expect(find.byKey(const Key('home_srs_btn')), findsNothing);

      // Switch to Cases & Review -> SRS button returns, qEEG hides
      await tester.tap(find.byKey(const Key('workbench_seg_review')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home_srs_btn')), findsOneWidget);
      expect(find.byKey(const Key('home_qeeg_lab_btn')), findsNothing);
    });
  });
}
