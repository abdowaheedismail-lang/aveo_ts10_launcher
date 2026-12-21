import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/launcher_home_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
  );

  runApp(const AveoLauncherApp());
}

class AveoLauncherApp extends StatelessWidget {
  const AveoLauncherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aveo Cockpit Launcher',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: AppColors.bgObsidian,
        colorScheme: ColorScheme.dark(
          primary: AppColors.presets.first.primary,
          secondary: AppColors.presets.first.secondary,
          surface: const Color(0xFF0B111E),
        ),
      ),
      home: const LauncherHomeScreen(),
    );
  }
}
