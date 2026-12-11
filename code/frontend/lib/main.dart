import 'package:flutter/material.dart';

import 'views/homepage.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF192F46);
    const orange = Color(0xFFFFB062);
    const cream = Color(0xFFFCF5EB);
    const paleOrange = Color(0xFFFDE5C9);
    final colorScheme = ColorScheme.fromSeed(seedColor: navy).copyWith(
      primary: navy,
      onPrimary: Colors.white,
      primaryContainer: paleOrange,
      onPrimaryContainer: navy,
      secondaryContainer: orange,
      onSecondaryContainer: navy,
      surface: cream,
      onSurface: navy,
    );

    return MaterialApp(
      title: 'TravelBuddy',
      theme: ThemeData(
        colorScheme: colorScheme,
        appBarTheme: const AppBarTheme(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: paleOrange,
          foregroundColor: navy,
        ),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}
