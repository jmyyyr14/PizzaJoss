import 'dart:math';
import 'package:aplikasipa/core/theme/app_theme.dart';
import 'package:aplikasipa/helpers/level_progress.dart';
import 'package:aplikasipa/logic/spawn_manager.dart';
import 'package:aplikasipa/quiz/quiz_data.dart';
import 'package:aplikasipa/screen/main_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('QuizData', () {
    test('all quiz banks have no hardcoded A./B./C./D. prefixes', () {
      for (final level in [1, 2, 3]) {
        final questions = quizBankForLevel(level);
        expect(questions, isNotEmpty);
        for (final q in questions) {
          expect(q.choices.length, 4);
          expect(q.correctAnswerIndex, inInclusiveRange(0, 3));
          for (final choice in q.choices) {
            expect(RegExp(r'^[A-D]\.\s').hasMatch(choice), isFalse);
          }
        }
      }
    });

    test('shuffled() preserves the exact correct answer text', () {
      final original = quizBankForLevel(2).first;
      final expectedText = original.choices[original.correctAnswerIndex];
      final shuffled = original.shuffled(Random(42));
      expect(shuffled.choices[shuffled.correctAnswerIndex], expectedText);
    });
  });

  group('SpawnManager', () {
    test('generates valid menu and topping counts per level', () {
      final manager = SpawnManager();
      for (final entry in {1: 2, 2: 3, 3: 4}.entries) {
        final order = manager.generatePesanan(entry.key);
        final menu = SpawnManager.parseMenuFromPesanan(order);
        final toppings = SpawnManager.parseToppingFromPesanan(order);
        expect(['Pizza', 'Burger'], contains(menu));
        expect(toppings.length, entry.value);
        for (final t in toppings) {
          expect(SpawnManager.availableToppings, contains(t));
        }
      }
    });
  });

  group('LevelProgress', () {
    test('unlockLevel clamps between 1 and 4 and computes completed count', () async {
      expect(await LevelProgress.getMaxLevelUnlocked(), 1);
      await LevelProgress.unlockLevel(2);
      expect(await LevelProgress.getMaxLevelUnlocked(), 2);
      await LevelProgress.unlockLevel(4);
      expect(await LevelProgress.getMaxLevelUnlocked(), 4);
      expect(LevelProgress.completedLevelsFromMax(4), 3);

      await LevelProgress.unlockLevel(99);
      expect(await LevelProgress.getMaxLevelUnlocked(), 4);
    });
  });

  group('MainShell UI', () {
    testWidgets('renders PIZZA JOSS home and switches bottom tabs cleanly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const MainShell(),
        ),
      );
      await tester.pump();

      expect(find.text('PIZZA JOSS'), findsOneWidget);
      expect(find.text('Mulai Main'), findsOneWidget);

      await tester.tap(find.text('Pengaturan'));
      await tester.pump();
      expect(find.text('PENGATURAN'), findsOneWidget);

      await tester.tap(find.text('Beranda'));
      await tester.pump();
      expect(find.text('PIZZA JOSS'), findsOneWidget);
    });
  });
}
