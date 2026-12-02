import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../game/audio_service.dart';
import '../game/game_settings.dart';
import 'app_dialog.dart';
import 'joystick_preview.dart';

class SettingsDialog extends StatelessWidget {
  const SettingsDialog({super.key, required this.settings});

  final GameSettingsController settings;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: settings,
    builder: (context, _) => AppDialog(
      title: 'Pengaturan',
      child: SizedBox(
        width: (MediaQuery.of(context).size.width - 72)
            .clamp(280.0, 376.0)
            .toDouble(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: (MediaQuery.of(context).size.height - 150)
                .clamp(220.0, 470.0)
                .toDouble(),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SectionLabel(label: 'AUDIO'),
                const SizedBox(height: 10),
                _ToggleRow(
                  icon: Icons.music_note_rounded,
                  title: 'Musik Latar (BGM)',
                  subtitle: settings.isBgmEnabled ? 'Aktif' : 'Nonaktif',
                  value: settings.isBgmEnabled,
                  onChanged: (value) {
                    settings.isBgmEnabled = value;
                    AudioService.instance.play('click.wav');
                  },
                ),
                const SizedBox(height: 12),
                _VolumeSlider(
                  icon: Icons.volume_up_rounded,
                  label: 'Volume Musik',
                  value: settings.bgmVolume,
                  onChanged: (value) => settings.bgmVolume = value,
                ),
                const SizedBox(height: 16),
                _VolumeSlider(
                  icon: Icons.graphic_eq_rounded,
                  label: 'Volume Efek Suara',
                  value: settings.sfxVolume,
                  onChanged: (value) => settings.sfxVolume = value,
                ),
                const SizedBox(height: 18),
                _SectionLabel(label: 'KONTROL'),
                const SizedBox(height: 10),
                _JoystickSlider(
                  value: settings.joystickScale,
                  onChanged: (value) => settings.joystickScale = value,
                  onReset: () {
                    settings.resetJoystickScale();
                    AudioService.instance.play('click.wav');
                  },
                ),
                const SizedBox(height: 14),
                Container(
                  height: 186,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0x99110a06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0x33f5b942)),
                  ),
                  child: JoystickPreview(scale: settings.joystickScale),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 42,
                  child: ElevatedButton(
                    onPressed: () {
                      AudioService.instance.play('click.wav');
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      foregroundColor: const Color(0xff24150e),
                      backgroundColor: const Color(0xfff5b942),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: GoogleFonts.getFont(
                        'Outfit',
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                        fontSize: 14,
                      ),
                    ),
                    child: const Text('TUTUP'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: GoogleFonts.getFont(
      'Outfit',
      textStyle: const TextStyle(
        color: Color(0xfff5b942),
        fontWeight: FontWeight.w700,
        letterSpacing: 2.2,
      ),
      fontSize: 10,
    ),
  );
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: const Color(0xfff5b942), size: 20),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Color(0xfff6e7c8),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(color: Color(0xffbfa886), fontSize: 10),
            ),
          ],
        ),
      ),
      Switch(
        value: value,
        activeThumbColor: const Color(0xfff5b942),
        inactiveThumbColor: const Color(0xff8a7763),
        inactiveTrackColor: const Color(0x33241a12),
        onChanged: onChanged,
      ),
    ],
  );
}

class _VolumeSlider extends StatelessWidget {
  const _VolumeSlider({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Icon(icon, color: const Color(0xffffd98a), size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xfff6e7c8), fontSize: 12),
            ),
          ),
          Text(
            '${(value * 100).round()}%',
            style: const TextStyle(
              color: Color(0xfff5b942),
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
      const SizedBox(height: 2),
      _smoothSlider(
        value: value,
        min: 0,
        max: 1,
        onChanged: onChanged,
        onChangeEnd: (_) => AudioService.instance.play('click.wav'),
      ),
    ],
  );
}

class _JoystickSlider extends StatelessWidget {
  const _JoystickSlider({
    required this.value,
    required this.onChanged,
    required this.onReset,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const Icon(Icons.gamepad_rounded, color: Color(0xffffd98a), size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Ukuran Tombol Joystick',
              style: const TextStyle(color: Color(0xfff6e7c8), fontSize: 12),
            ),
          ),
          Text(
            '${(value * 100).round()}%',
            style: const TextStyle(
              color: Color(0xfff5b942),
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: onReset,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xfff5b942),
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 24),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Reset (100%)', style: TextStyle(fontSize: 11)),
          ),
        ],
      ),
      const SizedBox(height: 2),
      _smoothSlider(
        value: value,
        min: 0.7,
        max: 1.4,
        onChanged: onChanged,
        onChangeEnd: (_) => AudioService.instance.play('click.wav'),
      ),
      const SizedBox(height: 2),
      Text(
        '${value.toStringAsFixed(1)}x',
        textAlign: TextAlign.right,
        style: const TextStyle(color: Color(0xffbfa886), fontSize: 10),
      ),
    ],
  );
}

Widget _smoothSlider({
  required double value,
  required double min,
  required double max,
  required ValueChanged<double> onChanged,
  required ValueChanged<double> onChangeEnd,
}) => SliderTheme(
  data: SliderThemeData(
    trackHeight: 4,
    activeTrackColor: const Color(0xfff5b942),
    inactiveTrackColor: const Color(0x66402e20),
    thumbColor: const Color(0xfff6e7c8),
    overlayColor: const Color(0x33f5b942),
    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
    overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
  ),
  child: Slider(
    value: value,
    min: min,
    max: max,
    onChanged: onChanged,
    onChangeEnd: onChangeEnd,
  ),
);
