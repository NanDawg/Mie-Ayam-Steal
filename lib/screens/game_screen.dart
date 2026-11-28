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
          Positioned(
            left: 12,
            top: 10,
            child: ValueListenableBuilder<int>(
              valueListenable: game.hudRevision,
              builder: (context, revision, child) => _Minimap(game: game),
            ),
          ),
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
          ValueListenableBuilder<double>(
            valueListenable: game.toastSignal,
            builder: (context, seconds, child) =>
                seconds > 0 && game.toast != null
                ? Positioned(
                    bottom: 25,
                    left: 0,
                    right: 0,
                    child: Center(child: _Toast(game.toast!)),
                  )
                : const SizedBox.shrink(),
          ),
          ValueListenableBuilder<int>(
            valueListenable: game.hudRevision,
            builder: (context, revision, child) =>
                game.items.length == 6 && !game.cooked
                ? Positioned(
                    bottom: 18,
                    right: 18,
                    child: _KitchenHint(blink: game.blink),
                  )
                : const SizedBox.shrink(),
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
  static const _center = Offset(60, 60);

  void _update(Offset local) {
    final delta = local - _center;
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
            ClipRect(
              child: SizedBox(
                width: 120,
                height: 120,
                child: Image.asset(
                  'assets/control/control.png',
                  width: 152,
                  height: 152,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Transform.translate(
              offset: knob,
              child: CustomPaint(
                size: const Size.square(32),
                painter: _PixelKnobPainter(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PixelKnobPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const block = 2.5;
    const rows = <String>[
      '...11111...',
      '..12222221..',
      '.1223333321.',
      '122333333321',
      '122333333321',
      '122333333321',
      '122333333321',
      '122333333321',
      '.1223333321.',
      '..12222221..',
      '...11111...',
    ];
    const colors = {
      '1': Color(0xff424750),
      '2': Color(0xff9ca4ad),
      '3': Color(0xffd7dce0),
    };
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        final color = colors[rows[y][x]];
        if (color == null) continue;
        canvas.drawRect(
          Rect.fromLTWH(x * block, y * block, block, block),
          Paint()..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelKnobPainter oldDelegate) => false;
}

class _Minimap extends StatelessWidget {
  const _Minimap({required this.game});
  final RoomGame game;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(7),
    decoration: BoxDecoration(
      color: const Color(0xee3b2314),
      border: Border.all(color: const Color(0xffffdfaa), width: 2),
    ),
    child: SizedBox(
      width: 178,
      height: 66,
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
    const colors = [
      Color(0xffe6c29f),
      Color(0xffc86d51),
      Color(0xffc86d51),
      Color(0xffc86d51),
      Color(0xffe6c29f),
      Color(0xffe6c29f),
      Color(0xffe6c29f),
      Color(0xffe6c29f),
      Color(0xffe6c29f),
      Color(0xfff2b84b),
    ];
    for (var i = 0; i < 10; i++) {
      final row = i ~/ 5, col = i % 5;
      final r = Rect.fromLTWH(2 + col * 35.0, 2 + row * 32.0, 30, 24);
      p.color = i == 9 && game.items.length == 6 && game.blink % 1 < .5
          ? const Color(0xfff2b84b)
          : (i >= 1 && i <= 3 && !game.openDoors.contains(i - 1)
                ? const Color(0xffc86d51)
                : colors[i]);
      canvas.drawRect(r, p);
      p.color = const Color(0xff3b2314);
      canvas.drawRect(
        r,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    // Hall connects the two room banks, and short entries mark each room door.
    p
      ..style = PaintingStyle.fill
      ..color = const Color(0xffe6c29f);
    canvas.drawRect(const Rect.fromLTWH(3, 28, 171, 6), p);
    for (var col = 0; col < 5; col++) {
      canvas.drawRect(Rect.fromLTWH(15 + col * 35.0, 26, 4, 6), p);
      canvas.drawRect(Rect.fromLTWH(15 + col * 35.0, 28, 4, 5), p);
    }
    p.color = const Color(0xff47e25b);
    final col =
        ((game.playerX - RoomGame.roomStartX) /
                (RoomGame.roomW + RoomGame.roomGapX))
            .floor()
            .clamp(0, 4);
    final row = game.playerY < 136
        ? 0
        : (game.playerY >= 200 && game.playerY < 328 ? 1 : -1);
    final px = row < 0
        ? (game.playerX / RoomGame.worldW * size.width)
              .clamp(2, size.width - 5)
              .toDouble()
        : (2 + col * 35 + 12).toDouble();
    final py = row < 0 ? 32.0 : (2 + row * 32 + 9).toDouble();
    canvas.drawRect(
      Rect.fromLTWH(px - 1, py - 1, 7, 7),
      Paint()
        ..color = const Color(0xfff8f4e8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawRect(Rect.fromLTWH(px, py, 5, 5), p);
  }

  @override
  bool shouldRepaint(covariant _MiniPainter oldDelegate) => true;
}

class _Checklist extends StatelessWidget {
  const _Checklist({required this.game});
  final RoomGame game;
  static const names = ['Sumpit', 'Mangkuk', 'Mie', 'Ayam', 'Sayur', 'Bumbu'];
  static const mapItems = [0, 1, 2, 3, 4, 5];
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: game.hudRevision,
    builder: (context, revision, child) => Container(
      width: 172,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xee3b2314),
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
              child: Wrap(
                spacing: 4,
                children: game.keys
                    .map(
                      (key) => AssetIcon(
                        'assets/items/key_${key + 1}.png',
                        size: 18,
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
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
