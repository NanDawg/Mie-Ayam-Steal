import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.child,
    this.width = 440,
  });

  final String title;
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xf21b100a),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0x66f5b942), width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x99110a06),
              offset: Offset(0, 18),
              blurRadius: 32,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.getFont(
                  'Outfit',
                  textStyle: const TextStyle(
                    color: Color(0xfff6e7c8),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                  fontSize: 21,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 1,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0x00f5b942),
                      Color(0xccf5b942),
                      Color(0x00f5b942),
                    ],
                  ),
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
