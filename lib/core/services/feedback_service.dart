import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'key_value_store.dart';

enum Sfx { tap, turn, flow, bloom, undo, hint, win }

abstract interface class SoundPlayer {
  void play(Sfx sound);
}

class SilentPlayer implements SoundPlayer {
  const SilentPlayer();

  @override
  void play(Sfx sound) {}
}

/// Plays the bundled effects, keeping one reusable player per sound.
class AssetSoundPlayer implements SoundPlayer {
  final Map<Sfx, AudioPlayer> _players = {};

  @override
  void play(Sfx sound) => unawaited(_play(sound));

  Future<void> _play(Sfx sound) async {
    try {
      var player = _players[sound];
      if (player == null) {
        player = _players[sound] = AudioPlayer();
        await player.setAudioContext(AudioContextConfig(
          focus: AudioContextConfigFocus.mixWithOthers,
          respectSilence: true,
        ).build());
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource('sfx/${sound.name}.wav'));
      }
      await player.stop();
      await player.resume();
    } catch (error) {
      // A missing audio device must never interrupt a puzzle.
      debugPrint('Sound ${sound.name} unavailable: $error');
    }
  }
}

/// Sound and vibration, with the player's saved on/off choices.
class FeedbackService extends ChangeNotifier {
  FeedbackService(this._store, this._player)
      : _sound = _store.read(_soundKey) != 'off',
        _haptics = _store.read(_hapticsKey) != 'off';

  static const _soundKey = 'settings.sound';
  static const _hapticsKey = 'settings.haptics';

  final KeyValueStore _store;
  final SoundPlayer _player;
  bool _sound;
  bool _haptics;

  bool get soundOn => _sound;
  bool get hapticsOn => _haptics;

  void toggleSound() {
    _sound = !_sound;
    unawaited(_store.write(_soundKey, _sound ? 'on' : 'off'));
    play(Sfx.tap);
    notifyListeners();
  }

  void toggleHaptics() {
    _haptics = !_haptics;
    unawaited(_store.write(_hapticsKey, _haptics ? 'on' : 'off'));
    if (_haptics) unawaited(HapticFeedback.mediumImpact());
    notifyListeners();
  }

  void play(Sfx sound) {
    if (_sound) _player.play(sound);
    if (!_haptics) return;
    switch (sound) {
      case Sfx.win:
        unawaited(HapticFeedback.heavyImpact());
      case Sfx.bloom || Sfx.hint:
        unawaited(HapticFeedback.mediumImpact());
      case Sfx.flow:
        break;
      case Sfx.tap || Sfx.turn || Sfx.undo:
        unawaited(HapticFeedback.lightImpact());
    }
  }
}
