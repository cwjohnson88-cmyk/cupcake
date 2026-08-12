// What a scanned recipe card turns into.
//
// The model's job is to read the card; this is the contract for what we do
// with what it hands back. The promise the feature makes is that everything
// printed on the card ends up somewhere in the recipe — so the interesting
// cases here are the awkward ones: a card that only gives cups, a card whose
// margin note fits no field, and a model that ignores the schema.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tastebook/ai_service.dart';
import 'package:tastebook/bakers.dart';
import 'package:tastebook/store.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await store.load();
  });

  group('a weighed bakery card', () {
    // What Gemini returns for a photographed sourdough formula.
    Map<String, dynamic> card() => {
          'name': 'Country loaf',
          'subtitle': 'Naturally leavened',
          'yieldCount': 2,
          'yieldUnit': 'loaves',
          'servesPerUnit': 14,
          'prep': 30,
          'cook': 45,
          'headnote': 'The house loaf.',
          'ingredients': [
            {'text': '800 g bread flour', 'grams': 800, 'isFlour': true},
            {'text': '200 g whole wheat flour', 'grams': 200, 'isFlour': true},
            {'text': '750 g water', 'grams': 750},
            {'text': '20 g salt', 'grams': 20},
          ],
          'method': ['Mix and rest one hour.', 'Bake at 240°C for 45 minutes.'],
          'tools': ['Dutch oven'],
          'tags': ['Sourdough'],
          'notes': 'Best on day two.',
        };

    test('arrives with the formula already working', () {
      final r = recipeFromAiJson(card(), 'scan');
      expect(flourWeight(r), 1000);
      expect(totalWeight(r), 1770);
      expect(hydration(r), closeTo(75, 1e-9));
      final f = {for (final l in formula(r)) l.ingredient.text: l.pct};
      expect(f['800 g bread flour'], closeTo(80, 1e-9));
      expect(f['20 g salt'], closeTo(2, 1e-9));
    });

    test('both yield axes survive the trip', () {
      final r = recipeFromAiJson(card(), 'scan');
      expect(r.yieldCount, 2);
      expect(r.yieldUnit, 'loaves');
      expect(r.servesPerUnit, 14);
      expect(r.totalServings, 28);
      expect(r.yieldLabel, '2 loaves (28 servings)');
    });

    test('the oven temperature stays in the step it belongs to', () {
      final r = recipeFromAiJson(card(), 'scan');
      expect(r.method.last.text, contains('240°C'));
    });

    test('everything else lands too', () {
      final r = recipeFromAiJson(card(), 'scan');
      expect(r.name, 'Country loaf');
      expect(r.subtitle, 'Naturally leavened');
      expect(r.prep, 30);
      expect(r.cook, 45);
      expect(r.headnote, 'The house loaf.');
      expect(r.tools, ['Dutch oven']);
      expect(r.tags, ['Sourdough']);
      expect(r.notes, contains('Best on day two.'));
    });
  });

  group('nothing on the card is thrown away', () {
    test('a margin note that fits no field is kept in the notes', () {
      final r = recipeFromAiJson({
        'name': 'Nan\'s shortbread',
        'ingredients': [
          {'text': '2 cups plain flour'}
        ],
        'method': ['Cream and bake.'],
        'notes': 'Keeps a week.',
        'leftover': 'From the Women\'s Institute book, 1974. '
            'Mum wrote "use the good butter" in the margin.',
      }, 'scan');
      expect(r.notes, contains('Keeps a week.'));
      expect(r.notes, contains('1974'));
      expect(r.notes, contains('use the good butter'));
      expect(r.notes, contains('From the card:'));
    });

    test('leftover alone still lands', () {
      final r = recipeFromAiJson({
        'name': 'X',
        'ingredients': [],
        'method': [],
        'leftover': 'Serves the whole street.',
      }, 'scan');
      expect(r.notes, contains('Serves the whole street.'));
    });

    test('an empty leftover adds nothing', () {
      final r = recipeFromAiJson({
        'name': 'X',
        'ingredients': [],
        'method': [],
        'notes': 'Just this.',
        'leftover': '',
      }, 'scan');
      expect(r.notes, 'Just this.');
    });

    test('a leftover identical to the notes is not repeated', () {
      final r = recipeFromAiJson({
        'name': 'X',
        'ingredients': [],
        'method': [],
        'notes': 'Same text.',
        'leftover': 'Same text.',
      }, 'scan');
      expect(r.notes, 'Same text.');
    });
  });

  group('cards that do not cooperate', () {
    test('a cups-only card has no weights, and says so by omission', () {
      final r = recipeFromAiJson({
        'name': 'Pancakes',
        'ingredients': [
          {'text': '2 cups plain flour', 'isFlour': true},
          {'text': '1 cup milk'},
        ],
        'method': ['Mix.'],
      }, 'scan');
      expect(r.groups.first.items.first.grams, isNull);
      expect(r.groups.first.items.first.isFlour, isTrue);
      expect(flourWeight(r), 0); // no weights, so no formula — not a guess
      expect(hasFormula(r), isFalse);
    });

    test('a model that ignores the schema and sends strings still parses', () {
      final r = recipeFromAiJson({
        'name': 'Old shape',
        'ingredients': ['225 g butter', '1 cup sugar'],
        'method': ['Cream.'],
      }, 'scan');
      expect(r.groups.first.items.length, 2);
      expect(r.groups.first.items.first.text, '225 g butter');
      expect(r.groups.first.items.first.grams, isNull);
    });

    test('a zero or negative weight is treated as no weight', () {
      final r = recipeFromAiJson({
        'name': 'X',
        'ingredients': [
          {'text': 'a pinch of salt', 'grams': 0}
        ],
        'method': [],
      }, 'scan');
      expect(r.groups.first.items.first.grams, isNull);
    });

    test('blank ingredient lines are dropped, not kept as empties', () {
      final r = recipeFromAiJson({
        'name': 'X',
        'ingredients': [
          {'text': '  '},
          {'text': 'flour'},
          ''
        ],
        'method': ['', 'Bake.'],
      }, 'scan');
      expect(r.groups.first.items.length, 1);
      expect(r.method.length, 1);
    });

    test('an empty card produces an empty recipe rather than throwing', () {
      final r = recipeFromAiJson({'name': '', 'ingredients': [], 'method': []},
          'scan');
      expect(r.name, '');
      expect(r.groups, isEmpty);
      expect(r.method, isEmpty);
    });
  });

  test('every scanned recipe gets a fresh id and today\'s date', () {
    final a = recipeFromAiJson({'name': 'A', 'ingredients': [], 'method': []}, 'scan');
    final b = recipeFromAiJson({'name': 'B', 'ingredients': [], 'method': []}, 'scan');
    expect(a.id, isNotEmpty);
    expect(a.id, isNot(b.id));
    expect(a.createdDate, isNotEmpty);
  });
}
