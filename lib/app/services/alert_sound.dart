import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Plays the rest-timer alert (TIMER-6, foreground part). Behind an
/// interface so tests and the future background implementation (Phase 8)
/// can swap it.
abstract interface class AlertSound {
  Future<void> play();
}

/// Plays the bundled, self-made `assets/sounds/rest_done.wav` (TIMER-8).
/// Ducks other audio (music) instead of stopping it.
final class AssetAlertSound implements AlertSound {
  AssetAlertSound() : _player = AudioPlayer() {
    _player.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.duckOthers).build(),
    );
  }

  final AudioPlayer _player;

  @override
  Future<void> play() async {
    await _player.stop();
    await _player.play(AssetSource('sounds/rest_done.wav'));
  }

  Future<void> dispose() => _player.dispose();
}

final alertSoundProvider = Provider<AlertSound>((ref) {
  final sound = AssetAlertSound();
  ref.onDispose(sound.dispose);
  return sound;
});
