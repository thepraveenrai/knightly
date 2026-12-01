import 'lesson_models.dart';

/// Advanced path: strategy and endgames.
const advancedCourses = [_strategy, _endgames];

// ---------------------------------------------------------------------------
// Strategy & positional play
// ---------------------------------------------------------------------------

const _strategy = Course(
  id: 'strategy',
  title: 'Strategy & Positional Play',
  summary: 'Win the long game: outposts, files and pawn structure.',
  level: CourseLevel.advanced,
  lessons: [
    Lesson(
      id: 'strategy-outposts',
      title: 'Outposts',
      summary: 'A square no pawn can attack.',
      steps: [
        ExplainStep(
          fen: '4k3/pp3ppp/3p4/2p1p3/4P3/2N5/PPP2PPP/4K3 w - - 0 1',
          text:
              'Look at d5. Black\'s c- and e-pawns have already advanced, so '
              'no black pawn can ever attack that square. That makes d5 an '
              'outpost — a perfect home for a knight.',
          highlights: ['d5'],
        ),
        MoveStep(
          prompt: 'Plant your knight on the outpost.',
          solutions: ['c3d5'],
          hint: 'The knight on c3 can jump to d5.',
          success:
              'A centralised knight that can never be chased away by pawns '
              'often outplays a bishop.',
        ),
        ExplainStep(
          text:
              'Strategic rule: look for holes in your opponent\'s pawn chain, '
              'and steer your knights toward them.',
          highlights: ['d5'],
        ),
      ],
    ),
    Lesson(
      id: 'strategy-open-files',
      title: 'Open Files',
      summary: 'Highways for your rooks.',
      steps: [
        ExplainStep(
          fen: 'r3k3/pp3ppp/2p5/8/8/2P5/PP3PPP/R3K3 w - - 0 1',
          text:
              'The d- and e-files have no pawns at all: they are open files. '
              'A rook on an open file controls the whole line and can invade.',
          highlights: ['d1', 'd8'],
        ),
        MoveStep(
          prompt: 'Seize the open d-file with your rook.',
          solutions: ['a1d1'],
          hint: 'Slide the rook along the first rank.',
          success:
              'Next, aim for the 7th rank (d7), where rooks attack pawns from '
              'behind.',
        ),
        ExplainStep(
          text:
              'Plan: occupy the open file first, double rooks if you can, and '
              'invade on the 7th rank.',
        ),
      ],
    ),
    Lesson(
      id: 'strategy-passed-pawns',
      title: 'Passed Pawns',
      summary: 'Pawns that must be pushed.',
      steps: [
        ExplainStep(
          fen: '6k1/8/8/3P4/8/8/8/6K1 w - - 0 1',
          text:
              'A passed pawn has no enemy pawns in front of it or on the '
              'neighbouring files. Nothing but pieces can stop it.',
          highlights: ['d5'],
          arrows: [('d5', 'd8')],
        ),
        MoveStep(
          prompt: 'Passed pawns must be pushed. Advance it.',
          solutions: ['d5d6'],
          reply: 'g8f7',
          success: 'The black king rushes back, but it is a race now.',
        ),
        MoveStep(
          prompt: 'Keep pushing!',
          solutions: ['d6d7'],
          success:
              'The king cannot reach d8 in time — the pawn will promote. '
              'In endgames, a passed pawn is often worth more than a piece.',
        ),
      ],
    ),
  ],
);

// ---------------------------------------------------------------------------
// Essential endgames
// ---------------------------------------------------------------------------

const _endgames = Course(
  id: 'endgames',
  title: 'Essential Endgames',
  summary: 'Turn an advantage into a win.',
  level: CourseLevel.advanced,
  lessons: [
    Lesson(
      id: 'endgames-king-leads',
      title: 'King Leads the Pawn',
      summary: 'In the endgame the king is a fighter.',
      steps: [
        ExplainStep(
          fen: '8/8/4k3/8/8/8/4P3/4K3 w - - 0 1',
          text:
              'With only kings and pawns left, your king becomes a strong '
              'piece. The winning method: walk the king in front of the pawn, '
              'then push.',
          highlights: ['e1', 'e2'],
        ),
        MoveStep(
          prompt: 'Lead with the king: step up beside the pawn.',
          solutions: ['e1d2', 'e1f2'],
          reply: 'e6e5',
          wrong: {
            'e2e4': 'Pushing too early lets the black king block the pawn.',
            'e2e3': 'Pushing too early lets the black king block the pawn.',
          },
          hint: 'Move the king, not the pawn.',
          success:
              'Keep marching the king ahead of the pawn; push only when your '
              'king controls the squares in front of it.',
        ),
      ],
    ),
    Lesson(
      id: 'endgames-square',
      title: 'The Square of the Pawn',
      summary: 'Can the king catch it?',
      steps: [
        ExplainStep(
          fen: '8/8/k7/8/8/8/7P/7K w - - 0 1',
          text:
              'Imagine a square from the pawn to its promotion square. If '
              'the defending king can step inside it, it catches the pawn. '
              'Here the black king on a6 is far outside.',
          arrows: [('h2', 'h8')],
          highlights: ['h8'],
        ),
        MoveStep(
          prompt: 'Race! Push the pawn as far as it can go.',
          solutions: ['h2h4'],
          wrong: {'h2h3': 'Also wins, but the double step is faster.'},
          success:
              'The king can never catch up. Counting the square saves you '
              'from calculating every move.',
        ),
      ],
    ),
    Lesson(
      id: 'endgames-rook-behind',
      title: 'Rooks Behind Passed Pawns',
      summary: 'Tarrasch\'s golden rule.',
      steps: [
        ExplainStep(
          fen: '6k1/8/8/8/P7/8/6K1/7R w - - 0 1',
          text:
              'Rooks belong behind passed pawns. From behind, the rook gains '
              'scope with every step the pawn takes; from in front, it gets '
              'boxed in.',
          highlights: ['a4'],
        ),
        MoveStep(
          prompt: 'Put your rook behind the passed pawn.',
          solutions: ['h1a1'],
          hint: 'The rook belongs on the a-file, behind the pawn.',
          success:
              'Now the pawn can advance with the rook supporting it all the '
              'way.',
        ),
      ],
    ),
  ],
);
