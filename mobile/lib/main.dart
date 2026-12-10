import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/splash_screen.dart';

void main() {
  runApp(const ProviderScope(child: CBCInsightApp()));
}

class CBCInsightApp extends StatelessWidget {
  const CBCInsightApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CBC Insight',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF087E8B)),
        scaffoldBackgroundColor: const Color(0xFFF5F8FA),
      ),
      home: const SplashScreen(),
    );
  }
}
