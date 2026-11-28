import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'screens/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MieAyamApp());
}

class MieAyamApp extends StatelessWidget {
  const MieAyamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mie Ayam Steal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xff39271f),
        fontFamily: 'serif',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xffc27b3b),
          brightness: Brightness.dark,
        ),
      ),
      home: const AppShell(),
    );
  }
}
