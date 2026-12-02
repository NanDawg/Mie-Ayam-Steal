import 'dart:math' as math;
import 'dart:async';

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../game/audio_service.dart';
import '../game/game_settings.dart';
import '../widgets/app_dialog.dart';
import '../widgets/settings_dialog.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, required this.settings, required this.onPlay});

  final GameSettingsController settings;
  final VoidCallback onPlay;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  int _selected = 0;

  void _click() => AudioService.instance.play('click.wav');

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
        child: Stack(
          fit: StackFit.expand,
          children: [
            const _MenuBackdrop(),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final availableWidth = constraints.maxWidth * .94;
                  final availableHeight = constraints.maxHeight * .92;
                  final scale = math.min(
                    availableWidth / 960,
                    availableHeight / 600,
                  );
                  return Center(
                    child: SizedBox(
                      width: 960 * scale,
                      height: 600 * scale,
                      child: FittedBox(
                        fit: BoxFit.fill,
                        child: SizedBox(
                          width: 960,
                          height: 600,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(40, 28, 40, 68),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const SizedBox(height: 12),
                                const _BrandHeader(),
                                const SizedBox(height: 22),
                                const _ElegantDivider(width: 470),
                                const SizedBox(height: 28),
                                _ModernMenuButton(
                                  label: 'PLAY',
                                  icon: Icons.play_arrow_rounded,
                                  primary: true,
                                  selected: _selected == 0,
                                  onActivate: () =>
                                      setState(() => _selected = 0),
                                  onPressed: () {
                                    _click();
                                    widget.onPlay();
                                  },
                                ),
                                const SizedBox(height: 14),
                                _ModernMenuButton(
                                  label: 'SETTINGS',
                                  icon: Icons.tune_rounded,
                                  selected: _selected == 1,
                                  onActivate: () =>
                                      setState(() => _selected = 1),
                                  onPressed: () {
                                    _click();
                                    _showSettings(context);
                                  },
                                ),
                                const SizedBox(height: 14),
                                _ModernMenuButton(
                                  label: 'CREDITS',
                                  icon: Icons.info_outline_rounded,
                                  selected: _selected == 2,
                                  onActivate: () =>
                                      setState(() => _selected = 2),
                                  onPressed: () {
                                    _click();
                                    _showCredits(context);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const Positioned(left: 20, bottom: 20, child: _TeamBadge()),
            const Positioned(right: 22, bottom: 24, child: _VersionBadge()),
          ],
        ),
      ),
    );
  }

  void _showSettings(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => SettingsDialog(settings: widget.settings),
    );
  }

  void _showCredits(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AppDialog(
        title: '5 GameDev',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _LogoFrame(asset: 'assets/logo/logo_5.jpeg', size: 64),
                const SizedBox(width: 18),
                _LogoFrame(asset: 'assets/logo/logo_app.jpeg', size: 64),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Nanda  ·  Nabil  ·  Niha\nFarel  ·  Bilqis',
              textAlign: TextAlign.center,
              style: _bodyStyle(14, const Color(0xfff6e7c8)),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 132,
              height: 42,
              child: ElevatedButton(
                onPressed: () {
                  _click();
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  foregroundColor: const Color(0xff24150e),
                  backgroundColor: const Color(0xfff5b942),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'TUTUP',
                  style: _bodyStyle(13, const Color(0xff24150e)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

TextStyle _displayStyle(double size, Color color) => GoogleFonts.getFont(
  'Outfit',
  textStyle: TextStyle(
    color: color,
    fontWeight: FontWeight.w800,
    letterSpacing: 4.2,
    shadows: const [
      Shadow(color: Color(0xff120905), offset: Offset(-2, 0), blurRadius: 0),
      Shadow(color: Color(0xff120905), offset: Offset(2, 0), blurRadius: 0),
      Shadow(color: Color(0xff120905), offset: Offset(0, -2), blurRadius: 0),
      Shadow(color: Color(0xff120905), offset: Offset(0, 2), blurRadius: 0),
      Shadow(color: Color(0xff120905), offset: Offset(0, 5), blurRadius: 8),
    ],
  ),
  fontSize: size,
);

TextStyle _bodyStyle(double size, Color color, {FontWeight? weight}) =>
    GoogleFonts.getFont(
      'Outfit',
      textStyle: TextStyle(color: color, fontWeight: weight),
      fontSize: size,
    );

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 78,
        height: 78,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xfff6d98a), Color(0xffb8782f)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66f5b942),
              offset: Offset(0, 0),
              blurRadius: 22,
            ),
          ],
        ),
        child: ClipOval(
          child: Image.asset(
            'assets/logo/logo_app.jpeg',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
        ),
      ),
      const SizedBox(height: 14),
      Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'MIE AYAM ',
              style: _displayStyle(38, const Color(0xfff6e7c8)),
            ),
            TextSpan(
              text: 'STEAL',
              style: _displayStyle(38, const Color(0xfff5b942)),
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 8),
      Text(
        'JELAJAHI • KUMPULKAN • MASAK',
        style: _bodyStyle(12, const Color(0xffe8d3ae), weight: FontWeight.w500)
            .copyWith(
              shadows: const [
                Shadow(
                  color: Color(0xff120905),
                  offset: Offset(0, 2),
                  blurRadius: 5,
                ),
              ],
            ),
      ),
    ],
  );
}

class _LogoFrame extends StatelessWidget {
  const _LogoFrame({required this.asset, required this.size});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size + 6,
    height: size + 6,
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: const Color(0xfff5b942),
      borderRadius: BorderRadius.circular(12),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: Image.asset(asset, fit: BoxFit.cover),
    ),
  );
}

class _ElegantDivider extends StatelessWidget {
  const _ElegantDivider({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: 12,
    child: Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0x00f5b942), Color(0x99f5b942)],
              ),
            ),
          ),
        ),
        const Icon(Icons.diamond_outlined, color: Color(0xfff5b942), size: 10),
        Expanded(
          child: Container(
            height: 1,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0x99f5b942), Color(0x00f5b942)],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ModernMenuButton extends StatefulWidget {
  const _ModernMenuButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onActivate,
    required this.onPressed,
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool primary;
  final VoidCallback onActivate;
  final VoidCallback onPressed;

  @override
  State<_ModernMenuButton> createState() => _ModernMenuButtonState();
}

class _ModernMenuButtonState extends State<_ModernMenuButton> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    onEnter: (_) {
      setState(() => _hovered = true);
      widget.onActivate();
    },
    onExit: (_) => setState(() => _hovered = false),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        setState(() => _pressed = true);
        widget.onActivate();
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 286,
          height: 58,
          decoration: BoxDecoration(
            gradient: widget.primary
                ? const LinearGradient(
                    colors: [Color(0xffe89b3c), Color(0xffc95d3a)],
                  )
                : null,
            color: widget.primary ? null : const Color(0xe61b100a),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.primary
                  ? const Color(0xffffd98a)
                  : const Color(0xffd99b38),
              width: widget.primary ? 1.2 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.primary
                    ? const Color(0x80974a21)
                    : const Color(0x66120807),
                offset: Offset(0, _hovered ? 10 : 7),
                blurRadius: _hovered ? 22 : 14,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: widget.selected ? 7 : 4,
                  height: widget.selected ? 7 : 4,
                  decoration: BoxDecoration(
                    color: widget.selected
                        ? const Color(0xfff5b942)
                        : const Color(0x66fff8ee),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 14),
                Icon(
                  widget.icon,
                  color: widget.primary
                      ? const Color(0xff1f1008)
                      : const Color(0xfff5b942),
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.label,
                    style: _bodyStyle(
                      15,
                      widget.primary
                          ? const Color(0xff1f1008)
                          : const Color(0xfff6e7c8),
                      weight: widget.primary
                          ? FontWeight.w800
                          : FontWeight.w700,
                    ),
                  ),
                ),
                if (_hovered || widget.selected)
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: widget.primary
                        ? const Color(0xff1f1008)
                        : const Color(0xfff5b942),
                    size: 14,
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _TeamBadge extends StatelessWidget {
  const _TeamBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xd91b100a),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0x99f5b942), width: 1.2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x66110a06),
          offset: Offset(0, 6),
          blurRadius: 14,
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: Image.asset(
            'assets/logo/logo_5.jpeg',
            width: 30,
            height: 30,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 9),
        Text(
          '5 GameDev',
          maxLines: 1,
          softWrap: false,
          style: _bodyStyle(
            10,
            const Color(0xfff6e7c8),
            weight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _VersionBadge extends StatelessWidget {
  const _VersionBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xd91b100a),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0x66f5b942), width: 1),
    ),
    child: Text('v1.0.0', style: _bodyStyle(10, const Color(0xfff6e7c8))),
  );
}

class _MenuBackdrop extends StatefulWidget {
  const _MenuBackdrop();

  @override
  State<_MenuBackdrop> createState() => _MenuBackdropState();
}

class _MenuBackdropState extends State<_MenuBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(
          constraints.maxWidth / 960,
          constraints.maxHeight / 600,
        );
        final offsetX = (constraints.maxWidth - 960 * scale) / 2;
        final offsetY = (constraints.maxHeight - 600 * scale) / 2;
        return IgnorePointer(
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _MenuScenePainter(_controller.value),
                ),
              ),
              Positioned(
                left: offsetX + 392 * scale,
                top: offsetY + 194 * scale,
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.topLeft,
                  child: const SizedBox(
                    width: 176,
                    height: 38,
                    child: _MenuShopSign(),
                  ),
                ),
              ),
              const Positioned.fill(
                child: CustomPaint(painter: _MenuReadabilityPainter()),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _MenuShopSign extends StatelessWidget {
  const _MenuShopSign();

  @override
  Widget build(BuildContext context) => Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xff5c341e),
      border: Border.all(color: const Color(0xffd99b38), width: 2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x99140a05),
          offset: Offset(0, 3),
          blurRadius: 0,
        ),
      ],
    ),
    child: Row(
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
          style: GoogleFonts.pressStart2p(
            textStyle: const TextStyle(
              fontFamilyFallback: ['monospace'],
              color: Color(0xffffd447),
              fontSize: 10,
              shadows: [
                Shadow(
                  color: Color(0xff24120a),
                  offset: Offset(2, 2),
                  blurRadius: 0,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _MenuScenePainter extends CustomPainter {
  const _MenuScenePainter(this.time);

  static const sceneWidth = 960.0;
  static const sceneHeight = 600.0;

  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..isAntiAlias = false
        ..color = const Color(0xff241426),
    );
    final scale = math.min(size.width / sceneWidth, size.height / sceneHeight);
    canvas.save();
    canvas.translate(
      (size.width - sceneWidth * scale) / 2,
      (size.height - sceneHeight * scale) / 2,
    );
    canvas.scale(scale);
    _sky(canvas);
    _cloud(canvas, 154, 62, const Color(0xff6b3a55));
    _cloud(canvas, 754, 84, const Color(0xffb36a4d));
    _cloud(canvas, 606, 126, const Color(0xffc97850));
    _fence(canvas);
    _road(canvas);
    _tree(canvas, 72, 92, 1.35);
    _tree(canvas, 888, 92, 1.35);
    _shop(canvas);
    _bushes(canvas);
    _sparkles(canvas);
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

  void _sky(Canvas canvas) {
    final bands = <Color>[
      const Color(0xff241426),
      const Color(0xff2e1930),
      const Color(0xff3a1d38),
      const Color(0xff46213c),
      const Color(0xff4d2638),
      const Color(0xff63302f),
      const Color(0xff81402a),
      const Color(0xffa64e25),
      const Color(0xffb55b26),
      const Color(0xffd07d2e),
      const Color(0xffe89b3c),
      const Color(0xfff5bb57),
      const Color(0xffffe27a),
    ];
    final bandHeight = 340 / bands.length;
    for (var i = 0; i < bands.length; i++) {
      _rect(canvas, 0, i * bandHeight, sceneWidth, bandHeight + 1, bands[i]);
    }
    final rows = <(double, double, double)>[
      (58, 150, 132),
      (72, 124, 184),
      (86, 100, 232),
      (100, 80, 272),
      (114, 100, 232),
      (128, 124, 184),
      (142, 150, 132),
    ];
    for (final row in rows) {
      _rect(
        canvas,
        480 - row.$3 / 2,
        row.$1,
        row.$3,
        14,
        row.$1 < 100 ? const Color(0xffffe27a) : const Color(0xfff5bb57),
      );
    }
  }

  void _cloud(Canvas canvas, double x, double y, Color color) {
    _rect(canvas, x + 16, y, 50, 8, color);
    _rect(canvas, x + 6, y + 8, 74, 8, color);
    _rect(canvas, x, y + 16, 88, 8, color);
    _rect(canvas, x + 20, y + 24, 48, 6, color);
  }

  void _fence(Canvas canvas) {
    _rect(canvas, 0, 330, sceneWidth, 46, const Color(0xff8f7c69));
    _rect(canvas, 0, 330, sceneWidth, 8, const Color(0xffac9781));
    for (var x = 0.0; x < sceneWidth; x += 52) {
      _rect(canvas, x, 338, 5, 38, const Color(0xff6f5b49));
      _rect(canvas, x + 26, 352, 4, 24, const Color(0xff6f5b49));
    }
  }

  void _road(Canvas canvas) {
    _rect(canvas, 0, 376, sceneWidth, 224, const Color(0xffa99070));
    for (var row = 0; row < 9; row++) {
      for (var col = 0; col < 13; col++) {
        final x = (col + (row.isEven ? 0.0 : .5)) * 78;
        final y = 380.0 + row * 25;
        _rect(canvas, x + 2, y, 74, 21, const Color(0xffb98a5c));
        _rect(canvas, x + 4, y + 2, 70, 4, const Color(0xffd4bfa0));
      }
    }
  }

  void _tree(Canvas canvas, double x, double y, double scale) {
    _rect(
      canvas,
      x - 9 * scale,
      y + 92 * scale,
      18 * scale,
      110 * scale,
      const Color(0xff5c341e),
    );
    _rect(
      canvas,
      x - 4 * scale,
      y + 104 * scale,
      6 * scale,
      86 * scale,
      const Color(0xff7a4e2d),
    );
    final rows = <(double, double, double)>[
      (0, 54, 74),
      (-24, 70, 108),
      (-40, 88, 132),
      (-28, 106, 122),
    ];
    for (final row in rows) {
      _rect(
        canvas,
        x + row.$1 * scale,
        y + row.$2 * scale,
        row.$3 * scale,
        22 * scale,
        const Color(0xff2d632b),
      );
    }
    _rect(
      canvas,
      x - 50 * scale,
      y + 72 * scale,
      34 * scale,
      14 * scale,
      const Color(0xff4b963e),
    );
    _rect(
      canvas,
      x + 20 * scale,
      y + 90 * scale,
      36 * scale,
      14 * scale,
      const Color(0xff4b963e),
    );
    _rect(
      canvas,
      x - 30 * scale,
      y + 80 * scale,
      18 * scale,
      6 * scale,
      const Color(0xff78c850),
    );
  }

  void _shop(Canvas canvas) {
    _rect(canvas, 340, 210, 280, 180, const Color(0xff5c341e));
    _rect(canvas, 340, 210, 280, 8, const Color(0xff24120a));
    _rect(canvas, 330, 196, 300, 14, const Color(0xffb84335));
    _rect(canvas, 322, 210, 316, 14, const Color(0xff9f3b31));
    for (var i = 0; i < 18; i++) {
      _rect(
        canvas,
        322 + i * 18,
        224,
        18,
        22,
        i.isEven ? const Color(0xffb84335) : const Color(0xfff5e6c8),
      );
    }
    _rect(canvas, 392, 194, 176, 38, const Color(0xff5c341e));
    _rect(canvas, 394, 196, 172, 34, const Color(0xff7a4e2d));
    _rect(canvas, 350, 270, 260, 120, const Color(0xff4a2c18));
    _rect(canvas, 362, 282, 112, 108, const Color(0xff7a4e2d));
    _rect(canvas, 486, 282, 112, 108, const Color(0xff7a4e2d));
    _rect(canvas, 374, 294, 88, 68, const Color(0xff8fc0b6));
    _rect(canvas, 498, 294, 88, 68, const Color(0xff8fc0b6));
    _rect(canvas, 374, 294, 88, 8, const Color(0xfff5e6c8));
    _rect(canvas, 498, 294, 88, 8, const Color(0xfff5e6c8));
    _rect(canvas, 414, 366, 8, 10, const Color(0xfff5bb57));
    _rect(canvas, 538, 366, 8, 10, const Color(0xfff5bb57));
  }

  void _bushes(Canvas canvas) {
    for (var i = 0; i < 7; i++) {
      _rect(
        canvas,
        i * 26,
        556 - (i % 2) * 12,
        40,
        32,
        const Color(0xff2d632b),
      );
      _rect(
        canvas,
        960 - (i + 1) * 26,
        556 - (i % 2) * 12,
        40,
        32,
        const Color(0xff4b963e),
      );
      if (i % 2 == 0) {
        _rect(
          canvas,
          i * 26 + 8,
          548 - (i % 2) * 12,
          10,
          12,
          const Color(0xff78c850),
        );
        _rect(
          canvas,
          960 - (i + 1) * 26 + 22,
          548 - (i % 2) * 12,
          10,
          12,
          const Color(0xff78c850),
        );
      }
    }
  }

  void _sparkles(Canvas canvas) {
    for (var i = 0; i < 30; i++) {
      final x = 110.0 + (i * 137) % 740;
      final y = 44.0 + (i * 83) % 272;
      _sparkle(canvas, x, y, (2 + (i % 3)).toDouble(), i);
    }
    for (var i = 0; i < 12; i++) {
      final x = i.isEven ? 226.0 : 734.0;
      final y = 218.0 + (i ~/ 2) * 42;
      _sparkle(canvas, x, y, (2 + (i % 3)).toDouble(), i + 30);
    }
  }

  void _sparkle(Canvas canvas, double x, double y, double length, int index) {
    final twinkle = (math.sin(time * math.pi * 4 + index * 1.7) + 1) / 2;
    if (twinkle < .12) return;
    final color = Color.fromARGB(
      (90 + twinkle * 150).round(),
      255,
      index.isEven ? 244 : 210,
      index.isEven ? 184 : 76,
    );
    _rect(canvas, x - length / 2, y - 1, length, 2, color);
    _rect(canvas, x - 1, y - length / 2, 2, length, color);
  }

  @override
  bool shouldRepaint(covariant _MenuScenePainter oldDelegate) =>
      oldDelegate.time != time;
}

class _MenuReadabilityPainter extends CustomPainter {
  const _MenuReadabilityPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..isAntiAlias = false
        ..shader = RadialGradient(
          center: const Alignment(0, .07),
          radius: .56,
          colors: [
            const Color(0x88140a05),
            const Color(0x55140a05),
            const Color(0x00140a05),
          ],
          stops: const [0, .55, 1],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..isAntiAlias = false
        ..shader = RadialGradient(
          colors: [const Color(0x00140a05), const Color(0x66140a05)],
          stops: const [.52, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _MenuReadabilityPainter oldDelegate) => false;
}
