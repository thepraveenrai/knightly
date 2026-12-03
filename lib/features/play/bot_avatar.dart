import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../chess/chess.dart';
import '../../core/theme/knightly_colors.dart';

/// Which character a bot is drawn as.
enum _Look {
  pip,
  rookie,
  pawnelope,
  ada,
  fork,
  gambit,
  castellan,
  duchess,
  baron,
  knightfall,

  /// Knightly Engine: the app's own logo, not a drawn character.
  engine,
}

/// Each bot's character and portrait background (light to dark as strength
/// rises).
const _looks = <String, (_Look, Color)>{
  'pip': (_Look.pip, KnightlyColors.goldSoft),
  'rookie': (_Look.rookie, KnightlyColors.gold),
  'pawnelope': (_Look.pawnelope, Color(0xFFE7B8A6)),
  'ada': (_Look.ada, KnightlyColors.success),
  'fork': (_Look.fork, Color(0xFF6D8DAE)),
  'gambit': (_Look.gambit, KnightlyColors.slate),
  'castellan': (_Look.castellan, Color(0xFF7D604A)),
  'duchess': (_Look.duchess, KnightlyColors.navySoft),
  'baron': (_Look.baron, Color(0xFF5A3D5F)),
  'knightfall': (_Look.knightfall, KnightlyColors.navy),
};

/// Knightly Engine wears the app logo on the logo's own slate background.
const _engineLook = (_Look.engine, Color(0xFF2F363E));

(_Look, Color) _lookFor(BotProfile bot) =>
    Bots.isCustom(bot.id) ? _engineLook : _looks[bot.id] ?? _looks['pip']!;

/// A bot's animated character portrait: a chess-piece character that
/// gently bobs and blinks.
///
/// Every bot has its own character, from Pip the pawn to Knightfall the
/// king; Knightly Engine (any rating) is the Knightly logo itself.
class BotAvatar extends StatefulWidget {
  const BotAvatar({
    super.key,
    required this.bot,
    this.size = 38,
    this.active = false,
  });

  final BotProfile bot;
  final double size;
  final bool active;

  /// Turned off in tests, where an endless idle animation would keep
  /// `pumpAndSettle` from settling.
  static bool animate = true;

  @override
  State<BotAvatar> createState() => _BotAvatarState();
}

class _BotAvatarState extends State<BotAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );

  @override
  void initState() {
    super.initState();
    if (BotAvatar.animate) _idle.repeat();
  }

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (look, tint) = _lookFor(widget.bot);
    final size = widget.size;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      label: '${widget.bot.name} portrait',
      image: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(size * 0.32),
          border: Border.all(
            color: widget.active ? KnightlyColors.gold : Colors.transparent,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: RepaintBoundary(
          child: look == _Look.engine
              ? _EngineMark(
                  size: size,
                  idle: reduceMotion
                      ? const AlwaysStoppedAnimation(0.25)
                      : _idle,
                )
              : CustomPaint(
                  painter: _CharacterPainter(
                    look: look,
                    idle: reduceMotion
                        ? const AlwaysStoppedAnimation(0.25)
                        : _idle,
                  ),
                ),
        ),
      ),
    );
  }
}

class _CharacterPainter extends CustomPainter {
  _CharacterPainter({required this.look, required this.idle})
    : super(repaint: idle);

  final _Look look;
  final Animation<double> idle;

  static const _ink = KnightlyColors.navy;
  static const _cheek = Color(0x66E58A7A);

  @override
  void paint(Canvas canvas, Size size) {
    final t = idle.value;
    // Each character moves on its own beat so a row of them never syncs.
    final phase = (t + look.index * 0.37) % 1.0;
    final bob = math.sin(phase * 2 * math.pi) * 2.2;
    final blink = phase > 0.62 && phase < 0.66;

    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    // Characters stand slightly below centre, feet just off the frame.
    canvas.translate(0, 8 + bob);
    switch (look) {
      case _Look.pip:
        _pawn(canvas, blink, phase);
      case _Look.rookie:
        _rook(canvas, blink);
      case _Look.pawnelope:
        _pawnelope(canvas, blink, phase);
      case _Look.ada:
        _bishop(canvas, blink);
      case _Look.fork:
        _professor(canvas, blink);
      case _Look.gambit:
        _knight(canvas, blink);
      case _Look.castellan:
        _castellan(canvas, blink, phase);
      case _Look.duchess:
        _queen(canvas, blink);
      case _Look.baron:
        _baron(canvas, blink);
      case _Look.knightfall:
        _king(canvas, blink, phase);
      case _Look.engine:
        break; // Drawn by _EngineMark.
    }
    canvas.restore();
  }

  // ── Shared pieces of drawing ─────────────────────────────────────────────

  static Paint _fill(Color c) => Paint()..color = c;

  static Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// Fills [path] with [body] and outlines it.
  static void _shape(Canvas c, Path path, Color body, {Color line = _ink}) {
    c
      ..drawPath(path, _fill(body))
      ..drawPath(path, _stroke(line, 3));
  }

  static void _base(Canvas c, Color body, {Color line = _ink}) {
    final r = RRect.fromLTRBR(24, 80, 76, 92, const Radius.circular(5));
    c
      ..drawRRect(r, _fill(body))
      ..drawRRect(r, _stroke(line, 3));
  }

  /// Two eyes, a smile and rosy cheeks.
  static void _face(
    Canvas c,
    Offset centre, {
    required bool blink,
    double spread = 6,
    double eye = 3,
    Color color = _ink,
    bool cheeks = true,
    bool smile = true,
  }) {
    for (final dx in [-spread, spread]) {
      final e = centre.translate(dx, 0);
      if (blink) {
        c.drawLine(
          e.translate(-eye, 0),
          e.translate(eye, 0),
          _stroke(color, 2),
        );
      } else {
        c
          ..drawOval(
            Rect.fromCenter(center: e, width: eye * 2, height: eye * 2.5),
            _fill(color),
          )
          ..drawCircle(
            e.translate(-0.9, -1.2),
            eye * 0.32,
            _fill(Colors.white),
          );
      }
    }
    if (cheeks) {
      for (final dx in [-spread - 4, spread + 4]) {
        c.drawCircle(centre.translate(dx, 5), 2.6, _fill(_cheek));
      }
    }
    if (smile) {
      c.drawArc(
        Rect.fromCenter(center: centre.translate(0, 5), width: 7, height: 5),
        0.2,
        math.pi - 0.4,
        false,
        _stroke(color, 2),
      );
    }
  }

  // ── Characters ───────────────────────────────────────────────────────────

  /// Pip: a little pawn with a sprout on top (just starting out).
  void _pawn(Canvas c, bool blink, double phase, {bool sprout = true}) {
    const body = KnightlyColors.ivory;
    if (sprout) {
      // Sprout sways.
      final sway = math.sin(phase * 4 * math.pi) * 2;
      c.drawLine(
        const Offset(50, 20),
        Offset(50 + sway, 11),
        _stroke(_ink, 2.4),
      );
      c.save();
      c.translate(50 + sway, 11);
      c.rotate(-0.6);
      c.drawOval(
        Rect.fromCenter(center: const Offset(5, 0), width: 11, height: 6),
        _fill(KnightlyColors.success),
      );
      c.restore();
    }

    _shape(
      c,
      Path()
        ..moveTo(39, 56)
        ..quadraticBezierTo(37, 71, 29, 80)
        ..lineTo(71, 80)
        ..quadraticBezierTo(63, 71, 61, 56)
        ..close(),
      body,
    );
    _shape(
      c,
      Path()
        ..addRRect(RRect.fromLTRBR(35, 51, 65, 58, const Radius.circular(3))),
      body,
    );
    _shape(
      c,
      Path()
        ..addOval(Rect.fromCircle(center: const Offset(50, 36), radius: 17)),
      body,
    );
    _face(c, const Offset(50, 35), blink: blink, spread: 6);
    _base(c, body);
  }

  /// Rook-ie: a sturdy little tower.
  void _rook(
    Canvas c,
    bool blink, {
    Color body = KnightlyColors.ivory,
    bool bricks = true,
    bool smile = true,
  }) {
    _shape(
      c,
      Path()
        ..moveTo(27, 14)
        ..lineTo(37, 14)
        ..lineTo(37, 21)
        ..lineTo(45, 21)
        ..lineTo(45, 14)
        ..lineTo(55, 14)
        ..lineTo(55, 21)
        ..lineTo(63, 21)
        ..lineTo(63, 14)
        ..lineTo(73, 14)
        ..lineTo(73, 33)
        ..lineTo(66, 33)
        ..lineTo(66, 73)
        ..lineTo(72, 80)
        ..lineTo(28, 80)
        ..lineTo(34, 73)
        ..lineTo(34, 33)
        ..lineTo(27, 33)
        ..close(),
      body,
    );
    // Brick line.
    if (bricks) {
      c.drawLine(
        const Offset(36, 64),
        const Offset(64, 64),
        _stroke(_ink, 1.6),
      );
    }
    _face(c, const Offset(50, 46), blink: blink, spread: 7, smile: smile);
    _base(c, body);
  }

  /// Bishop Ada: a bishop with round spectacles.
  void _bishop(Canvas c, bool blink) {
    const body = KnightlyColors.ivory;
    _shape(
      c,
      Path()
        ..moveTo(40, 56)
        ..quadraticBezierTo(38, 71, 30, 80)
        ..lineTo(70, 80)
        ..quadraticBezierTo(62, 71, 60, 56)
        ..close(),
      body,
    );
    _shape(
      c,
      Path()
        ..addRRect(RRect.fromLTRBR(36, 51, 64, 57, const Radius.circular(3))),
      body,
    );
    _shape(
      c,
      Path()
        ..moveTo(50, 12)
        ..cubicTo(68, 24, 68, 44, 59, 51)
        ..lineTo(41, 51)
        ..cubicTo(32, 44, 32, 24, 50, 12)
        ..close(),
      body,
    );
    _shape(
      c,
      Path()..addOval(Rect.fromCircle(center: const Offset(50, 10), radius: 4)),
      body,
    );
    // Mitre slit.
    c.drawLine(const Offset(55, 19), const Offset(48, 28), _stroke(_ink, 2.2));
    _face(c, const Offset(50, 38), blink: blink, spread: 6, eye: 2.4);
    // Spectacles.
    final glasses = _stroke(_ink, 1.8);
    c
      ..drawCircle(const Offset(44, 38), 5, glasses)
      ..drawCircle(const Offset(56, 38), 5, glasses)
      ..drawLine(const Offset(49, 38), const Offset(51, 38), glasses);
    _base(c, body);
  }

  /// Sir Gambit: a bold knight with a golden mane.
  void _knight(Canvas c, bool blink, {Color mane = KnightlyColors.gold}) {
    const body = KnightlyColors.ivory;
    final head = Path()
      ..moveTo(68, 80)
      ..lineTo(30, 80)
      ..cubicTo(32, 70, 38, 62, 44, 56)
      ..lineTo(32, 53)
      ..cubicTo(24, 51, 21, 44, 26, 39)
      ..lineTo(39, 25)
      ..cubicTo(41, 19, 45, 14, 51, 12)
      ..lineTo(54, 17)
      ..cubicTo(66, 20, 73, 34, 71, 50)
      ..cubicTo(70, 62, 66, 70, 68, 80)
      ..close();
    _shape(c, head, body);
    // Mane.
    c.drawPath(
      Path()
        ..moveTo(55, 18)
        ..cubicTo(64, 23, 69, 34, 68, 48)
        ..cubicTo(67, 60, 64, 70, 66, 78),
      _stroke(mane, 5),
    );
    // Ear.
    _shape(
      c,
      Path()
        ..moveTo(48, 15)
        ..lineTo(51, 5)
        ..lineTo(55, 16)
        ..close(),
      body,
    );
    // Eye (profile), nostril and a confident smirk.
    const eye = Offset(44, 31);
    if (blink) {
      c.drawLine(eye.translate(-3, 0), eye.translate(3, 0), _stroke(_ink, 2));
    } else {
      c
        ..drawOval(
          Rect.fromCenter(center: eye, width: 6, height: 7.5),
          _fill(_ink),
        )
        ..drawCircle(eye.translate(-0.9, -1.2), 1, _fill(Colors.white));
    }
    c
      ..drawCircle(const Offset(29, 43), 1.8, _fill(_ink))
      ..drawArc(
        Rect.fromCenter(center: const Offset(35, 47), width: 8, height: 5),
        0.3,
        math.pi * 0.6,
        false,
        _stroke(_ink, 2),
      )
      ..drawCircle(const Offset(39, 38), 2.6, _fill(_cheek));
    _base(c, body);
  }

  /// The Duchess: a regal queen with lashes and a golden crown.
  void _queen(Canvas c, bool blink) {
    const body = KnightlyColors.ivory;
    _shape(
      c,
      Path()
        ..moveTo(36, 40)
        ..lineTo(64, 40)
        ..quadraticBezierTo(62, 64, 70, 80)
        ..lineTo(30, 80)
        ..quadraticBezierTo(38, 64, 36, 40)
        ..close(),
      body,
    );
    const crown = KnightlyColors.gold;
    _shape(
      c,
      Path()
        ..moveTo(28, 20)
        ..lineTo(37, 32)
        ..lineTo(40, 18)
        ..lineTo(46, 31)
        ..lineTo(50, 16)
        ..lineTo(54, 31)
        ..lineTo(60, 18)
        ..lineTo(63, 32)
        ..lineTo(72, 20)
        ..lineTo(66, 41)
        ..lineTo(34, 41)
        ..close(),
      crown,
    );
    for (final x in [28.0, 40.0, 50.0, 60.0, 72.0]) {
      final y = x == 50 ? 14.0 : (x == 40 || x == 60 ? 16.0 : 18.0);
      _shape(
        c,
        Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: 3.4)),
        crown,
      );
    }
    _face(c, const Offset(50, 54), blink: blink, spread: 6, eye: 2.6);
    // Lashes.
    if (!blink) {
      for (final dx in [-6.0, 6.0]) {
        final side = dx.sign;
        c.drawLine(
          Offset(50 + dx + side * 2.2, 51),
          Offset(50 + dx + side * 4.4, 49),
          _stroke(_ink, 1.6),
        );
      }
    }
    _base(c, body);
  }

  /// Knightfall: a stern dark king with glowing eyes.
  void _king(Canvas c, bool blink, double phase) {
    const body = Color(0xFF2E4058);
    const line = KnightlyColors.gold;
    // Cross.
    final cross = _fill(line);
    c
      ..drawRRect(
        RRect.fromLTRBR(47, 3, 53, 20, const Radius.circular(1.5)),
        cross,
      )
      ..drawRRect(
        RRect.fromLTRBR(42, 8, 58, 13, const Radius.circular(1.5)),
        cross,
      );
    _shape(
      c,
      Path()
        ..moveTo(36, 40)
        ..lineTo(64, 40)
        ..quadraticBezierTo(62, 64, 70, 80)
        ..lineTo(30, 80)
        ..quadraticBezierTo(38, 64, 36, 40)
        ..close(),
      body,
      line: line,
    );
    _shape(
      c,
      Path()
        ..moveTo(29, 22)
        ..quadraticBezierTo(50, 14, 71, 22)
        ..lineTo(66, 41)
        ..lineTo(34, 41)
        ..close(),
      body,
      line: line,
    );
    // Eyes glow softly.
    final glow = 0.75 + 0.25 * math.sin(phase * 2 * math.pi);
    final eyeColor = Color.lerp(
      KnightlyColors.goldDeep,
      KnightlyColors.goldSoft,
      glow,
    )!;
    _face(
      c,
      const Offset(50, 55),
      blink: blink,
      spread: 6,
      eye: 2.6,
      color: eyeColor,
      cheeks: false,
      smile: false,
    );
    // Stern brows and a flat mouth.
    final brow = _stroke(line, 2.2);
    c
      ..drawLine(const Offset(40, 48), const Offset(47, 51), brow)
      ..drawLine(const Offset(60, 48), const Offset(53, 51), brow)
      ..drawLine(const Offset(46, 63), const Offset(54, 63), brow);
    _base(c, body, line: line);
  }

  /// Pawnelope: a pawn with a ribbon bow and a swinging ponytail.
  void _pawnelope(Canvas c, bool blink, double phase) {
    // Ponytail behind the head.
    final swing = math.sin(phase * 2 * math.pi) * 3;
    _shape(
      c,
      Path()
        ..moveTo(60, 26)
        ..quadraticBezierTo(74 + swing, 30, 70 + swing, 50)
        ..quadraticBezierTo(66, 38, 58, 34)
        ..close(),
      const Color(0xFF8A5A3C),
    );
    _pawn(c, blink, phase, sprout: false);
    // Bow on top.
    const ribbon = Color(0xFFD0505A);
    _shape(
      c,
      Path()
        ..moveTo(50, 21)
        ..lineTo(39, 15)
        ..lineTo(40, 27)
        ..close(),
      ribbon,
    );
    _shape(
      c,
      Path()
        ..moveTo(50, 21)
        ..lineTo(61, 15)
        ..lineTo(60, 27)
        ..close(),
      ribbon,
    );
    _shape(
      c,
      Path()..addOval(Rect.fromCircle(center: const Offset(50, 21), radius: 3)),
      ribbon,
    );
  }

  /// Professor Fork: a scholarly knight in a mortarboard and spectacles.
  void _professor(Canvas c, bool blink) {
    _knight(c, blink, mane: KnightlyColors.slate);
    // Spectacles around the eye.
    final glasses = _stroke(_ink, 1.8);
    c
      ..drawCircle(const Offset(44, 31), 5.5, glasses)
      ..drawLine(const Offset(49.5, 31), const Offset(56, 28), glasses);
    // Mortarboard with a tassel.
    _shape(
      c,
      Path()
        ..moveTo(32, 12)
        ..lineTo(54, 4)
        ..lineTo(72, 12)
        ..lineTo(50, 20)
        ..close(),
      _ink,
      line: _ink,
    );
    c
      ..drawRect(const Rect.fromLTRB(44, 15, 60, 21), _fill(_ink))
      ..drawLine(
        const Offset(52, 12),
        const Offset(68, 16),
        _stroke(KnightlyColors.gold, 1.8),
      )
      ..drawLine(
        const Offset(68, 16),
        const Offset(68, 26),
        _stroke(KnightlyColors.gold, 1.8),
      )
      ..drawCircle(const Offset(68, 27), 2, _fill(KnightlyColors.gold));
  }

  /// Castellan: an armoured stone rook with a pennant and a shield.
  void _castellan(Canvas c, bool blink, double phase) {
    // Pennant flutters.
    final flutter = math.sin(phase * 6 * math.pi) * 2;
    c.drawLine(const Offset(50, 14), const Offset(50, -1), _stroke(_ink, 2.2));
    _shape(
      c,
      Path()
        ..moveTo(51, 0)
        ..quadraticBezierTo(58, 1 + flutter, 65, 3)
        ..quadraticBezierTo(58, 6 - flutter, 51, 8)
        ..close(),
      KnightlyColors.danger,
    );
    _rook(c, blink, body: const Color(0xFFD8CCB6), bricks: false, smile: false);
    // Determined brows and a firm mouth.
    final line = _stroke(_ink, 2);
    c
      ..drawLine(const Offset(39, 39), const Offset(46, 41), line)
      ..drawLine(const Offset(61, 39), const Offset(54, 41), line)
      ..drawLine(const Offset(46, 53), const Offset(54, 53), line);
    // Shield.
    _shape(
      c,
      Path()
        ..moveTo(43, 59)
        ..lineTo(57, 59)
        ..lineTo(57, 66)
        ..quadraticBezierTo(57, 72, 50, 75)
        ..quadraticBezierTo(43, 72, 43, 66)
        ..close(),
      KnightlyColors.gold,
    );
  }

  /// Baron Zugzwang: a distinguished king with a monocle and moustache.
  void _baron(Canvas c, bool blink) {
    const body = KnightlyColors.ivory;
    _shape(
      c,
      Path()
        ..moveTo(36, 40)
        ..lineTo(64, 40)
        ..quadraticBezierTo(62, 64, 70, 80)
        ..lineTo(30, 80)
        ..quadraticBezierTo(38, 64, 36, 40)
        ..close(),
      body,
    );
    // Crown: band with three points.
    _shape(
      c,
      Path()
        ..moveTo(30, 41)
        ..lineTo(29, 22)
        ..lineTo(39, 31)
        ..lineTo(50, 17)
        ..lineTo(61, 31)
        ..lineTo(71, 22)
        ..lineTo(70, 41)
        ..close(),
      KnightlyColors.gold,
    );
    c.drawCircle(const Offset(50, 33), 3, _fill(KnightlyColors.danger));
    _face(
      c,
      const Offset(50, 53),
      blink: blink,
      spread: 6,
      eye: 2.5,
      cheeks: false,
      smile: false,
    );
    // Monocle with its chain.
    c
      ..drawCircle(const Offset(56, 53), 5, _stroke(KnightlyColors.goldDeep, 2))
      ..drawPath(
        Path()
          ..moveTo(60, 56)
          ..quadraticBezierTo(64, 64, 61, 70),
        _stroke(KnightlyColors.goldDeep, 1.2),
      );
    // Curled moustache.
    final tache = _stroke(_ink, 2.6);
    c
      ..drawPath(
        Path()
          ..moveTo(50, 60)
          ..quadraticBezierTo(45, 64, 40, 60)
          ..quadraticBezierTo(39, 58, 41, 57),
        tache,
      )
      ..drawPath(
        Path()
          ..moveTo(50, 60)
          ..quadraticBezierTo(55, 64, 60, 60)
          ..quadraticBezierTo(61, 58, 59, 57),
        tache,
      );
    _base(c, body);
  }

  @override
  bool shouldRepaint(_CharacterPainter old) =>
      old.look != look || old.idle != idle;
}

/// Knightly Engine's portrait: the gold Knightly knight that floats gently,
/// with a soft breathing glow and a light sheen sweeping across it.
class _EngineMark extends StatelessWidget {
  const _EngineMark({required this.size, required this.idle});

  final double size;
  final Animation<double> idle;

  static const _gold = KnightlyColors.gold;

  @override
  Widget build(BuildContext context) {
    final mark = Padding(
      padding: EdgeInsets.all(size * 0.17),
      child: Image.asset(
        'assets/brand/engine_mark.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    );
    return AnimatedBuilder(
      animation: idle,
      child: mark,
      builder: (context, child) {
        final wave = math.sin(idle.value * 2 * math.pi);
        // Sheen crosses during the last third of each cycle.
        final sweep = (idle.value - 0.62) / 0.3;
        final sheen = sweep > 0 && sweep < 1;
        return Stack(
          fit: StackFit.expand,
          children: [
            // Breathing glow behind the knight.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 0.62,
                  colors: [
                    _gold.withValues(alpha: 0.20 + 0.12 * wave),
                    _gold.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            Transform.translate(
              offset: Offset(0, wave * size * 0.025),
              child: sheen
                  ? ShaderMask(
                      blendMode: BlendMode.srcATop,
                      shaderCallback: (bounds) {
                        final p = -0.4 + sweep * 1.8;
                        return LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: const [
                            Color(0x00FFFFFF),
                            Color(0xF2FFFFFF),
                            Color(0x00FFFFFF),
                          ],
                          stops: [
                            (p - 0.22).clamp(0.0, 1.0),
                            p.clamp(0.0, 1.0),
                            (p + 0.22).clamp(0.0, 1.0),
                          ],
                        ).createShader(bounds);
                      },
                      child: child,
                    )
                  : child,
            ),
          ],
        );
      },
    );
  }
}
