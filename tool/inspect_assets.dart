import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

void main() {
  _inspectCharacter('assets/character/char.png');
  _inspectTileset('assets/Atlases/Floors.png');
  _inspectTileset('assets/Atlases/Walls.png');
}

void _inspectCharacter(String path) {
  final image = _decodePng(File(path).readAsBytesSync());
  stdout.writeln('CHARACTER $path ${image.width}x${image.height}');
  final frameW = image.width ~/ 4;
  for (var col = 0; col < 4; col++) {
    final bounds = _alphaBounds(image, col * frameW, 0, frameW, image.height);
    stdout.writeln(
      '  direction-frame($col,0), source (${col * frameW},0,$frameW,${image.height}): $bounds',
    );
  }
}

void _inspectTileset(String path) {
  final image = _decodePng(File(path).readAsBytesSync());
  stdout.writeln('TILESET $path ${image.width}x${image.height}');
  final cols = image.width ~/ 16;
  final rows = image.height ~/ 16;
  for (var row = 0; row < rows; row++) {
    final occupied = <String>[];
    for (var col = 0; col < cols; col++) {
      final colors = <int, int>{};
      var visible = 0;
      for (var y = row * 16; y < (row + 1) * 16; y++) {
        for (var x = col * 16; x < (col + 1) * 16; x++) {
          final at = (y * image.width + x) * 4;
          final alpha = image.rgba[at + 3];
          if (alpha < 16) continue;
          visible++;
          final rgb =
              (image.rgba[at] << 16) |
              (image.rgba[at + 1] << 8) |
              image.rgba[at + 2];
          colors[rgb] = (colors[rgb] ?? 0) + 1;
        }
      }
      if (visible == 0) continue;
      final dominant = colors.entries
          .reduce((a, b) => a.value >= b.value ? a : b)
          .key;
      occupied.add(
        '($col,$row) #${dominant.toRadixString(16).padLeft(6, '0')}',
      );
    }
    if (occupied.isNotEmpty) {
      stdout.writeln('  row $row: ${occupied.join(' ')}');
    }
  }
  if (path.contains('Room_Builder')) {
    final candidates =
        <
          ({
            double score,
            int col,
            int row,
            int color,
            double variance,
            double edge,
          })
        >[];
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final pixels = <int>[];
        var edgeDiff = 0.0;
        var edgeCount = 0;
        for (var y = 0; y < 16; y++) {
          for (var x = 0; x < 16; x++) {
            final at = ((row * 16 + y) * image.width + col * 16 + x) * 4;
            if (image.rgba[at + 3] < 250) continue;
            pixels.add(
              (image.rgba[at] << 16) |
                  (image.rgba[at + 1] << 8) |
                  image.rgba[at + 2],
            );
            if (x == 15 || y == 15) continue;
            final next =
                ((row * 16 + y + (x == 15 ? 1 : 0)) * image.width +
                    col * 16 +
                    x +
                    (x == 15 ? 0 : 1)) *
                4;
            edgeDiff +=
                (image.rgba[at] - image.rgba[next]).abs() +
                (image.rgba[at + 1] - image.rgba[next + 1]).abs() +
                (image.rgba[at + 2] - image.rgba[next + 2]).abs();
            edgeCount++;
          }
        }
        if (pixels.length < 220) continue;
        final avg = List<double>.generate(
          3,
          (c) =>
              pixels
                  .map((rgb) => (rgb >> ((2 - c) * 8)) & 255)
                  .reduce((a, b) => a + b) /
              pixels.length,
        );
        var variance = 0.0;
        for (final rgb in pixels) {
          for (var c = 0; c < 3; c++) {
            final channel = (rgb >> ((2 - c) * 8)) & 255;
            variance += math.pow(channel - avg[c], 2);
          }
        }
        variance /= pixels.length * 3;
        final color =
            ((avg[0].round() << 16) | (avg[1].round() << 8) | avg[2].round());
        final edge = edgeCount == 0 ? 0.0 : edgeDiff / edgeCount;
        candidates.add((
          score: variance + edge * 2,
          col: col,
          row: row,
          color: color,
          variance: variance,
          edge: edge,
        ));
      }
    }
    candidates.sort((a, b) => a.score.compareTo(b.score));
    stdout.writeln(
      'LOW-VARIANCE FLOOR TILE CANDIDATES (choose according to actual pattern):',
    );
    for (final item in candidates.take(24)) {
      stdout.writeln(
        '  (${item.col},${item.row}) avg #${item.color.toRadixString(16).padLeft(6, '0')} variance ${item.variance.toStringAsFixed(1)} edge ${item.edge.toStringAsFixed(1)}',
      );
    }
  }
}

String _alphaBounds(_Png image, int x0, int y0, int width, int height) {
  var minX = width, minY = height, maxX = -1, maxY = -1;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      if (image.rgba[((y0 + y) * image.width + x0 + x) * 4 + 3] <= 16) continue;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
  }
  return maxX < 0
      ? 'empty'
      : '($minX,$minY)-($maxX,$maxY) ${maxX - minX + 1}x${maxY - minY + 1}';
}

class _Png {
  const _Png(this.width, this.height, this.rgba);
  final int width, height;
  final Uint8List rgba;
}

_Png _decodePng(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  var offset = 8;
  var width = 0, height = 0, bitDepth = 0, colorType = 0;
  final compressed = BytesBuilder();
  while (offset < bytes.length) {
    final length = data.getUint32(offset);
    final type = ascii.decode(bytes.sublist(offset + 4, offset + 8));
    final chunk = bytes.sublist(offset + 8, offset + 8 + length);
    if (type == 'IHDR') {
      final header = ByteData.sublistView(chunk);
      width = header.getUint32(0);
      height = header.getUint32(4);
      bitDepth = chunk[8];
      colorType = chunk[9];
    } else if (type == 'IDAT') {
      compressed.add(chunk);
    } else if (type == 'IEND') {
      break;
    }
    offset += length + 12;
  }
  if (bitDepth != 8 || (colorType != 6 && colorType != 2)) {
    throw UnsupportedError('PNG must be 8-bit RGB/RGBA: $bitDepth/$colorType');
  }
  final channels = colorType == 6 ? 4 : 3;
  final stride = width * channels;
  final raw = Uint8List.fromList(ZLibDecoder().convert(compressed.takeBytes()));
  final scanlines = Uint8List(height * stride);
  var rawAt = 0;
  for (var y = 0; y < height; y++) {
    final filter = raw[rawAt++];
    final rowStart = y * stride;
    for (var x = 0; x < stride; x++) {
      final value = raw[rawAt++];
      final left = x >= channels ? scanlines[rowStart + x - channels] : 0;
      final up = y > 0 ? scanlines[rowStart - stride + x] : 0;
      final upperLeft = y > 0 && x >= channels
          ? scanlines[rowStart - stride + x - channels]
          : 0;
      scanlines[rowStart + x] = switch (filter) {
        0 => value,
        1 => (value + left) & 255,
        2 => (value + up) & 255,
        3 => (value + ((left + up) >> 1)) & 255,
        4 => (value + _paeth(left, up, upperLeft)) & 255,
        _ => throw FormatException('Unsupported PNG filter $filter'),
      };
    }
  }
  final rgba = Uint8List(width * height * 4);
  for (var i = 0, j = 0; i < scanlines.length; i += channels, j += 4) {
    rgba[j] = scanlines[i];
    rgba[j + 1] = scanlines[i + 1];
    rgba[j + 2] = scanlines[i + 2];
    rgba[j + 3] = channels == 4 ? scanlines[i + 3] : 255;
  }
  return _Png(width, height, rgba);
}

int _paeth(int a, int b, int c) {
  final p = a + b - c;
  final pa = (p - a).abs(), pb = (p - b).abs(), pc = (p - c).abs();
  return pa <= pb && pa <= pc
      ? a
      : pb <= pc
      ? b
      : c;
}
