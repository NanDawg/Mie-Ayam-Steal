import 'dart:math' as math;
import 'dart:ui' show Image;

import 'package:flame/game.dart';
import 'package:flutter/painting.dart';

import 'audio_service.dart';

class RoomGame extends FlameGame {
  double playerX = 90;
  double playerY = 250;
  final Set<int> items = <int>{};
  final Set<int> keys = <int>{};
  final Set<int> openDoors = <int>{};
  final Map<int, math.Point<double>> itemSpots = const {
    0: math.Point(135, 82),
    1: math.Point(460, 82),
    2: math.Point(622, 82),
    3: math.Point(298, 82),
    4: math.Point(135, 418),
    5: math.Point(460, 418),
  };
  final Map<int, math.Point<double>> keySpots = const {
    0: math.Point(785, 82),
    1: math.Point(298, 418),
    2: math.Point(622, 418),
  };
  final Map<int, int> lockedItems = const {3: 0, 4: 1, 5: 2};
  double axisX = 0;
  double axisY = 0;
  double walkTime = 0;
  double _stepClock = 0;
  double _lockMessageClock = 0;
  String floorType = 'wood';
  String? toast;
  double toastTime = 0;
  bool cooked = false;
  bool gamePaused = false;
  double _blink = 0;
  double get blink => _blink;
  late Image _tiles;
  late Image _interiors;
  late Image _character;

  static const double worldW = 940;
  static const double worldH = 500;
  static const double roomW = 155;
  static const double roomH = 168;

  @override
  Future<void> onLoad() async {
    _tiles = await images.load('map/Room_Builder_free_16x16.png');
    _interiors = await images.load('map/Interiors_free_16x16.png');
    _character = await images.load('character/char.png');
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (gamePaused || cooked) return;
    _blink += dt;
    if (toastTime > 0) toastTime -= dt;
    if (_lockMessageClock > 0) _lockMessageClock -= dt;
    final moving = axisX.abs() + axisY.abs() > .05;
    if (moving) {
      final length = math.sqrt(axisX * axisX + axisY * axisY).clamp(1, 2);
      playerX = (playerX + axisX / length * 104 * dt).clamp(22, worldW - 22);
      playerY = (playerY + axisY / length * 104 * dt).clamp(22, worldH - 22);
      walkTime += dt;
      _stepClock += dt;
      if (_stepClock > .34) {
        _stepClock = 0;
        AudioService.instance.play('step_$floorType.wav');
      }
    }
    floorType = playerY > 330 ? (playerX > 730 ? 'tile' : 'stone') : 'wood';
    _checkNearby();
  }

  void _checkNearby() {
    for (final entry in itemSpots.entries) {
      if (items.contains(entry.key) || _distance(entry.value) > 28) continue;
      final lock = lockedItems[entry.key];
      if (lock != null && !openDoors.contains(lock)) {
        if (!keys.contains(lock)) {
          if (_lockMessageClock <= 0) {
            _say(
              'Terkunci! Butuh ${['Kunci Mangkuk', 'Kunci Mie', 'Kunci Ayam'][lock]}',
            );
            _lockMessageClock = 2.2;
          }
          return;
        }
        openDoors.add(lock);
        AudioService.instance.play('unlock.wav');
      }
      items.add(entry.key);
      AudioService.instance.play('pickup.wav');
      _say('${_itemNames[entry.key]} didapat!');
      return;
    }
    for (final entry in keySpots.entries) {
      if (keys.contains(entry.key) || _distance(entry.value) > 28) continue;
      keys.add(entry.key);
      AudioService.instance.play('pickup.wav');
      _say('${_keyNames[entry.key]} didapat!');
      return;
    }
    if (items.length == 6 &&
        _distance(const math.Point(785, 418)) < 38 &&
        !cooked) {
      cooked = true;
      AudioService.instance.play('unlock.wav');
    }
  }

  double _distance(math.Point<double> point) => math.sqrt(
    math.pow(playerX - point.x, 2) + math.pow(playerY - point.y, 2),
  );

  void _say(String message) {
    toast = message;
    toastTime = 2.0;
  }

  void reset() {
    playerX = 90;
    playerY = 250;
    items.clear();
    keys.clear();
    openDoors.clear();
    cooked = false;
    toast = null;
    walkTime = 0;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (!hasLayout) return;
    final scale = math.min(size.x / 540, size.y / 285);
    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    canvas.scale(scale);
    canvas.translate(-playerX, -playerY);
    _drawMap(canvas);
    _drawPickups(canvas);
    _drawPlayer(canvas);
    canvas.restore();
  }

  void _drawMap(Canvas canvas) {
    final floor = Paint()..filterQuality = FilterQuality.none;
    for (var y = 0; y < worldH; y += 16) {
      for (var x = 0; x < worldW; x += 16) {
        final inKitchen = x > 710 && y > 330;
        final inStone = y > 330 && !inKitchen;
        final source = inKitchen
            ? const Rect.fromLTWH(16, 0, 16, 16)
            : inStone
            ? const Rect.fromLTWH(32, 0, 16, 16)
            : const Rect.fromLTWH(0, 0, 16, 16);
        canvas.drawImageRect(
          _tiles,
          source,
          Rect.fromLTWH(x.toDouble(), y.toDouble(), 16, 16),
          floor,
        );
      }
    }
    final wall = Paint()..color = const Color(0xff493022);
    final trim = Paint()..color = const Color(0xffbd8651);
    for (var row = 0; row < 2; row++) {
      for (var col = 0; col < 5; col++) {
        if (row == 1 && col == 4) continue;
        final x = 50.0 + col * 163;
        final y = 38.0 + row * 336;
        canvas.drawRect(Rect.fromLTWH(x, y, roomW, 5), wall);
        canvas.drawRect(Rect.fromLTWH(x, y, 5, roomH), wall);
        canvas.drawRect(Rect.fromLTWH(x + roomW - 5, y, 5, roomH), wall);
        canvas.drawRect(Rect.fromLTWH(x, y + roomH - 5, roomW, 5), wall);
        canvas.drawRect(Rect.fromLTWH(x + 9, y + 9, roomW - 18, 2), trim);
      }
    }
    // The central walkway remains open between room rows.
    canvas.drawRect(
      const Rect.fromLTWH(50, 231, 810, 40),
      Paint()..color = const Color(0xff946443),
    );
    canvas.drawRect(const Rect.fromLTWH(50, 231, 810, 4), trim);
    canvas.drawRect(const Rect.fromLTWH(50, 267, 810, 4), trim);
    _drawFurniture(canvas);
  }

  void _drawFurniture(Canvas canvas) {
    final p = Paint()..filterQuality = FilterQuality.none;
    for (var i = 0; i < 10; i++) {
      final col = i % 5;
      final row = i ~/ 5;
      final x = 66.0 + col * 163;
      final y = row == 0 ? 54.0 : 350.0;
      final sourceY = (i % 7) * 16.0;
      canvas.drawImageRect(
        _interiors,
        Rect.fromLTWH(0, sourceY, 16, 16),
        Rect.fromLTWH(x, y, 32, 32),
        p,
      );
    }
    final stove = Paint()..color = const Color(0xff47312a);
    canvas.drawRect(const Rect.fromLTWH(760, 365, 52, 25), stove);
    canvas.drawRect(
      const Rect.fromLTWH(754, 390, 68, 8),
      Paint()..color = const Color(0xff9d6034),
    );
    for (var col = 0; col < 5; col++) {
      final doorX = 50.0 + col * 163 + 70;
      if (!openDoors.contains(col)) {
        canvas.drawRect(
          Rect.fromLTWH(doorX, 205, 16, 30),
          Paint()..color = const Color(0xff503022),
        );
      } else {
        canvas.drawRect(
          Rect.fromLTWH(doorX, 205, 16, 30),
          Paint()..color = const Color(0xffd1a168),
        );
      }
    }
    if (!cooked) {
      canvas.drawRect(
        const Rect.fromLTWH(699, 404, 18, 32),
        Paint()..color = const Color(0xff503022),
      );
    }
    if (cooked) {
      canvas.drawImageRect(
        _interiors,
        const Rect.fromLTWH(0, 288, 32, 32),
        const Rect.fromLTWH(777, 396, 36, 32),
        p,
      );
    }
    // Kitchen furnishings are sourced from the supplied interior tileset.
    canvas.drawImageRect(
      _interiors,
      const Rect.fromLTWH(0, 288, 32, 16),
      const Rect.fromLTWH(730, 365, 28, 17),
      p,
    );
    canvas.drawImageRect(
      _interiors,
      const Rect.fromLTWH(32, 288, 32, 32),
      const Rect.fromLTWH(820, 365, 26, 30),
      p,
    );
    _label(canvas, 'DAPUR', 768, 340, 10, const Color(0xffffe5ad));
    final roomLabels = [
      'Sumpit',
      'Mangkuk',
      'Mie',
      'Sayur',
      'Bumbu',
      'Ayam',
      'Kunci 1',
      'Kunci 2',
      'Kunci 3',
    ];
    for (var i = 0; i < roomLabels.length; i++) {
      final col = i % 5;
      final row = i ~/ 5;
      final x = 68 + col * 163;
      final y = row == 0 ? 198.0 : 481.0;
      _label(
        canvas,
        roomLabels[i],
        x.toDouble(),
        y,
        9,
        const Color(0xfffff0d0),
      );
    }
  }

  void _drawPickups(Canvas canvas) {
    final paint = Paint()..filterQuality = FilterQuality.medium;
    for (final e in itemSpots.entries) {
      if (items.contains(e.key)) continue;
      final id = e.key + 1;
      final source = _itemSource(id);
      canvas.drawImageRect(
        _interiors,
        source,
        Rect.fromCenter(
          center: Offset(e.value.x, e.value.y),
          width: 20,
          height: 20,
        ),
        paint,
      );
    }
    for (final e in keySpots.entries) {
      if (!keys.contains(e.key)) {
        canvas.drawImageRect(
          _interiors,
          const Rect.fromLTWH(0, 128, 16, 16),
          Rect.fromCenter(
            center: Offset(e.value.x, e.value.y),
            width: 18,
            height: 18,
          ),
          paint,
        );
      }
    }
  }

  Rect _itemSource(int id) =>
      Rect.fromLTWH((id % 8) * 16, ((id ~/ 8) + 6) * 16, 16, 16);

  void _drawPlayer(Canvas canvas) {
    final frame = (walkTime * 8).floor() % 4;
    final p = Paint()..filterQuality = FilterQuality.none;
    final src = Rect.fromLTWH(
      frame * (_character.width / 4),
      (axisY < 0 ? 0 : _character.height / 2),
      _character.width / 4,
      _character.height / 2,
    );
    final bob = axisX.abs() + axisY.abs() > .05
        ? math.sin(walkTime * 18) * 2
        : 0.0;
    canvas.drawImageRect(
      _character,
      src,
      Rect.fromCenter(
        center: Offset(playerX, playerY + bob),
        width: 27,
        height: 35,
      ),
      p,
    );
  }

  void _label(
    Canvas canvas,
    String text,
    double x,
    double y,
    double size,
    Color color,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.bold,
          shadows: const [Shadow(color: Color(0xff3e261b), blurRadius: 2)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(x, y));
  }

  static const _itemNames = [
    'Sumpit',
    'Sayur',
    'Bumbu',
    'Mangkuk',
    'Mie',
    'Ayam',
  ];
  static const _keyNames = ['Kunci Mangkuk', 'Kunci Mie', 'Kunci Ayam'];
}
