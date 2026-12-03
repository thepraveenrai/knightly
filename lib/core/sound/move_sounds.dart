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

/// Low-latency playback from a fixed set of pre-loaded players.
///
/// Each sound gets [_voices] players that are reused round-robin, so rapid
/// moves can overlap without cutting each other off and nothing new is ever
/// created during a game. (audioplayers' `AudioPool` can't be used here: in
/// low-latency mode it never learns a sound finished, so it creates a new
/// native player for every move until the device runs out and audio stops.)
class PooledSoundPlayer implements SoundPlayer {
  PooledSoundPlayer._(this._players);

  final Map<MoveSound, List<AudioPlayer>> _players;
  final Map<MoveSound, int> _turn = {};

  /// The latest command queued for each player, so a stop never races the
  /// following play.
  final Map<AudioPlayer, Future<void>> _pending = {};

  static const _voices = 2;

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
    final players = <MoveSound, List<AudioPlayer>>{};
    for (final s in MoveSound.values) {
      players[s] = [for (var i = 0; i < _voices; i++) await _load(s)];
    }
    return PooledSoundPlayer._(players);
  }

  static Future<AudioPlayer> _load(MoveSound sound) async {
    final player = AudioPlayer();
    await player.setPlayerMode(PlayerMode.lowLatency);
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSource(AssetSource('sounds/${sound.file}'));
    await player.setVolume(_volume);
    return player;
  }

  @override
  void play(MoveSound sound) {
    final voices = _players[sound];
    if (voices == null || voices.isEmpty) return;
    final turn = _turn[sound] ?? 0;
    _turn[sound] = (turn + 1) % voices.length;
    final player = voices[turn];
    // Stop first: a low-latency player only restarts a sound from a fresh
    // stream. Never let audio problems affect the game.
    final previous = _pending[player] ?? Future<void>.value();
    final next = previous
        .then((_) async {
          await player.stop();
          await player.resume();
        })
        .catchError((Object _) {});
    _pending[player] = next;
  }
}

/// App-wide sound output; replaced with a [PooledSoundPlayer] in `main()`.
abstract final class MoveSounds {
  static SoundPlayer player = const SilentSoundPlayer();
}
