import 'lesson_models.dart';

/// Intermediate path: tactics and openings.
const intermediateCourses = [_tactics, _openings];

const _start = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

// ---------------------------------------------------------------------------
// Tactics
// ---------------------------------------------------------------------------

const _tactics = Course(
  id: 'tactics',
  title: 'Tactics: Forks, Pins & Skewers',
  summary: 'The short combinations that win most games.',
  level: CourseLevel.intermediate,
  lessons: [
    Lesson(
      id: 'tactics-forks',
      title: 'Forks',
      summary: 'One piece, two targets.',
      steps: [
        ExplainStep(
          fen: 'r3k3/8/8/1N6/8/8/8/4K3 w - - 0 1',
          text:
              'A fork is one piece attacking two at once. Your opponent can '
              'only save one of them. Knights are the masters of forks.',
          arrows: [('b5', 'c7'), ('c7', 'e8'), ('c7', 'a8')],
        ),
        MoveStep(
          fen: '2q3k1/5ppp/8/3N4/8/8/5PPP/6K1 w - - 0 1',
          prompt: 'Fork the king and the queen with your knight.',
          solutions: ['d5e7'],
          reply: 'g8h8',
          hint: 'Find the square that checks g8 and also hits c8.',
          success: 'Check — and the queen is attacked. The king must move…',
        ),
        MoveStep(
          prompt: '…so take the queen.',
          solutions: ['e7c8'],
          success:
              'A knight for a queen would already be a great trade. '
              'Here you won it for free.',
        ),
        MoveStep(
          fen: '4k3/8/8/2n1b3/8/2PP4/8/4K3 w - - 0 1',
          prompt:
              'Even pawns can fork. Attack both black pieces with one pawn.',
          solutions: ['d3d4'],
          reply: 'c5e6',
          hint: 'A pawn attacks the two squares diagonally in front of it.',
          success:
              'Both the knight and the bishop are attacked. The knight '
              'ran away…',
        ),
        MoveStep(
          prompt: '…so capture the bishop.',
          solutions: ['d4e5'],
          success: 'Pawn forks are deadly because pawns are worth the least.',
        ),
        MoveStep(
          fen: '4k3/8/8/r7/8/8/8/3QK3 w - - 0 1',
          prompt: 'Use your queen to check the king and hit the rook together.',
          solutions: ['d1a4'],
          reply: 'e8f7',
          hint: 'The queen can check along the a4–e8 diagonal.',
          success: 'Check plus attack: the classic queen fork.',
        ),
        MoveStep(
          prompt: 'Now collect the rook.',
          solutions: ['a4a5'],
          success:
              'Whenever you give check, look at what else the checking '
              'piece attacks.',
        ),
      ],
    ),
    Lesson(
      id: 'tactics-pins',
      title: 'Pins',
      summary: 'Freeze a piece in front of its king.',
      steps: [
        ExplainStep(
          fen: '4k3/8/2n5/1B6/8/8/8/4K3 w - - 0 1',
          text:
              'The black knight is pinned: it stands between your bishop and '
              'its king, so moving it would be illegal. A pinned piece is a '
              'sitting target.',
          arrows: [('b5', 'e8')],
          highlights: ['c6'],
        ),
        MoveStep(
          fen: '4k3/8/2n5/1B6/3P4/8/8/4K3 w - - 0 1',
          prompt: 'Attack the pinned knight with a pawn — it cannot escape.',
          solutions: ['d4d5'],
          reply: 'e8e7',
          hint: 'Push the pawn that can reach c6.',
          success: 'The king stepped off the line, but too late…',
        ),
        MoveStep(
          prompt: '…the knight is still attacked. Take it.',
          solutions: ['d5c6'],
          success:
              'Pin first, then attack the pinned piece with something '
              'cheaper.',
        ),
        MoveStep(
          fen: '6k1/5n2/8/8/8/8/8/1B2K3 w - - 0 1',
          prompt: 'Create a pin: pin the knight to its king with your bishop.',
          solutions: ['b1a2'],
          hint: 'Line up the bishop, the knight on f7 and the king on g8.',
          success:
              'Now the knight cannot move. Pins buy you time to bring '
              'more attackers.',
        ),
      ],
    ),
    Lesson(
      id: 'tactics-skewers',
      title: 'Skewers',
      summary: 'A pin in reverse.',
      steps: [
        ExplainStep(
          fen: '4q3/8/4k3/8/8/R7/8/6K1 w - - 0 1',
          text:
              'A skewer attacks a valuable piece; when it moves away, the '
              'piece behind it is captured. It is a pin with the order '
              'reversed.',
          highlights: ['e6', 'e8'],
        ),
        MoveStep(
          prompt: 'Check the king along the e-file.',
          solutions: ['a3e3'],
          reply: 'e6d5',
          hint: 'Your rook can reach e3.',
          success: 'The king has to step aside…',
        ),
        MoveStep(
          prompt: '…exposing the queen. Take it!',
          solutions: ['e3e8'],
          success: 'Skewered! Kings in line with their queens are vulnerable.',
        ),
        MoveStep(
          fen: '8/1q6/8/3k4/8/8/4B3/6K1 w - - 0 1',
          prompt: 'Bishops skewer too. Check the king so the queen falls.',
          solutions: ['e2f3'],
          reply: 'd5c5',
          hint: 'Find the diagonal that runs through d5 and b7.',
          success: 'The king moves out of check…',
        ),
        MoveStep(
          prompt: '…and the queen is yours.',
          solutions: ['f3b7'],
          success: 'Look for lines where two enemy pieces stand in a row.',
        ),
      ],
    ),
    Lesson(
      id: 'tactics-discovered',
      title: 'Discovered Attacks',
      summary: 'Move one piece, unleash another.',
      steps: [
        ExplainStep(
          fen: '4k3/8/8/8/q3N3/8/8/4R1K1 w - - 0 1',
          text:
              'Your knight blocks your rook. Move the knight and the rook '
              'suddenly gives check — while the knight makes its own threat.',
          arrows: [('e1', 'e8')],
          highlights: ['e4'],
        ),
        MoveStep(
          prompt:
              'Move the knight with a discovered check that also attacks '
              'the queen.',
          solutions: ['e4c5'],
          reply: 'e8f7',
          hint: 'Which knight move attacks a4?',
          success: 'Discovered check! Black must handle the check first…',
        ),
        MoveStep(
          prompt: '…so the queen is lost.',
          solutions: ['c5a4'],
          success: 'Two threats with one move — the essence of tactics.',
        ),
      ],
    ),
  ],
);

// ---------------------------------------------------------------------------
// Openings
// ---------------------------------------------------------------------------

const _openings = Course(
  id: 'openings',
  title: 'Opening Principles & Popular Openings',
  summary: 'Start every game with a plan.',
  level: CourseLevel.intermediate,
  lessons: [
    Lesson(
      id: 'openings-principles',
      title: 'The Golden Rules',
      summary: 'Centre, develop, castle.',
      steps: [
        MoveStep(
          fen: _start,
          prompt:
              'Rule 1: fight for the centre. Push your king\'s pawn two '
              'squares.',
          solutions: ['e2e4'],
          reply: 'e7e5',
          wrong: {
            'a2a4': 'Edge pawns do nothing for the centre.',
            'h2h4': 'Edge pawns do nothing for the centre.',
          },
          hint: 'The e-pawn can go to e4.',
          success:
              'Your pawn controls d5 and f5 and opens lines for your '
              'bishop and queen.',
        ),
        MoveStep(
          prompt: 'Rule 2: develop knights toward the centre.',
          solutions: ['g1f3'],
          reply: 'b8c6',
          wrong: {'g1h3': 'On the edge the knight controls fewer squares.'},
          success: 'Nf3 develops with a threat: it attacks the e5 pawn.',
        ),
        MoveStep(
          prompt: 'Develop your light-squared bishop to an active square.',
          solutions: ['f1c4', 'f1b5'],
          reply: 'g8f6',
          hint: 'c4 or b5 are both strong.',
          success:
              'Pieces before pawns: every move should bring a new piece '
              'into play.',
        ),
        MoveStep(
          prompt: 'Rule 3: castle early to make your king safe.',
          solutions: ['e1g1'],
          success: 'King safe, rook connected. You followed all three rules.',
        ),
        ExplainStep(
          text:
              'Also remember: don\'t bring the queen out too early, avoid '
              'moving the same piece twice, and don\'t grab pawns at the cost '
              'of development.',
        ),
      ],
    ),
    Lesson(
      id: 'openings-italian',
      title: 'Italian Game',
      summary: '1.e4 e5 2.Nf3 Nc6 3.Bc4',
      steps: [
        MoveStep(
          fen: _start,
          prompt: 'Start with 1.e4.',
          solutions: ['e2e4'],
          reply: 'e7e5',
          success: 'Black mirrors you in the centre.',
        ),
        MoveStep(
          prompt: 'Attack the e5 pawn with your knight.',
          solutions: ['g1f3'],
          reply: 'b8c6',
          success: 'Black defends with Nc6.',
        ),
        MoveStep(
          prompt: 'Now the Italian move: aim your bishop at f7.',
          solutions: ['f1c4'],
          reply: 'f8c5',
          hint: 'Bc4 targets f7, Black\'s weakest square.',
          success: 'Black copies with Bc5 — the Giuoco Piano, "quiet game".',
        ),
        MoveStep(
          prompt: 'Prepare d4 with a modest pawn move on the queenside.',
          solutions: ['c2c3'],
          reply: 'g8f6',
          hint: 'c3 supports a later d4.',
          success: 'Now d4 will build a big centre.',
        ),
        MoveStep(
          prompt: 'Strike in the centre with d4.',
          solutions: ['d2d4'],
          success:
              'This is the main idea of the Italian: a classical centre '
              'with active pieces. One of the oldest openings in chess.',
        ),
      ],
    ),
    Lesson(
      id: 'openings-ruy-lopez',
      title: 'Ruy Lopez',
      summary: '1.e4 e5 2.Nf3 Nc6 3.Bb5',
      steps: [
        MoveStep(
          fen: _start,
          prompt: 'Begin with 1.e4.',
          solutions: ['e2e4'],
          reply: 'e7e5',
          success: 'The open game.',
        ),
        MoveStep(
          prompt: 'Develop the kingside knight.',
          solutions: ['g1f3'],
          reply: 'b8c6',
          success: 'Black defends e5.',
        ),
        MoveStep(
          prompt: 'Pressure the defender of e5: put your bishop on b5.',
          solutions: ['f1b5'],
          reply: 'a7a6',
          hint: 'Attack the knight that protects e5.',
          success:
              'The Ruy Lopez, played by world champions for 400 years. '
              'Black asks the bishop what it wants.',
        ),
        MoveStep(
          prompt: 'Keep the pin pressure: retreat the bishop to a4.',
          solutions: ['b5a4'],
          reply: 'g8f6',
          wrong: {
            'b5c6': 'The exchange is playable, but Ba4 keeps the tension.',
          },
          success: 'The bishop stays on the long diagonal.',
        ),
        MoveStep(
          prompt: 'Castle and get ready for the middlegame.',
          solutions: ['e1g1'],
          success: 'The main line of the Ruy Lopez. White plans c3 and d4.',
        ),
      ],
    ),
    Lesson(
      id: 'openings-queens-gambit',
      title: "Queen's Gambit",
      summary: '1.d4 d5 2.c4',
      steps: [
        MoveStep(
          fen: _start,
          prompt: 'Open with the queen\'s pawn: 1.d4.',
          solutions: ['d2d4'],
          reply: 'd7d5',
          success: 'A closed centre: play is slower and more strategic.',
        ),
        MoveStep(
          prompt: 'Offer a pawn to undermine d5: play c4.',
          solutions: ['c2c4'],
          reply: 'e7e6',
          hint: 'The c-pawn attacks d5.',
          success:
              'The Queen\'s Gambit! Black declines with e6, keeping a '
              'solid centre.',
        ),
        MoveStep(
          prompt: 'Develop the queenside knight to add pressure on d5.',
          solutions: ['b1c3'],
          reply: 'g8f6',
          success: 'Three white pieces now eye the centre.',
        ),
        MoveStep(
          prompt: 'Pin the f6 knight with your dark-squared bishop.',
          solutions: ['c1g5'],
          hint: 'The bishop goes to g5.',
          success:
              'The Queen\'s Gambit Declined — a favourite of every world '
              'champion.',
        ),
      ],
    ),
    Lesson(
      id: 'openings-sicilian',
      title: 'Sicilian Defence (as Black)',
      summary: '1.e4 c5 — fight back from move one.',
      steps: [
        MoveStep(
          fen: 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1',
          prompt: 'You are Black. Answer 1.e4 with the Sicilian: c5.',
          solutions: ['c7c5'],
          reply: 'g1f3',
          hint: 'Push the c-pawn two squares.',
          success:
              'Black fights for d4 from the side — unbalanced and '
              'ambitious.',
        ),
        MoveStep(
          prompt: 'Support your centre with a small pawn move: d6.',
          solutions: ['d7d6'],
          reply: 'd2d4',
          success: 'White opens the centre with d4.',
        ),
        MoveStep(
          prompt: 'Trade a wing pawn for a centre pawn: capture on d4.',
          solutions: ['c5d4'],
          reply: 'f3d4',
          success:
              'You swapped your c-pawn for White\'s d-pawn — a lasting '
              'central majority.',
        ),
        MoveStep(
          prompt: 'Develop and attack e4 with your knight.',
          solutions: ['g8f6'],
          success:
              'The Open Sicilian — the most popular reply to 1.e4 at the '
              'top level.',
        ),
      ],
    ),
  ],
);
