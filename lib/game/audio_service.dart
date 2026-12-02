import 'package:audioplayers/audioplayers.dart';

class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  static const String _menuTrack = 'audio/beranda.wav';
  static const String _gameTrack = 'audio/ingame.wav';
  static const String _endingTrack = 'audio/ending.wav';

  final AudioPlayer _music = AudioPlayer();
  static const _sfxPoolSize = 4;
  static const _stepCooldown = Duration(milliseconds: 250);
  final List<AudioPlayer> _sfxPlayers = [];
  Future<void>? _sfxPoolReady;
  DateTime? _lastStepAt;
  int _nextSfxPlayer = 0;
  bool enabled = true;
  String? _desiredTrack;
  double _bgmVolume = 0.8;
  double _sfxVolume = 0.9;

  static final AudioContext _musicContext = AudioContext(
    android: AudioContextAndroid(
      audioFocus: AndroidAudioFocus.gain,
      contentType: AndroidContentType.music,
      usageType: AndroidUsageType.media,
    ),
  );

  static final AudioContext _sfxContext = AudioContext(
    android: AudioContextAndroid(
      audioFocus: AndroidAudioFocus.none,
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.assistanceSonification,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: {AVAudioSessionOptions.mixWithOthers},
    ),
  );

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
    await Future.wait(
      _sfxPlayers.map((player) => player.setVolume(_sfxVolume)),
    );
  }

  Future<void> _syncMusic() async {
    final track = _desiredTrack;
    if (!enabled || track == null) {
      await _music.stop();
      return;
    }
    try {
      await _music.stop();
      await _music.setAudioContext(_musicContext);
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(_bgmVolume);
      await _music.play(AssetSource(track));
    } catch (_) {
      // Browsers can reject autoplay until the first user interaction.
    }
  }

  Future<void> play(String file) async {
    final isStep = file.startsWith('step_');
    if (isStep) {
      final now = DateTime.now();
      final lastStep = _lastStepAt;
      if (lastStep != null && now.difference(lastStep) < _stepCooldown) {
        return;
      }
      _lastStepAt = now;
    }

    await _ensureSfxPool();
    if (_sfxPlayers.isEmpty) return;
    final player = _sfxPlayers[_nextSfxPlayer % _sfxPlayers.length];
    _nextSfxPlayer++;
    try {
      await player.stop();
      await player.setVolume(_sfxVolume);
      await player.play(AssetSource('audio/$file'));
    } catch (_) {
      // A failed short effect must never affect the music player.
    }
  }

  Future<void> _ensureSfxPool() {
    return _sfxPoolReady ??= _createSfxPool();
  }

  Future<void> _createSfxPool() async {
    for (var i = 0; i < _sfxPoolSize; i++) {
      final player = AudioPlayer();
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setAudioContext(_sfxContext);
      await player.setVolume(_sfxVolume);
      _sfxPlayers.add(player);
    }
  }

  Future<void> dispose() async {
    await _music.dispose();
    await Future.wait(_sfxPlayers.map((player) => player.dispose()));
  }
}
