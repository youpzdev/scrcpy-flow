import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../ui/corrupt_screen.dart';
import '../ui/home_screen.dart';
import '../ui/theme.dart';
import 'launcher_controller.dart';

class LauncherApp extends StatelessWidget {
  const LauncherApp({super.key, required this.controller});

  final LauncherController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: S.appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final corrupt = controller.corrupt;
          if (corrupt != null) return CorruptScreen(error: corrupt, onReset: controller.resetConfig);
          return HomeScreen(data: controller.home, actions: controller);
        },
      ),
    );
  }
}
