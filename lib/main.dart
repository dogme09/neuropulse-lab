import 'package:material_ui/material_ui.dart';
import 'l10n/app_localizations.dart';
import 'screens/home_shell.dart';
import 'services/ad_service.dart';
import 'state/game_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final gameState = GameState();
  await gameState.init();
  await AdService.instance.initialize();
  runApp(NeuroPulseApp(gameState: gameState));
}

class NeuroPulseApp extends StatelessWidget {
  final GameState gameState;
  final bool skipSplash;

  const NeuroPulseApp({
    super.key,
    required this.gameState,
    this.skipSplash = false,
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
          home: skipSplash
              ? HomeShell(gameState: gameState)
              : SplashIntroScreen(gameState: gameState),
        );
      },
    );
  }
}
