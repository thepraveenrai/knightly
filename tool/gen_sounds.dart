// Synthesises Knightly's move sounds as 16-bit mono WAV files
// (assets/sounds/*.wav). Original, generated audio — no third-party assets.
//
// Run: dart run tool/gen_sounds.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const rate = 44100;

/// Deterministic noise so regenerated files are identical.
final _rng = math.Random(7);

/// A short percussive "tock": a pitched body that drops slightly in pitch,
/// plus a burst of filtered noise for the wooden attack.
List<double> tock({
  required double pitch,
  required double ms,
  double noise = 0.35,
  double decay = 38,
  double gain = 0.9,
}) {
  final n = (rate * ms / 1000).round();
  final out = List<double>.filled(n, 0);
  var lp = 0.0;
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / rate;
    final env = math.exp(-t * decay);
    final f = pitch * (1 + 0.35 * math.exp(-t * 60));
    phase += 2 * math.pi * f / rate;
    final body = math.sin(phase) + 0.35 * math.sin(2.02 * phase);
    // One-pole low-pass on white noise: a soft "knock".
    lp += 0.25 * ((_rng.nextDouble() * 2 - 1) - lp);
    final click = lp * math.exp(-t * 180);
    final attack = math.min(1.0, i / (rate * 0.0015));
    out[i] = gain * attack * (env * body * 0.6 + noise * click);
  }
  return out;
}

/// A soft bell: inharmonic partials with a slow decay.
List<double> chime(List<double> freqs, {double ms = 420, double gain = 0.5}) {
  final n = (rate * ms / 1000).round();
  final out = List<double>.filled(n, 0);
  for (var i = 0; i < n; i++) {
    final t = i / rate;
    final attack = math.min(1.0, i / (rate * 0.004));
    var s = 0.0;
    for (final f in freqs) {
      s += math.sin(2 * math.pi * f * t) * math.exp(-t * 7) +
          0.3 * math.sin(2 * math.pi * f * 2.76 * t) * math.exp(-t * 14);
    }
    out[i] = gain * attack * s / freqs.length;
  }
  return out;
}

List<double> silence(double ms) =>
    List<double>.filled((rate * ms / 1000).round(), 0);

List<double> mix(List<List<double>> parts) {
  final n = parts.map((p) => p.length).reduce(math.max);
  final out = List<double>.filled(n, 0);
  for (final p in parts) {
    for (var i = 0; i < p.length; i++) {
      out[i] += p[i];
    }
  }
  return out;
}

void writeWav(String path, List<double> samples) {
  // Normalise to -1 dBFS and fade out the last 8 ms to avoid clicks.
  final peak = samples.fold<double>(0, (m, s) => math.max(m, s.abs()));
  final scale = peak == 0 ? 0.0 : 0.89 / peak;
  final fade = (rate * 0.008).round();
  final pcm = Int16List(samples.length);
  for (var i = 0; i < samples.length; i++) {
    var s = samples[i] * scale;
    final fromEnd = samples.length - i;
    if (fromEnd < fade) s *= fromEnd / fade;
    pcm[i] = (s.clamp(-1.0, 1.0) * 32767).round();
  }
  final data = pcm.buffer.asUint8List();
  final header = ByteData(44)
    ..setUint32(0, 0x52494646) // "RIFF"
    ..setUint32(4, 36 + data.length, Endian.little)
    ..setUint32(8, 0x57415645) // "WAVE"
    ..setUint32(12, 0x666d7420) // "fmt "
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little)
    ..setUint32(36, 0x64617461) // "data"
    ..setUint32(40, data.length, Endian.little);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync([...header.buffer.asUint8List(), ...data]);
}

void main() {
  const dir = 'assets/sounds';
  writeWav('$dir/move.wav', tock(pitch: 520, ms: 110));
  writeWav(
    '$dir/capture.wav',
    mix([
      tock(pitch: 340, ms: 150, noise: 0.6, decay: 30, gain: 1),
      [...silence(18), ...tock(pitch: 620, ms: 90, noise: 0.25, gain: 0.55)],
    ]),
  );
  writeWav('$dir/castle.wav', [
    ...tock(pitch: 500, ms: 85),
    ...silence(45),
    ...tock(pitch: 470, ms: 110),
  ]);
  writeWav(
    '$dir/check.wav',
    mix([tock(pitch: 520, ms: 100, gain: 0.7), chime([1046.5, 1568], ms: 360)]),
  );
  // Warm C-major chime for the end of a game.
  writeWav('$dir/game_end.wav', [
    ...chime([523.25], ms: 160, gain: 0.45),
    ...chime([659.25], ms: 160, gain: 0.45),
    ...chime([783.99, 1046.5], ms: 700, gain: 0.55),
  ]);
  stdout.writeln('Wrote 5 sounds to $dir');
}
