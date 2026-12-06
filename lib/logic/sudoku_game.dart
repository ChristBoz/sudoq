// LOGIC: pure Dart rules. No Flutter, no Android, no storage.

import 'dart:math';

/// 4 x 4 Sudoku rules (FR08).
///
/// `SudokuGame()` is one fixed puzzle (used by tests). `SudokuGame.random()`
/// makes a new puzzle each time, so the puzzle shown when an app is
/// blocked cannot simply be memorised.
class SudokuGame {
  /// A game from the given clues (0 = empty), or the fixed puzzle.
  SudokuGame([List<List<int>>? clues])
    : _clues = [
        for (final row in clues ?? _fixedClues) List<int>.unmodifiable(row),
      ] {
    _solution = _solve(_clues);
    reset();
  }

  /// A new random puzzle that has exactly one solution and can be solved
  /// step by step, without guessing.
  factory SudokuGame.random([Random? random]) =>
      SudokuGame(_randomClues(random ?? Random()));

  static const int size = 4;

  /// Random puzzles keep at least this many of the 16 digits as clues, so
  /// the break stays short. With only 4 or 5 clues, one wrong digit that
  /// broke no rule led to a dead end with no sign of which digit it was.
  static const int minClues = 7;

  /// Unique solution: 1 2 3 4 / 3 4 1 2 / 4 3 2 1 / 2 1 4 3
  static const List<List<int>> _fixedClues = [
    [1, 2, 0, 4],
    [0, 4, 1, 0],
    [4, 0, 0, 1],
    [0, 1, 4, 0],
  ];

  final List<List<int>> _clues;

  /// The answer, or null if the clues cannot be completed.
  late final List<List<int>>? _solution;

  late List<List<int>> cells;

  void reset() {
    cells = [for (final row in _clues) List<int>.of(row)];
  }

  bool isClue(int row, int col) => _clues[row][col] != 0;

  int get clueCount => [
    for (final row in _clues)
      for (final value in row)
        if (value != 0) value,
  ].length;

  /// Returns false if the cell is a clue and cannot be changed.
  bool setCell(int row, int col, int value) {
    if (isClue(row, col)) return false;
    cells[row][col] = value;
    return true;
  }

  /// True when the digit in this cell repeats in its row, column or 2 x 2 box.
  bool hasConflict(int row, int col) => _conflicts(cells, row, col);

  /// True when the player's digit here is not the one in the answer, even
  /// if it breaks no rule yet. Used by the "Check" button.
  bool isWrong(int row, int col) {
    final value = cells[row][col];
    final answer = _solution;
    if (value == 0 || isClue(row, col) || answer == null) return false;
    return answer[row][col] != value;
  }

  /// How many of the player's digits are wrong.
  int get wrongCount => [
    for (var r = 0; r < size; r++)
      for (var c = 0; c < size; c++)
        if (isWrong(r, c)) 1,
  ].length;

  /// Removes every wrong digit the player entered.
  void clearWrong() {
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (isWrong(r, c)) cells[r][c] = 0;
      }
    }
  }

  bool get isComplete {
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (cells[r][c] == 0 || hasConflict(r, c)) return false;
      }
    }
    return true;
  }

  /// How many ways the clues can be completed, counted up to [limit].
  /// A proper puzzle has exactly 1.
  int countSolutions({int limit = 2}) =>
      _countSolutions([for (final row in _clues) List<int>.of(row)], limit);

  /// True when the clues can be completed one sure step at a time:
  /// each step fills a cell that has only one possible digit, or a digit
  /// that fits in only one place of a row, column or box. No guessing.
  bool get solvableWithoutGuessing =>
      _solveByLogic([for (final row in _clues) List<int>.of(row)]);

  // ---- Shared rule ---------------------------------------------------------

  static bool _conflicts(List<List<int>> grid, int row, int col) {
    final value = grid[row][col];
    if (value == 0) return false;
    final boxRow = row - row % 2;
    final boxCol = col - col % 2;
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (r == row && c == col) continue;
        final sameUnit =
            r == row ||
            c == col ||
            (r - r % 2 == boxRow && c - c % 2 == boxCol);
        if (sameUnit && grid[r][c] == value) return true;
      }
    }
    return false;
  }

  // ---- Solving -------------------------------------------------------------

  /// Tries every way to fill the empty cells and counts the valid ones.
  static int _countSolutions(List<List<int>> grid, int limit) {
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (grid[r][c] != 0) continue;
        var count = 0;
        for (var value = 1; value <= size; value++) {
          grid[r][c] = value;
          if (!_conflicts(grid, r, c)) {
            count += _countSolutions(grid, limit - count);
            if (count >= limit) break;
          }
        }
        grid[r][c] = 0;
        return count;
      }
    }
    return 1; // no empty cell left: this is one complete solution
  }

  /// The completed grid, or null if there is none.
  static List<List<int>>? _solve(List<List<int>> clues) {
    final grid = [for (final row in clues) List<int>.of(row)];
    bool fill(int index) {
      if (index == size * size) return true;
      final r = index ~/ size, c = index % size;
      if (grid[r][c] != 0) return fill(index + 1);
      for (var value = 1; value <= size; value++) {
        grid[r][c] = value;
        if (!_conflicts(grid, r, c) && fill(index + 1)) return true;
      }
      grid[r][c] = 0;
      return false;
    }

    return fill(0) ? grid : null;
  }

  /// The digits that could go in an empty cell without breaking a rule.
  static List<int> _candidates(List<List<int>> grid, int r, int c) => [
    for (var value = 1; value <= size; value++)
      if (() {
        grid[r][c] = value;
        final ok = !_conflicts(grid, r, c);
        grid[r][c] = 0;
        return ok;
      }())
        value,
  ];

  /// The 12 groups of 4 cells: rows, columns and boxes, as (row, col).
  static final List<List<(int, int)>> _units = [
    for (var r = 0; r < size; r++) [for (var c = 0; c < size; c++) (r, c)],
    for (var c = 0; c < size; c++) [for (var r = 0; r < size; r++) (r, c)],
    for (var br = 0; br < size; br += 2)
      for (var bc = 0; bc < size; bc += 2)
        [
          for (var r = br; r < br + 2; r++)
            for (var c = bc; c < bc + 2; c++) (r, c),
        ],
  ];

  /// Fills [grid] using only sure steps. True if it gets filled completely.
  static bool _solveByLogic(List<List<int>> grid) {
    var progress = true;
    while (progress) {
      progress = false;

      // A cell with only one possible digit.
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (grid[r][c] != 0) continue;
          final options = _candidates(grid, r, c);
          if (options.isEmpty) return false;
          if (options.length == 1) {
            grid[r][c] = options.first;
            progress = true;
          }
        }
      }

      // A digit that fits in only one cell of a row, column or box.
      for (final unit in _units) {
        for (var value = 1; value <= size; value++) {
          if (unit.any((cell) => grid[cell.$1][cell.$2] == value)) continue;
          final places = [
            for (final (r, c) in unit)
              if (grid[r][c] == 0 && _candidates(grid, r, c).contains(value))
                (r, c),
          ];
          if (places.length == 1) {
            grid[places.first.$1][places.first.$2] = value;
            progress = true;
          }
        }
      }
    }
    return grid.every((row) => row.every((value) => value != 0));
  }

  // ---- Making random puzzles ------------------------------------------------

  /// A full valid grid, made by shuffling a known one in ways that keep
  /// it valid: renaming digits, and swapping rows/columns inside a band.
  static List<List<int>> _randomSolution(Random random) {
    const base = [
      [1, 2, 3, 4],
      [3, 4, 1, 2],
      [2, 1, 4, 3],
      [4, 3, 2, 1],
    ];
    final digits = [1, 2, 3, 4]..shuffle(random);

    // Order of rows: keep pairs (0,1) and (2,3) together, shuffle within
    // and between the pairs. Same for columns.
    List<int> order() {
      final top = [0, 1]..shuffle(random);
      final bottom = [2, 3]..shuffle(random);
      return random.nextBool() ? [...top, ...bottom] : [...bottom, ...top];
    }

    final rows = order();
    final cols = order();
    return [
      for (final r in rows) [for (final c in cols) digits[base[r][c] - 1]],
    ];
  }

  /// Removes digits from a full grid, one at a time in random order, while
  /// the puzzle keeps exactly one solution, stays solvable without
  /// guessing, and keeps at least [minClues] clues.
  static List<List<int>> _randomClues(Random random) {
    final grid = _randomSolution(random);
    final positions = [for (var i = 0; i < size * size; i++) i]
      ..shuffle(random);
    var clues = size * size;

    for (final position in positions) {
      if (clues <= minClues) break;
      final r = position ~/ size;
      final c = position % size;
      final removed = grid[r][c];
      grid[r][c] = 0;

      final copy = [for (final row in grid) List<int>.of(row)];
      final ok =
          _countSolutions(copy, 2) == 1 &&
          _solveByLogic([for (final row in grid) List<int>.of(row)]);
      if (ok) {
        clues--;
      } else {
        grid[r][c] = removed;
      }
    }
    return grid;
  }
}
