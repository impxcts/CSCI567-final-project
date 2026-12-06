import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'config/dependencies.dart';
import 'data/repositories/auth_repository.dart';
import 'firebase_options.dart';
import 'routing/router.dart';
import 'ui/core/themes/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(MultiProvider(providers: appProviders, child: const StudySpotApp()));
}

class StudySpotApp extends StatefulWidget {
  const StudySpotApp({super.key});

  @override
  State<StudySpotApp> createState() => _StudySpotAppState();
}

class _StudySpotAppState extends State<StudySpotApp> {
  // Created once, so rebuilds don't reset navigation.
  late final GoRouter _router = createRouter(context.read<AuthRepository>());

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'StudySpot',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: _router,
    );
  }
}
