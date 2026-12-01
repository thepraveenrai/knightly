# Knightly

**Chess. Learn. Master.** — *Every Move Makes You Better.*

A premium, offline-first chess app for iOS and Android, built with Flutter.
See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for the architecture, technology
choices and milestone roadmap.

## Status — Phase 3 (Learning)

- Knightly design system (palette, Fraunces + Inter typography, cards, tags)
- Five-tab navigation: Home · Play · Learn · Puzzles · Profile
- Full chess rules via `dartchess`, wrapped in Knightly's own `ChessGame` model
- Reusable `KnightlyBoard`: tap or drag to move, legal-move hints, last-move and
  check highlights, move and castling animation, promotion picker, arrows
- **Pass & Play** offline two-player mode with undo, flip, auto-rotate, resign
  and a game-over summary
- **Play the Computer**: six on-device Stockfish 19 bots from 400 to 2500,
  human-like beginner bots, explained hints, takebacks
- Autosaved games, Continue game, Profile stats, achievements and history
- **Learn**: 15 interactive beginner lessons with stars and progress
- **Puzzles**: daily puzzle, themed sets, puzzle rating, streak and accuracy
- Settings: 6 board themes and 7 piece sets (incl. 6 open-licensed SVG sets)

## Run

```sh
flutter pub get
flutter run            # on an Android emulator / iOS simulator / device
flutter test           # rules, controller and widget tests
flutter analyze
```

> `dartchess` uses 64-bit bitboards, so Knightly targets native platforms only
> (no web build).

## Project layout

```
lib/
  app/          app widget + router
  core/         theme tokens and shared widgets
  chess/        pure-Dart domain (no Flutter imports)
  chessboard/   reusable board widget
  features/     home, play, game, learn, puzzles, profile, shell
```
