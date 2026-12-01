# Knightly — Architecture & Roadmap

> *Every Move Makes You Better.*

This document is the living technical plan for Knightly. It records the decisions
made so far, why they were made, and what each milestone must deliver before the
next one starts.

---

## 1. Guiding principles

1. **Completely offline.** Every feature — playing, learning, puzzles, analysis —
   runs on the device. There is no backend and no network dependency at runtime.
2. **The chess core knows nothing about Flutter.** Rules, engines and game state
   are plain Dart, unit-tested without a widget tree.
3. **Feature-first UI.** Each tab is a self-contained feature folder that depends
   on `core/` and `chess/`, never on another feature's internals.
4. **One reusable board.** Play, Learn, Puzzles and Analysis all render the same
   `KnightlyBoard` widget; they differ only in the controller that drives it.
5. **Teach the *why*.** Learning, hints and analysis are the differentiator, so
   the domain layer models explanations as first-class data, not UI strings.

---

## 2. Technology choices

| Concern | Choice | Why |
|---|---|---|
| App framework | **Flutter 3.50 / Dart 3.14** | Single codebase for iOS + Android, 120 Hz custom painting for the board. |
| Material widgets | `material_ui` | Flutter's decoupled Material library (what `flutter create` now emits). |
| State management | **Riverpod 3** (`flutter_riverpod`) | Compile-safe DI, easy to test controllers without widgets, scoped overrides for tests. |
| Navigation | **go_router** with `StatefulShellRoute` | Five-tab shell that preserves each tab's stack; deep-linkable routes for lessons/puzzles later. |
| Chess rules | **dartchess** (lichess) | Immutable `Position`, full legal move generation, SAN/FEN/PGN, outcome detection, battle-tested by lichess mobile. Wrapped behind our own `ChessGame` model so it can be swapped. |
| AI engine (Phase 2) | **Full-strength Stockfish (NNUE) bundled natively via FFI** | Powers every bot level (strength-limited for beginners), hints and post-game analysis. Runs in an isolate, fully offline. |
| Persistence | **sembast** (pure-Dart document store) | Games, progress and stats on-device; no code generation; tests run on any host. Large read-only content (puzzle DB) may use bundled SQLite later. |
| Typography | **Fraunces** display serif + **Inter** UI sans, bundled as assets | Shipped inside the app; runtime font fetching is disabled. |
| Content | Lessons, puzzle packs and opening book shipped as bundled assets | Large offline puzzle database; no downloads after install. |
| Backend | **None** | The app is fully offline by product decision. |

### Product decisions (December 2026)

- **Completely offline, premium-first.** Every premium feature ships in the app.
  **App size is not a constraint:** favour quality (full NNUE network, large
  puzzle packs, bundled fonts, high-resolution piece art, sound design) over a
  small download.
- **Stockfish is bundled.** Note that Stockfish is GPLv3: shipping it in the app
  means Knightly's own source must be distributed under the GPL too. This is a
  legal/distribution matter, separate from being offline. Confirm before the
  first store release.
- **Premium piece artwork.** Phase 1 draws pieces from Unicode glyphs behind
  the `PieceSet` abstraction. A bespoke vector set matching the line-art knight
  logo replaces it without touching board code.

---

## 3. Layered architecture

```
┌──────────────────────────────────────────────────────────┐
│  features/  (screens, feature widgets)                   │  Flutter
│      home · play · learn · puzzles · profile · game      │
├──────────────────────────────────────────────────────────┤
│  application  (Riverpod Notifiers / controllers)         │  Flutter-light
│      GameController · (later) LessonController, ...      │
├──────────────────────────────────────────────────────────┤
│  chess/  domain — pure Dart                              │  No Flutter
│      ChessGame · MoveRecord · GameStatus · (later)       │
│      ChessEngine interface · Analysis · Puzzle · Lesson  │
├──────────────────────────────────────────────────────────┤
│  data/  repositories (sembast), Stockfish adapter        │
└──────────────────────────────────────────────────────────┘
```

- **`ChessGame`** is an immutable value: the starting position, the list of
  played moves (each with SAN, from/to, captured piece, resulting position) and a
  cursor. Undo, review and analysis all fall out of that one model.
- **Controllers** own a `ChessGame` plus UI-only state (selected square,
  pending promotion, board orientation). They expose intent methods
  (`tapSquare`, `move`, `undo`, `restart`, `flip`).
- **`ChessEngine`** (Phase 2) is an interface (`Future<EngineMove> bestMove(fen,
  level)`) with implementations per strength band, so a bot, a hint button and the
  analysis screen all share one contract.

---

## 4. Folder structure

```
lib/
├── main.dart                     # bootstraps ProviderScope + app
├── app/
│   ├── app.dart                  # MaterialApp.router, theme wiring
│   └── router.dart               # go_router + 5-tab StatefulShellRoute
├── core/
│   ├── theme/                    # colors, typography, spacing, ThemeData, board theme
│   └── widgets/                  # KnightlyCard, buttons, section headers, shell nav bar
├── chess/                        # PURE DART domain (no Flutter imports)
│   ├── chess.dart                # barrel export
│   ├── chess_game.dart           # immutable game model + rules facade
│   ├── move_record.dart
│   └── game_status.dart
├── chessboard/                   # reusable board UI
│   ├── knightly_board.dart       # layout, input (tap + drag), animation
│   ├── board_painter.dart        # squares, highlights, coordinates
│   ├── piece_set.dart            # piece rendering abstraction
│   └── promotion_dialog.dart
└── features/
    ├── shell/                    # bottom navigation scaffold
    ├── home/
    ├── play/                     # mode picker (vs AI, pass & play)
    ├── game/                     # GameController + GameScreen
    ├── learn/
    ├── puzzles/
    └── profile/

test/
├── chess/                        # rules: castling, en passant, promotion, mates, draws
├── features/game/                # controller behaviour
└── widget/                       # app boots, navigation, board interaction
```

---

## 5. Milestones

Each milestone ends with `flutter analyze` clean, all tests green, and a manual
run on device/emulator.

### Phase 1 — Foundation ✅
- Project scaffold, lints, folder structure
- Knightly design system: palette, typography, spacing, cards, buttons
- Five-tab navigation shell; Home screen; tasteful placeholders for other tabs
- `ChessGame` domain model over dartchess (all standard rules incl. castling,
  en passant, promotion, check, checkmate, stalemate, insufficient material,
  threefold repetition, fifty-move rule)
- `KnightlyBoard`: tap-to-move and drag-to-move, legal-move hints, last-move and
  check highlights, move animation, promotion picker, coordinates, flip
- **Pass & Play** (offline two-player) fully playable with undo / restart / flip
  and a move list
- Tests: rules, controller, widget smoke tests

### Phase 2 — Gameplay ✅ (needs on-device verification)
- `ChessEngine` interface + generic `UciEngine` (pure Dart, transport-agnostic)
  driving **Stockfish 19** via `multistockfish` (lichess), serialised searches,
  MultiPV, Elo limiter
- Six-bot ladder (400 → 2500). Bots up to 1200 use a **humanizer**: shallow
  MultiPV search, softmax sampling by evaluation, occasional blunders (but never
  a missed mate-in-one), so they feel like real beginners. Stronger bots use
  Stockfish's UCI_Elo limiter. Natural "thinking" pacing.
- Play-vs-Computer setup (opponent + colour) and a shared `GameScreen` for both
  modes: thinking indicator, takebacks, resign, flip, PGN copy
- **Hints**: full-strength engine suggestion drawn as an arrow, with a
  plain-language explanation (`MoveExplainer`) and evaluation
- Autosave every move with **sembast** (pure-Dart document store — no codegen,
  testable on any host); "Continue game" on Home/Play; Profile stats,
  achievements and game history
- Deferred: clocks and draw offers (Phase 5 polish)

### Phase 3 — Learning ✅
- Lessons as type-checked Dart data (not JSON) — a test replays every lesson
  and proves every position/move legal and every mate a mate
- Step types: explain, square quiz (answers from the rules engine), guided
  move with scripted replies, tailored wrong-move feedback, hints, stars
- Beginner path: 15 lessons (Pieces, Special Moves & Check, First Mates);
  sequential unlocks, progress in sembast, Continue learning on Home
- Puzzles: 23 hand-checked puzzles (mate in 1/2, forks, pins & skewers,
  discovered attacks); a Dart mate solver proves mates are exact and accepts
  any correct mating line; Elo puzzle rating (first attempt only), day
  streak, accuracy, daily puzzle, level-matched practice
- 30 lessons across Beginner, Intermediate (tactics, openings) and Advanced
  (strategy, endgames); Black-side lessons flip the board
- Next: a much larger bundled puzzle set (lichess puzzle database, CC0)
  (the lichess puzzle database is CC0)

### Phase 4 — Intelligence ✅
- Win-probability model; classes: great, best, excellent, good, inaccuracy,
  mistake, missed win, blunder; per-player accuracy
- Explanations of what the better move achieves and what the played move
  allowed; key moments; "Find a better move" practice
- Eval graph, move strip, best-move arrows; personalised recommendations
- Engine pass on device (depth 12 / 220 ms, MultiPV 2), cached per game

### Phase 5 — Polish (in progress)
- ✅ Profile stats, 8 achievements, progress over time (puzzle rating and
  game-accuracy trends)
- ✅ 12 board themes, 8 piece sets (incl. the original Knightly set drawn
  from the logo), 6 piece colour palettes
- ✅ Haptics (move, capture, check) with a setting; performance pass
- ☐ Sound effects (needs audio assets)
- ☐ Clocks and draw offers
- ☐ Accessibility: screen-reader move announcements
- ☐ Store assets, signing and Play Store / App Store release builds
