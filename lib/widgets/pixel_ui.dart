import 'package:material_ui/material_ui.dart';

import '../game/audio_service.dart';

class PixelButton extends StatelessWidget {
  const PixelButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.compact = false,
  });
  final String label;
  final VoidCallback onPressed;
  final bool compact;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: compact ? 124 : 204,
    height: compact ? 44 : 52,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xfffff1d1),
        backgroundColor: const Color(0xff78472d),
        side: const BorderSide(color: Color(0xff482b1b), width: 3),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        textStyle: const TextStyle(
          fontWeight: FontWeight.w900,
          letterSpacing: 1.3,
        ),
      ),
      child: Text(label),
    ),
  );
}

class PixelDialog extends StatelessWidget {
  const PixelDialog({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 380),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xff603922),
        border: Border.all(color: const Color(0xff311e17), width: 4),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xfff0d8a8),
          border: Border.all(color: const Color(0xffb47b49), width: 3),
        ),
        child: DefaultTextStyle(
          style: const TextStyle(color: Color(0xff482b1b)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xff482b1b),
                ),
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    ),
  );
}

void clickSound() => AudioService.instance.play('click.wav');
