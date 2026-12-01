import 'lesson_models.dart';

/// Beginner path: how the pieces move, special moves, first checkmates.
const beginnerCourses = [_pieces, _specialMoves, _firstMates];

// ---------------------------------------------------------------------------
// The Pieces & How They Move
// ---------------------------------------------------------------------------

const _pieces = Course(
  id: 'pieces',
  title: 'The Pieces & How They Move',
  summary: 'Meet every piece and learn exactly how it moves and captures.',
  level: CourseLevel.beginner,
  lessons: [
    Lesson(
      id: 'pieces-rook',
      title: 'The Rook',
      summary: 'Straight lines, any distance.',
      steps: [
        ExplainStep(
          fen: 'k7/8/8/8/3R4/8/8/7K w - - 0 1',
          text:
              'The rook moves in straight lines — up, down, left or right — '
              'as far as it likes, until something is in the way.',
          arrows: [('d4', 'd8'), ('d4', 'd1'), ('d4', 'a4'), ('d4', 'h4')],
          highlights: ['d4'],
        ),
        SquareQuizStep(
          prompt: 'Tap 5 different squares the rook can move to.',
          pieceSquare: 'd4',
          required: 5,
          success: 'Exactly. Any square on its file or rank is in reach.',
          highlights: ['d4'],
        ),
        MoveStep(
          fen: 'k7/8/3n4/8/3R4/8/8/7K w - - 0 1',
          prompt: 'Capture the black knight on d6.',
          solutions: ['d4d6'],
          hint: 'The knight is on the same file as your rook.',
          success:
              'Rooks capture the way they move: by landing on the enemy '
              'piece and removing it.',
          highlights: ['d6'],
        ),
        ExplainStep(
          fen: '1k6/8/8/8/R2P3n/8/8/7K w - - 0 1',
          text:
              'Rooks cannot jump. Your own pawn on d4 blocks the rook, so the '
              'knight on h4 is safe — for now.',
          arrows: [('a4', 'c4')],
          highlights: ['d4', 'h4'],
        ),
      ],
    ),
    Lesson(
      id: 'pieces-bishop',
      title: 'The Bishop',
      summary: 'Diagonals, any distance.',
      steps: [
        ExplainStep(
          fen: 'k7/8/8/8/3B4/8/8/7K w - - 0 1',
          text:
              'The bishop moves diagonally, any distance. Because of this it '
              'stays on the same colour of square for the whole game.',
          arrows: [('d4', 'h8'), ('d4', 'a1'), ('d4', 'a7'), ('d4', 'g1')],
          highlights: ['d4'],
        ),
        SquareQuizStep(
          prompt: 'Tap 5 squares the bishop can reach.',
          pieceSquare: 'd4',
          required: 5,
          success: 'Right — every one of them is on a diagonal.',
          highlights: ['d4'],
        ),
        MoveStep(
          fen: 'k7/8/8/5r2/8/3B4/8/7K w - - 0 1',
          prompt: 'Win the rook! Capture it with your bishop.',
          solutions: ['d3f5'],
          hint: 'Follow the diagonal up and to the right.',
          success:
              'A bishop (3 points) just won a rook (5 points). Great trade.',
          highlights: ['f5'],
        ),
      ],
    ),
    Lesson(
      id: 'pieces-queen',
      title: 'The Queen',
      summary: 'The most powerful piece.',
      steps: [
        ExplainStep(
          fen: 'k7/8/8/8/3Q4/8/8/7K w - - 0 1',
          text:
              'The queen moves like a rook and a bishop combined: straight '
              'or diagonal, any distance. She is worth about 9 pawns.',
          arrows: [
            ('d4', 'd8'),
            ('d4', 'h4'),
            ('d4', 'd1'),
            ('d4', 'a4'),
            ('d4', 'h8'),
            ('d4', 'a1'),
            ('d4', 'g1'),
            ('d4', 'a7'),
          ],
          highlights: ['d4'],
        ),
        SquareQuizStep(
          prompt: 'Tap 6 squares the queen can reach.',
          pieceSquare: 'd4',
          required: 6,
          success: 'She covers more of the board than any other piece.',
          highlights: ['d4'],
        ),
        MoveStep(
          fen: 'k7/8/8/8/3Q4/8/1b6/7K w - - 0 1',
          prompt: 'The black bishop is attacking your queen. Capture it!',
          solutions: ['d4b2'],
          hint: 'Look along the diagonal toward the bottom-left corner.',
          success:
              'Always check whether an attacking piece can simply be taken.',
          highlights: ['b2'],
        ),
      ],
    ),
    Lesson(
      id: 'pieces-king',
      title: 'The King',
      summary: 'One step at a time — and never into danger.',
      steps: [
        ExplainStep(
          fen: '8/8/8/8/3K4/8/8/k7 w - - 0 1',
          text:
              'The king moves one square in any direction. He is the most '
              'important piece: if he is trapped, the game is over.',
          highlights: ['d4'],
        ),
        SquareQuizStep(
          prompt: 'Tap every square the king can move to.',
          pieceSquare: 'd4',
          success: 'Eight neighbours — one step in every direction.',
          highlights: ['d4'],
        ),
        SquareQuizStep(
          fen: '8/8/8/2r5/4K3/8/8/k7 w - - 0 1',
          prompt:
              'A king may never move into check. Tap every safe square for '
              'your king.',
          pieceSquare: 'e4',
          success:
              'The rook controls the whole 5th rank, so those squares are '
              'off-limits.',
          highlights: ['e4', 'c5'],
        ),
      ],
    ),
    Lesson(
      id: 'pieces-knight',
      title: 'The Knight',
      summary: 'The L-shaped jumper.',
      steps: [
        ExplainStep(
          fen: 'k7/8/8/8/3N4/8/8/7K w - - 0 1',
          text:
              'The knight moves in an L: two squares one way, then one square '
              'to the side. It is the only piece that can jump over others.',
          arrows: [('d4', 'e6'), ('d4', 'f3'), ('d4', 'b5')],
          highlights: ['d4'],
        ),
        SquareQuizStep(
          prompt: 'Tap all 8 squares the knight can jump to.',
          pieceSquare: 'd4',
          success: 'A knight in the centre controls eight squares.',
          highlights: ['d4'],
        ),
        MoveStep(
          fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
          prompt: 'Jump your g1 knight over the pawns to f3.',
          solutions: ['g1f3'],
          wrong: {
            'g1h3': 'Legal, but a knight on the edge controls fewer squares.',
          },
          hint: 'Two squares up, one to the left.',
          success: 'Knights are often the first pieces to come out.',
          highlights: ['g1', 'f3'],
        ),
        MoveStep(
          fen: 'r3k3/8/8/1N6/8/8/8/4K3 w - - 0 1',
          prompt:
              'Find a square where your knight attacks the king and the rook '
              'at the same time.',
          solutions: ['b5c7'],
          reply: 'e8e7',
          hint: 'Look at c7.',
          success:
              'That is a fork — one piece attacking two. The king must move…',
          highlights: ['e8', 'a8'],
        ),
        MoveStep(
          prompt: '…so now take the rook!',
          solutions: ['c7a8'],
          success: 'Forks are one of the most common ways to win material.',
          highlights: ['a8'],
        ),
      ],
    ),
    Lesson(
      id: 'pieces-pawn',
      title: 'The Pawn',
      summary: 'Small, brave and full of surprises.',
      steps: [
        ExplainStep(
          fen: '4k3/8/8/8/8/8/4P3/4K3 w - - 0 1',
          text:
              'Pawns move straight forward one square — or two squares on '
              'their very first move. They never move backwards.',
          arrows: [('e2', 'e4')],
          highlights: ['e2'],
        ),
        MoveStep(
          prompt: 'Advance the pawn two squares.',
          solutions: ['e2e4'],
          wrong: {
            'e2e3': 'Good, but from its starting square a pawn may go two.',
          },
          success: 'The two-square jump only works from the starting square.',
        ),
        MoveStep(
          fen: '4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1',
          prompt: 'Pawns capture diagonally. Take the black pawn.',
          solutions: ['e4d5'],
          wrong: {'e4e5': 'Pawns move straight, but capture diagonally.'},
          success: 'Moving straight, capturing diagonally — unique to pawns.',
          highlights: ['d5'],
        ),
        ExplainStep(
          fen: '4k3/1P6/8/8/8/8/8/4K3 w - - 0 1',
          text:
              'A pawn that reaches the far side is promoted to a queen, rook, '
              'bishop or knight. You will try it in Special Moves.',
          arrows: [('b7', 'b8')],
          highlights: ['b8'],
        ),
      ],
    ),
  ],
);

// ---------------------------------------------------------------------------
// Special Moves
// ---------------------------------------------------------------------------

const _specialMoves = Course(
  id: 'special',
  title: 'Special Moves & Check',
  summary: 'Castling, en passant, promotion — and what check really means.',
  level: CourseLevel.beginner,
  lessons: [
    Lesson(
      id: 'special-castling',
      title: 'Castling',
      summary: 'Tuck your king away in one move.',
      steps: [
        ExplainStep(
          fen: 'r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1',
          text:
              'Castling moves your king two squares toward a rook, and the '
              'rook hops over to the other side. It is the only move where '
              'two pieces move at once.',
          arrows: [('e1', 'g1'), ('h1', 'f1')],
        ),
        MoveStep(
          prompt: 'Castle kingside: move your king two squares to the right.',
          solutions: ['e1g1'],
          wrong: {
            'e1f1': 'That is a normal king move. To castle, move two squares.',
          },
          hint: 'Drag the king from e1 to g1.',
          success: 'Your king is safe in the corner and the rook is active.',
          highlights: ['e1', 'g1'],
        ),
        MoveStep(
          fen: '4kr2/8/8/8/8/8/8/R3K2R w KQ - 0 1',
          prompt:
              'You cannot castle through an attacked square. The black rook '
              'covers f1 — castle the other way.',
          solutions: ['e1c1'],
          hint: 'Queenside castling moves the king to c1.',
          success:
              'Remember: no castling out of check, through check or into '
              'check, and only if neither piece has moved.',
          highlights: ['f1', 'f8'],
        ),
      ],
    ),
    Lesson(
      id: 'special-en-passant',
      title: 'En Passant',
      summary: 'The trickiest pawn capture.',
      steps: [
        ExplainStep(
          fen: '4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 2',
          text:
              'Black just moved the d-pawn two squares, landing right beside '
              'your pawn. For one move only, you may capture it as if it had '
              'moved just one square.',
          arrows: [('d7', 'd5')],
          highlights: ['d5', 'e5'],
        ),
        MoveStep(
          prompt: 'Capture en passant: move your pawn to d6.',
          solutions: ['e5d6'],
          hint: 'Capture diagonally onto the square the pawn skipped over.',
          success:
              'The black pawn disappears even though you landed behind it. '
              'Wait one move and the chance is gone.',
          highlights: ['d6'],
        ),
      ],
    ),
    Lesson(
      id: 'special-promotion',
      title: 'Promotion',
      summary: 'Turn a pawn into a queen.',
      steps: [
        MoveStep(
          fen: '8/4P1k1/8/8/8/8/8/4K3 w - - 0 1',
          prompt: 'Push your pawn to the last rank and promote it to a queen.',
          solutions: ['e7e8q'],
          wrong: {
            'e7e8n':
                'A knight is legal, but a queen is almost always strongest.',
            'e7e8r': 'A rook is legal, but a queen is stronger.',
            'e7e8b': 'A bishop is legal, but a queen is stronger.',
          },
          success: 'A brand-new queen! Promotions often decide endgames.',
          highlights: ['e8'],
        ),
      ],
    ),
    Lesson(
      id: 'special-check',
      title: 'Check',
      summary: 'Attack the king — and defend your own.',
      steps: [
        MoveStep(
          fen: '4k3/8/8/8/8/8/8/R3K3 w - - 0 1',
          prompt: 'Give check: attack the black king with your rook.',
          solutions: ['a1a8'],
          hint: 'The king is on the 8th rank.',
          success:
              'Check! When the king is attacked, the opponent must deal with '
              'it immediately.',
        ),
        ExplainStep(
          fen: '4k3/8/8/8/8/8/4r3/R3K3 w - - 0 1',
          text:
              'Now your king is in check. There are three ways out: move the '
              'king, block the attack, or capture the attacker.',
          highlights: ['e1', 'e2'],
        ),
        MoveStep(
          prompt:
              'The attacking rook is undefended. Capture it with your king.',
          solutions: ['e1e2'],
          hint: 'Kings can capture too — one square away.',
          success: 'Capturing the attacker is often the cleanest escape.',
          highlights: ['e2'],
        ),
      ],
    ),
  ],
);

// ---------------------------------------------------------------------------
// Your First Checkmates
// ---------------------------------------------------------------------------

const _firstMates = Course(
  id: 'first-mates',
  title: 'Your First Checkmates',
  summary: 'Classic patterns every player should know by heart.',
  level: CourseLevel.beginner,
  lessons: [
    Lesson(
      id: 'mates-back-rank',
      title: 'Back-Rank Mate',
      summary: 'When the king is trapped by its own pawns.',
      steps: [
        ExplainStep(
          fen: '6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1',
          text:
              'Black\'s king is walled in by its own pawns. A rook or queen '
              'on the back rank would leave it nowhere to go.',
          highlights: ['f7', 'g7', 'h7'],
        ),
        MoveStep(
          prompt: 'Deliver checkmate in one move.',
          solutions: ['d1d8'],
          acceptAnyMate: true,
          hint: 'Your rook can reach the 8th rank.',
          success:
              'Checkmate! Tip: give your own king an escape square ("luft") '
              'so this never happens to you.',
        ),
      ],
    ),
    Lesson(
      id: 'mates-scholars',
      title: "Scholar's Mate",
      summary: 'The weak f7 square.',
      steps: [
        ExplainStep(
          fen: 'r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4',
          text:
              'Your queen and bishop both aim at f7, a square defended only '
              'by the black king. Black has just played Nf6, ignoring it.',
          arrows: [('h5', 'f7'), ('c4', 'f7')],
          highlights: ['f7'],
        ),
        MoveStep(
          prompt: 'Punish it — checkmate in one.',
          solutions: ['h5f7'],
          acceptAnyMate: true,
          success:
              'Checkmate! The king cannot recapture because your bishop '
              'protects the queen. Defend f7 (and f2) early in your games.',
        ),
      ],
    ),
    Lesson(
      id: 'mates-ladder',
      title: 'The Ladder Mate',
      summary: 'Two rooks walk the king to the edge.',
      steps: [
        ExplainStep(
          fen: '6k1/8/8/8/8/8/R7/1R4K1 w - - 0 1',
          text:
              'Two rooks can mate on their own: one cuts off a rank, the '
              'other delivers check on the next — like climbing a ladder.',
          highlights: ['g8'],
        ),
        MoveStep(
          prompt: 'First, cut the king off from the 7th rank.',
          solutions: ['a2a7', 'b1b7'],
          reply: 'g8f8',
          hint: 'Put a rook on the 7th rank.',
          success: 'The king is stuck on the back rank…',
        ),
        MoveStep(
          prompt: '…now deliver checkmate with the other rook.',
          solutions: ['b1b8'],
          acceptAnyMate: true,
          success: 'Ladder mate! One rook guards, the other strikes.',
        ),
      ],
    ),
    Lesson(
      id: 'mates-queen',
      title: 'Queen & King Mate',
      summary: 'Teamwork with your king.',
      steps: [
        ExplainStep(
          fen: 'k7/8/1K6/8/8/8/8/6Q1 w - - 0 1',
          text:
              'Your king guards a7 and b7. The queen just needs to give a '
              'check the black king cannot escape.',
          highlights: ['a7', 'b7'],
        ),
        MoveStep(
          prompt: 'Find a checkmate in one.',
          solutions: ['g1g8'],
          acceptAnyMate: true,
          hint: 'The 8th rank, or a protected square next to the king.',
          success: 'Checkmate! The king and queen worked together.',
        ),
      ],
    ),
    Lesson(
      id: 'mates-smothered',
      title: 'Smothered Mate',
      summary: 'The knight\'s masterpiece.',
      steps: [
        ExplainStep(
          fen: '6rk/6pp/8/6N1/8/8/8/6K1 w - - 0 1',
          text:
              'The black king is completely surrounded by its own pieces. '
              'A single knight check would be checkmate.',
          highlights: ['g8', 'g7', 'h7'],
        ),
        MoveStep(
          prompt: 'Deliver the smothered mate.',
          solutions: ['g5f7'],
          acceptAnyMate: true,
          hint: 'Which square lets the knight attack h8?',
          success: 'Smothered mate — the king suffocated by its own army.',
        ),
      ],
    ),
  ],
);
