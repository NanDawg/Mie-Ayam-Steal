import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Renders the main character from the `char` asset.
///
/// `char` is a single-row directional sprite sheet (down, left, up, right
/// poses) with no dedicated walk frames, so movement is conveyed with a light
/// vertical bob while the joystick/keyboard is active and returns to rest when
/// the input is released.
///
/// Rendering is isolated from the collision box: this class only paints the
/// visual sprite, while the game keeps the slim foot hitbox.
class PlayerAnimation {
  /// On-screen height of the character art, matching the previous sprite.
  static const double _visualHeight = 60;

  /// Tight source rects inside the 612x408 sheet: left, top, width, height.
  /// Left-facing is produced by flipping the right pose horizontally.
  static const Map<String, List<double>> _sourceRects = {
    'down': [24, 79, 131, 244],
    'up': [318, 79, 131, 244],
    'right': [470, 79, 121, 244],
  };

  ui.Image? _sheet;
  double _walkClock = 0;

  bool get isLoaded => _sheet != null;

  Future<void> load() async {
    _sheet = await _loadCleanSheet('assets/character/char.png');
  }

  void update(double dt, {required bool moving}) {
    if (!moving) {
      _walkClock = 0;
      return;
    }
    _walkClock += dt;
  }

  void render(
    ui.Canvas canvas, {
    required double x,
    required double y,
    required String facing,
  }) {
    final sheet = _sheet;
    if (sheet == null) return;

    final direction = switch (facing) {
      'up' => 'up',
      'down' => 'down',
      _ => 'right',
    };
    final rect = _sourceRects[direction]!;
    final source = ui.Rect.fromLTWH(rect[0], rect[1], rect[2], rect[3]);
    final width = _visualHeight * rect[2] / rect[3];
    final bob = _walkClock > 0 ? math.sin(_walkClock * 18) * 1.0 : 0.0;

    _drawShadow(canvas, x, y, width);

    final destination = ui.Rect.fromLTWH(
      x - width / 2,
      y - _visualHeight + bob,
      width,
      _visualHeight,
    );
    final paint = ui.Paint()
      ..filterQuality = ui.FilterQuality.none
      ..isAntiAlias = false;

    final flip = facing == 'left';
    if (flip) {
      canvas.save();
      canvas.translate(x, 0);
      canvas.scale(-1, 1);
      canvas.translate(-x, 0);
    }
    canvas.drawImageRect(sheet, source, destination, paint);
    if (flip) {
      canvas.restore();
    }
  }

  void _drawShadow(ui.Canvas canvas, double x, double y, double width) {
    final shadowPaint = ui.Paint()
      ..color = const ui.Color(0x38000000)
      ..isAntiAlias = true;
    canvas.drawOval(
      ui.Rect.fromCenter(
        center: ui.Offset(x, y - 1),
        width: width * 0.85,
        height: 5,
      ),
      shadowPaint,
    );
  }

  /// Loads a sheet and flood-fills a solid white background from the outer
  /// border, preserving whites enclosed inside the character (eyes, shoes).
  static Future<ui.Image> _loadCleanSheet(String assetPath) async {
    final data = await rootBundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    final source = frame.image;
    final byteData = await source.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    if (byteData == null) {
      codec.dispose();
      return source;
    }

    final pixels = Uint8List.fromList(
      byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      ),
    );
    _floodFillWhite(pixels, source.width, source.height);
    _edgeDefringe(pixels, source.width, source.height);
    _edgeDefringe(pixels, source.width, source.height);

    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      source.width,
      source.height,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    final clean = await completer.future;
    source.dispose();
    codec.dispose();
    return clean;
  }

  /// Turns every bright, low-saturation pixel connected to the image border
  /// transparent while preserving enclosed whites such as eyes and shoes.
  static void _floodFillWhite(Uint8List pixels, int width, int height) {
    final stack = <int>[];

    void enqueueIfWhite(int x, int y) {
      if (x < 0 || y < 0 || x >= width || y >= height) return;
      final i = (y * width + x) * 4;
      if (pixels[i + 3] == 0) return;
      final r = pixels[i];
      final g = pixels[i + 1];
      final b = pixels[i + 2];
      final maxChannel = math.max(r, math.max(g, b));
      final minChannel = math.min(r, math.min(g, b));
      if (r > 205 && g > 205 && b > 205 && maxChannel - minChannel < 35) {
        pixels[i + 3] = 0;
        stack.add(y * width + x);
      }
    }

    for (var x = 0; x < width; x++) {
      enqueueIfWhite(x, 0);
      enqueueIfWhite(x, height - 1);
    }
    for (var y = 0; y < height; y++) {
      enqueueIfWhite(0, y);
      enqueueIfWhite(width - 1, y);
    }

    while (stack.isNotEmpty) {
      final index = stack.removeLast();
      final x = index % width;
      final y = index ~/ width;
      enqueueIfWhite(x - 1, y);
      enqueueIfWhite(x + 1, y);
      enqueueIfWhite(x, y - 1);
      enqueueIfWhite(x, y + 1);
    }
  }

  /// Removes pale anti-aliased fringe pixels immediately outside the body.
  /// Two passes allow transparency to propagate one pixel farther without
  /// removing enclosed white details that are not adjacent to the outside.
  static void _edgeDefringe(Uint8List pixels, int width, int height) {
    final remove = <int>[];
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final index = (y * width + x) * 4;
        if (pixels[index + 3] == 0) continue;
        var touchesTransparent = false;
        for (var dy = -1; dy <= 1 && !touchesTransparent; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (dx == 0 && dy == 0) continue;
            final nx = x + dx;
            final ny = y + dy;
            if (nx < 0 || ny < 0 || nx >= width || ny >= height) {
              touchesTransparent = true;
              break;
            }
            final neighbor = (ny * width + nx) * 4;
            if (pixels[neighbor + 3] == 0) {
              touchesTransparent = true;
              break;
            }
          }
        }
        if (!touchesTransparent) continue;
        final r = pixels[index];
        final g = pixels[index + 1];
        final b = pixels[index + 2];
        final maxChannel = math.max(r, math.max(g, b));
        final minChannel = math.min(r, math.min(g, b));
        if ((r + g + b) / 3 > 165 && maxChannel - minChannel < 45) {
          remove.add(index + 3);
        }
      }
    }
    for (final alphaIndex in remove) {
      pixels[alphaIndex] = 0;
    }
  }
}
