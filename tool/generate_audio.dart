import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const int sampleRate = 22050;
const int bpm = 115;
const int bars = 8;
const int beatsPerBar = 4;
const int stepsPerBeat = 4;
const int stepsPerBar = beatsPerBar * stepsPerBeat;
const int totalSteps = bars * stepsPerBar;
const String outputPath = 'assets/audio/menu_bgm.wav';

const double stepDuration = 60 / bpm / stepsPerBeat;
const double loopDuration = totalSteps * stepDuration;

enum _Voice { lead, harmony, bass }

class _Note {
  const _Note(this.start, this.length, this.midi, this.voice, this.gain);

  final int start;
  final int length;
  final int midi;
  final _Voice voice;
  final double gain;
}

const List<(int, int, int)> _leadBar1 = [
  (0, 72, 3),
  (4, 76, 3),
  (8, 79, 4),
  (13, 76, 3),
];
const List<(int, int, int)> _leadBar2 = [
  (0, 69, 3),
  (4, 72, 3),
  (8, 76, 4),
  (13, 72, 3),
];
const List<(int, int, int)> _leadBar3 = [
  (0, 65, 3),
  (4, 69, 3),
  (8, 72, 4),
  (13, 69, 3),
];
const List<(int, int, int)> _leadBar4 = [
  (0, 67, 3),
  (4, 71, 3),
  (8, 74, 4),
  (13, 71, 3),
];
const List<(int, int, int)> _leadBar5 = [
  (0, 76, 2),
  (2, 79, 2),
  (4, 76, 2),
  (6, 72, 2),
  (9, 74, 3),
  (13, 76, 2),
];
const List<(int, int, int)> _leadBar6 = [
  (0, 72, 2),
  (2, 76, 2),
  (4, 69, 2),
  (6, 72, 2),
  (9, 76, 3),
  (13, 79, 2),
];
const List<(int, int, int)> _leadBar7 = [
  (0, 69, 2),
  (2, 72, 2),
  (4, 77, 2),
  (6, 72, 2),
  (9, 69, 3),
  (13, 72, 2),
];
const List<(int, int, int)> _leadBar8 = [
  (0, 71, 2),
  (2, 74, 2),
  (4, 79, 4),
  (9, 77, 2),
  (11, 76, 2),
  (14, 74, 1),
];

const List<List<(int, int, int)>> _leadBars = [
  _leadBar1,
  _leadBar2,
  _leadBar3,
  _leadBar4,
  _leadBar5,
  _leadBar6,
  _leadBar7,
  _leadBar8,
];

const List<int> _chordRoots = [60, 57, 53, 55, 60, 57, 53, 55];
const List<int> _arpeggioOffsets = [12, 16, 19, 16];

List<_Note> _buildScore() {
  final notes = <_Note>[];
  for (var bar = 0; bar < bars; bar++) {
    final barStart = bar * stepsPerBar;
    final root = _chordRoots[bar];

    for (final (step, pitch, length) in _leadBars[bar]) {
      notes.add(_Note(barStart + step, length, pitch, _Voice.lead, 0.19));
    }

    for (var i = 0; i < 4; i++) {
      notes.add(
        _Note(
          barStart + i * 4 + 2,
          2,
          root + _arpeggioOffsets[i],
          _Voice.harmony,
          0.12,
        ),
      );
    }

    final bassRoot = root - 12;
    const bassPattern = <(int, int, int)>[
      (0, 0, 4),
      (4, 7, 3),
      (8, 12, 4),
      (12, 7, 3),
    ];
    for (final (step, interval, length) in bassPattern) {
      notes.add(
        _Note(barStart + step, length, bassRoot + interval, _Voice.bass, 0.3),
      );
    }
  }
  return notes;
}

double _frequency(int midi) => (440 * math.pow(2, (midi - 69) / 12)).toDouble();

double _envelope(double local, double duration) {
  final attack = math.min(0.009, duration * 0.2);
  final release = math.min(0.05, duration * 0.35);
  if (local < attack) return local / attack;
  final tail = duration - local;
  if (tail < release) return tail / release;
  return 0.86;
}

double _softClip(double value) {
  final e = math.exp(2 * value);
  return (e - 1) / (e + 1);
}

double _square(double cycles) {
  final fraction = cycles - cycles.floor();
  return fraction < 0.5 ? 1.0 : -1.0;
}

double _triangle(double cycles) {
  final fraction = cycles - cycles.floor();
  final rise = fraction < 0.5 ? fraction * 2 : 2 - fraction * 2;
  return rise * 2 - 1;
}

double _wave(_Voice voice, double cycles) => switch (voice) {
  _Voice.lead => _square(cycles),
  _Voice.harmony => _triangle(cycles),
  _Voice.bass => _triangle(cycles) * 0.86 + _square(cycles * 2) * 0.14,
};

Uint8List _renderPcm(List<_Note> notes) {
  final sampleCount = (loopDuration * sampleRate).round();
  final pcm = Uint8List(sampleCount * 2);
  var lowPass = 0.0;

  for (var i = 0; i < sampleCount; i++) {
    final time = i / sampleRate;
    var mix = 0.0;

    for (final note in notes) {
      final start = note.start * stepDuration;
      final duration = note.length * stepDuration;
      final local = time - start;
      if (local < 0 || local >= duration) continue;
      final cycles = local * _frequency(note.midi);
      mix += _wave(note.voice, cycles) * _envelope(local, duration) * note.gain;
    }

    lowPass += 0.34 * (mix - lowPass);
    final value = (_softClip(lowPass * 1.35) * 0.82 * 32767).round();
    final clamped = math.max(-32768, math.min(32767, value));
    pcm[i * 2] = clamped & 0xff;
    pcm[i * 2 + 1] = (clamped >> 8) & 0xff;
  }
  return pcm;
}

void _writeWav(String path, Uint8List pcm) {
  final bytes = Uint8List(44 + pcm.length);
  final view = ByteData.sublistView(bytes);

  void ascii(int offset, String text) {
    final encoded = utf8.encode(text);
    for (var i = 0; i < encoded.length; i++) {
      bytes[offset + i] = encoded[i];
    }
  }

  ascii(0, 'RIFF');
  view.setUint32(4, 36 + pcm.length, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  view.setUint32(16, 16, Endian.little);
  view.setUint16(20, 1, Endian.little);
  view.setUint16(22, 1, Endian.little);
  view.setUint32(24, sampleRate, Endian.little);
  view.setUint32(28, sampleRate * 2, Endian.little);
  view.setUint16(32, 2, Endian.little);
  view.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  view.setUint32(40, pcm.length, Endian.little);
  bytes.setRange(44, 44 + pcm.length, pcm);

  Directory('assets/audio').createSync(recursive: true);
  File(path).writeAsBytesSync(bytes);
}

void main() {
  final pcm = _renderPcm(_buildScore());
  _writeWav(outputPath, pcm);
  stdout.writeln(
    'Generated $outputPath: ${loopDuration.toStringAsFixed(2)}s, '
    '${44 + pcm.length} bytes, ${sampleRate}Hz mono 16-bit, '
    '${bpm}BPM, seamless $bars-bar loop.',
  );
}
