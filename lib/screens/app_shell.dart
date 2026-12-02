import 'dart:async';
import 'dart:math' as math;

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../game/audio_service.dart';
import '../game/game_settings.dart';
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
  final GameSettingsController settings = GameSettingsController.instance;
  Timer? _splashTimer;
  late RoomGame _game;

  @override
  void initState() {
    super.initState();
    _game = RoomGame();
    settings.addListener(_syncSettings);
    unawaited(AudioService.instance.setBgmVolume(settings.bgmVolume));
    unawaited(AudioService.instance.setSfxVolume(settings.sfxVolume));
    _splashTimer = Timer(const Duration(milliseconds: 3200), () {
      if (!mounted) return;
      setState(() => _page = AppPage.menu);
      unawaited(AudioService.instance.playMenuMusic());
    });
  }

  void _syncSettings() {
    unawaited(AudioService.instance.setEnabled(settings.isBgmEnabled));
    unawaited(AudioService.instance.setBgmVolume(settings.bgmVolume));
    unawaited(AudioService.instance.setSfxVolume(settings.sfxVolume));
  }

  Future<void> _startGame() async {
    await AudioService.instance.stopMusic();
    if (!mounted) return;
    _game = RoomGame();
    setState(() => _page = AppPage.game);
    await AudioService.instance.playGameMusic();
  }

  Future<void> _goMenu() async {
    await AudioService.instance.stopMusic();
    if (!mounted) return;
    setState(() => _page = AppPage.menu);
    await AudioService.instance.playMenuMusic();
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    settings.removeListener(_syncSettings);
    AudioService.instance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      child: switch (_page) {
        AppPage.splash => _Splash(
          key: const ValueKey('splash'),
          settings: settings,
        ),
        AppPage.menu => MenuScreen(
          key: const ValueKey('menu'),
          settings: settings,
          onPlay: () => unawaited(_startGame()),
        ),
        AppPage.game => GameScreen(
          key: const ValueKey('game'),
          game: _game,
          settings: settings,
          onMainMenu: () => unawaited(_goMenu()),
          onRestart: () => unawaited(_startGame()),
        ),
      },
    );
  }
}

class _Splash extends StatefulWidget {
  const _Splash({super.key, required this.settings});

  final GameSettingsController settings;

  @override
  State<_Splash> createState() => _SplashState();
}

class _SplashState extends State<_Splash> with SingleTickerProviderStateMixin {
  static const duration = Duration(milliseconds: 3200);
  static const frameBrown = Color(0xff4a2c18);

  late final AnimationController _controller;
  late final Animation<double> _logoScale;
  late final Animation<double> _titleFade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: duration)
      ..forward();
    _logoScale = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, .38, curve: Curves.easeOutBack),
    );
    _titleFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(.24, .58, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          if (widget.settings.isBgmEnabled &&
              !AudioService.instance.isMusicPlaying) {
            unawaited(AudioService.instance.playMenuMusic());
          }
        },
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            return Stack(
            fit: StackFit.expand,
            children: [
              const CustomPaint(painter: _SplashBackdropPainter()),
              CustomPaint(painter: _SplashParticlePainter(t)),
              _FloatingIngredients(t: t),
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 34),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.translate(
                        offset: Offset(0, math.sin(t * math.pi * 4) * 6),
                        child: Transform.scale(
                          scale: .85 + .15 * _logoScale.value,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CustomPaint(
                                size: const Size.square(212),
                                painter: _SplashGlowPainter(t),
                              ),
                              const CustomPaint(
                                size: Size.square(196),
                                painter: _PixelLogoFramePainter(),
                              ),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Image.asset(
                                  'assets/logo/logo_app.jpeg',
                                  width: 160,
                                  height: 160,
                                  fit: BoxFit.cover,
                                  filterQuality: FilterQuality.none,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      FadeTransition(
                        opacity: _titleFade,
                        child: Text(
                          'MIE AYAM STEAL',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.pressStart2p(
                            fontSize: 15,
                            color: const Color(0xff2a160e),
                            shadows: const [
                              Shadow(
                                offset: Offset(2.5, 2.5),
                                color: Color(0xfff2b84b),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _PixelLoadingBar(progress: t),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 22,
                child: Text(
                  'BY 5 GAMEDEV',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.pressStart2p(
                    fontSize: 9,
                    color: frameBrown,
                  ),
                ),
              ),
            ],
            );
          },
        ),
      ),
    );
  }
}

class _FloatingIngredients extends StatelessWidget {
  const _FloatingIngredients({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final specs = <(String, double, double, double)>[
          ('assets/items/item_1.png', w * .10, h * .22, .3),
          ('assets/items/item_2.png', w * .84, h * .19, 1.1),
          ('assets/items/item_3.png', w * .07, h * .52, 2.0),
          ('assets/items/item_4.png', w * .87, h * .51, 2.8),
          ('assets/items/item_5.png', w * .12, h * .79, 3.7),
          ('assets/items/item_6.png', w * .82, h * .80, 4.6),
        ];
        return IgnorePointer(
          child: Stack(
            children: [
              for (final spec in specs)
                Positioned(
                  left: spec.$2,
                  top: spec.$3 + math.sin(t * math.pi * 3 + spec.$4) * 9,
                  child: Opacity(
                    opacity: .45,
                    child: Image.asset(
                      spec.$1,
                      width: 52,
                      height: 52,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.none,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PixelLoadingBar extends StatelessWidget {
  const _PixelLoadingBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        'MEMUAT DAPUR...',
        style: GoogleFonts.pressStart2p(
          fontSize: 8,
          color: const Color(0xff4a2c18),
        ),
      ),
      const SizedBox(height: 8),
      Container(
        width: 268,
        height: 20,
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(
          color: Color(0xff4a2c18),
          border: Border.fromBorderSide(
            BorderSide(color: Color(0xff2e1a0f), width: 3),
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: Color(0xfff6dfb3))),
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 262 * progress,
                  height: 14,
                  color: const Color(0xfff2b84b),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 7),
      Text(
        '${(progress * 100).round().toString().padLeft(3, '0')}%',
        style: GoogleFonts.pressStart2p(
          fontSize: 8,
          color: const Color(0xff4a2c18),
        ),
      ),
    ],
  );
}

class _SplashBackdropPainter extends CustomPainter {
  const _SplashBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()..isAntiAlias = false;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: .9,
          colors: [const Color(0xfff8e8c8), const Color(0xffdfbe8e)],
          stops: const [0, 1],
        ).createShader(rect),
    );
    paint.color = const Color(0x18a8703c);
    const step = 24.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), paint);
    }
    paint.color = const Color(0xff4a2c18);
    canvas.drawRect(const Rect.fromLTWH(8, 8, 1, 1), paint);
    _frame(canvas, rect.deflate(8), 3, const Color(0xff4a2c18), paint);
    _frame(canvas, rect.deflate(16), 2, const Color(0xffc98a3a), paint);
    for (final corner in [
      const Offset(20, 20),
      Offset(size.width - 28, 20),
      Offset(20, size.height - 28),
      Offset(size.width - 28, size.height - 28),
    ]) {
      canvas.drawRect(
        Rect.fromLTWH(corner.dx, corner.dy, 8, 8),
        paint..color = const Color(0xff2e1a0f),
      );
    }
  }

  void _frame(
    Canvas canvas,
    Rect rect,
    double width,
    Color color,
    Paint paint,
  ) {
    paint.color = color;
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, rect.width, width),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.bottom - width, rect.width, width),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, width, rect.height),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.right - width, rect.top, width, rect.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SplashBackdropPainter oldDelegate) => false;
}

class _SplashParticlePainter extends CustomPainter {
  const _SplashParticlePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    for (var i = 0; i < 34; i++) {
      final x = (i * 73.0) % size.width;
      final rise = (i * 41.0 + t * size.height * .85) % (size.height + 40);
      final y = size.height - rise + 20;
      final twinkle = (math.sin(t * math.pi * 8 + i * 1.7) + 1) / 2;
      if (twinkle < .18) continue;
      final len = 3 + (i % 3) * 2.0;
      paint.color = Color.fromARGB((90 + twinkle * 150).round(), 255, 212, 71);
      canvas.drawRect(Rect.fromLTWH(x - len / 2, y - 1, len, 2), paint);
      canvas.drawRect(Rect.fromLTWH(x - 1, y - len / 2, 2, len), paint);
    }
    for (var i = 0; i < 6; i++) {
      final x = size.width * (.42 + i * .032);
      final rise = (i * 54.0 + t * size.height * .5) % (size.height * .7);
      final y = size.height * .68 - rise;
      paint.color = Color.fromARGB(38, 255, 248, 226);
      canvas.drawRect(Rect.fromLTWH(x, y, 5 + (i % 2) * 3, 4), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SplashParticlePainter oldDelegate) =>
      oldDelegate.t != t;
}

class _SplashGlowPainter extends CustomPainter {
  const _SplashGlowPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final pulse = .72 + math.sin(t * math.pi * 4) * .18;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.fromARGB((130 * pulse).round(), 255, 212, 71),
            const Color(0x55f2b84b),
            const Color(0x00f2b84b),
          ],
          stops: const [0, .42, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _SplashGlowPainter oldDelegate) =>
      oldDelegate.t != t;
}

class _PixelLogoFramePainter extends CustomPainter {
  const _PixelLogoFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    final outer = Offset.zero & size;
    paint.color = const Color(0xff2e1a0f);
    canvas.drawRect(outer, paint);
    paint.color = const Color(0xfff2b84b);
    canvas.drawRect(outer.deflate(5), paint);
    paint.color = const Color(0xff2e1a0f);
    canvas.drawRect(outer.deflate(9), paint);
    for (final corner in [
      const Offset(0, 0),
      Offset(size.width - 10, 0),
      Offset(0, size.height - 10),
      Offset(size.width - 10, size.height - 10),
    ]) {
      paint.color = const Color(0xfff2b84b);
      canvas.drawRect(Rect.fromLTWH(corner.dx, corner.dy, 10, 10), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PixelLogoFramePainter oldDelegate) => false;
}
