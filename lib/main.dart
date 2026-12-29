import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'l10n/app_localizations.dart';
import 'screens/home_shell.dart';
import 'services/ad_service.dart';
import 'services/billing_service.dart';
import 'services/firebase_cloud_service.dart';
import 'state/game_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final gameState = GameState();
  await gameState.init();
  unawaited(BillingService.instance.initialize(gameState));
  FirebaseCloudService.instance.attachGameState(gameState);
  await FirebaseCloudService.instance.initialize();
  gameState.onProgressChanged = () {
    final cloud = FirebaseCloudService.instance;
    if (cloud.hasCloudSession) {
      unawaited(cloud.syncProgressToCloud(gameState));
    } else if (gameState.legalAccepted) {
      unawaited(cloud.ensureAnonymousSession(gameState));
    }
  };
  gameState.onActivityEvent = (
    eventType,
    module, {
    String detail = '',
    int score = 0,
    int total = 0,
    int xpEarned = 0,
  }) {
    if (!gameState.legalAccepted) return;
    unawaited(
      FirebaseCloudService.instance.logActivityEvent(
        gameState: gameState,
        eventType: eventType,
        module: module,
        detail: detail,
        score: score,
        total: total,
        xpEarned: xpEarned,
      ),
    );
  };
  if (FirebaseCloudService.instance.isSignedIn) {
    unawaited(FirebaseCloudService.instance.pullCloudProgress(gameState));
  }
  if (gameState.legalAccepted) {
    unawaited(FirebaseCloudService.instance.ensureAnonymousSession(gameState));
  }

  // Mount UI immediately so slow/offline UMP consent checks never stall startup.
  runApp(NeuroPulseApp(gameState: gameState));

  if (gameState.legalAccepted && !gameState.isProSubscriber) {
    unawaited(
      AdService.instance.initialize(
        isMinorProtected: gameState.isMinorProtected,
        nonPersonalizedAdsOnly: gameState.nonPersonalizedAdsOnly,
      ),
    );
  }
}

class NeuroPulseApp extends StatelessWidget {
  final GameState gameState;
  final bool skipSplash;
  final bool skipLegalGate;

  const NeuroPulseApp({
    super.key,
    required this.gameState,
    this.skipSplash = false,
    this.skipLegalGate = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: gameState,
      builder: (context, _) {
        return MaterialApp(
          title: 'NeuroPulse Lab — Kuralgames',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildTheme(gameState.themeMode),
          locale: Locale(gameState.languageCode),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            final scaler = gameState.textScale == 1.0
                ? mq.textScaler.clamp(minScaleFactor: 0.85, maxScaleFactor: 1.45)
                : _MultipliedTextScaler(
                    base: mq.textScaler,
                    multiplier: gameState.textScale,
                  );
            return MediaQuery(
              data: mq.copyWith(textScaler: scaler),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: skipSplash
              ? HomeShell(
                  gameState: gameState,
                  skipLegalGate: skipLegalGate,
                )
              : SplashIntroScreen(gameState: gameState),
        );
      },
    );
  }
}

/// Preserves Android 14+ nonlinear font scaling curves while applying the user's
/// in-app Clinical Text Size multiplier cleanly within [0.85x .. 1.45x].
class _MultipliedTextScaler extends TextScaler {
  final TextScaler base;
  final double multiplier;

  const _MultipliedTextScaler({
    required this.base,
    required this.multiplier,
  });

  @override
  double scale(double fontSize) {
    if (!fontSize.isFinite || fontSize <= 0) return fontSize;
    final scaled = base.scale(fontSize) * multiplier;
    return scaled.clamp(fontSize * 0.85, fontSize * 1.45);
  }

  @override
  double get textScaleFactor =>
      (base.scale(14.0) / 14.0 * multiplier).clamp(0.85, 1.45);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _MultipliedTextScaler &&
          base == other.base &&
          multiplier == other.multiplier;

  @override
  int get hashCode => Object.hash(base, multiplier);
}
