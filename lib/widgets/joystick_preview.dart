import 'package:material_ui/material_ui.dart';

class JoystickMetrics {
  static const baseViewSize = 120.0;
  static const imageWidth = 501.0;
  static const imageHeight = 498.0;
  static const artCenterX = 267.0;
  static const artCenterY = 244.5;

  static double viewSize(double scale) => baseViewSize * scale;

  static double artScale(double scale) => viewSize(scale) / imageWidth;

  static Offset center(double scale) {
    final view = viewSize(scale);
    final scaleFactor = artScale(scale);
    return Offset(
      view / 2 + (artCenterX - imageWidth / 2) * scaleFactor,
      view / 2 + (artCenterY - imageHeight / 2) * scaleFactor,
    );
  }

  static Offset idleOffset(double scale) =>
      center(scale) - Offset(viewSize(scale) / 2, viewSize(scale) / 2);

  static double travel(double scale) => 36.0 * scale;

  static double knobSize(double scale) => 38.0 * scale;
}

class JoystickPreview extends StatelessWidget {
  const JoystickPreview({
    super.key,
    required this.scale,
    this.knobOffset = Offset.zero,
  });

  final double scale;
  final Offset knobOffset;

  @override
  Widget build(BuildContext context) {
    final size = JoystickMetrics.viewSize(scale);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/control/control.png',
            width: size,
            height: size,
            fit: BoxFit.contain,
          ),
          Transform.translate(
            offset: JoystickMetrics.idleOffset(scale) + knobOffset,
            child: CustomPaint(
              size: Size.square(JoystickMetrics.knobSize(scale)),
              painter: const JoystickKnobPainter(),
            ),
          ),
        ],
      ),
    );
  }
}

class JoystickKnobPainter extends CustomPainter {
  const JoystickKnobPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final block = size.width / 11;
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
    const colors = <String, Color>{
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
  bool shouldRepaint(covariant JoystickKnobPainter oldDelegate) => false;
}
