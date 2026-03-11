// lib/src/app.dart
import 'package:flutter/material.dart';
import 'shared/theme.dart';
import 'features/auth/login_screen.dart';

class GoApp extends StatelessWidget {
  const GoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GO',
      theme: buildGoTheme(),
      debugShowCheckedModeBanner: false,
      home: const LoginScreen(), // <- Login al iniciar
    );
  }
}