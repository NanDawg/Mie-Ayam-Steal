import 'package:material_ui/material_ui.dart';

import '../game/audio_service.dart';
import '../widgets/pixel_ui.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({
    super.key,
    required this.musicOn,
    required this.onMusicChanged,
    required this.onPlay,
  });
  final bool musicOn;
  final ValueChanged<bool> onMusicChanged;
  final VoidCallback onPlay;

  void _click() => AudioService.instance.play('click.wav');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _CozyBackdrop(),
          SafeArea(
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/logo/logo_app.jpeg',
                        width: 146,
                        height: 146,
                        fit: BoxFit.cover,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Mie Ayam Steal',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: Color(0xff482b1b),
                          shadows: [
                            Shadow(
                              color: Color(0xffe8bd72),
                              offset: Offset(2, 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'JELAJAHI, KUMPULKAN, MASAK',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xff6f4529),
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 54),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PixelButton(
                          label: 'PLAY',
                          onPressed: () {
                            _click();
                            onPlay();
                          },
                        ),
                        const SizedBox(height: 12),
                        PixelButton(
                          label: 'SETTINGS',
                          onPressed: () {
                            _click();
                            _showSettings(context);
                          },
                        ),
                        const SizedBox(height: 12),
                        PixelButton(
                          label: 'CREDITS',
                          onPressed: () {
                            _click();
                            _showCredits(context);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 18,
            bottom: 12,
            child: Image.asset(
              'assets/logo/logo_5.jpeg',
              width: 40,
              height: 40,
            ),
          ),
        ],
      ),
    );
  }

  void _showSettings(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => PixelDialog(
        title: 'Pengaturan',
        child: SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Backsound'),
          value: musicOn,
          activeThumbColor: const Color(0xffa3552b),
          onChanged: (value) {
            _click();
            onMusicChanged(value);
            Navigator.pop(context);
            _showSettings(context);
          },
        ),
      ),
    );
  }

  void _showCredits(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => PixelDialog(
        title: 'Kru Dapur',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/logo/logo_5.jpeg', width: 56, height: 56),
                const SizedBox(width: 16),
                Image.asset('assets/logo/logo_app.jpeg', width: 56, height: 56),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Nanda  ·  Nabil  ·  Niha\nFarel  ·  Bilqis',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 16),
            PixelButton(
              label: 'TUTUP',
              compact: true,
              onPressed: () {
                _click();
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CozyBackdrop extends StatelessWidget {
  const _CozyBackdrop();
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _BackdropPainter());
}

class _BackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xffe8c88e), BlendMode.src);
    final p = Paint();
    p.color = const Color(0xffd2a66e);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * .72, size.width, size.height * .28),
      p,
    );
    p.color = const Color(0xffb98250);
    for (var y = size.height * .72; y < size.height; y += 28) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), p);
    }
    for (var x = 24.0; x < size.width; x += 72) {
      canvas.drawRect(
        Rect.fromLTWH(x, size.height * .72, 2, size.height * .28),
        p,
      );
    }
    p.color = const Color(0xfff4dfb5);
    canvas.drawRect(
      Rect.fromLTWH(20, 20, size.width - 40, size.height - 40),
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
