import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../game/audio_service.dart';
import '../game/room_game.dart';
import 'game_screen.dart';
import 'menu_screen.dart';

enum AppPage { splash, menu, game }

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppPage _page = AppPage.splash;
  bool _music = true;
  Timer? _splashTimer;
  late RoomGame _game;

  @override
  void initState() {
    super.initState();
    _game = RoomGame();
    AudioService.instance.startMusic();
    _splashTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _page = AppPage.menu);
    });
  }

  void _setMusic(bool value) {
    setState(() => _music = value);
    AudioService.instance.setEnabled(value);
  }

  void _startGame() {
    _game = RoomGame();
    setState(() => _page = AppPage.game);
  }

  void _goMenu() => setState(() => _page = AppPage.menu);

  @override
  void dispose() {
    _splashTimer?.cancel();
    AudioService.instance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      child: switch (_page) {
        AppPage.splash => const _Splash(key: ValueKey('splash')),
        AppPage.menu => MenuScreen(
          key: const ValueKey('menu'),
          musicOn: _music,
          onMusicChanged: _setMusic,
          onPlay: _startGame,
        ),
        AppPage.game => GameScreen(
          key: const ValueKey('game'),
          game: _game,
          musicOn: _music,
          onMusicChanged: _setMusic,
          onMainMenu: _goMenu,
          onRestart: _startGame,
        ),
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff2dfb8),
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 800),
          builder: (context, opacity, child) =>
              Opacity(opacity: opacity, child: child),
          child: Image.asset(
            'assets/logo/logo_5.jpeg',
            width: 170,
            height: 170,
          ),
        ),
      ),
    );
  }
}
