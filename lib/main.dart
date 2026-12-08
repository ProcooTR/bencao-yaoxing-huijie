import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_shell.dart';
import 'services/app_state.dart';
import 'services/bencao_repository.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final results = await Future.wait([
    BencaoRepository.loadFromAsset(),
    SharedPreferences.getInstance(),
  ]);
  final repository = results[0] as BencaoRepository;
  final prefs = results[1] as SharedPreferences;
  final appState = AppState(prefs);

  runApp(BencaoApp(repository: repository, appState: appState));
}

class BencaoApp extends StatelessWidget {
  const BencaoApp({
    super.key,
    required this.repository,
    required this.appState,
  });

  final BencaoRepository repository;
  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return MaterialApp(
          title: '本草药性汇解',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildLightTheme(),
          darkTheme: AppTheme.buildDarkTheme(),
          themeMode: appState.themeMode,
          home: HomeShell(
            repository: repository,
            appState: appState,
          ),
        );
      },
    );
  }
}
