import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, FilterQuality, Image, Offset, Paint, Rect;

import 'package:flame/game.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;

import 'audio_service.dart';
import 'player_animation.dart';

enum _Side { top, bottom, left, right }

enum _DecorKind { rug, wall, floor }

class _Decor {
  const _Decor(
    this.image,
    this.center,
    this.size,
    this.kind, {
    this.collider,
    this.shadow = true,
  });

  final Image image;
  final Offset center;
  final double size;
  final _DecorKind kind;
  final Rect? collider;
  final bool shadow;

  double get depth => center.dy + size * .42;
}

class RoomGame extends FlameGame {
  static const double tileSize = 32;
  static const int worldCols = 42;
  static const int worldRows = 32;
  static const double worldW = worldCols * tileSize;
  static const double worldH = worldRows * tileSize;
  static const double outerWall = 2 * tileSize;
  static const double innerWall = tileSize;
  static const double doorW = 1.4 * tileSize;
  static const double footW = 0.5 * tileSize;
  static const double footH = 0.5 * tileSize;
  static const math.Point<double> spawn = math.Point<double>(752, 560);
  static const math.Point<double> chefSpot = math.Point<double>(1032, 512);

  static const wallTop = Color(0xff2e1a0f);
  static const wallFace = Color(0xffe6d6b7);
  static const wallBottom = Color(0xff5a3a24);
  static const wallShade = Color(0xffd9a44f);
  static const floorShadow = Color(0x44210f08);
  static const grout = Color(0x14fff3d6);

  static const woodFloor = Color(0xff9b6841);
  static const woodFloorDark = Color(0xff8a5a38);
  static const terracottaFloor = Color(0xffb97945);
  static const kitchenFloor = Color(0xffe9dcc3);
  static const speckLight = Color(0x14fff0d0);
  static const speckDark = Color(0x14502f1d);

  static const doorFrame = Color(0xff2e1a0f);
  static const doorWood = Color(0xff8c5327);
  static const doorPanelDark = Color(0xff6e3e1a);
  static const doorPanelLight = Color(0xffa66836);
  static const brass = Color(0xfff5b942);
  static const terracotta = Color(0xffc86d51);
  static const glass = Color(0x66d9c8ad);
  static const glassFrame = Color(0xffe6d6b7);

  static const _roomRects = <int, Rect>{
    0: Rect.fromLTWH(2 * tileSize, 2 * tileSize, 7 * tileSize, 6 * tileSize),
    1: Rect.fromLTWH(9 * tileSize, 2 * tileSize, 8 * tileSize, 6 * tileSize),
    2: Rect.fromLTWH(17 * tileSize, 2 * tileSize, 6 * tileSize, 6 * tileSize),
    3: Rect.fromLTWH(23 * tileSize, 2 * tileSize, 7 * tileSize, 6 * tileSize),
    4: Rect.fromLTWH(30 * tileSize, 2 * tileSize, 10 * tileSize, 28 * tileSize),
    5: Rect.fromLTWH(2 * tileSize, 12 * tileSize, 8 * tileSize, 8 * tileSize),
    6: Rect.fromLTWH(10 * tileSize, 12 * tileSize, 8 * tileSize, 8 * tileSize),
    7: Rect.fromLTWH(2 * tileSize, 20 * tileSize, 8 * tileSize, 10 * tileSize),
    8: Rect.fromLTWH(10 * tileSize, 20 * tileSize, 8 * tileSize, 10 * tileSize),
    9: Rect.fromLTWH(
      18 * tileSize,
      20 * tileSize,
      12 * tileSize,
      10 * tileSize,
    ),
  };
  static const _hubRects = <Rect>[
    Rect.fromLTWH(2 * tileSize, 8 * tileSize, 28 * tileSize, 4 * tileSize),
    Rect.fromLTWH(18 * tileSize, 12 * tileSize, 12 * tileSize, 8 * tileSize),
  ];
  static const _doorSides = <int, _Side>{
    0: _Side.bottom,
    1: _Side.bottom,
    2: _Side.bottom,
    3: _Side.bottom,
    4: _Side.left,
    5: _Side.top,
    6: _Side.top,
    7: _Side.top,
    8: _Side.top,
    9: _Side.top,
  };
  static const _extraOpenings = <Rect>[
    Rect.fromLTWH(6 * tileSize - doorW / 2, 19 * tileSize, doorW, innerWall),
    Rect.fromLTWH(14 * tileSize - doorW / 2, 19 * tileSize, doorW, innerWall),
  ];

  static const _roomNames = [
    'Sumpit',
    'Mangkuk',
    'Mie',
    'Ayam',
    'Dapur Utama',
    'Sayur',
    'Bumbu',
    'Loker',
    'Kasir',
    'Gudang',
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

  double playerX = spawn.x;
  double playerY = spawn.y;
  final Set<int> items = <int>{};
  final Set<int> keys = <int>{};
  final Set<int> openDoors = <int>{};
  final Map<int, math.Point<double>> itemSpots = const {
    0: math.Point(5.5 * tileSize, 5 * tileSize),
    1: math.Point(13 * tileSize, 5 * tileSize),
    2: math.Point(20 * tileSize, 5 * tileSize),
    3: math.Point(26.5 * tileSize, 5 * tileSize),
    4: math.Point(6 * tileSize, 16 * tileSize),
    5: math.Point(14 * tileSize, 16 * tileSize),
  };
  final Map<int, math.Point<double>> keySpots = const {
    0: math.Point(6 * tileSize, 25 * tileSize),
    1: math.Point(14 * tileSize, 25 * tileSize),
    2: math.Point(24 * tileSize, 25 * tileSize),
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
  bool victoryReady = false;
  double _victoryDelay = 0;
  double _chefMessageClock = 0;
  bool gamePaused = false;
  double _blink = 0;
  double get blink => _blink;
  final hudRevision = ValueNotifier<int>(0);
  final toastSignal = ValueNotifier<double>(0);

  final PlayerAnimation _playerAnimation = PlayerAnimation();
  late List<Image> _itemSprites;
  late List<Image> _keySprites;
  late Image _window;
  late Image _range;
  late Image _island;
  late Image _sink;
  late Image _shelf;
  late Image _cabinet;
  late Image _plant;
  late Image _crate;
  late Image _locker;
  late Image _table;
  late Image _chair;
  late Image _rug;
  late Image _chest;
  late Image _counter;
  late Image _barrel;
  late Image _frame;
  late Image _herbRack;
  late Image _longTable;
  late Image _elegantRug;
  late Image _cubby;
  final List<_Decor> _decor = <_Decor>[];

  final Map<int, Rect> _doorRects = {};
  final List<Rect> _wallRects = [];
  final List<Rect> _solidRects = [];
  bool get allRoomsReachable => _allRoomsReachable();
  List<Rect> get hubRects => _hubRects;
  List<Rect> get extraOpenings => _extraOpenings;
  List<Rect> get visibleDoors => _doorRects.values.toList();
  Rect doorRect(int room) => _doorRect(room);

  Rect get playerRect => Rect.fromCenter(
    center: Offset(playerX, playerY),
    width: footW,
    height: footH,
  );

  Rect roomRect(int room) => _roomRect(room);

  bool isRoomLocked(int room) =>
      _isLockedRoom(room) && !openDoors.contains(_lockId(room));

  @override
  Future<void> onLoad() async {
    images.prefix = 'assets/';
    await _playerAnimation.load();
    _window = await images.load(
      'Sprites/Interior Props/0737 Square Timber Window.png',
    );
    _range = await images.load('Sprites/Furniture/0477 Cooking Range.png');
    _island = await images.load('Sprites/Furniture/0464 Kitchen Island.png');
    _sink = await images.load('Sprites/Furniture/0572 Porcelain Washstand.png');
    _shelf = await images.load('Sprites/Furniture/0438 Dish Shelf.png');
    _cabinet = await images.load('Sprites/Furniture/0439 Wall Cabinet.png');
    _plant = await images.load(
      'Sprites/Interior Props/0652 Tall Potted Fern.png',
    );
    _crate = await images.load(
      'Sprites/Interior Props/0726 Stacked Crates.png',
    );
    _locker = await images.load(
      'Sprites/Furniture/0449 Empty Open Wardrobe.png',
    );
    _table = await images.load('Sprites/Furniture/0411 Round Dining Table.png');
    _chair = await images.load('Sprites/Furniture/0401 Plain Wooden Chair.png');
    _rug = await images.load('Sprites/Interior Props/0662 Square Red Rug.png');
    _chest = await images.load(
      'Sprites/Furniture/0451 Closed Wooden Chest.png',
    );
    _counter = await images.load('Sprites/Furniture/0468 Market Cash Desk.png');
    _barrel = await images.load('Sprites/Furniture/0556 Large Flour Bin.png');
    _frame = await images.load(
      'Sprites/Interior Props/0675 Small Landscape Painting.png',
    );
    _herbRack = await images.load(
      'Sprites/Interior Props/0711 Wall Herbs Rack.png',
    );
    _longTable = await images.load(
      'Sprites/Furniture/0413 Long Dining Table.png',
    );
    _elegantRug = await images.load(
      'Sprites/Interior Props/0665 Square Blue Rug.png',
    );
    _cubby = await images.load('Sprites/Furniture/0546 Cubby Shelf.png');
    _itemSprites = [
      for (var id = 1; id <= 7; id++) await images.load('items/item_$id.png'),
    ];
    _keySprites = [
      for (var id = 1; id <= 3; id++) await images.load('items/key_$id.png'),
    ];
    _buildDecor();
    _buildCollisionMap();
  }

  void _buildCollisionMap() {
    _doorRects.clear();
    _wallRects.clear();
    _solidRects.clear();
    for (var room = 0; room < 10; room++) {
      _doorRects[room] = _doorRect(room);
    }
    final openings = <Rect>[..._doorRects.values, ..._extraOpenings];

    _addSolid(Rect.fromLTWH(0, 0, worldW, outerWall));
    _addSolid(Rect.fromLTWH(0, worldH - outerWall, worldW, outerWall));
    _addSolid(Rect.fromLTWH(0, 0, outerWall, worldH));
    _addSolid(Rect.fromLTWH(worldW - outerWall, 0, outerWall, worldH));
    _wallRects.addAll(_solidRects);

    for (var room = 0; room < 10; room++) {
      final rect = _roomRect(room);
      _addWall(
        Rect.fromLTWH(rect.left, rect.top, rect.width, innerWall),
        openings,
      );
      _addWall(
        Rect.fromLTWH(
          rect.left,
          rect.bottom - innerWall,
          rect.width,
          innerWall,
        ),
        openings,
      );
      _addWall(
        Rect.fromLTWH(rect.left, rect.top, innerWall, rect.height),
        openings,
      );
      _addWall(
        Rect.fromLTWH(rect.right - innerWall, rect.top, innerWall, rect.height),
        openings,
      );
      if (isRoomLocked(room)) _addSolid(_doorRect(room));
    }
    _addDecorColliders();
    assert(
      _allRoomsReachable(),
      'Map connectivity check failed: at least one room is unreachable.',
    );
  }

  void _addSolid(Rect rect) {
    if (!_solidRects.contains(rect)) _solidRects.add(rect);
  }

  void _addWall(Rect wall, List<Rect> openings) {
    Rect? opening;
    for (final candidate in openings) {
      if (candidate.overlaps(wall)) {
        opening = candidate;
        break;
      }
    }
    if (opening == null) {
      _wallRects.add(wall);
      _solidRects.add(wall);
      return;
    }
    final horizontal = wall.width > wall.height;
    if (horizontal) {
      if (opening.left > wall.left) {
        final segment = Rect.fromLTRB(
          wall.left,
          wall.top,
          opening.left,
          wall.bottom,
        );
        _wallRects.add(segment);
        _solidRects.add(segment);
      }
      if (opening.right < wall.right) {
        final segment = Rect.fromLTRB(
          opening.right,
          wall.top,
          wall.right,
          wall.bottom,
        );
        _wallRects.add(segment);
        _solidRects.add(segment);
      }
      return;
    }
    if (opening.top > wall.top) {
      final segment = Rect.fromLTRB(
        wall.left,
        wall.top,
        wall.right,
        opening.top,
      );
      _wallRects.add(segment);
      _solidRects.add(segment);
    }
    if (opening.bottom < wall.bottom) {
      final segment = Rect.fromLTRB(
        wall.left,
        opening.bottom,
        wall.right,
        wall.bottom,
      );
      _wallRects.add(segment);
      _solidRects.add(segment);
    }
  }

  void _addDecorColliders() {
    for (final decor in _decor) {
      final collider = decor.collider;
      if (collider != null) _addSolid(collider);
    }
  }

  void _buildDecor() {
    _decor.clear();

    void place(
      Image image,
      Offset center,
      double size,
      _DecorKind kind, {
      Rect? collider,
      bool shadow = true,
    }) {
      _decor.add(
        _Decor(image, center, size, kind, collider: collider, shadow: shadow),
      );
    }

    Rect base(
      Offset center,
      double size, {
      double? width,
      double? height,
      double factor = .3,
    }) {
      return Rect.fromCenter(
        center: Offset(center.dx, center.dy + size * factor),
        width: width ?? size * .7,
        height: height ?? math.max(14.0, size * .3),
      );
    }

    void corridorFormation(double doorX, double wallY) {
      final potOffset = doorW / 2 + 14;
      final cabinetOffset = potOffset + 34;
      for (final sign in [-1.0, 1.0]) {
        final pot = Offset(doorX + sign * potOffset, wallY);
        final cabinet = Offset(doorX + sign * cabinetOffset, wallY);
        place(
          _locker,
          cabinet,
          36,
          _DecorKind.floor,
          collider: base(cabinet, 36, width: 30, height: 16),
        );
        place(
          _plant,
          pot,
          26,
          _DecorKind.floor,
          collider: base(pot, 26, width: 20, height: 14),
        );
      }
    }

    place(
      _elegantRug,
      const Offset(768, 480),
      108,
      _DecorKind.rug,
      shadow: false,
    );
    place(_rug, const Offset(660, 600), 72, _DecorKind.rug, shadow: false);
    place(_rug, const Offset(876, 600), 72, _DecorKind.rug, shadow: false);

    place(_frame, const Offset(568, 440), 26, _DecorKind.wall, shadow: false);
    place(_frame, const Offset(976, 440), 26, _DecorKind.wall, shadow: false);

    for (final x in [176.0, 400.0, 640.0, 848.0]) {
      corridorFormation(x, 272);
    }
    for (final x in [192.0, 448.0]) {
      corridorFormation(x, 400);
    }
    for (final x in [192.0, 448.0, 768.0]) {
      corridorFormation(x, 656);
    }

    place(
      _table,
      const Offset(768, 480),
      56,
      _DecorKind.floor,
      collider: base(const Offset(768, 480), 56, width: 58, height: 26),
    );
    for (final offset in [
      const Offset(716, 480),
      const Offset(820, 480),
      const Offset(768, 440),
      const Offset(768, 520),
    ]) {
      place(_chair, offset, 28, _DecorKind.floor);
    }
    place(
      _longTable,
      const Offset(660, 600),
      48,
      _DecorKind.floor,
      collider: base(const Offset(660, 600), 48, width: 50, height: 24),
    );
    place(_chair, const Offset(660, 556), 24, _DecorKind.floor);
    place(_chair, const Offset(702, 600), 24, _DecorKind.floor);
    place(
      _longTable,
      const Offset(876, 600),
      48,
      _DecorKind.floor,
      collider: base(const Offset(876, 600), 48, width: 50, height: 24),
    );
    place(_chair, const Offset(876, 556), 24, _DecorKind.floor);
    place(_chair, const Offset(834, 600), 24, _DecorKind.floor);

    place(_plant, const Offset(600, 452), 34, _DecorKind.floor);
    place(_plant, const Offset(936, 452), 34, _DecorKind.floor);
    place(
      _locker,
      const Offset(600, 612),
      42,
      _DecorKind.floor,
      collider: base(const Offset(600, 612), 42, width: 38, height: 20),
    );
    place(
      _locker,
      const Offset(936, 612),
      42,
      _DecorKind.floor,
      collider: base(const Offset(936, 612), 42, width: 38, height: 20),
    );

    final kitchen = _roomRect(4);
    for (final entry in <MapEntry<Image, double>>[
      MapEntry(_range, kitchen.left + 96),
      MapEntry(_island, kitchen.left + 160),
      MapEntry(_sink, kitchen.left + 224),
    ]) {
      final center = Offset(entry.value, kitchen.top + 48);
      place(
        entry.key,
        center,
        46,
        _DecorKind.floor,
        collider: base(center, 46, width: 42, height: 22),
      );
    }
    place(
      _frame,
      Offset(kitchen.left + 272, kitchen.top + 16),
      28,
      _DecorKind.wall,
      shadow: false,
    );
    place(
      _cabinet,
      Offset(kitchen.right - 36, kitchen.top + 120),
      42,
      _DecorKind.wall,
      shadow: false,
    );
    place(
      _herbRack,
      Offset(kitchen.right - 36, kitchen.top + 420),
      40,
      _DecorKind.wall,
      shadow: false,
    );
    for (final entry in <MapEntry<Image, double>>[
      MapEntry(_shelf, kitchen.top + 248),
      MapEntry(_cubby, kitchen.top + 548),
    ]) {
      final center = Offset(kitchen.right - 48, entry.value);
      place(
        entry.key,
        center,
        40,
        _DecorKind.floor,
        collider: base(center, 40, width: 38, height: 18),
      );
    }
    final prep = Offset(kitchen.left + 176, kitchen.top + 208);
    place(
      _longTable,
      prep,
      54,
      _DecorKind.floor,
      collider: base(prep, 54, width: 54, height: 24),
    );
    place(_chair, Offset(prep.dx, prep.dy - 44), 24, _DecorKind.floor);
    final leftCabinet = Offset(kitchen.left + 48, kitchen.top + 320);
    place(
      _locker,
      leftCabinet,
      42,
      _DecorKind.floor,
      collider: base(leftCabinet, 42, width: 38, height: 20),
    );
    final buffet = Offset(kitchen.left + 176, kitchen.bottom - 240);
    place(
      _counter,
      buffet,
      52,
      _DecorKind.floor,
      collider: base(buffet, 52, width: 50, height: 22),
    );
    final flour = Offset(kitchen.right - 48, kitchen.bottom - 80);
    place(
      _barrel,
      flour,
      40,
      _DecorKind.floor,
      collider: base(flour, 40, width: 38, height: 20),
    );
    final supply = Offset(kitchen.right - 80, kitchen.bottom - 48);
    place(
      _crate,
      supply,
      36,
      _DecorKind.floor,
      collider: base(supply, 36, width: 34, height: 18),
    );
    place(
      _plant,
      Offset(kitchen.left + 48, kitchen.bottom - 48),
      38,
      _DecorKind.floor,
    );
    place(
      _plant,
      Offset(kitchen.right - 40, kitchen.bottom - 168),
      34,
      _DecorKind.floor,
    );
    place(
      _rug,
      Offset(kitchen.left + 96, kitchen.bottom - 148),
      84,
      _DecorKind.rug,
      shadow: false,
    );

    final rightDecor = [_cubby, _counter, _barrel, _herbRack];
    for (var room = 0; room < 4; room++) {
      final rect = _roomRect(room);
      place(
        _frame,
        Offset(rect.center.dx, rect.top + 16),
        26,
        _DecorKind.wall,
        shadow: false,
      );
      final leftTop = Offset(rect.left + 52, rect.top + 72);
      place(
        _shelf,
        leftTop,
        38,
        _DecorKind.floor,
        collider: base(leftTop, 38, width: 36, height: 18),
      );
      final leftBottom = Offset(rect.left + 48, rect.top + 148);
      place(
        _locker,
        leftBottom,
        40,
        _DecorKind.floor,
        collider: base(leftBottom, 40, width: 38, height: 20),
      );
      final rightTop = Offset(rect.right - 52, rect.top + 72);
      place(
        _crate,
        rightTop,
        34,
        _DecorKind.floor,
        collider: base(rightTop, 34, width: 32, height: 18),
      );
      final rightBottom = Offset(rect.right - 52, rect.top + 148);
      place(
        rightDecor[room],
        rightBottom,
        38,
        _DecorKind.floor,
        collider: base(rightBottom, 38, width: 36, height: 18),
      );
      final tableX = room.isEven ? rect.left + 52 : rect.right - 52;
      final table = Offset(tableX, rect.bottom - 64);
      place(
        _table,
        table,
        26,
        _DecorKind.floor,
        collider: base(table, 26, width: 24, height: 14),
      );
      place(
        _chair,
        Offset(tableX + (room.isEven ? 28 : -28), table.dy),
        20,
        _DecorKind.floor,
      );
      place(
        _plant,
        Offset(
          room.isEven ? rect.left + 32 : rect.right - 32,
          rect.bottom - 40,
        ),
        30,
        _DecorKind.floor,
      );
    }

    for (var room = 5; room < 7; room++) {
      final rect = _roomRect(room);
      for (final x in [rect.left + 80, rect.right - 80]) {
        place(
          _frame,
          Offset(x, rect.top + 16),
          26,
          _DecorKind.wall,
          shadow: false,
        );
      }
      place(
        _cabinet,
        Offset(rect.left + 48, rect.top + 72),
        38,
        _DecorKind.wall,
        shadow: false,
      );
      final leftBottom = Offset(rect.left + 52, rect.bottom - 80);
      place(
        _shelf,
        leftBottom,
        40,
        _DecorKind.floor,
        collider: base(leftBottom, 40, width: 38, height: 18),
      );
      final leftTop = Offset(rect.left + 48, rect.top + 152);
      place(
        _locker,
        leftTop,
        42,
        _DecorKind.floor,
        collider: base(leftTop, 42, width: 38, height: 20),
      );
      final rightBottom = Offset(rect.right - 52, rect.bottom - 80);
      place(
        _cubby,
        rightBottom,
        38,
        _DecorKind.floor,
        collider: base(rightBottom, 38, width: 36, height: 18),
      );
      final rightTop = Offset(rect.right - 48, rect.top + 152);
      place(
        _crate,
        rightTop,
        34,
        _DecorKind.floor,
        collider: base(rightTop, 34, width: 32, height: 18),
      );
      final table = Offset(rect.left + 64, rect.bottom - 120);
      place(
        _table,
        table,
        26,
        _DecorKind.floor,
        collider: base(table, 26, width: 24, height: 14),
      );
      place(_chair, Offset(table.dx + 28, table.dy), 20, _DecorKind.floor);
      place(
        _plant,
        Offset(rect.left + 32, rect.top + 56),
        32,
        _DecorKind.floor,
      );
      place(
        _plant,
        Offset(rect.right - 32, rect.top + 56),
        30,
        _DecorKind.floor,
      );
    }

    for (var room = 7; room < 10; room++) {
      final rect = _roomRect(room);
      for (final x in [rect.left + 80, rect.right - 80]) {
        place(
          _frame,
          Offset(x, rect.top + 16),
          26,
          _DecorKind.wall,
          shadow: false,
        );
      }
      final leftBottom = Offset(rect.left + 48, rect.bottom - 56);
      place(
        _locker,
        leftBottom,
        40,
        _DecorKind.floor,
        collider: base(leftBottom, 40, width: 38, height: 20),
      );
      final leftTop = Offset(rect.left + 48, rect.top + 144);
      place(
        _cubby,
        leftTop,
        40,
        _DecorKind.floor,
        collider: base(leftTop, 40, width: 36, height: 18),
      );
      final rightBottom = Offset(rect.right - 48, rect.bottom - 56);
      place(
        _chest,
        rightBottom,
        34,
        _DecorKind.floor,
        collider: base(rightBottom, 34, width: 32, height: 18),
      );
      final rightTop = Offset(rect.right - 48, rect.top + 144);
      place(
        _barrel,
        rightTop,
        40,
        _DecorKind.floor,
        collider: base(rightTop, 40, width: 38, height: 20),
      );
      final table = Offset(rect.left + 68, rect.bottom - 144);
      place(
        _table,
        table,
        28,
        _DecorKind.floor,
        collider: base(table, 28, width: 26, height: 16),
      );
      place(_chair, Offset(table.dx - 28, table.dy), 20, _DecorKind.floor);
      place(
        _plant,
        Offset(rect.left + 32, rect.top + 64),
        32,
        _DecorKind.floor,
      );
      place(
        _plant,
        Offset(rect.right - 32, rect.top + 64),
        30,
        _DecorKind.floor,
      );
      if (room == 9) {
        final storeTable = Offset(rect.right - 96, rect.bottom - 160);
        place(
          _longTable,
          storeTable,
          52,
          _DecorKind.floor,
          collider: base(storeTable, 52, width: 52, height: 24),
        );
        place(
          _chair,
          Offset(storeTable.dx - 36, storeTable.dy),
          22,
          _DecorKind.floor,
        );
      }
    }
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

    final startCol = (spawn.x / cell).floor();
    final startRow = (spawn.y / cell).floor();
    final start = startRow * columns + startCol;
    if (!walkable(startCol, startRow)) return false;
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
        if (!walkable(next % columns, next ~/ columns)) continue;
        visited.add(next);
        queue.add(next);
      }
    }
    for (var room = 0; room < 10; room++) {
      if (isRoomLocked(room)) continue;
      final rect = _roomRect(room);
      final center =
          (rect.center.dy ~/ cell) * columns + (rect.center.dx ~/ cell);
      if (!visited.contains(center)) return false;
    }
    return true;
  }

  Rect _roomRect(int room) => _roomRects[room]!;

  Rect _doorRect(int room) {
    final rect = _roomRect(room);
    switch (_doorSides[room]!) {
      case _Side.top:
        return Rect.fromLTWH(
          rect.center.dx - doorW / 2,
          rect.top,
          doorW,
          innerWall,
        );
      case _Side.bottom:
        return Rect.fromLTWH(
          rect.center.dx - doorW / 2,
          rect.bottom - innerWall,
          doorW,
          innerWall,
        );
      case _Side.left:
        return Rect.fromLTWH(
          rect.left,
          rect.center.dy - doorW / 2,
          innerWall,
          doorW,
        );
      case _Side.right:
        return Rect.fromLTWH(
          rect.right - innerWall,
          rect.center.dy - doorW / 2,
          innerWall,
          doorW,
        );
    }
  }

  bool _isLockedRoom(int room) => room == 1 || room == 2 || room == 3;
  int _lockId(int room) => room - 1;

  @override
  void update(double dt) {
    super.update(dt);
    if (gamePaused) return;
    _blink += dt;
    if (toastTime > 0) toastTime -= dt;
    if (_lockMessageClock > 0) _lockMessageClock -= dt;
    if (_chefMessageClock > 0) _chefMessageClock -= dt;
    if (toastSignal.value > 0) {
      toastSignal.value = math.max(0, toastSignal.value - dt);
    }
    if (cooked) {
      if (!victoryReady) {
        _victoryDelay -= dt;
        if (_victoryDelay <= 0) {
          victoryReady = true;
          AudioService.instance.playEndingMusic();
          _notifyHud();
        }
      }
      return;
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
    _playerAnimation.update(dt, moving: moving);
    floorType = _floorAt(playerX, playerY);
    _unlockNearbyDoors();
    _checkPickups();
    _checkChefInteraction();
    hudRevision.value++;
  }

  String _floorAt(double x, double y) {
    if (_roomAt(x, y) == 4) return 'tile';
    if (_roomAt(x, y) != null) return 'stone';
    return 'wood';
  }

  int? _roomAt(double x, double y) {
    for (var room = 0; room < 10; room++) {
      if (_roomRect(room).contains(Offset(x, y))) return room;
    }
    return null;
  }

  void _moveWithCollision(double dx, double dy) {
    var nextX = (playerX + dx).clamp(footW / 2, worldW - footW / 2).toDouble();
    final nextRectX = Rect.fromCenter(
      center: Offset(nextX, playerY),
      width: footW,
      height: footH,
    );
    if (_collides(nextRectX)) {
      _notifyLockedDoor(nextRectX);
      nextX = playerX;
    }
    playerX = nextX;

    var nextY = (playerY + dy).clamp(footH / 2, worldH - footH / 2).toDouble();
    final nextRectY = Rect.fromCenter(
      center: Offset(playerX, nextY),
      width: footW,
      height: footH,
    );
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
      final room = entry.key == 4
          ? 5
          : entry.key == 5
          ? 6
          : entry.key;
      final key = lockedItems[entry.key];
      if (key != null && !openDoors.contains(key)) return;
      if (_roomAt(entry.value.x, entry.value.y) != room) return;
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

  void _checkChefInteraction() {
    if (cooked || _distance(chefSpot) > 46) return;
    if (items.length != 6) {
      if (_chefMessageClock <= 0) {
        _say('Kumpulkan semua 6 bahan mie ayam dulu, lalu bawa ke sini!');
        _chefMessageClock = 3.2;
      }
      return;
    }
    cooked = true;
    victoryReady = false;
    _victoryDelay = 1.2;
    AudioService.instance.play('unlock.wav');
    _say('Mie Ayam berhasil dibuat!');
    _notifyHud();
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
    playerX = spawn.x;
    playerY = spawn.y;
    items.clear();
    keys.clear();
    openDoors.clear();
    cooked = false;
    victoryReady = false;
    _victoryDelay = 0;
    _chefMessageClock = 0;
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
    final scale = math.min(size.x / 720, size.y / 420);
    final halfViewW = size.x / (2 * scale);
    final halfViewH = size.y / (2 * scale);
    final cameraX = worldW <= halfViewW * 2
        ? worldW / 2
        : playerX.clamp(halfViewW, worldW - halfViewW).toDouble();
    final cameraY = worldH <= halfViewH * 2
        ? worldH / 2
        : playerY.clamp(halfViewH, worldH - halfViewH).toDouble();
    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    canvas.scale(scale);
    canvas.translate(-cameraX, -cameraY);
    _drawMap(canvas);
    _drawPickups(canvas);
    _drawPlayer(canvas);
    _drawFurnitureLayer(canvas, true);
    canvas.restore();
  }

  void _drawMap(Canvas canvas) {
    final p = Paint()..filterQuality = FilterQuality.none;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, worldW, worldH),
      Paint()..color = const Color(0xff2f1b10),
    );
    for (final rect in _hubRects) {
      _drawFloor(canvas, rect, woodFloorDark, speckLight, speckDark, p, true);
    }
    for (var room = 0; room < 10; room++) {
      final color = room == 4
          ? kitchenFloor
          : room >= 7
          ? terracottaFloor
          : terracottaFloor;
      _drawFloor(
        canvas,
        _roomRect(room),
        color,
        speckLight,
        speckDark,
        p,
        true,
      );
    }

    for (final wall in _wallRects) {
      final vertical = wall.width <= wall.height;
      p.color = floorShadow;
      if (vertical) {
        canvas.drawRect(
          Rect.fromLTWH(wall.right, wall.top + 4, 7, wall.height),
          p,
        );
      } else {
        canvas.drawRect(
          Rect.fromLTWH(wall.left + 4, wall.bottom, wall.width - 8, 7),
          p,
        );
      }
    }
    for (final wall in _wallRects) {
      _drawWall(canvas, wall, p);
    }
    _drawWindows(canvas, p);
    for (var room = 0; room < 10; room++) {
      _drawDoor(canvas, _doorRect(room), room, p);
    }
    for (final opening in _extraOpenings) {
      _drawDoor(canvas, opening, null, p);
    }
    _drawBackdropDecor(canvas, p);
    _drawFurnitureLayer(canvas, false);

    _labelCentered(
      canvas,
      'Aula Tengah',
      _hubRects.last.center.dx,
      _hubRects.last.top + 12,
      12,
      const Color(0xfffff3d6),
    );
    for (var room = 0; room < 10; room++) {
      final rect = _roomRect(room);
      final labelY = room == 4
          ? rect.top + 44
          : room < 4
          ? rect.top + 18
          : rect.top + 60;
      final labelX = room == 4 ? rect.left + 120 : rect.center.dx;
      _labelCentered(
        canvas,
        _roomNames[room],
        labelX,
        labelY,
        12,
        const Color(0xfffff3d6),
      );
    }
  }

  void _drawFloor(
    Canvas canvas,
    Rect area,
    Color base,
    Color light,
    Color dark,
    Paint p,
    bool showGrout,
  ) {
    const plankW = 48.0;
    const plankH = 16.0;
    p.color = base;
    canvas.drawRect(area, p);
    final seams = Paint()
      ..color = grout
      ..strokeWidth = 1;
    final grain = Paint()..strokeWidth = 1;
    for (var row = 0; row * plankH < area.height; row++) {
      final y = area.top + row * plankH;
      final offset = row.isEven ? 0.0 : plankW / 2;
      for (var x = area.left - plankW + offset; x < area.right; x += plankW) {
        final left = math.max(x, area.left);
        final right = math.min(x + plankW, area.right);
        if (right <= left) continue;
        final hash = (x.toInt() * 73856093) ^ (row * 19349663);
        final shade = (hash & 3) / 3;
        p.color =
            Color.lerp(base, const Color(0xffe8c08a), shade * 0.16) ?? base;
        canvas.drawRect(Rect.fromLTWH(left, y, right - left, plankH), p);
        if (showGrout) {
          canvas.drawLine(
            Offset(left, y),
            Offset(left, math.min(y + plankH, area.bottom)),
            seams,
          );
          canvas.drawLine(Offset(left, y), Offset(right, y), seams);
        }
        for (var g = 0; g < 2; g++) {
          final gy = y + 4 + g * 6 + ((hash >> (5 + g * 3)) & 1);
          if (gy >= area.bottom) continue;
          grain.color = (hash & 1) == 0 ? light : dark;
          canvas.drawLine(Offset(left + 4, gy), Offset(right - 5, gy), grain);
        }
      }
    }
    canvas.drawRect(
      area,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.86,
          colors: [
            const Color(0x24fff3d6),
            const Color(0x00210f08),
            const Color(0x55210f08),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(area),
    );
  }

  void _drawWall(Canvas canvas, Rect wall, Paint p) {
    const band = 8.0;
    final vertical = wall.width <= wall.height;
    if (vertical) {
      p.color = wallTop;
      canvas.drawRect(Rect.fromLTWH(wall.left, wall.top, band, wall.height), p);
      p.color = wallShade;
      canvas.drawRect(
        Rect.fromLTWH(wall.left + band, wall.top, 2, wall.height),
        p,
      );
      p.color = wallFace;
      canvas.drawRect(
        Rect.fromLTWH(
          wall.left + band,
          wall.top,
          wall.width - band * 2,
          wall.height,
        ),
        p,
      );
      p.color = wallBottom;
      canvas.drawRect(
        Rect.fromLTWH(wall.right - band, wall.top, band, wall.height),
        p,
      );
      return;
    }
    p.color = wallTop;
    canvas.drawRect(Rect.fromLTWH(wall.left, wall.top, wall.width, band), p);
    p.color = wallShade;
    canvas.drawRect(
      Rect.fromLTWH(wall.left, wall.top + band, wall.width, 2),
      p,
    );
    p.color = wallFace;
    canvas.drawRect(
      Rect.fromLTWH(
        wall.left,
        wall.top + band,
        wall.width,
        wall.height - band * 2,
      ),
      p,
    );
    p.color = wallBottom;
    canvas.drawRect(
      Rect.fromLTWH(wall.left, wall.bottom - band, wall.width, band),
      p,
    );
  }

  void _drawWindows(Canvas canvas, Paint p) {
    for (final room in [0, 1, 2, 3, 5, 6]) {
      final rect = _roomRect(room);
      final y = room < 4 ? rect.bottom - innerWall + 4 : rect.top + 4;
      for (final x in [rect.left + 16, rect.right - 36]) {
        _drawGlassPane(canvas, Rect.fromLTWH(x, y, 20, innerWall - 8), p);
        _drawSpriteInRect(
          canvas,
          _window,
          Rect.fromLTWH(x, y, 20, innerWall - 8),
          p,
        );
      }
    }
    final kitchen = _roomRect(4);
    for (final y in [kitchen.top + 96, kitchen.top + 640]) {
      final rect = Rect.fromLTWH(kitchen.left + 4, y, innerWall - 8, 24);
      _drawGlassPane(canvas, rect, p);
      _drawSpriteInRect(canvas, _window, rect, p);
    }
  }

  void _drawGlassPane(Canvas canvas, Rect rect, Paint p) {
    p.color = glassFrame;
    canvas.drawRect(rect, p);
    final inner = rect.deflate(2);
    canvas.drawRect(
      inner,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [glass, const Color(0x22fff3d6)],
        ).createShader(inner),
    );
    p.color = brass;
    canvas.drawRect(
      Rect.fromLTWH(inner.center.dx - 0.5, inner.top, 1, inner.height),
      p,
    );
  }

  void _drawDoor(Canvas canvas, Rect opening, int? room, Paint p) {
    p.isAntiAlias = false;
    final horizontal = opening.width >= opening.height;
    final side = room == null ? _Side.bottom : _doorSides[room]!;
    final jamb = 5.0;

    final mat = _doorMat(opening, horizontal, side);
    p.color = doorPanelDark;
    canvas.drawRect(mat, p);
    p.color = doorPanelLight;
    canvas.drawRect(mat.deflate(1), p);

    p.color = doorFrame;
    canvas.drawRect(
      Rect.fromLTWH(opening.left, opening.top, jamb, opening.height),
      p,
    );
    canvas.drawRect(
      Rect.fromLTWH(opening.right - jamb, opening.top, jamb, opening.height),
      p,
    );
    canvas.drawRect(
      Rect.fromLTWH(opening.left, opening.top, opening.width, jamb),
      p,
    );
    p.color = brass;
    canvas.drawRect(
      Rect.fromLTWH(opening.left + 2, opening.top + 2, opening.width - 4, 1),
      p,
    );

    final inner = Rect.fromLTWH(
      opening.left + jamb,
      opening.top + jamb,
      opening.width - jamb * 2,
      opening.height - jamb,
    );
    if (room == null || !isRoomLocked(room)) return;

    final leaf = Rect.fromCenter(
      center: inner.center,
      width: math.min(inner.width, inner.height * .5),
      height: inner.height,
    );
    p.color = doorWood;
    canvas.drawRect(leaf, p);

    final panelHeight = (leaf.height - 8) / 2;
    for (var i = 0; i < 2; i++) {
      final panel = Rect.fromLTWH(
        leaf.left + 2,
        leaf.top + 3 + i * (panelHeight + 2),
        leaf.width - 4,
        panelHeight,
      );
      p.color = doorPanelDark;
      canvas.drawRect(panel, p);
      p.color = doorPanelLight;
      canvas.drawRect(panel.deflate(1), p);
    }

    p.color = brass;
    canvas.drawRect(Rect.fromLTWH(leaf.right - 5, leaf.center.dy - 3, 5, 6), p);
    _drawPixelLock(canvas, leaf.center, p);
  }

  Rect _doorMat(Rect opening, bool horizontal, _Side side) {
    if (horizontal) {
      final width = opening.width * .7;
      final top = side == _Side.top ? opening.top - 6 : opening.bottom + 2;
      return Rect.fromLTWH(opening.center.dx - width / 2, top, width, 4);
    }
    final height = opening.height * .7;
    return Rect.fromLTWH(
      opening.left - 6,
      opening.center.dy - height / 2,
      4,
      height,
    );
  }

  void _drawPixelLock(Canvas canvas, Offset center, Paint p) {
    final x = center.dx;
    final y = center.dy;
    p.color = brass;
    canvas.drawRect(Rect.fromLTWH(x - 5, y - 2, 10, 8), p);
    canvas.drawRect(Rect.fromLTWH(x - 4, y - 8, 8, 6), p);
    p.color = doorPanelDark;
    canvas.drawRect(Rect.fromLTWH(x - 2, y - 6, 4, 4), p);
    canvas.drawRect(Rect.fromLTWH(x - 1, y, 2, 3), p);
  }

  void _drawSpriteInRect(Canvas canvas, Image image, Rect rect, Paint p) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      rect,
      p,
    );
  }

  void _drawPixelRect(
    Canvas canvas,
    Paint p,
    double x,
    double y,
    double width,
    double height,
    Color color,
  ) {
    p.color = color;
    canvas.drawRect(Rect.fromLTWH(x, y, width, height), p);
  }

  void _drawChef(Canvas canvas, Paint p) {
    final x = chefSpot.x;
    final y = chefSpot.y;
    final bob = math.sin(_blink * 2.6) * 1.2;
    final top = y - 56 + bob;
    const skin = Color(0xffefbb8c);
    const shirt = Color(0xfff4efe2);
    const hat = Color(0xfffaf0dc);
    const apron = Color(0xff6e3e1a);
    const apronLight = Color(0xffa66836);
    p.isAntiAlias = false;

    _drawPixelRect(canvas, p, x - 17, y - 4, 34, 5, const Color(0x55210f08));
    _drawPixelRect(canvas, p, x - 15, top + 20, 30, 36, shirt);
    _drawPixelRect(canvas, p, x - 11, top + 26, 22, 28, apron);
    _drawPixelRect(canvas, p, x - 8, top + 30, 16, 4, apronLight);
    _drawPixelRect(canvas, p, x - 13, top + 8, 26, 18, skin);
    _drawPixelRect(canvas, p, x - 8, top + 15, 4, 3, const Color(0xff24120a));
    _drawPixelRect(canvas, p, x + 4, top + 15, 4, 3, const Color(0xff24120a));
    _drawPixelRect(canvas, p, x - 8, top + 21, 16, 3, const Color(0xff6b3a20));
    _drawPixelRect(canvas, p, x - 5, top + 25, 10, 2, const Color(0xff9c4d3a));
    _drawPixelRect(canvas, p, x - 18, top, 36, 8, hat);
    _drawPixelRect(canvas, p, x - 14, top - 6, 28, 6, hat);
    _drawPixelRect(canvas, p, x - 24, top + 24, 10, 16, shirt);
    _drawPixelRect(canvas, p, x - 32, top + 26, 10, 10, skin);
    _drawPixelRect(canvas, p, x - 35, top + 20, 5, 8, skin);
    _drawPixelRect(canvas, p, x + 15, top + 24, 9, 16, shirt);
    _drawPixelRect(canvas, p, x - 10, top + 56, 8, 4, apron);
    _drawPixelRect(canvas, p, x + 2, top + 56, 8, 4, apron);

    if (cooked) return;
    final markY = top - 28 + math.sin(_blink * 4) * 3;
    _drawPixelRect(canvas, p, x - 7, markY, 14, 20, const Color(0xff24120a));
    _drawPixelRect(
      canvas,
      p,
      x - 5,
      markY + 2,
      10,
      15,
      const Color(0xffffd447),
    );
    _drawPixelRect(canvas, p, x - 1, markY + 4, 2, 6, const Color(0xff24120a));
    _drawPixelRect(canvas, p, x - 1, markY + 12, 2, 2, const Color(0xff24120a));
  }

  void _drawDishReveal(Canvas canvas, Paint p) {
    final center = Offset(chefSpot.x + 34, chefSpot.y - 4);
    p.isAntiAlias = false;
    p.color = const Color(0x2bf2b84b);
    canvas.drawCircle(center, 40, p);
    p.color = const Color(0x55f2b84b);
    canvas.drawCircle(center, 28, p);
    p.color = const Color(0x88ffe08a);
    canvas.drawCircle(center, 18, p);
    _drawDecor(canvas, _itemSprites[6], center, 42, p);
    for (var i = 0; i < 6; i++) {
      final angle = _blink * 3 + i * 1.1;
      final size = 3.0 + (i % 2);
      _drawPixelRect(
        canvas,
        p,
        center.dx + math.cos(angle) * (30 + i * 3),
        center.dy + math.sin(angle) * (20 + i * 2),
        size,
        size,
        const Color(0xffffd447),
      );
    }
  }

  void _drawBackdropDecor(Canvas canvas, Paint p) {
    for (final decor in _decor) {
      if (decor.kind == _DecorKind.floor) continue;
      _drawDecor(
        canvas,
        decor.image,
        decor.center,
        decor.size,
        p,
        shadow: decor.shadow,
      );
    }
  }

  void _drawFurnitureLayer(Canvas canvas, bool foreground) {
    final p = Paint()..filterQuality = FilterQuality.none;
    for (final decor in _decor) {
      if (decor.kind != _DecorKind.floor) continue;
      if ((decor.depth > playerY) != foreground) continue;
      _drawDecor(
        canvas,
        decor.image,
        decor.center,
        decor.size,
        p,
        shadow: decor.shadow,
      );
    }
    if ((chefSpot.y > playerY) == foreground) {
      _drawChef(canvas, p);
      if (cooked) _drawDishReveal(canvas, p);
    }
  }

  void _drawDecor(
    Canvas canvas,
    Image image,
    Offset center,
    double size,
    Paint p, {
    bool shadow = true,
  }) {
    if (shadow) {
      p.color = const Color(0x55210f08);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy + size * .32),
          width: size * .92,
          height: size * .24,
        ),
        p,
      );
    }
    final ratio = image.width / image.height;
    final width = ratio >= 1 ? size : size * ratio;
    final height = ratio >= 1 ? size / ratio : size;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromCenter(center: center, width: width, height: height),
      Paint()
        ..color = const Color(0xffffffff)
        ..filterQuality = FilterQuality.none,
    );
  }

  void _drawPickups(Canvas canvas) {
    for (final entry in itemSpots.entries) {
      if (items.contains(entry.key)) continue;
      _drawPickupSprite(
        canvas,
        _itemSprites[entry.key],
        entry.value,
        tileSize,
        entry.key.toDouble() * .9,
      );
    }
    for (final entry in keySpots.entries) {
      if (keys.contains(entry.key)) continue;
      _drawPickupSprite(
        canvas,
        _keySprites[entry.key],
        entry.value,
        tileSize * .8,
        entry.key.toDouble() * 1.1 + 2.4,
      );
    }
  }

  void _drawPickupSprite(
    Canvas canvas,
    Image image,
    math.Point<double> spot,
    double size,
    double phase,
  ) {
    final bob = math.sin(_blink * 3.2 + phase) * 5.0;
    final center = Offset(spot.x, spot.y + bob);
    final pulse = (math.sin(_blink * 2.2 + phase) + 1) / 2;
    _drawGlow(canvas, center, size * (1.1 + pulse * .25), pulse);

    final lift = (5.0 - bob) / 10.0;
    final shadowScale = 1 - lift * .28;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(spot.x, spot.y + size * .32),
        width: size * .9 * shadowScale,
        height: size * .26 * shadowScale,
      ),
      Paint()..color = Color.fromARGB((90 - lift * 38).round(), 33, 15, 8),
    );

    final sourceWidth = image.width.toDouble();
    final sourceHeight = image.height.toDouble();
    final scale = math.min(size / sourceWidth, size / sourceHeight);
    final width = sourceWidth * scale;
    final height = sourceHeight * scale;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, sourceWidth, sourceHeight),
      Rect.fromCenter(center: center, width: width, height: height),
      Paint()..filterQuality = FilterQuality.none,
    );
    _drawSparkles(canvas, center, size * .52, phase);
  }

  void _drawGlow(Canvas canvas, Offset center, double radius, double pulse) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final gradient = RadialGradient(
      center: Alignment.center,
      colors: [
        Color.fromARGB((110 + pulse * 70).round(), 255, 226, 122),
        const Color(0x66ffe27a),
        const Color(0x00ffe27a),
      ],
      stops: const [0, .45, 1],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
  }

  void _drawSparkles(
    Canvas canvas,
    Offset center,
    double radius,
    double phase,
  ) {
    final p = Paint();
    for (var i = 0; i < 3; i++) {
      final twinkle = (math.sin(_blink * 4.8 + phase + i * 2.1) + 1) / 2;
      if (twinkle < .28) continue;
      final angle = phase + i * 2.094;
      final spark = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius * .55,
      );
      final length = 2 + twinkle * 3;
      p.color = Color.fromARGB((120 + twinkle * 110).round(), 255, 242, 180);
      canvas.drawRect(
        Rect.fromLTWH(spark.dx - length / 2, spark.dy - .8, length, 1.6),
        p,
      );
      canvas.drawRect(
        Rect.fromLTWH(spark.dx - .8, spark.dy - length / 2, 1.6, length),
        p,
      );
    }
  }

  void _drawPlayer(Canvas canvas) {
    _playerAnimation.render(
      canvas,
      x: playerX,
      y: playerY,
      facing: facing,
    );
  }

  void _labelCentered(
    Canvas canvas,
    String text,
    double centerX,
    double top,
    double size,
    Color color,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.bold,
          shadows: const [Shadow(color: Color(0xff241610), blurRadius: 3)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(centerX - painter.width / 2, top));
  }
}
