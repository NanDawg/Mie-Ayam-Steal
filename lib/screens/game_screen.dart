import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../game/room_game.dart';
import '../widgets/asset_icon.dart';
import '../widgets/pixel_ui.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.game,
    required this.musicOn,
    required this.onMusicChanged,
    required this.onMainMenu,
    required this.onRestart,
  });
  final RoomGame game;
  final bool musicOn;
  final ValueChanged<bool> onMusicChanged;
  final VoidCallback onMainMenu;
  final VoidCallback onRestart;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  bool paused = false;

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    game.gamePaused = paused;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          GameWidget(game: game),
          Positioned(left: 12, top: 10, child: _Minimap(game: game)),
          Positioned(right: 12, top: 10, child: _Checklist(game: game)),
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: Center(
              child: PixelButton(
                label: paused ? 'RESUME' : 'PAUSE',
                compact: true,
                onPressed: () {
                  clickSound();
                  setState(() => paused = !paused);
                },
              ),
            ),
          ),
          if (!paused && !game.cooked)
            _Joystick(
              onMove: (x, y) {
                game.axisX = x;
                game.axisY = y;
              },
            ),
          if (game.toastTime > 0 && game.toast != null)
            Positioned(
              bottom: 25,
              left: 0,
              right: 0,
              child: Center(child: _Toast(game.toast!)),
            ),
          if (game.items.length == 6 && !game.cooked)
            Positioned(
              bottom: 18,
              right: 18,
              child: _KitchenHint(blink: game.blink),
            ),
          if (paused)
            _PauseOverlay(
              musicOn: widget.musicOn,
              onMusicChanged: widget.onMusicChanged,
              onResume: () => setState(() => paused = false),
              onRestart: widget.onRestart,
              onMainMenu: widget.onMainMenu,
            ),
          if (game.cooked)
            _EndOverlay(
              onRestart: widget.onRestart,
              onMainMenu: widget.onMainMenu,
            ),
        ],
      ),
    );
  }
}

class _Joystick extends StatefulWidget {
  const _Joystick({required this.onMove});
  final void Function(double, double) onMove;
  @override
  State<_Joystick> createState() => _JoystickState();
}

class _JoystickState extends State<_Joystick> {
  Offset knob = Offset.zero;
  void _update(Offset local) {
    final delta = local - const Offset(60, 60);
    final d = math.sqrt(delta.dx * delta.dx + delta.dy * delta.dy);
    final limited = d > 36 ? delta * (36 / d) : delta;
    setState(() => knob = limited);
    widget.onMove(limited.dx / 36, limited.dy / 36);
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: 22,
    bottom: 18,
    child: GestureDetector(
      onPanStart: (d) => _update(d.localPosition),
      onPanUpdate: (d) => _update(d.localPosition),
      onPanEnd: (_) {
        setState(() => knob = Offset.zero);
        widget.onMove(0, 0);
      },
      child: SizedBox(
        width: 120,
        height: 120,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.asset(
              'assets/control/control.png',
              width: 120,
              height: 120,
              fit: BoxFit.contain,
            ),
            Transform.translate(
              offset: knob,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xff794a30),
                  border: Border.all(color: const Color(0xffffe5ad), width: 3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Minimap extends StatelessWidget {
  const _Minimap({required this.game});
  final RoomGame game;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(7),
    decoration: BoxDecoration(
      color: const Color(0xee4c3021),
      border: Border.all(color: const Color(0xffffdfaa), width: 2),
    ),
    child: SizedBox(
      width: 162,
      height: 52,
      child: CustomPaint(painter: _MiniPainter(game)),
    ),
  );
}

class _MiniPainter extends CustomPainter {
  _MiniPainter(this.game);
  final RoomGame game;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    for (var i = 0; i < 10; i++) {
      final row = i ~/ 5, col = i % 5;
      final r = Rect.fromLTWH(col * 31.0, row * 25.0, 27, 21);
      p.color = i == 9
          ? (game.items.length == 6 && (game.blink % 1 < .5)
                ? const Color(0xffffcc55)
                : const Color(0xffbd8651))
          : const Color(0xffd9b77e);
      canvas.drawRect(r, p);
      p.color = const Color(0xff513522);
      canvas.drawRect(
        r,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      if (i >= 3 && i <= 5 && !game.openDoors.contains(i - 3)) {
        p.color = const Color(0xffa94632);
        p.style = PaintingStyle.fill;
        canvas.drawRect(Rect.fromLTWH(r.right - 3, r.center.dy - 3, 4, 6), p);
      }
    }
    p.color = const Color(0xfffcf0d0);
    p.style = PaintingStyle.fill;
    for (final i in [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]) {
      final col = i % 5, row = i ~/ 5;
      canvas.drawRect(Rect.fromLTWH(col * 31.0 + 27, row * 25.0 + 9, 5, 5), p);
    }
    p.color = const Color(0xffa73528);
    final px = (game.playerX / RoomGame.worldW * size.width)
        .clamp(1, size.width - 3)
        .toDouble();
    final py = (game.playerY / RoomGame.worldH * size.height)
        .clamp(1, size.height - 3)
        .toDouble();
    canvas.drawRect(Rect.fromLTWH(px, py, 5, 5), p);
  }

  @override
  bool shouldRepaint(covariant _MiniPainter oldDelegate) => true;
}

class _Checklist extends StatelessWidget {
  const _Checklist({required this.game});
  final RoomGame game;
  static const names = ['Sumpit', 'Mangkuk', 'Mie', 'Ayam', 'Sayur', 'Bumbu'];
  static const mapItems = [0, 3, 4, 5, 1, 2];
  @override
  Widget build(BuildContext context) => Container(
    width: 172,
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xee4c3021),
      border: Border.all(color: const Color(0xffffdfaa), width: 2),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'BAHAN',
          style: TextStyle(
            color: Color(0xffffe7b6),
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
        for (var j = 0; j < names.length; j++)
          SizedBox(
            height: 19,
            child: Row(
              children: [
                AssetIcon(
                  'assets/items/item_${[1, 2, 3, 4, 5, 6][j]}.png',
                  size: 16,
                ),
                const SizedBox(width: 3),
                Icon(
                  game.items.contains(mapItems[j])
                      ? Icons.check_box
                      : Icons.check_box_outline_blank,
                  size: 13,
                  color: const Color(0xffffd075),
                ),
                const SizedBox(width: 3),
                Text(
                  names[j],
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
                const Spacer(),
                if (j >= 1 && j <= 3 && !game.openDoors.contains(j - 1))
                  const Icon(Icons.lock, size: 12, color: Color(0xffffcf66)),
              ],
            ),
          ),
        if (game.keys.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              'Kunci: ${game.keys.map((k) => ['Mangkuk', 'Mie', 'Ayam'][k]).join(', ')}',
              style: const TextStyle(color: Color(0xffffdf9d), fontSize: 9),
            ),
          ),
      ],
    ),
  );
}

class _Toast extends StatelessWidget {
  const _Toast(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
    decoration: BoxDecoration(
      color: const Color(0xff44291f),
      border: Border.all(color: const Color(0xffffdfaa), width: 2),
    ),
    child: Text(
      message,
      style: const TextStyle(
        color: Color(0xffffefcf),
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

class _KitchenHint extends StatelessWidget {
  const _KitchenHint({required this.blink});
  final double blink;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    color: const Color(0xee4c3021),
    child: Text(
      '➜ DAPUR',
      style: TextStyle(
        color: blink % 1 < .5 ? const Color(0xffffd068) : Colors.white,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({
    required this.musicOn,
    required this.onMusicChanged,
    required this.onResume,
    required this.onRestart,
    required this.onMainMenu,
  });
  final bool musicOn;
  final ValueChanged<bool> onMusicChanged;
  final VoidCallback onResume, onRestart, onMainMenu;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xaa211711),
    child: Center(
      child: PixelDialog(
        title: 'Game dijeda',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixelButton(
              label: 'RESUME',
              onPressed: () {
                clickSound();
                onResume();
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Backsound'),
              value: musicOn,
              onChanged: (v) {
                clickSound();
                onMusicChanged(v);
              },
            ),
            PixelButton(
              label: 'RESTART',
              onPressed: () {
                clickSound();
                onRestart();
              },
            ),
            const SizedBox(height: 8),
            PixelButton(
              label: 'MAIN MENU',
              onPressed: () {
                clickSound();
                onMainMenu();
              },
            ),
          ],
        ),
      ),
    ),
  );
}

class _EndOverlay extends StatelessWidget {
  const _EndOverlay({required this.onRestart, required this.onMainMenu});
  final VoidCallback onRestart, onMainMenu;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xcc211711),
    child: Center(
      child: PixelDialog(
        title: 'Misi pencarian telah selesai',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/items/item_7.png',
              height: 112,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 8),
            PixelButton(
              label: 'MAIN LAGI',
              onPressed: () {
                clickSound();
                onRestart();
              },
            ),
            const SizedBox(height: 8),
            PixelButton(
              label: 'KELUAR KE MENU',
              onPressed: () {
                clickSound();
                onMainMenu();
              },
            ),
          ],
        ),
      ),
    ),
  );
}
