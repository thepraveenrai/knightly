# Privacy Policy for Knightly

**Effective Date:** December 1, 2026  
**App Name:** Knightly (`com.theiqnex.knightly`)  
**Developer:** iQNex

---

## 1. Overview

Knightly is an offline-first chess application designed to respect your privacy. **Knightly does not collect, transmit, sell, or share any personal information or usage data.** Everything—including chess games, Stockfish engine analysis, interactive lessons, and puzzles—runs entirely on your device.

---

## 2. Information We Do Not Collect

Knightly has no backend servers, no user accounts, no advertisements, and no third-party analytics or tracking SDKs. Specifically, Knightly does **not** collect or access:

- Personal identifiers (name, email address, phone number, or account credentials)
- Location data, device identifiers, or advertising IDs
- Contacts, camera, microphone, photos, or files outside the app's private storage
- Gameplay telemetry, crash logs, or behavioural analytics

The Android release build does not request the `INTERNET` permission, and bundled fonts and assets are loaded offline with runtime network fetching disabled.

---

## 3. Data Stored Locally on Your Device

To support core app functionality, Knightly stores the following data **locally in your device's private app storage** (`knightly.db` and standard app preferences):

- **Game History & Ongoing Games:** Moves, board state, opponent selection, and outcomes for games you play locally.
- **Learning & Puzzle Progress:** Completed lessons, star ratings, puzzle rating, streaks, and puzzle accuracy.
- **Game Reviews:** Cached on-device Stockfish analysis results for reviewed games.
- **App Settings:** Your selected board theme, piece set, piece colour palette, and haptic feedback preference.

This data never leaves your device unless you manually copy or share a game's PGN text yourself.

---

## 4. Data Retention and Deletion

Because all data is stored locally on your device, you have full control over it:

- **Clear Game History:** You can permanently delete finished games and their cached reviews from inside the app.
- **Full Removal:** Uninstalling Knightly or clearing the app's storage in your device settings permanently removes all locally stored games, progress, reviews, and preferences.

---

## 5. Third-Party Services and Open-Source Components

Knightly does not integrate any third-party data-collection, advertising, or cloud services. On-device chess rules, Stockfish engine evaluation, bundled puzzles, and typography run locally without network requests.

---

## 6. Children's Privacy

Knightly does not collect personal information from anyone, including children under the age of 13 (or the applicable age of digital consent in your jurisdiction).

---

## 7. Changes to This Privacy Policy

If a future version of Knightly introduces features that change how data is handled, this Privacy Policy will be updated with a new effective date before those changes take effect.

---

## 8. Contact

If you have questions about this Privacy Policy, please contact:

- **Developer:** iQNex
- **Email:** <!-- Replace with your Play Console support email before publishing --> support@theiqnex.com
