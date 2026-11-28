import 'package:material_ui/material_ui.dart';

class AssetIcon extends StatelessWidget {
  const AssetIcon(this.path, {super.key, this.size = 20});
  final String path;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    path,
    width: size,
    height: size,
    fit: BoxFit.contain,
    errorBuilder: (context, error, stackTrace) =>
        Icon(Icons.fastfood, size: size, color: const Color(0xffffd075)),
  );
}
