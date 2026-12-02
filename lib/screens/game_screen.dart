import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../game/game_settings.dart';
import '../game/room_game.dart';
import '../widgets/app_dialog.dart';
import '../widgets/asset_icon.dart';
import '../widgets/joystick_preview.dart';
import '../widgets/pixel_ui.dart';
import '../widgets/settings_dialog.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.game,
    required this.settings,
    required this.onMainMenu,
    required this.onRestart,
  });
  final RoomGame game;
  final GameSettingsController settings;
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
              child: _HudButton(
                label: paused ? 'RESUME' : 'PAUSE',
                icon: paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                onPressed: () {
                  clickSound();
                  setState(() => paused = !paused);
                },
              ),
            ),
          ),
          if (!paused && !game.cooked)
            AnimatedBuilder(
              animation: widget.settings,
              builder: (context, _) => _Joystick(
                scale: widget.settings.joystickScale,
                onMove: (x, y) {
                  game.axisX = x;
                  game.axisY = y;
                },
              ),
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
              settings: widget.settings,
              onResume: () => setState(() => paused = false),
              onRestart: widget.onRestart,
              onMainMenu: widget.onMainMenu,
            ),
          ValueListenableBuilder<int>(
            valueListenable: game.hudRevision,
            builder: (context, revision, child) => game.victoryReady
                ? _QuestCompleteOverlay(
                    onRestart: widget.onRestart,
                    onMainMenu: widget.onMainMenu,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _Joystick extends StatefulWidget {
  const _Joystick({required this.scale, required this.onMove});
  final double scale;
  final void Function(double, double) onMove;
  @override
  State<_Joystick> createState() => _JoystickState();
}

class _JoystickState extends State<_Joystick> {
  Offset knob = Offset.zero;

  @override
  void didUpdateWidget(covariant _Joystick oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scale != widget.scale) {
      setState(() => knob = Offset.zero);
      widget.onMove(0, 0);
    }
  }

  void _update(Offset local) {
    final center = JoystickMetrics.center(widget.scale);
    final travel = JoystickMetrics.travel(widget.scale);
    final delta = local - center;
    final d = math.sqrt(delta.dx * delta.dx + delta.dy * delta.dy);
    final limited = d > travel ? delta * (travel / d) : delta;
    setState(() => knob = limited);
    widget.onMove(limited.dx / travel, limited.dy / travel);
  }

  @override
  Widget build(BuildContext context) {
    final size = JoystickMetrics.viewSize(widget.scale);
    return Positioned(
      left: 20,
      bottom: 18,
      child: GestureDetector(
        onPanStart: (d) => _update(d.localPosition),
        onPanUpdate: (d) => _update(d.localPosition),
        onPanEnd: (_) {
          setState(() => knob = Offset.zero);
          widget.onMove(0, 0);
        },
        child: SizedBox(
          width: size,
          height: size,
          child: JoystickPreview(scale: widget.scale, knobOffset: knob),
        ),
      ),
    );
  }
}

BoxDecoration _hudPanelDecoration() => BoxDecoration(
  color: const Color(0xd91b100a),
  borderRadius: BorderRadius.circular(12),
  border: Border.all(color: const Color(0x66f5b942), width: 1.2),
  boxShadow: const [
    BoxShadow(color: Color(0x80110a06), offset: Offset(0, 6), blurRadius: 14),
  ],
);

class _HudButton extends StatelessWidget {
  const _HudButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: _hudPanelDecoration(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: const Color(0xfff5b942), size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xfff6e7c8),
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
                fontSize: 12,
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
    padding: const EdgeInsets.all(6),
    decoration: _hudPanelDecoration(),
    child: SizedBox(
      width: 176,
      height: 136,
      child: CustomPaint(painter: _MiniPainter(game)),
    ),
  );
}

class _MiniPainter extends CustomPainter {
  _MiniPainter(this.game);
  final RoomGame game;

  static const pad = 6.0;
  static const shell = Color(0xff8f6849);
  static const hub = Color(0xffc9a77b);
  static const cream = Color(0xffe6c29f);
  static const wood = Color(0xffa66e3f);
  static const locked = Color(0xffc86d51);
  static const kitchen = Color(0xfff5b841);
  static const door = Color(0xff3e2414);
  static const lockedDoor = Color(0xfff2b84b);
  static const outline = Color(0xff2b170d);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(
      (size.width - pad * 2) / RoomGame.worldW,
      (size.height - pad * 2) / RoomGame.worldH,
    );
    final offsetX = (size.width - RoomGame.worldW * scale) / 2;
    final offsetY = (size.height - RoomGame.worldH * scale) / 2;

    Rect project(Rect worldRect) => Rect.fromLTWH(
      offsetX + worldRect.left * scale,
      offsetY + worldRect.top * scale,
      worldRect.width * scale,
      worldRect.height * scale,
    );

    Offset projectPoint(double x, double y) =>
        Offset(offsetX + x * scale, offsetY + y * scale);

    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = outline
      ..strokeWidth = 1.2;

    final shellRect = Rect.fromLTWH(0, 0, RoomGame.worldW, RoomGame.worldH);
    fill.color = shell;
    canvas.drawRect(project(shellRect), fill);
    canvas.drawRect(project(shellRect), stroke);

    for (final hubRect in game.hubRects) {
      final rect = project(hubRect);
      fill.color = hub;
      canvas.drawRect(rect, fill);
      canvas.drawRect(rect, stroke);
    }

    for (var room = 0; room < 10; room++) {
      final rect = project(game.roomRect(room));
      fill.color = room == 4
          ? kitchen
          : game.isRoomLocked(room)
          ? locked
          : room >= 7
          ? wood
          : cream;
      canvas.drawRect(rect, fill);
      canvas.drawRect(rect, stroke);
    }

    for (final opening in game.extraOpenings) {
      fill.color = hub;
      canvas.drawRect(project(opening), fill);
    }

    for (var room = 0; room < 10; room++) {
      fill.color = game.isRoomLocked(room) ? lockedDoor : door;
      canvas.drawRect(project(game.doorRect(room)), fill);
    }

    final player = projectPoint(game.playerX, game.playerY);
    canvas.drawCircle(
      player,
      4.4,
      Paint()
        ..color = const Color(0xffffffff)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    canvas.drawCircle(
      player,
      2.8,
      Paint()
        ..color = const Color(0xffff2d2d)
        ..style = PaintingStyle.fill,
    );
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
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: _hudPanelDecoration(),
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
    decoration: _hudPanelDecoration(),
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
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: _hudPanelDecoration(),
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
    required this.settings,
    required this.onResume,
    required this.onRestart,
    required this.onMainMenu,
  });
  final GameSettingsController settings;
  final VoidCallback onResume, onRestart, onMainMenu;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xaa160c07),
    child: Center(
      child: AppDialog(
        title: 'Game dijeda',
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PauseAction(
              icon: Icons.play_arrow_rounded,
              label: 'RESUME',
              onPressed: () {
                clickSound();
                onResume();
              },
            ),
            const SizedBox(height: 8),
            _PauseAction(
              icon: Icons.tune_rounded,
              label: 'SETTINGS',
              onPressed: () {
                clickSound();
                showDialog<void>(
                  context: context,
                  builder: (_) => SettingsDialog(settings: settings),
                );
              },
            ),
            const SizedBox(height: 8),
            _PauseAction(
              icon: Icons.restart_alt_rounded,
              label: 'RESTART',
              onPressed: () {
                clickSound();
                onRestart();
              },
            ),
            const SizedBox(height: 8),
            _PauseAction(
              icon: Icons.home_rounded,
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

class _PauseAction extends StatelessWidget {
  const _PauseAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 44,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: _hudPanelDecoration(),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xfff5b942), size: 18),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xfff6e7c8),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _QuestCompleteOverlay extends StatelessWidget {
  const _QuestCompleteOverlay({
    required this.onRestart,
    required this.onMainMenu,
  });

  final VoidCallback onRestart, onMainMenu;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: ColoredBox(
      color: const Color(0xff160c07),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _QuestScenePainter()),
          ),
          Positioned.fill(
            child: SafeArea(
              child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: _QuestScenePainter.sceneWidth,
                  height: _QuestScenePainter.sceneHeight,
                  child: _QuestUi(onRestart: onRestart, onMainMenu: onMainMenu),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _QuestUi extends StatelessWidget {
  const _QuestUi({required this.onRestart, required this.onMainMenu});

  final VoidCallback onRestart, onMainMenu;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const Positioned(left: 0, right: 0, top: 8, child: _QuestTitle()),
      const Positioned(left: 270, top: 203, child: _ShopSign()),
      Positioned(
        left: 22,
        top: 66,
        width: 432,
        height: 100,
        child: CustomPaint(
          painter: const _SteppedPanelPainter(
            fill: Color(0xfffff3d6),
            border: Color(0xff24120a),
            step: 10,
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Image.asset(
                  'assets/items/item_7.png',
                  width: 72,
                  height: 72,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none,
                ),
                const SizedBox(width: 12),
                Container(width: 3, height: 62, color: const Color(0xff8f5b35)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'You\'ve successfully completed',
                        style: _questPixel(12, const Color(0xff24120a)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '"Mie Ayam Steal"!',
                        style: _questPixel(12, const Color(0xff24120a)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Positioned(
        right: 18,
        top: 82,
        width: 216,
        height: 236,
        child: CustomPaint(
          painter: const _DoubleSteppedPanelPainter(
            fill: Color(0xff221510),
            border: Color(0xfffff3d6),
            step: 10,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'REWARDS:',
                  style: _questPixel(13, const Color(0xffffd447), title: true),
                ),
                const SizedBox(height: 12),
                const _RewardRow(
                  icon: CustomPaint(painter: _RewardIconPainter('coin')),
                  label: '+500 Coins',
                ),
                const SizedBox(height: 10),
                const _RewardRow(
                  icon: CustomPaint(painter: _RewardIconPainter('star')),
                  label: '+100 EXP',
                ),
                const SizedBox(height: 10),
                const _RewardRow(
                  icon: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image(
                        image: AssetImage('assets/items/item_7.png'),
                        width: 24,
                        height: 24,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.none,
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: SizedBox(
                          width: 5,
                          height: 5,
                          child: ColoredBox(color: Color(0xffffd447)),
                        ),
                      ),
                    ],
                  ),
                  label: 'Mie Ayam Special (Collectible)',
                  small: true,
                ),
              ],
            ),
          ),
        ),
      ),
      Positioned(
        left: 126,
        bottom: 22,
        child: Row(
          children: [
            _QuestButton(label: 'MAIN LAGI', onTap: onRestart),
            const SizedBox(width: 12),
            _QuestButton(label: 'MAIN MENU', onTap: onMainMenu),
          ],
        ),
      ),
    ],
  );
}

class _QuestTitle extends StatelessWidget {
  const _QuestTitle();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox(
        width: 70,
        height: 20,
        child: CustomPaint(painter: _SparkLinePainter()),
      ),
      const SizedBox(width: 12),
      Text(
        'QUEST COMPLETE!',
        style: GoogleFonts.getFont(
          'Press Start 2P',
          textStyle: TextStyle(
            fontFamilyFallback: const ['monospace'],
            color: const Color(0xffffd447),
            fontSize: 21,
            shadows: const [
              Shadow(offset: Offset(-2, 0), color: Color(0xff24120a)),
              Shadow(offset: Offset(2, 0), color: Color(0xff24120a)),
              Shadow(offset: Offset(0, -2), color: Color(0xff24120a)),
              Shadow(offset: Offset(0, 2), color: Color(0xff24120a)),
              Shadow(offset: Offset(3, 3), color: Color(0xff140904)),
            ],
          ),
        ),
      ),
      const SizedBox(width: 12),
      const SizedBox(
        width: 70,
        height: 20,
        child: CustomPaint(painter: _SparkLinePainter()),
      ),
    ],
  );
}

class _ShopSign extends StatelessWidget {
  const _ShopSign();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Image.asset(
        'assets/items/item_7.png',
        width: 24,
        height: 24,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.none,
      ),
      const SizedBox(width: 6),
      Text(
        'MIE AYAM',
        style: _questPixel(11, const Color(0xffffd447), title: true),
      ),
    ],
  );
}

class _RewardRow extends StatelessWidget {
  const _RewardRow({
    required this.icon,
    required this.label,
    this.small = false,
  });

  final Widget icon;
  final String label;
  final bool small;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(width: 24, height: 24, child: icon),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          label,
          style: _questPixel(small ? 9 : 11, const Color(0xfffff3d6)),
        ),
      ),
    ],
  );
}

class _QuestButton extends StatelessWidget {
  const _QuestButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        clickSound();
        onTap();
      },
      child: SizedBox(
        width: 210,
        height: 50,
        child: CustomPaint(
          painter: const _DoubleSteppedPanelPainter(
            fill: Color(0xff221510),
            border: Color(0xfffff3d6),
            step: 8,
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '▶',
                  style: TextStyle(
                    color: Color(0xffffffff),
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 9),
                Text(label, style: _questPixel(13, const Color(0xffffffff))),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

TextStyle _questPixel(double size, Color color, {bool title = false}) =>
    GoogleFonts.getFont(
      title ? 'Press Start 2P' : 'Silkscreen',
      textStyle: TextStyle(
        fontFamilyFallback: const ['monospace'],
        color: color,
        fontSize: size,
      ),
    );

void _drawSteppedRect(Canvas canvas, Rect rect, double step, Color color) {
  final paint = Paint()
    ..isAntiAlias = false
    ..color = color;
  canvas.drawRect(
    Rect.fromLTWH(
      rect.left + step,
      rect.top,
      rect.width - step * 2,
      rect.height,
    ),
    paint,
  );
  canvas.drawRect(
    Rect.fromLTWH(
      rect.left,
      rect.top + step,
      rect.width,
      rect.height - step * 2,
    ),
    paint,
  );
}

class _SteppedPanelPainter extends CustomPainter {
  const _SteppedPanelPainter({
    required this.fill,
    required this.border,
    required this.step,
  });

  final Color fill, border;
  final double step;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    _drawSteppedRect(canvas, rect, step, border);
    _drawSteppedRect(canvas, rect.deflate(4), math.max(2.0, step - 4), fill);
  }

  @override
  bool shouldRepaint(covariant _SteppedPanelPainter oldDelegate) => false;
}

class _DoubleSteppedPanelPainter extends CustomPainter {
  const _DoubleSteppedPanelPainter({
    required this.fill,
    required this.border,
    required this.step,
  });

  final Color fill, border;
  final double step;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    _drawSteppedRect(canvas, rect, step, border);
    _drawSteppedRect(canvas, rect.deflate(4), math.max(2.0, step - 4), fill);
    _drawSteppedRect(canvas, rect.deflate(8), math.max(2.0, step - 8), border);
    _drawSteppedRect(canvas, rect.deflate(12), math.max(2.0, step - 12), fill);
  }

  @override
  bool shouldRepaint(covariant _DoubleSteppedPanelPainter oldDelegate) => false;
}

class _SparkLinePainter extends CustomPainter {
  const _SparkLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..isAntiAlias = false
      ..color = const Color(0xffffd447);
    for (var i = 0; i < 6; i++) {
      final y = i.isEven ? 6.0 : 10.0;
      canvas.drawRect(Rect.fromLTWH(i.toDouble() * 11, y, 9, 4), paint);
    }
    canvas.drawRect(const Rect.fromLTWH(10, 2, 4, 4), paint);
    canvas.drawRect(const Rect.fromLTWH(44, 14, 4, 4), paint);
  }

  @override
  bool shouldRepaint(covariant _SparkLinePainter oldDelegate) => false;
}

class _RewardIconPainter extends CustomPainter {
  const _RewardIconPainter(this.kind);

  final String kind;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = Paint()
      ..isAntiAlias = false
      ..color = const Color(0xff24120a);
    final gold = Paint()
      ..isAntiAlias = false
      ..color = const Color(0xffffd447);
    final light = Paint()
      ..isAntiAlias = false
      ..color = const Color(0xfff7e08a);
    if (kind == 'coin') {
      canvas.drawRect(const Rect.fromLTWH(2, 2, 18, 18), dark);
      canvas.drawRect(const Rect.fromLTWH(4, 4, 14, 14), gold);
      canvas.drawRect(const Rect.fromLTWH(6, 6, 10, 10), light);
      canvas.drawRect(const Rect.fromLTWH(10, 8, 2, 6), gold);
      return;
    }
    const rows = <String>[
      '....1....',
      '..1.1.1..',
      '.1111111.',
      '111111111',
      '.1111111.',
      '..11111..',
      '.11...11.',
      '1.......1',
    ];
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        if (rows[y][x] != '1') continue;
        canvas.drawRect(
          Rect.fromLTWH(
            x.toDouble() * 2.2 + 1,
            y.toDouble() * 2.2 + 1,
            2.2,
            2.2,
          ),
          y < 3 ? light : gold,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RewardIconPainter oldDelegate) => false;
}

class _QuestScenePainter extends CustomPainter {
  const _QuestScenePainter();

  static const sceneWidth = 720.0;
  static const sceneHeight = 420.0;
  static const dark = Color(0xff24120a);
  static const cream = Color(0xfffff3d6);
  static const gold = Color(0xffffd447);
  static const terracotta = Color(0xffc86d51);
  static const wood = Color(0xff7a4e2d);
  static const woodLight = Color(0xff8c5a34);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..isAntiAlias = false
        ..color = const Color(0xff160c07),
    );
    final scale = math.min(size.width / sceneWidth, size.height / sceneHeight);
    canvas.save();
    canvas.translate(
      (size.width - sceneWidth * scale) / 2,
      (size.height - sceneHeight * scale) / 2,
    );
    canvas.scale(scale);
    _drawSky(canvas);
    _drawTrees(canvas);
    _drawShop(canvas);
    _drawSeller(canvas);
    _drawHero(canvas);
    _drawBushes(canvas);
    canvas.restore();
  }

  void _rect(
    Canvas canvas,
    double x,
    double y,
    double width,
    double height,
    Color color,
  ) => canvas.drawRect(
    Rect.fromLTWH(x, y, width, height),
    Paint()
      ..isAntiAlias = false
      ..color = color,
  );

  void _drawSky(Canvas canvas) {
    final bands = <Color>[
      const Color(0xff33214f),
      const Color(0xff4d2b60),
      const Color(0xff753b66),
      const Color(0xffae565c),
      const Color(0xffe07b4e),
      const Color(0xfff0aa4f),
      const Color(0xfff6cf6b),
    ];
    final bandHeight = 260 / bands.length;
    for (var i = 0; i < bands.length; i++) {
      _rect(canvas, 0, i * bandHeight, sceneWidth, bandHeight, bands[i]);
    }
    for (var row = 0; row < 4; row++) {
      final widths = [44.0, 68.0, 84.0, 68.0];
      _rect(
        canvas,
        98 - widths[row] / 2,
        186 + row * 12,
        widths[row],
        12,
        row == 0 ? const Color(0xfff6cf6b) : const Color(0xffffd447),
      );
    }
    _cloud(canvas, 178, 56, const Color(0xff6d3b66));
    _cloud(canvas, 360, 92, const Color(0xffc46a57));
    _cloud(canvas, 536, 46, const Color(0xff7a3e68));
    _rect(canvas, 0, 260, sceneWidth, 40, const Color(0xff9b8b78));
    for (var x = 0.0; x < sceneWidth; x += 48) {
      _rect(canvas, x, 260, 3, 40, const Color(0xff6f5b49));
      _rect(canvas, x + 24, 280, 3, 20, const Color(0xff6f5b49));
    }
    _rect(canvas, 0, 300, sceneWidth, 120, const Color(0xffa99070));
    for (var row = 0; row < 5; row++) {
      for (var col = 0; col < 10; col++) {
        final x = (col + (row.isEven ? 0.0 : .5)) * 76;
        final y = (304 + row * 24).toDouble();
        _rect(canvas, x + 2, y, 70, 20, const Color(0xffc0a887));
        _rect(canvas, x + 4, y + 2, 66, 4, const Color(0xffd4bfa0));
      }
    }
  }

  void _cloud(Canvas canvas, double x, double y, Color color) {
    _rect(canvas, x + 12, y, 46, 8, color);
    _rect(canvas, x + 4, y + 8, 70, 8, color);
    _rect(canvas, x, y + 16, 84, 8, color);
    _rect(canvas, x + 18, y + 24, 44, 6, color);
  }

  void _drawTrees(Canvas canvas) {
    _tree(canvas, 60, 84, 1.05);
    _tree(canvas, 660, 84, 1.05);
  }

  void _tree(Canvas canvas, double x, double y, double scale) {
    _rect(canvas, x - 7 * scale, y + 80 * scale, 14 * scale, 90 * scale, wood);
    _rect(
      canvas,
      x - 3 * scale,
      y + 90 * scale,
      5 * scale,
      70 * scale,
      woodLight,
    );
    final rows = <(double, double, double)>[
      (0, 48, 60),
      (-18, 60, 88),
      (-30, 76, 104),
      (-22, 92, 96),
    ];
    for (final row in rows) {
      _rect(
        canvas,
        x + row.$1 * scale,
        y + row.$2 * scale,
        row.$3 * scale,
        18 * scale,
        const Color(0xff3f6b3b),
      );
    }
    _rect(
      canvas,
      x - 40 * scale,
      y + 58 * scale,
      26 * scale,
      12 * scale,
      const Color(0xff5c8b48),
    );
    _rect(
      canvas,
      x + 18 * scale,
      y + 72 * scale,
      28 * scale,
      12 * scale,
      const Color(0xff5c8b48),
    );
  }

  void _drawShop(Canvas canvas) {
    _rect(canvas, 250, 178, 220, 122, woodLight);
    _rect(canvas, 250, 178, 220, 8, dark);
    _rect(canvas, 260, 142, 200, 12, terracotta);
    _rect(canvas, 250, 154, 220, 12, const Color(0xffa64f42));
    _rect(canvas, 276, 130, 168, 12, const Color(0xffd47a55));
    _rect(canvas, 296, 122, 128, 8, terracotta);
    for (var i = 0; i < 14; i++) {
      _rect(
        canvas,
        250 + i * 16,
        178,
        16,
        20,
        i.isEven ? const Color(0xffc45649) : cream,
      );
    }
    _rect(canvas, 264, 202, 192, 40, dark);
    _rect(canvas, 268, 206, 184, 32, const Color(0xffe8c98f));
    _rect(canvas, 292, 250, 42, 50, wood);
    _rect(canvas, 386, 250, 42, 50, wood);
    _rect(canvas, 346, 256, 28, 44, const Color(0xff5a341d));
    _rect(canvas, 300, 258, 26, 22, const Color(0xff8fc0b6));
    _rect(canvas, 394, 258, 26, 22, const Color(0xff8fc0b6));
  }

  void _drawSeller(Canvas canvas) {
    const x = 360.0;
    const y = 240.0;
    _rect(canvas, x - 22, y, 44, 7, cream);
    _rect(canvas, x - 16, y + 7, 32, 6, const Color(0xffe9d6b2));
    _rect(canvas, x - 16, y + 13, 32, 22, const Color(0xffe0a878));
    _rect(canvas, x - 8, y + 23, 4, 3, dark);
    _rect(canvas, x + 4, y + 23, 4, 3, dark);
    _rect(canvas, x - 10, y + 27, 20, 3, const Color(0xff6b3a20));
    _rect(canvas, x - 7, y + 25, 14, 2, const Color(0xff6b3a20));
    _rect(canvas, x - 6, y + 31, 12, 3, const Color(0xff8a4a32));
    _rect(canvas, x - 18, y + 35, 36, 27, const Color(0xff6e3e1a));
    _rect(canvas, x - 12, y + 39, 24, 20, const Color(0xffc99a5b));
    _rect(canvas, x + 18, y + 39, 11, 17, const Color(0xffe0a878));
    _rect(canvas, x + 27, y + 31, 10, 10, const Color(0xffe0a878));
    _rect(canvas, x + 29, y + 33, 6, 6, const Color(0xfff0bd8d));
  }

  void _drawHero(Canvas canvas) {
    const x = 170.0;
    const y = 244.0;
    _rect(canvas, x - 20, y, 40, 11, const Color(0xff6b3a20));
    _rect(canvas, x - 24, y + 9, 48, 8, const Color(0xff6b3a20));
    _rect(canvas, x - 16, y + 15, 32, 28, const Color(0xffefbb8c));
    _rect(canvas, x - 10, y + 25, 5, 4, dark);
    _rect(canvas, x + 5, y + 25, 5, 4, dark);
    _rect(canvas, x - 8, y + 34, 16, 4, const Color(0xff9c4d3a));
    _rect(canvas, x - 18, y + 43, 36, 31, const Color(0xffd47a55));
    _rect(canvas, x - 12, y + 48, 24, 18, const Color(0xffe8c98f));
    _rect(canvas, x - 34, y + 28, 11, 11, const Color(0xffefbb8c));
    _rect(canvas, x - 38, y + 12, 12, 18, const Color(0xffefbb8c));
    _rect(canvas, x + 23, y + 28, 11, 11, const Color(0xffefbb8c));
    _rect(canvas, x + 27, y + 12, 12, 18, const Color(0xffefbb8c));
    _rect(canvas, x + 44, y + 12, 5, 12, gold);
    _rect(canvas, x + 52, y + 20, 5, 12, gold);
    _rect(canvas, x + 60, y + 28, 12, 5, gold);
    _rect(canvas, x - 54, y + 22, 5, 20, gold);
    _rect(canvas, x - 64, y + 30, 11, 5, gold);
  }

  void _drawBushes(Canvas canvas) {
    for (var i = 0; i < 6; i++) {
      _rect(
        canvas,
        i * 22,
        394 - (i % 2) * 10,
        34,
        26,
        const Color(0xff3f6b3b),
      );
      _rect(
        canvas,
        720 - (i + 1) * 22,
        394 - (i % 2) * 10,
        34,
        26,
        const Color(0xff4f7d43),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _QuestScenePainter oldDelegate) => false;
}
