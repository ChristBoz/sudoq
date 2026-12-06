import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudoq/logic/sudoku_game.dart';

const solution = [
  [1, 2, 3, 4],
  [3, 4, 1, 2],
  [4, 3, 2, 1],
  [2, 1, 4, 3],
];

void main() {
  group('random puzzles are playable', () {
    test('every puzzle can be solved without guessing', () {
      for (var seed = 0; seed < 500; seed++) {
        final game = SudokuGame.random(Random(seed));
        expect(game.solvableWithoutGuessing, isTrue, reason: 'seed $seed');
      }
    });

    test('every puzzle keeps at least ${SudokuGame.minClues} clues', () {
      for (var seed = 0; seed < 500; seed++) {
        final game = SudokuGame.random(Random(seed));
        expect(
          game.clueCount,
          greaterThanOrEqualTo(SudokuGame.minClues),
          reason: 'seed $seed',
        );
      }
    });
  });

  group('checking answers', () {
    test('a digit that breaks no rule yet but is not the answer is wrong', () {
      final game = SudokuGame();
      // Row 2 col 2: the answer is 2. 3 conflicts with nothing yet, but
      // leads to a dead end later: the trap that made puzzles feel
      // impossible.
      game.setCell(2, 2, 3);
      expect(game.hasConflict(2, 2), isFalse);
      expect(game.isWrong(2, 2), isTrue);
      expect(game.wrongCount, 1);
    });

    test('correct digits, empty cells and clues are never wrong', () {
      final game = SudokuGame();
      game.setCell(1, 0, 3);
      expect(game.isWrong(1, 0), isFalse);
      expect(game.isWrong(2, 1), isFalse); // empty
      expect(game.isWrong(0, 0), isFalse); // clue
      expect(game.wrongCount, 0);
    });

    test('clearWrong removes only the wrong digits', () {
      final game = SudokuGame();
      game.setCell(2, 2, 3); // wrong
      game.setCell(1, 3, 2); // right
      game.clearWrong();
      expect(game.cells[2][2], 0);
      expect(game.cells[1][3], 2);
    });
  });

  test('clues cannot be overwritten', () {
    final game = SudokuGame();
    expect(game.isClue(0, 0), isTrue);
    expect(game.setCell(0, 0, 3), isFalse);
    expect(game.cells[0][0], 1);
  });

  test('a repeated digit in a row is a conflict', () {
    final game = SudokuGame();
    game.setCell(0, 2, 1); // row 0 already has a 1
    expect(game.hasConflict(0, 2), isTrue);
    expect(game.isComplete, isFalse);
  });

  test('the correct solution completes the puzzle', () {
    final game = SudokuGame();
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        game.setCell(r, c, solution[r][c]);
      }
    }
    expect(game.isComplete, isTrue);
  });

  group('random puzzles', () {
    test('every puzzle has exactly one solution', () {
      for (var seed = 0; seed < 200; seed++) {
        final game = SudokuGame.random(Random(seed));
        expect(game.countSolutions(), 1, reason: 'seed $seed');
      }
    });

    test('puzzles start incomplete, with no conflicts among the clues', () {
      for (var seed = 0; seed < 50; seed++) {
        final game = SudokuGame.random(Random(seed));
        expect(game.isComplete, isFalse);
        for (var r = 0; r < 4; r++) {
          for (var c = 0; c < 4; c++) {
            expect(game.hasConflict(r, c), isFalse);
          }
        }
      }
    });

    test('puzzles differ from one another', () {
      final puzzles = {
        for (var seed = 0; seed < 30; seed++)
          SudokuGame.random(Random(seed)).cells.toString(),
      };
      expect(puzzles.length, greaterThan(20));
    });

    test('the fixed puzzle also has exactly one solution', () {
      expect(SudokuGame().countSolutions(), 1);
    });
  });

  test('reset clears the entries but keeps the clues', () {
    final game = SudokuGame();
    game.setCell(0, 2, 3);
    game.reset();
    expect(game.cells[0][2], 0);
    expect(game.cells[0][0], 1);
  });
}
