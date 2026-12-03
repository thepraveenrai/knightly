import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// The game's sound effects: recorded wood impacts from Kenney's CC0
/// "Impact Sounds" pack, prepared by `tool/build_sounds.py`.
enum MoveSound {
  move('move.wav'),
  capture('capture.wav'),
  castle('castle.wav'),
  check('check.wav'),
  gameEnd('game_end.wav');

  const MoveSound(this.file);
  final String file;
}

/// Plays a [MoveSound]. Swappable so tests and previews stay silent.
abstract interface class SoundPlayer {
  void play(MoveSound sound);
}

class SilentSoundPlayer implements SoundPlayer {
  const SilentSoundPlayer();
  @override
  void play(MoveSound sound) {}
}

/// Low-latency playback from pre-loaded pools, so rapid moves never wait on
/// file loading and overlapping sounds don't cut each other off.
class PooledSoundPlayer implements SoundPlayer {
  PooledSoundPlayer._(this._pools);

  final Map<MoveSound, AudioPool> _pools;

  /// Playback level: -1 dB from full scale (10^(-1/20)).
  static const _volume = 0.891;

  /// Loads every sound. Sounds mix with the user's music and respect the
  /// phone's silent mode.
  static Future<PooledSoundPlayer> create() async {
    await AudioPlayer.global.setAudioContext(
      AudioContextConfig(
        focus: AudioContextConfigFocus.mixWithOthers,
        respectSilence: true,
      ).build(),
    );
    final pools = <MoveSound, AudioPool>{};
    for (final s in MoveSound.values) {
      pools[s] = await AudioPool.createFromAsset(
        path: 'sounds/${s.file}',
        maxPlayers: 3,
        playerMode: PlayerMode.lowLatency,
      );
    }
    return PooledSoundPlayer._(pools);
  }

  @override
  void play(MoveSound sound) {
    final pool = _pools[sound];
    if (pool == null) return;
    // Never let audio problems affect the game.
    unawaited(pool.start(volume: _volume).then((_) {}, onError: (Object _) {}));
  }
}

/// App-wide sound output; replaced with a [PooledSoundPlayer] in `main()`.
abstract final class MoveSounds {
  static SoundPlayer player = const SilentSoundPlayer();
}
