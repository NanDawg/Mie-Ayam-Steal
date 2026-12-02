import 'package:flutter/foundation.dart';

class GameSettingsController extends ChangeNotifier {
  GameSettingsController._();

  static final GameSettingsController instance = GameSettingsController._();

  bool _isBgmEnabled = true;
  double _bgmVolume = 0.8;
  double _sfxVolume = 0.9;
  double _joystickScale = 1.0;

  bool get isBgmEnabled => _isBgmEnabled;
  double get bgmVolume => _bgmVolume;
  double get sfxVolume => _sfxVolume;
  double get joystickScale => _joystickScale;

  set isBgmEnabled(bool value) {
    if (_isBgmEnabled == value) return;
    _isBgmEnabled = value;
    notifyListeners();
  }

  set bgmVolume(double value) {
    final next = value.clamp(0.0, 1.0).toDouble();
    if (_bgmVolume == next) return;
    _bgmVolume = next;
    notifyListeners();
  }

  set sfxVolume(double value) {
    final next = value.clamp(0.0, 1.0).toDouble();
    if (_sfxVolume == next) return;
    _sfxVolume = next;
    notifyListeners();
  }

  set joystickScale(double value) {
    final next = value.clamp(0.7, 1.4).toDouble();
    if (_joystickScale == next) return;
    _joystickScale = next;
    notifyListeners();
  }

  void resetJoystickScale() => joystickScale = 1.0;
}
