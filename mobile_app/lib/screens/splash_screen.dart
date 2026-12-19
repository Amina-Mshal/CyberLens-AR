import 'package:flutter/material.dart';

import '../utils/theme.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) Navigator.of(context).pushReplacement(fadeRoute(const HomeScreen()));
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _c, curve: Curves.easeIn),
            child: ScaleTransition(
              scale: Tween(begin: 0.85, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [AppColors.blue, AppColors.cyan]),
                    boxShadow: [BoxShadow(color: AppColors.cyan.withOpacity(0.4), blurRadius: 40)],
                  ),
                  child: const Icon(Icons.center_focus_strong, size: 58, color: Colors.white),
                ),
                const SizedBox(height: 26),
                const Text('CyberLens AR', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                const SizedBox(height: 6),
                const Text('AI-powered network device security scanner', style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 40),
                const SizedBox(width: 120, child: LinearProgressIndicator(color: AppColors.cyan, backgroundColor: AppColors.surface)),
              ]),
            ),
          ),
        ),
      );
}
