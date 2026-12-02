import 'package:audioplayers/audioplayers.dart';

class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  static const String _menuTrack = 'audio/beranda.wav';
  static const String _gameTrack = 'audio/ingame.wav';
  static const String _endingTrack = 'audio/ending.wav';

  final AudioPlayer _music = AudioPlayer();
  final AudioPlayer _effects = AudioPlayer();
  bool enabled = true;
  String? _desiredTrack;
  double _bgmVolume = 0.8;
  double _sfxVolume = 0.9;

  bool get isMusicPlaying => _music.state == PlayerState.playing;

  Future<void> playMenuMusic() async {
    _desiredTrack = _menuTrack;
    await _syncMusic();
  }

  Future<void> playGameMusic() async {
    _desiredTrack = _gameTrack;
    await _syncMusic();
  }

  Future<void> playEndingMusic() async {
    _desiredTrack = _endingTrack;
    await _syncMusic();
  }

  Future<void> stopMusic() async {
    _desiredTrack = null;
    await _syncMusic();
  }

  Future<void> setEnabled(bool value) async {
    if (enabled == value) return;
    enabled = value;
    await _syncMusic();
  }

  Future<void> setBgmVolume(double value) async {
    _bgmVolume = value.clamp(0.0, 1.0).toDouble();
    await _music.setVolume(_bgmVolume);
  }

  Future<void> setSfxVolume(double value) async {
    _sfxVolume = value.clamp(0.0, 1.0).toDouble();
    await _effects.setVolume(_sfxVolume);
  }

  Future<void> _syncMusic() async {
    final track = _desiredTrack;
    if (!enabled || track == null) {
      await _music.stop();
      return;
    }
    try {
      await _music.stop();
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(_bgmVolume);
      await _music.play(AssetSource(track));
    } catch (_) {
      // Browsers can reject autoplay until the first user interaction.
    }
  }

  Future<void> play(String file) async {
    await _effects.stop();
    await _effects.setVolume(_sfxVolume);
    await _effects.play(AssetSource('audio/$file'));
  }

  Future<void> dispose() async {
    await _music.dispose();
    await _effects.dispose();
  }
}
