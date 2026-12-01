/// A short, practical chess principle shown on the Home screen.
class ChessTip {
  const ChessTip(this.title, this.body);
  final String title;
  final String body;
}

abstract final class ChessTips {
  static const all = [
    ChessTip(
      'Fight for the centre',
      'Pawns and pieces on e4, d4, e5 and d5 control the most squares and '
          'give your army room to move.',
    ),
    ChessTip(
      'Develop before you attack',
      'Bring out knights and bishops in the opening before moving the same '
          'piece twice or launching an early queen raid.',
    ),
    ChessTip(
      'Castle early',
      'Castling tucks your king to safety and connects your rooks. Most strong '
          'players castle within the first ten moves.',
    ),
    ChessTip(
      'Checks, captures, threats',
      'Before every move, scan for your checks, captures and threats — then '
          'do the same for your opponent.',
    ),
    ChessTip(
      'Knights on the rim are dim',
      'A knight on the edge controls at most four squares. In the centre it '
          'controls up to eight.',
    ),
    ChessTip(
      'Rooks love open files',
      'Place rooks on files with no pawns. From there they can invade your '
          "opponent's position.",
    ),
    ChessTip(
      'Activate your king in the endgame',
      'Once the queens are off, the king becomes a strong piece. March it '
          'toward the centre.',
    ),
  ];

  /// A stable tip for the given calendar day.
  static ChessTip forDay(DateTime day) {
    final index =
        DateTime.utc(
          day.year,
          day.month,
          day.day,
        ).difference(DateTime.utc(2026)).inDays %
        all.length;
    return all[index];
  }
}
