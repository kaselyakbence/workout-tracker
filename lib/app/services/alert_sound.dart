import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Plays the rest-timer alert (TIMER-6, foreground part). Behind an
/// interface so tests and the future background implementation (Phase 8)
/// can swap it.
abstract interface class AlertSound {
  Future<void> play();

  /// One short beep of the stopwatch: its last three seconds before the
  /// goal (TIME-7) and 3, 2, 1 before the start (TIME-17).
  Future<void> beep();

  /// The longer beep when the hold starts (TIME-17).
  Future<void> startBeep();
}

/// Plays the bundled, self-made `assets/sounds/rest_done.wav` (TIMER-8).
/// Ducks other audio (music) instead of stopping it.
final class AssetAlertSound implements AlertSound {
  AssetAlertSound() : _player = AudioPlayer(), _beeper = AudioPlayer() {
    final context = AudioContextConfig(
      focus: AudioContextConfigFocus.duckOthers,
    ).build();
    _player.setAudioContext(context);
    _beeper.setAudioContext(context);
  }

  final AudioPlayer _player;

  /// Its own player, so a beep never cuts the goal sound short.
  final AudioPlayer _beeper;

  @override
  Future<void> play() async {
    await _player.stop();
    await _player.play(AssetSource('sounds/rest_done.wav'));
  }

  /// The bundled, self-made `assets/sounds/hold_beep.wav`.
  @override
  Future<void> beep() => _beep('sounds/hold_beep.wav');

  /// The bundled, self-made `assets/sounds/hold_start.wav`, played exactly
  /// like the short beeps (Q103).
  @override
  Future<void> startBeep() => _beep('sounds/hold_start.wav');

  Future<void> _beep(String asset) async {
    await _beeper.stop();
    await _beeper.play(AssetSource(asset));
  }

  Future<void> dispose() async {
    await _player.dispose();
    await _beeper.dispose();
  }
}

final alertSoundProvider = Provider<AlertSound>((ref) {
  final sound = AssetAlertSound();
  ref.onDispose(sound.dispose);
  return sound;
});
