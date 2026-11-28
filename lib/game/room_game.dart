import 'dart:math' as math;
import 'dart:ui'
    show
        Canvas,
        Color,
        FilterQuality,
        Image,
        Offset,
        Paint,
        PaintingStyle,
        Rect;

import 'package:flame/game.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;

import 'audio_service.dart';

class RoomGame extends FlameGame {
  double playerX = 74;
  double playerY = 116;
  final Set<int> items = <int>{};
  final Set<int> keys = <int>{};
  final Set<int> openDoors = <int>{};
  final Map<int, math.Point<double>> itemSpots = const {
    0: math.Point(74, 68), // chopsticks, room center
    1: math.Point(238, 68), // bowl, room center
    2: math.Point(402, 68), // noodles, room center
    3: math.Point(566, 68), // chicken, room center
    4: math.Point(730, 68), // vegetables, room center
    5: math.Point(74, 268), // seasoning, room center
  };
  final Map<int, math.Point<double>> keySpots = const {
    0: math.Point(238, 268),
    1: math.Point(402, 268),
    2: math.Point(566, 268),
  };
  final Map<int, int> lockedItems = const {1: 0, 2: 1, 3: 2};

  double axisX = 0;
  double axisY = 0;
  double walkTime = 0;
  double _stepClock = 0;
  double _lockMessageClock = 0;
  String facing = 'down';
  String floorType = 'wood';
  String? toast;
  double toastTime = 0;
  bool cooked = false;
  bool gamePaused = false;
  double _blink = 0;
  double get blink => _blink;
  final hudRevision = ValueNotifier<int>(0);
  final toastSignal = ValueNotifier<double>(0);

  late Image _tiles;
  late Image _walls;
  late Image _character;
  late List<Image> _itemSprites;
  late List<Image> _keySprites;
  late Image _closedDoor;
  late Image _openDoor;
  late Image _range;
  late Image _island;
  late Image _shelf;
  late Image _cabinet;
  late Image _plant;
  late Image _pan;
  late Image _choppingBoard;

  static const double worldW = 820;
  static const double worldH = 356;
  static const int roomCols = 5;
  static const double tileSize = 32;
  static const double roomW = 144;
  static const double roomH = 128;
  static const double roomGapX = 20;
  static const double roomGapY = 72;
  static const double roomStartX = 2;
  static const double roomStartY = 4;

  static const _roomNames = [
    'Sumpit',
    'Mangkuk',
    'Mie',
    'Ayam',
    'Sayur',
    'Bumbu',
    'Kunci 1',
    'Kunci 2',
    'Kunci 3',
    'Dapur',
  ];
  static const _itemNames = [
    'Sumpit',
    'Mangkuk',
    'Mie',
    'Ayam',
    'Sayur',
    'Bumbu',
  ];
  static const _keyNames = ['Kunci Mangkuk', 'Kunci Mie', 'Kunci Ayam'];

  final Map<int, Rect> _doorRects = {};
  final List<Rect> _solidRects = [];
  bool get allRoomsReachable => _allRoomsReachable();

  Rect get playerRect => Rect.fromLTWH(playerX - 6, playerY - 4, 12, 5);

  @override
  Future<void> onLoad() async {
    images.prefix = 'assets/';
    _tiles = await images.load('Atlases/Floors.png');
    _walls = await images.load('Atlases/Walls.png');
    _character = await images.load('character/char.png');
    _closedDoor = await images.load(
      'Sprites/Interior Props/0741 Closed Wooden Door.png',
    );
    _openDoor = await images.load(
      'Sprites/Interior Props/0742 Open Wooden Door.png',
    );
    _range = await images.load('Sprites/Furniture/0477 Cooking Range.png');
    _island = await images.load('Sprites/Furniture/0464 Kitchen Island.png');
    _shelf = await images.load('Sprites/Furniture/0438 Dish Shelf.png');
    _cabinet = await images.load('Sprites/Furniture/0439 Wall Cabinet.png');
    _plant = await images.load(
      'Sprites/Interior Props/0652 Tall Potted Fern.png',
    );
    _pan = await images.load('Sprites/Interior Props/0713 Hanging Pan.png');
    _choppingBoard = await images.load(
      'Sprites/Interior Props/0715 Chopping Board With Knife.png',
    );
    _itemSprites = [
      for (var id = 1; id <= 6; id++) await images.load('items/item_$id.png'),
    ];
    _keySprites = [
      for (var id = 1; id <= 3; id++) await images.load('items/key_$id.png'),
    ];
    _buildCollisionMap();
  }

  void _buildCollisionMap() {
    _doorRects.clear();
    _solidRects.clear();
    for (var room = 0; room < 10; room++) {
      if (room == 1 || room == 2 || room == 3) continue;
      final rect = _roomRect(room);
      final wall = tileSize;
      final door = _doorRect(room);
      final roomRow = room ~/ roomCols;
      final doorOnBottom = roomRow == 0;
      if (doorOnBottom) {
        _solidRects.add(Rect.fromLTWH(rect.left, rect.top, rect.width, wall));
      } else {
        _addWallExceptDoor(
          Rect.fromLTWH(rect.left, rect.top, rect.width, wall),
          door,
        );
      }
      _solidRects.add(Rect.fromLTWH(rect.left, rect.top, wall, rect.height));
      _solidRects.add(
        Rect.fromLTWH(rect.right - wall, rect.top, wall, rect.height),
      );
      if (doorOnBottom) {
        _addWallExceptDoor(
          Rect.fromLTWH(rect.left, rect.bottom - wall, rect.width, wall),
          door,
        );
      } else {
        _solidRects.add(
          Rect.fromLTWH(rect.left, rect.bottom - wall, rect.width, wall),
        );
      }
      _doorRects[room] = door;
      if (_isLockedRoom(room) && !openDoors.contains(_lockId(room))) {
        _solidRects.add(door);
      }
      _addFurnitureCollision(room, rect);
    }
    assert(
      _allRoomsReachable(),
      'Map connectivity check failed: at least one room is unreachable.',
    );
  }

  bool _allRoomsReachable() {
    const cell = 8.0;
    final columns = (worldW / cell).ceil();
    final rows = (worldH / cell).ceil();
    bool walkable(int col, int row) {
      final x = col * cell + cell / 2;
      final y = row * cell + cell / 2;
      if (x < 0 || y < 0 || x >= worldW || y >= worldH) return false;
      final foot = Rect.fromLTWH(x - 3, y - 2, 6, 4);
      return !_solidRects.any((blocker) => foot.overlaps(blocker));
    }

    final startCol = (playerX / cell).floor();
    final startRow = (playerY / cell).floor();
    final start = startRow * columns + startCol;
    final queue = <int>[start];
    final visited = <int>{start};
    for (var at = 0; at < queue.length; at++) {
      final id = queue[at];
      final col = id % columns, row = id ~/ columns;
      for (final next in [
        if (col > 0) id - 1,
        if (col + 1 < columns) id + 1,
        if (row > 0) id - columns,
        if (row + 1 < rows) id + columns,
      ]) {
        if (visited.contains(next)) continue;
        final nextCol = next % columns, nextRow = next ~/ columns;
        if (!walkable(nextCol, nextRow)) continue;
        visited.add(next);
        queue.add(next);
      }
    }
    for (var room = 0; room < 10; room++) {
      final rect = _roomRect(room);
      final center =
          (rect.center.dy ~/ cell) * columns + (rect.center.dx ~/ cell);
      if (!visited.contains(center) && !_isLockedRoom(room)) return false;
    }
    return true;
  }

  void _addWallExceptDoor(Rect wall, Rect door) {
    if (!wall.overlaps(door)) {
      _solidRects.add(wall);
      return;
    }
    if (door.left > wall.left) {
      _solidRects.add(
        Rect.fromLTRB(wall.left, wall.top, door.left, wall.bottom),
      );
    }
    if (door.right < wall.right) {
      _solidRects.add(
        Rect.fromLTRB(door.right, wall.top, wall.right, wall.bottom),
      );
    }
  }

  void _addFurnitureCollision(int room, Rect rect) {
    if (room <= 5) {
      _solidRects.add(Rect.fromLTWH(rect.left + 18, rect.top + 8, 42, 25));
      _solidRects.add(Rect.fromLTWH(rect.left + 100, rect.top + 5, 30, 34));
    } else if (room <= 8) {
      _solidRects.add(Rect.fromLTWH(rect.left + 17, rect.top + 8, 42, 25));
      _solidRects.add(Rect.fromLTWH(rect.left + 100, rect.top + 5, 32, 36));
    } else {
      _solidRects.add(Rect.fromLTWH(rect.left + 54, rect.top + 8, 48, 28));
      _solidRects.add(Rect.fromLTWH(rect.left + 106, rect.top + 4, 28, 25));
      _solidRects.add(Rect.fromLTWH(rect.left + 8, rect.top + 4, 32, 34));
      _solidRects.add(Rect.fromLTWH(rect.left + 54, rect.top + 2, 42, 20));
    }
  }

  Rect _roomRect(int room) {
    final row = room ~/ roomCols;
    final col = room % roomCols;
    final left = roomStartX + col * (roomW + roomGapX);
    final top = roomStartY + row * (roomH + roomGapY);
    return Rect.fromLTWH(left, top, roomW, roomH);
  }

  Rect _doorRect(int room) {
    final rect = _roomRect(room);
    final row = room ~/ roomCols;
    final y = row == 0 ? rect.bottom - tileSize : rect.top;
    return Rect.fromLTWH(
      rect.center.dx - tileSize * 1.5,
      y,
      tileSize * 3,
      tileSize,
    );
  }

  bool _isLockedRoom(int room) => room == 1 || room == 2 || room == 3;
  int _lockId(int room) => room - 1;

  @override
  void update(double dt) {
    super.update(dt);
    if (gamePaused || cooked) return;
    _blink += dt;
    if (toastTime > 0) toastTime -= dt;
    if (_lockMessageClock > 0) _lockMessageClock -= dt;
    if (toastSignal.value > 0) {
      toastSignal.value = math.max(0, toastSignal.value - dt);
    }

    final moving = axisX.abs() + axisY.abs() > .05;
    if (moving) {
      if (axisY.abs() >= axisX.abs()) {
        facing = axisY < 0 ? 'up' : 'down';
      } else {
        facing = axisX < 0 ? 'left' : 'right';
      }
      final velocityLength = math
          .sqrt(axisX * axisX + axisY * axisY)
          .clamp(1, 2);
      final dx = axisX / velocityLength * 104 * dt;
      final dy = axisY / velocityLength * 104 * dt;
      _moveWithCollision(dx, dy);
      walkTime += dt;
      _stepClock += dt;
      if (_stepClock > .34) {
        _stepClock = 0;
        AudioService.instance.play('step_$floorType.wav');
      }
    }
    floorType = _floorAt(playerX, playerY);
    _unlockNearbyDoors();
    _checkPickups();
    _checkCooking();
    hudRevision.value++;
  }

  String _floorAt(double x, double y) {
    final room = _roomAt(x, y);
    if (room == 9) return 'tile';
    if (room == 6 || room == 7 || room == 8) return 'stone';
    if (y >= 168 && y < 188) return 'stone';
    return 'wood';
  }

  int? _roomAt(double x, double y) {
    for (var room = 0; room < 10; room++) {
      if (_roomRect(room).contains(Offset(x, y))) return room;
    }
    return null;
  }

  void _moveWithCollision(double dx, double dy) {
    var nextX = (playerX + dx).clamp(10, worldW - 10).toDouble();
    final nextRectX = Rect.fromLTWH(nextX - 6, playerY - 4, 12, 5);
    if (_collides(nextRectX)) {
      _notifyLockedDoor(nextRectX);
      nextX = playerX;
    }
    playerX = nextX;

    var nextY = (playerY + dy).clamp(10, worldH - 10).toDouble();
    final nextRectY = Rect.fromLTWH(playerX - 6, nextY - 4, 12, 5);
    if (_collides(nextRectY)) {
      _notifyLockedDoor(nextRectY);
      nextY = playerY;
    }
    playerY = nextY;
  }

  bool _collides(Rect player) =>
      _solidRects.any((solid) => player.overlaps(solid));

  void _notifyLockedDoor(Rect player) {
    for (final entry in _doorRects.entries) {
      final room = entry.key;
      if (!_isLockedRoom(room) || openDoors.contains(_lockId(room))) continue;
      if (!player.inflate(8).overlaps(entry.value)) continue;
      final key = _lockId(room);
      if (!keys.contains(key) && _lockMessageClock <= 0) {
        _say('Terkunci! Butuh ${_keyNames[key]}');
        _lockMessageClock = 2.2;
      }
    }
  }

  void _unlockNearbyDoors() {
    for (final room in [1, 2, 3]) {
      final key = _lockId(room);
      if (openDoors.contains(key) || !keys.contains(key)) continue;
      if (!playerRect.inflate(10).overlaps(_doorRect(room))) continue;
      openDoors.add(key);
      AudioService.instance.play('unlock.wav');
      _buildCollisionMap();
      _say('${_keyNames[key]} membuka pintu!');
      _notifyHud();
    }
  }

  void _checkPickups() {
    for (final entry in itemSpots.entries) {
      if (items.contains(entry.key) || _distance(entry.value) > 19) continue;
      final room = entry.key;
      final key = lockedItems[room];
      if (key != null && !openDoors.contains(key)) return;
      items.add(entry.key);
      AudioService.instance.play('pickup.wav');
      _say('${_itemNames[entry.key]} didapat!');
      _notifyHud();
      return;
    }
    for (final entry in keySpots.entries) {
      if (keys.contains(entry.key) || _distance(entry.value) > 19) continue;
      keys.add(entry.key);
      AudioService.instance.play('pickup.wav');
      _say('${_keyNames[entry.key]} didapat!');
      _notifyHud();
      return;
    }
  }

  void _checkCooking() {
    if (items.length != 6 || cooked) return;
    if (_distance(const math.Point(730, 268)) < 52) {
      cooked = true;
      AudioService.instance.play('unlock.wav');
      _say('Mie Ayam siap disajikan!');
      _notifyHud();
    }
  }

  double _distance(math.Point<double> point) => math.sqrt(
    math.pow(playerX - point.x, 2) + math.pow(playerY - point.y, 2),
  );

  void _say(String message) {
    toast = message;
    toastTime = 2.0;
    toastSignal.value = 2.0;
  }

  void _notifyHud() => hudRevision.value++;

  void reset() {
    playerX = 74;
    playerY = 116;
    items.clear();
    keys.clear();
    openDoors.clear();
    cooked = false;
    toast = null;
    walkTime = 0;
    facing = 'down';
    _buildCollisionMap();
    _notifyHud();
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
    final p = Paint()..filterQuality = FilterQuality.none;
    const floorWood = Rect.fromLTWH(0, 16, 16, 16); // walnut, border-none
    const floorStone = Rect.fromLTWH(0, 48, 16, 16); // limestone, border-none
    const floorKitchen = Rect.fromLTWH(0, 128, 16, 16); // ivory marble
    for (var y = 0; y < worldH; y += tileSize.toInt()) {
      for (var x = 0; x < worldW; x += tileSize.toInt()) {
        final room = _roomAt(x + tileSize / 2, y + tileSize / 2);
        final source = room == 9
            ? floorKitchen
            : (room == 6 || room == 7 || room == 8 ? floorStone : floorWood);
        canvas.drawImageRect(
          _tiles,
          source,
          Rect.fromLTWH(x.toDouble(), y.toDouble(), tileSize, tileSize),
          p,
        );
      }
    }
    for (var x = 0; x < worldW; x += tileSize.toInt()) {
      for (var y = 132; y < 204; y += tileSize.toInt()) {
        canvas.drawImageRect(
          _tiles,
          floorWood,
          Rect.fromLTWH(x.toDouble(), y.toDouble(), tileSize, tileSize),
          p,
        );
      }
    }

    for (var room = 0; room < 10; room++) {
      final rect = _roomRect(room);
      _drawRoomFloor(canvas, rect, room, p);
      _drawWalls(canvas, rect, p);
      _drawDoor(canvas, room, p);
      _drawFurniture(canvas, room, p);
      _label(
        canvas,
        _roomNames[room],
        rect.left + 20,
        rect.bottom - 25,
        13,
        const Color(0xfffff0d0),
      );
    }
    _drawCorridor(canvas, p);
  }

  void _drawRoomFloor(Canvas canvas, Rect rect, int room, Paint p) {
    final source = room == 9
        ? const Rect.fromLTWH(0, 128, 16, 16)
        : (room == 6 || room == 7 || room == 8
              ? const Rect.fromLTWH(0, 48, 16, 16)
              : const Rect.fromLTWH(0, 16, 16, 16));
    for (var y = rect.top; y < rect.bottom; y += tileSize) {
      for (var x = rect.left; x < rect.right; x += tileSize) {
        canvas.drawImageRect(
          _tiles,
          source,
          Rect.fromLTWH(x, y, tileSize, tileSize),
          p,
        );
      }
    }
  }

  void _drawWalls(Canvas canvas, Rect rect, Paint p) {
    const topWall = Rect.fromLTWH(0, 0, 16, 16);
    const sideWall = Rect.fromLTWH(0, 16, 16, 16);
    const corner = Rect.fromLTWH(0, 32, 16, 16);
    final room = _roomAt(rect.center.dx, rect.center.dy)!;
    final door = _doorRect(room);
    final doorOnBottom = room ~/ roomCols == 0;
    for (var x = rect.left; x < rect.right; x += tileSize) {
      final top = Rect.fromLTWH(x, rect.top, tileSize, tileSize);
      final bottom = Rect.fromLTWH(
        x,
        rect.bottom - tileSize,
        tileSize,
        tileSize,
      );
      if (!doorOnBottom && !door.overlaps(top)) {
        canvas.drawImageRect(_walls, topWall, top, p);
      }
      if (doorOnBottom && !door.overlaps(bottom)) {
        canvas.drawImageRect(_walls, topWall, bottom, p);
      }
    }
    for (var y = rect.top; y < rect.bottom; y += tileSize) {
      canvas.drawImageRect(
        _walls,
        sideWall,
        Rect.fromLTWH(rect.left, y, tileSize, tileSize),
        p,
      );
      canvas.drawImageRect(
        _walls,
        sideWall,
        Rect.fromLTWH(rect.right - tileSize, y, tileSize, tileSize),
        p,
      );
    }
    for (final point in [
      rect.topLeft,
      rect.topRight,
      rect.bottomLeft,
      rect.bottomRight,
    ]) {
      final x = point.dx == rect.right ? rect.right - tileSize : rect.left;
      final y = point.dy == rect.bottom ? rect.bottom - tileSize : rect.top;
      canvas.drawImageRect(
        _walls,
        corner,
        Rect.fromLTWH(x, y, tileSize, tileSize),
        p,
      );
    }
  }

  void _drawDoor(Canvas canvas, int room, Paint p) {
    final door = _doorRect(room);
    if (!_isLockedRoom(room)) {
      _drawDoorSprite(canvas, _openDoor, door, p);
      return;
    }
    final key = _lockId(room);
    if (openDoors.contains(key)) {
      _drawDoorSprite(canvas, _openDoor, door, p);
      return;
    }
    _drawDoorSprite(canvas, _closedDoor, door, p);
    final lockIcon = Paint()..color = const Color(0xffffdf91);
    canvas.drawRect(
      Rect.fromLTWH(door.center.dx - 5, door.center.dy - 3, 10, 9),
      lockIcon,
    );
    canvas.drawRect(
      Rect.fromLTWH(door.center.dx - 3, door.center.dy - 8, 6, 7),
      Paint()
        ..color = const Color(0xff38261e)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _drawDoorSprite(Canvas canvas, Image sprite, Rect opening, Paint p) {
    final target = Rect.fromLTWH(
      opening.center.dx - tileSize / 2,
      opening.top - tileSize,
      tileSize,
      tileSize * 2,
    );
    canvas.drawImageRect(
      sprite,
      Rect.fromLTWH(0, 0, sprite.width.toDouble(), sprite.height.toDouble()),
      target,
      p,
    );
  }

  void _drawFurniture(Canvas canvas, int room, Paint p) {
    final rect = _roomRect(room);
    switch (room) {
      case 0:
        _drawSprite(
          canvas,
          _shelf,
          Offset(rect.left + 24, rect.top + 34),
          44,
          p,
        );
        _drawSprite(
          canvas,
          _plant,
          Offset(rect.right - 25, rect.top + 34),
          42,
          p,
        );
      case 1:
      case 2:
      case 3:
        _drawSprite(
          canvas,
          _cabinet,
          Offset(rect.left + 23, rect.top + 33),
          40,
          p,
        );
        _drawSprite(
          canvas,
          _plant,
          Offset(rect.right - 25, rect.top + 34),
          40,
          p,
        );
      case 4:
      case 5:
        _drawSprite(
          canvas,
          _shelf,
          Offset(rect.left + 23, rect.top + 33),
          40,
          p,
        );
        _drawSprite(
          canvas,
          _plant,
          Offset(rect.right - 25, rect.top + 34),
          40,
          p,
        );
      case 6:
      case 7:
      case 8:
        _drawSprite(
          canvas,
          _cabinet,
          Offset(rect.left + 23, rect.top + 32),
          40,
          p,
        );
        _drawSprite(
          canvas,
          _plant,
          Offset(rect.right - 25, rect.top + 34),
          40,
          p,
        );
      case 9:
        _drawSprite(
          canvas,
          _cabinet,
          Offset(rect.left + 27, rect.top + 31),
          40,
          p,
        );
        _drawSprite(
          canvas,
          _range,
          Offset(rect.left + 69, rect.top + 31),
          56,
          p,
        );
        _drawSprite(
          canvas,
          _island,
          Offset(rect.left + 109, rect.top + 32),
          39,
          p,
        );
        _drawSprite(canvas, _pan, Offset(rect.left + 71, rect.top + 12), 28, p);
        _drawSprite(
          canvas,
          _choppingBoard,
          Offset(rect.left + 97, rect.top + 12),
          28,
          p,
        );
        if (cooked) {
          _drawSprite(
            canvas,
            _itemSprites[6],
            Offset(rect.left + 88, rect.top + 52),
            38,
            p,
          );
        }
    }
  }

  void _drawCorridor(Canvas canvas, Paint p) {
    // Room thresholds remain open into this continuous hall.
  }

  void _drawPickups(Canvas canvas) {
    final p = Paint()..filterQuality = FilterQuality.medium;
    for (final entry in itemSpots.entries) {
      if (!items.contains(entry.key)) {
        _drawSprite(
          canvas,
          _itemSprites[entry.key],
          Offset(entry.value.x, entry.value.y),
          tileSize,
          p,
        );
      }
    }
    for (final entry in keySpots.entries) {
      if (!keys.contains(entry.key)) {
        _drawSprite(
          canvas,
          _keySprites[entry.key],
          Offset(entry.value.x, entry.value.y),
          tileSize * .8,
          p,
        );
      }
    }
  }

  void _drawSprite(
    Canvas canvas,
    Image image,
    Offset center,
    double maxSize,
    Paint p,
  ) {
    final ratio = image.width / image.height;
    final width = ratio >= 1 ? maxSize : maxSize * ratio;
    final height = ratio >= 1 ? maxSize / ratio : maxSize;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromCenter(center: center, width: width, height: height),
      p,
    );
  }

  void _drawPlayer(Canvas canvas) {
    const directionCol = {'down': 0, 'left': 1, 'up': 2, 'right': 3};
    final col = directionCol[facing]!;
    final moving = axisX.abs() + axisY.abs() > .05;
    final sourceW = _character.width / 4;
    const alphaBounds = [
      [24.0, 79.0, 129.0, 243.0],
      [0.0, 79.0, 148.0, 243.0],
      [12.0, 79.0, 131.0, 243.0],
      [11.0, 79.0, 121.0, 244.0],
    ];
    final bounds = alphaBounds[col];
    final source = Rect.fromLTWH(
      col * sourceW + bounds[0],
      bounds[1],
      bounds[2],
      bounds[3],
    );
    final bob = moving ? math.sin(walkTime * 18) * 1.0 : 0.0;
    const height = 60.0;
    final width = height * bounds[2] / bounds[3];
    canvas.drawImageRect(
      _character,
      source,
      Rect.fromLTWH(playerX - width / 2, playerY - height + bob, width, height),
      Paint()..filterQuality = FilterQuality.none,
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
}
