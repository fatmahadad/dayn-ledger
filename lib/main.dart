import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const DaynApp());
}

class DaynApp extends StatelessWidget {
  const DaynApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'دين',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1D4ED8)),
        useMaterial3: true,
      ),
      builder: (BuildContext context, Widget? child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const HomeScreen(),
    );
  }
}
