import 'package:flutter/material.dart';
 import 'Core/Theme/AppTheme.dart';
import 'Features/SplashScreen.dart';

class RoshanKhetApp extends StatelessWidget {
  const RoshanKhetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Roshan Khet',
      debugShowCheckedModeBanner: false,
       theme: AppTheme.lightTheme,
       home: const SplashScreen(),
    );
  }
}