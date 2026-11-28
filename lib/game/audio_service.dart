import 'package:audioplayers/audioplayers.dart';

class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  final AudioPlayer _music = AudioPlayer();
  final AudioPlayer _effects = AudioPlayer();
  bool enabled = true;

  Future<void> startMusic() async {
    if (!enabled) return;
    await _music.setReleaseMode(ReleaseMode.loop);
    await _music.setVolume(0.24);
    await _music.play(AssetSource('audio/bgm.wav'));
  }

  Future<void> setEnabled(bool value) async {
    enabled = value;
    if (value) {
      await startMusic();
    } else {
      await _music.pause();
    }
  }

  Future<void> play(String file) async {
    if (enabled || file != 'bgm.wav') {
      await _effects.stop();
      await _effects.play(AssetSource('audio/$file'));
    }
  }

  Future<void> dispose() async {
    await _music.dispose();
    await _effects.dispose();
  }
}
