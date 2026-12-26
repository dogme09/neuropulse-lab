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
    if (FirebaseCloudService.instance.isSignedIn) {
      unawaited(FirebaseCloudService.instance.syncProgressToCloud(gameState));
    }
  };
  if (FirebaseCloudService.instance.isSignedIn) {
    unawaited(FirebaseCloudService.instance.pullCloudProgress(gameState));
  }
  if (gameState.legalAccepted) {
    await AdService.instance.initialize(
      isMinorProtected: gameState.isMinorProtected,
      nonPersonalizedAdsOnly: gameState.nonPersonalizedAdsOnly,
    );
  }
  runApp(NeuroPulseApp(gameState: gameState));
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
          theme: AppTheme.buildDarkTheme(),
          locale: Locale(gameState.languageCode),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            final effectiveScale =
                (mq.textScaler.scale(1.0) * gameState.textScale)
                    .clamp(0.85, 1.45);
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(effectiveScale)),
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
