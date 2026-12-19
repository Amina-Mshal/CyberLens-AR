import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/app_state.dart';
import 'screens/splash_screen.dart';
import 'utils/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ChangeNotifierProvider(
    create: (_) => AppState()..init(),
    child: const CyberLensApp(),
  ));
}

class CyberLensApp extends StatelessWidget {
  const CyberLensApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'CyberLens AR',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const SplashScreen(),
      );
}
